import { afterAll, beforeAll, describe, expect, it } from 'vitest'
import { eq, like } from 'drizzle-orm'
import { call, startTestServer, type TestServer } from '../helpers/server'
import { emailLog, oneTimeCodes, smsLog } from '../../src/db/schema'

const M = '/mingler/api/v1'
const A = '/admin/api/v1'

/** Mingler app sign-up and log-in with a phone number or an email and a 6-digit code (GM-1, GM-2). */
describe('Mingler app accounts', () => {
  let s: TestServer
  let interestIds: string[] = []

  beforeAll(async () => {
    s = await startTestServer()
    const catalog = await call(s.base, 'GET', `${M}/catalog`)
    expect(catalog.status).toBe(200)
    interestIds = catalog.json.data.interests.slice(0, 3).map((i: { id: string }) => i.id)
  })
  afterAll(async () => {
    await s?.close()
  })

  /** The code really stored for a key (the demo code works too, but tests the real one). */
  async function storedCode(prefix: string): Promise<string> {
    const rows = await s.database.db.select().from(oneTimeCodes).where(like(oneTimeCodes.key, `mingler-code:${prefix}%`))
    expect(rows).toHaveLength(1)
    return rows[0]!.code
  }

  async function signUp(identity: { phone?: string; email?: string }, profile: Record<string, unknown>) {
    const sent = await call(s.base, 'POST', `${M}/auth/code`, { body: { ...identity, intent: 'signup' } })
    expect(sent.status, JSON.stringify(sent.json)).toBe(200)
    const key = identity.phone ? `phone:+92${identity.phone.replace(/\D/g, '').slice(-10)}` : `email:${identity.email}`
    const code = await storedCode(key)
    const verified = await call(s.base, 'POST', `${M}/auth/verify`, { body: { ...identity, intent: 'signup', code } })
    expect(verified.status, JSON.stringify(verified.json)).toBe(200)
    expect(verified.json.data.isNew).toBe(true)
    const reg = await call(s.base, 'POST', `${M}/auth/register`, { body: { signupToken: verified.json.data.signupToken, ...profile } })
    expect(reg.status, JSON.stringify(reg.json)).toBe(201)
    return reg.json.data
  }

  const onboarding = () => ({
    fullName: 'Sara Ahmed',
    dateOfBirth: '1998-04-12',
    gender: 'FEMALE',
    interestIds,
    restrictions: ['Halal'],
    favouriteCuisines: ['Thai', 'Pakistani'],
  })

  it('signs up with a phone number: the code goes by text message, email is optional', async () => {
    const data = await signUp({ phone: '0300 1112233' }, onboarding())
    expect(data.accessToken).toBeTruthy()
    expect(data.refreshToken).toBeTruthy()
    expect(data.mingler).toMatchObject({ fullName: 'Sara Ahmed', phone: '+923001112233', email: null, initials: 'SA', restrictions: ['Halal'] })
    expect(data.mingler.interests.map((i: { id: string }) => i.id)).toEqual(interestIds)
    const texts = await s.database.db.select().from(smsLog).where(eq(smsLog.toPhone, '+923001112233'))
    expect(texts).toHaveLength(1)
    expect(texts[0]!.status).toBe('LOGGED')

    const me = await call(s.base, 'GET', `${M}/me`, { token: data.accessToken })
    expect(me.status).toBe(200)
    expect(me.json.data.id).toBe(data.mingler.id)
  })

  it('signs up with an email: the code goes by email, and the account shows in the Admin Panel', async () => {
    const data = await signUp({ email: 'Bilal.Raza@Example.com'.toLowerCase() }, { ...onboarding(), fullName: 'Bilal Raza', gender: 'MALE', phone: '0321 7654321' })
    expect(data.mingler).toMatchObject({ email: 'bilal.raza@example.com', phone: '+923217654321' })
    const mails = await s.database.db.select().from(emailLog).where(eq(emailLog.toEmail, 'bilal.raza@example.com'))
    expect(mails.map((m) => m.templateKey)).toEqual(['mingler_sign_in_code'])

    const admin = await call(s.base, 'POST', `${A}/auth/login`, { body: { email: 'admin@gomingle.com', password: 'Admin@123' } })
    const list = await call(s.base, 'GET', `${A}/minglers?name=Bilal`, { token: admin.json.accessToken })
    expect(list.json.data.items).toHaveLength(1)
    const detail = await call(s.base, 'GET', `${A}/minglers/${data.mingler.id}`, { token: admin.json.accessToken })
    expect(detail.json.data.createdBy).toBe('Mingler app')
  })

  it('logs in with either the phone or the email, and sends the code to both', async () => {
    const byPhone = await call(s.base, 'POST', `${M}/auth/code`, { body: { phone: '+92 321 7654321', intent: 'signin' } })
    expect(byPhone.status).toBe(200)
    expect(byPhone.json.data.sentTo).toEqual({ phone: '+92 321 •••• 321', email: 'bi••••@example.com' })
    expect(byPhone.json.data).toMatchObject({ expiresInSeconds: 600, resendAfterSeconds: 30 })

    const wrong = await call(s.base, 'POST', `${M}/auth/verify`, { body: { email: 'bilal.raza@example.com', intent: 'signin', code: '000001' } })
    expect(wrong.status).toBe(400)
    expect(wrong.json.error.code).toBe('CODE_MISMATCH')

    // The same code works whichever way the Mingler typed in, because it belongs to the account.
    const code = await storedCode('id:')
    const ok = await call(s.base, 'POST', `${M}/auth/verify`, { body: { email: 'bilal.raza@example.com', intent: 'signin', code } })
    expect(ok.status, JSON.stringify(ok.json)).toBe(200)
    expect(ok.json.data.isNew).toBe(false)
    expect(ok.json.data.mingler.fullName).toBe('Bilal Raza')

    // A used code is gone.
    const again = await call(s.base, 'POST', `${M}/auth/verify`, { body: { email: 'bilal.raza@example.com', intent: 'signin', code } })
    expect(again.json.error.code).toBe('CODE_EXPIRED')
  })

  it('refuses a log-in without an account, a sign-up for an existing one, and bad input', async () => {
    const none = await call(s.base, 'POST', `${M}/auth/code`, { body: { phone: '0333 0000000', intent: 'signin' } })
    expect(none.status).toBe(404)
    expect(none.json.error.code).toBe('ERR_NO_ACCOUNT')

    const taken = await call(s.base, 'POST', `${M}/auth/code`, { body: { phone: '03001112233', intent: 'signup' } })
    expect(taken.status).toBe(409)
    expect(taken.json.error.code).toBe('ERR_ALREADY_REGISTERED')

    for (const body of [{ phone: '12345', intent: 'signin' }, { email: 'not-an-email', intent: 'signin' }, { intent: 'signin' }, { phone: '03001112233' }, { phone: '03001112233', email: 'a@b.co', intent: 'signin' }]) {
      const r = await call(s.base, 'POST', `${M}/auth/code`, { body })
      expect(r.status, JSON.stringify(body)).toBe(422)
    }
    const shortCode = await call(s.base, 'POST', `${M}/auth/verify`, { body: { phone: '03001112233', intent: 'signin', code: '12' } })
    expect(shortCode.status).toBe(422)
  })

  it('needs a valid sign-up token and onboarding answers to register', async () => {
    const noToken = await call(s.base, 'POST', `${M}/auth/register`, { body: onboarding() })
    expect(noToken.status).toBe(401)
    expect(noToken.json.error.code).toBe('SIGNUP_EXPIRED')

    await call(s.base, 'POST', `${M}/auth/code`, { body: { phone: '0345 2223344', intent: 'signup' } })
    const verified = await call(s.base, 'POST', `${M}/auth/verify`, { body: { phone: '0345 2223344', intent: 'signup', code: await storedCode('phone:+923452223344') } })
    const young = await call(s.base, 'POST', `${M}/auth/register`, {
      body: { ...onboarding(), signupToken: verified.json.data.signupToken, dateOfBirth: `${new Date().getUTCFullYear() - 10}-01-01`, interestIds: interestIds.slice(0, 1) },
    })
    expect(young.status).toBe(422)
    expect(Object.keys(young.json.error.details.fields).sort()).toEqual(['dateOfBirth', 'interestIds'])

    // The verified number wins over anything the app sends, and Pro can't be self-granted.
    const ok = await call(s.base, 'POST', `${M}/auth/register`, {
      body: { ...onboarding(), fullName: 'Hamza Ali', signupToken: verified.json.data.signupToken, phone: '0300 9999999', isProMingler: true },
    })
    expect(ok.status, JSON.stringify(ok.json)).toBe(201)
    expect(ok.json.data.mingler).toMatchObject({ phone: '+923452223344', isProMingler: false })
  })

  it('signs up with a phone and an optional email: one code goes to both and both are kept', async () => {
    const sent = await call(s.base, 'POST', `${M}/auth/code`, { body: { phone: '0312 4445566', email: 'zara@example.com', intent: 'signup' } })
    expect(sent.status, JSON.stringify(sent.json)).toBe(200)
    expect(sent.json.data.sentTo).toEqual({ phone: '+92 312 •••• 566', email: 'za••••@example.com' })
    const code = await storedCode('phone:+923124445566')
    const verified = await call(s.base, 'POST', `${M}/auth/verify`, { body: { phone: '0312 4445566', email: 'zara@example.com', intent: 'signup', code } })
    expect(verified.json.data.verified).toEqual({ phone: '+923124445566', email: 'zara@example.com' })
    const reg = await call(s.base, 'POST', `${M}/auth/register`, { body: { ...onboarding(), fullName: 'Zara Khan', signupToken: verified.json.data.signupToken, email: 'other@example.com' } })
    expect(reg.status, JSON.stringify(reg.json)).toBe(201)
    expect(reg.json.data.mingler).toMatchObject({ phone: '+923124445566', email: 'zara@example.com' })

    // An email that already has an account can't be added to a new sign-up; a log-in sends one identity only.
    const taken = await call(s.base, 'POST', `${M}/auth/code`, { body: { phone: '0312 9998877', email: 'zara@example.com', intent: 'signup' } })
    expect(taken.status).toBe(409)
    const both = await call(s.base, 'POST', `${M}/auth/code`, { body: { phone: '0312 4445566', email: 'zara@example.com', intent: 'signin' } })
    expect(both.status).toBe(422)
  })

  it('limits how many codes one number is sent', async () => {
    let last = 0
    for (let i = 0; i < 6; i++) last = (await call(s.base, 'POST', `${M}/auth/code`, { body: { phone: '0311 5556677', intent: 'signup' } })).status
    expect(last).toBe(429)
  })

  it('edits the profile and photo, refreshes and logs out', async () => {
    const start = await call(s.base, 'POST', `${M}/auth/code`, { body: { phone: '03001112233', intent: 'signin' } })
    expect(start.status).toBe(200)
    const signIn = await call(s.base, 'POST', `${M}/auth/verify`, { body: { phone: '03001112233', intent: 'signin', code: '123456' } })
    expect(signIn.status).toBe(200)
    const token = signIn.json.data.accessToken as string

    const edit = await call(s.base, 'PATCH', `${M}/me`, {
      token,
      body: { fullName: 'Sara A. Khan', city: 'Karachi', area: 'DHA Phase 6', favouriteCuisines: ['Korean'], email: 'sara@example.com', loyaltyPoints: 9999, isProMingler: true },
    })
    expect(edit.status, JSON.stringify(edit.json)).toBe(200)
    expect(edit.json.data).toMatchObject({ fullName: 'Sara A. Khan', city: 'Karachi', area: 'DHA Phase 6', favouriteCuisines: ['Korean'], email: 'sara@example.com', loyaltyPoints: 0, isProMingler: false })
    const tooMany = await call(s.base, 'PATCH', `${M}/me`, { token, body: { favouriteCuisines: ['Korean', 'Thai', 'Italian', 'French'] } })
    expect(tooMany.status).toBe(422)
    const clash = await call(s.base, 'PATCH', `${M}/me`, { token, body: { email: 'bilal.raza@example.com' } })
    expect(clash.status).toBe(409)

    const png = Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), Buffer.alloc(32)])
    const photo = await call(s.base, 'PUT', `${M}/me/photo`, { token, raw: png, contentType: 'image/png' })
    expect(photo.status, JSON.stringify(photo.json)).toBe(200)
    const served = await fetch(photo.json.data.photoUrl)
    expect(served.status).toBe(200)
    expect(served.headers.get('content-type')).toBe('image/png')
    const fake = await call(s.base, 'PUT', `${M}/me/photo`, { token, raw: 'hello', contentType: 'image/png' })
    expect(fake.status).toBe(415)
    const removed = await call(s.base, 'DELETE', `${M}/me/photo`, { token })
    expect(removed.json.data.photoUrl).toBeNull()

    const refreshed = await call(s.base, 'POST', `${M}/auth/refresh`, { body: { refreshToken: signIn.json.data.refreshToken } })
    expect(refreshed.status).toBe(200)
    const logout = await call(s.base, 'POST', `${M}/auth/logout`, { token: refreshed.json.data.accessToken })
    expect(logout.status).toBe(204)
    const dead = await call(s.base, 'POST', `${M}/auth/refresh`, { body: { refreshToken: refreshed.json.data.refreshToken } })
    expect(dead.status).toBe(401)

    // Portal tokens never open Mingler routes.
    const admin = await call(s.base, 'POST', `${A}/auth/login`, { body: { email: 'admin@gomingle.com', password: 'Admin@123' } })
    expect((await call(s.base, 'GET', `${M}/me`, { token: admin.json.accessToken })).status).toBe(401)
  })

  it('tells a suspended Mingler why they cannot sign in', async () => {
    const admin = await call(s.base, 'POST', `${A}/auth/login`, { body: { email: 'admin@gomingle.com', password: 'Admin@123' } })
    const list = await call(s.base, 'GET', `${A}/minglers?name=Bilal`, { token: admin.json.accessToken })
    const id = list.json.data.items[0].id
    const sus = await call(s.base, 'POST', `${A}/minglers/${id}/suspend`, { token: admin.json.accessToken, body: { reason: 'Repeated late cancellations' } })
    expect(sus.status, JSON.stringify(sus.json)).toBeLessThan(300)
    const r = await call(s.base, 'POST', `${M}/auth/code`, { body: { email: 'bilal.raza@example.com', intent: 'signin' } })
    expect(r.status).toBe(403)
    expect(r.json.error).toMatchObject({ code: 'ERR_ACCOUNT_SUSPENDED', details: { reason: 'Repeated late cancellations' } })
  })
})
