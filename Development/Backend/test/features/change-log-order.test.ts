import { afterAll, beforeAll, describe, expect, it } from 'vitest'
import { ChangeLogService } from '../../src/shared/changelog/changelog.service'
import { call, startTestServer, type TestServer } from '../helpers/server'

const A = '/admin/api/v1'

/**
 * GM-316: a delete's change-log row used to be written after its 204 had
 * already gone out, so the next request could log first, or a change-log read
 * straight after could miss it. Every delete now logs before it answers.
 */
describe('change log: every entry is saved before the answer', () => {
  let s: TestServer
  let token = ''

  beforeAll(async () => {
    s = await startTestServer()
    // A slow database write, as on a busy CI runner: any row written after the
    // answer has gone out shows up late or out of order.
    const changeLog = s.app.get(ChangeLogService)
    const record = changeLog.record.bind(changeLog)
    changeLog.record = async (...args: Parameters<typeof record>) => {
      await new Promise((resolve) => setTimeout(resolve, 150))
      return record(...args)
    }
    const login = await call(s.base, 'POST', `${A}/auth/login`, { body: { email: 'admin@gomingle.com', password: 'Admin@123' } })
    token = login.json.accessToken
  })
  afterAll(async () => {
    await s?.close()
  })

  const latest = async () => {
    const log = await call(s.base, 'GET', `${A}/change-log`, { token })
    const rows = (log.json.data ?? log.json.items ?? log.json) as { data?: string; action?: string }[]
    return rows.map((r) => `${r.action}: ${r.data}`)
  }

  it('logs deletes in order, ready to read the moment they answer', async () => {
    for (let round = 0; round < 3; round++) {
      const role = await call(s.base, 'POST', `${A}/roles`, { token, body: { name: `Temp ${round}`, fullAccess: false, permissions: ['CHANGE_LOG'] } })
      expect(role.status, JSON.stringify(role.json)).toBeLessThan(300)
      const id = role.json.id ?? role.json.data?.id
      const del = await call(s.base, 'DELETE', `${A}/roles/${id}`, { token })
      expect(del.status).toBe(204)
      const user = await call(s.base, 'POST', `${A}/users`, {
        token,
        body: { fullName: `Temp User ${round}`, email: `temp${round}@gomingle.com`, roleId: 'r1', password: 'Ops@12345', confirmPassword: 'Ops@12345' },
      })
      expect(user.status, JSON.stringify(user.json)).toBe(201)
      const del2 = await call(s.base, 'DELETE', `${A}/users/${user.json.data.id}`, { token })
      expect(del2.status).toBe(204)

      const rows = await latest()
      // Newest first: user deleted, user created, role deleted, role created.
      expect(rows.slice(0, 4).map((r) => r.split(':')[0])).toEqual(['delete', 'create', 'delete', 'create'])
      expect(rows[0]).toContain(`Temp User ${round}`)
      expect(rows[2]).toContain(`Temp ${round}`)
    }
  })
})
