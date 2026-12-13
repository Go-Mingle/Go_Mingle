import crypto from 'node:crypto'
import jwt from 'jsonwebtoken'
import { afterAll, beforeAll, describe, expect, it } from 'vitest'
import { setGoogleKeysForTests } from '../../src/auth/google'
import { call, startTestServer, type TestServer } from '../helpers/server'

const M = '/mingler/api/v1'
const A = '/admin/api/v1'
const CLIENT_ID = 'test-client.apps.googleusercontent.com'

/** "Continue with Google" in the Mingler app (GM-367). */
describe('Mingler app: Continue with Google', () => {
  let s: TestServer
  let interestIds: string[] = []
  const { privateKey, publicKey } = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 })
  const credential = (email: string, name = 'Ayesha Malik', sub = `g-${email}`) =>
    jwt.sign({ email_verified: true, sub, email, name }, privateKey, {
      algorithm: 'RS256',
      keyid: 'k1',
      audience: CLIENT_ID,
      issuer: 'https://accounts.google.com',
      expiresIn: 300,
    })
  const newState = () => crypto.randomBytes(32).toString('base64url')

  beforeAll(async () => {
    s = await startTestServer()
    process.env.GOOGLE_CLIENT_ID = CLIENT_ID
    setGoogleKeysForTests({ k1: publicKey })
    const catalog = await call(s.base, 'GET', `${M}/catalog`)
    interestIds = catalog.json.data.interests.map((i: { id: string }) => i.id)
  })
  afterAll(async () => {
    setGoogleKeysForTests(null)
    delete process.env.GOOGLE_CLIENT_ID
    await s?.close()
  })

  it('serves the browser page only for a valid state', async () => {
    const ok = await fetch(`${s.base}${M}/auth/google?state=${newState()}`)
    expect(ok.status).toBe(200)
    const html = await ok.text()
    expect(html).toContain(CLIENT_ID)
    expect(html).toContain('gomingle://signed-in')
    const bad = await fetch(`${s.base}${M}/auth/google?state=short`)
    expect(bad.status).toBe(400)
  })

  it('starts a sign-up for a new email through the browser hand-off, and lets the app collect it once', async () => {
    const state = newState()
    const pending = await call(s.base, 'POST', `${M}/auth/google/claim`, { body: { state } })
    expect(pending.status).toBe(404)
    expect(pending.json.error.code).toBe('GOOGLE_PENDING')

    const done = await call(s.base, 'POST', `${M}/auth/google/complete`, { body: { state, credential: credential('Ayesha.Malik@Gmail.com') } })
    expect(done.status, JSON.stringify(done.json)).toBe(200)

    const claim = await call(s.base, 'POST', `${M}/auth/google/claim`, { body: { state } })
    expect(claim.status, JSON.stringify(claim.json)).toBe(200)
    expect(claim.json.data).toMatchObject({ isNew: true, verified: { email: 'ayesha.malik@gmail.com' }, suggestedName: 'Ayesha Malik' })
    expect((await call(s.base, 'POST', `${M}/auth/google/claim`, { body: { state } })).status).toBe(404)

    // Fifteen interests: there is no upper limit any more (GM-369).
    const many = interestIds.slice(0, Math.min(15, interestIds.length))
    const reg = await call(s.base, 'POST', `${M}/auth/register`, {
      body: { signupToken: claim.json.data.signupToken, fullName: 'Ayesha Malik', dateOfBirth: '1997-03-02', gender: 'FEMALE', interestIds: many, restrictions: [], favouriteCuisines: ['Thai'] },
    })
    expect(reg.status, JSON.stringify(reg.json)).toBe(201)
    expect(reg.json.data.mingler).toMatchObject({ email: 'ayesha.malik@gmail.com', phone: null })
    expect(reg.json.data.mingler.interestIds).toHaveLength(many.length)
  })

  it('signs an existing Mingler straight in, and tells a suspended one why not', async () => {
    const first = await call(s.base, 'POST', `${M}/auth/google`, { body: { credential: credential('ayesha.malik@gmail.com') } })
    expect(first.status, JSON.stringify(first.json)).toBe(200)
    expect(first.json.data).toMatchObject({ isNew: false, mingler: { fullName: 'Ayesha Malik' } })
    expect(first.json.data.accessToken).toBeTruthy()

    const admin = await call(s.base, 'POST', `${A}/auth/login`, { body: { email: 'admin@gomingle.com', password: 'Admin@123' } })
    const sus = await call(s.base, 'POST', `${A}/minglers/${first.json.data.mingler.id}/suspend`, { token: admin.json.accessToken, body: { reason: 'Repeated late cancellations' } })
    expect(sus.status).toBeLessThan(300)

    const state = newState()
    expect((await call(s.base, 'POST', `${M}/auth/google/complete`, { body: { state, credential: credential('ayesha.malik@gmail.com') } })).status).toBe(200)
    const claim = await call(s.base, 'POST', `${M}/auth/google/claim`, { body: { state } })
    expect(claim.status).toBe(403)
    expect(claim.json.error).toMatchObject({ code: 'ERR_ACCOUNT_SUSPENDED', details: { reason: 'Repeated late cancellations' } })
  })

  it('refuses a forged Google token and says when Google sign-in is off', async () => {
    const forged = jwt.sign({ email_verified: true, sub: 'x', email: 'x@gmail.com' }, crypto.generateKeyPairSync('rsa', { modulusLength: 2048 }).privateKey, {
      algorithm: 'RS256',
      keyid: 'k1',
      audience: CLIENT_ID,
      issuer: 'https://accounts.google.com',
    })
    const r = await call(s.base, 'POST', `${M}/auth/google/complete`, { body: { state: newState(), credential: forged } })
    expect(r.status).toBe(401)
    expect(r.json.error.code).toBe('GOOGLE_TOKEN_INVALID')

    delete process.env.GOOGLE_CLIENT_ID
    const off = await call(s.base, 'POST', `${M}/auth/google`, { body: { credential: credential('y@gmail.com') } })
    expect(off.status).toBe(503)
    expect(off.json.error.code).toBe('GOOGLE_SIGN_IN_OFF')
    process.env.GOOGLE_CLIENT_ID = CLIENT_ID
  })
})
