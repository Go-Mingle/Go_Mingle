import fs from 'node:fs'
import path from 'node:path'
import { afterAll, beforeAll, describe, expect, it } from 'vitest'
import { startTestServer, type TestServer } from '../helpers/server'

const A = '/admin/api/v1'
const P = '/partner/api/v1/partner'
const PHOTO = fs.readFileSync(path.resolve(__dirname, '..', '..', '..', 'E2E', 'tests', 'fixtures', 'dining.jpg'))

/** The dashboards' figures come from real bookings and the escrow ledger. */
describe('dashboard insights', () => {
  let s: TestServer
  let admin = ''
  let partner = ''
  let rid = ''

  async function call(method: string, url: string, body?: unknown, token?: string) {
    const res = await fetch(s.base + url, {
      method,
      headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
      body: body === undefined ? undefined : JSON.stringify(body),
    })
    const text = await res.text()
    return { status: res.status, json: text ? JSON.parse(text) : null }
  }
  const must = async (method: string, url: string, body: unknown, token: string) => {
    const r = await call(method, url, body, token)
    expect(r.status, `${method} ${url} ${JSON.stringify(r.json)}`).toBeLessThan(300)
    return r.json?.data ?? r.json
  }

  beforeAll(async () => {
    s = await startTestServer()
    admin = (await call('POST', `${A}/auth/login`, { email: 'admin@gomingle.com', password: 'Admin@123' })).json.accessToken
    const login = (await call('POST', `${P}/auth/login`, { email: 'partner@gomingle.com', password: 'Partner@123' })).json
    partner = login.accessToken ?? login.data.accessToken
    const R = `${P}/restaurant`
    await must('PATCH', R, {
      name: 'Kolachi Seafront',
      cuisine: 'Pakistani',
      description: 'Seafront barbecue on Do Darya with a view of the Arabian Sea.',
      location: { areaDistrict: 'DHA Phase 8', city: 'Karachi', fullAddress: 'Do Darya, DHA Phase 8, Karachi', latitude: 24.78, longitude: 67.06 },
      owner: { name: 'Raees Khan', email: 'owner@kolachi.pk', phone: '+923001112233' },
      restaurant: { phone: '+922135250000', email: 'hello@kolachi.pk' },
    }, partner)
    const target = await must('POST', `${R}/photos/upload-url`, { name: 'dining.jpg', contentType: 'image/jpeg' }, partner)
    await fetch(new URL(target.uploadUrl, s.base).toString(), { method: 'PUT', headers: { 'content-type': 'image/jpeg' }, body: PHOTO })
    await must('POST', `${R}/photos`, { uploadRef: target.uploadRef }, partner)
    await must('PUT', `${R}/payout-account`, { accountTitle: 'Kolachi Pvt Ltd', bankName: 'HBL', iban: 'PK36SCBL0000001123456702' }, partner)
    const table = await must('POST', `${R}/tables`, { name: 'Window Table' }, partner)
    const menu = await must('POST', `${R}/menu-options`, { name: 'Signature Set', pricePkr: 3500, courses: [{ course: 'Main', choose: 1, options: ['Biryani', 'Tikka'] }] }, partner)
    await must('POST', `${R}/submit`, undefined, partner)
    rid = (await must('GET', R, undefined, partner)).id
    const category = await must('POST', `${A}/categories`, { name: 'Premium', commissionRate: 12, interestTablesPerMonth: 4 }, admin)
    await must('POST', `${A}/admin/approvals/${rid}/approve`, { categoryId: category.id }, admin)

    // An interest table next week, with 6 of its 8 seats booked and one booking cancelled.
    const start = new Date(Date.now() + 7 * 86_400_000).toISOString().slice(0, 10)
    const topics = (await must('GET', `${A}/topics`, undefined, admin)) as { items?: { id: string }[] } | { id: string }[]
    const topicId = (Array.isArray(topics) ? topics : (topics.items ?? []))[0]?.id
    const it = await must('POST', `${A}/restaurants/${rid}/interest-tables`, {
      name: 'Startup Mixer', maxGuests: 8, startDate: start, startTime: '19:30', durationMinutes: 150,
      availabilityMode: 'AVAILABLE_NOW', publish: true, topicId, restaurantTableId: table.id, menuOptionIds: [menu.comboId],
    }, admin)
    // Bookings are made for Minglers added in the Admin Panel.
    let phone = 0
    const mingler = async (fullName: string) =>
      (await must('POST', `${A}/minglers`, { fullName, email: `${fullName.toLowerCase().replace(/[^a-z]+/g, '.')}@example.com`, phone: `030012345${String(phone++).padStart(2, '0')}` }, admin)).id as string
    const book = async (minglerName: string, seats: number, interestTableId: string = it.id) =>
      must('POST', `${A}/admin/bookings/sandbox`, { interestTableId, minglerId: await mingler(minglerName), seats }, admin)
    // Each seat is paid upfront (PKR 3,500) and held in escrow.
    const sana = await book('Sana Khan', 4)
    // Global search finds a booking by its reference and links to its table (GM-344).
    const ref = (sana.bookingRef ?? sana.booking?.bookingRef) as string
    const found = await must('GET', `${A}/admin/bookings/${ref}`, undefined, admin)
    expect(found).toMatchObject({ bookingRef: ref, interestTableId: it.id, restaurantId: rid })
    await book('Osama Siddiqui', 2)
    const gone = await book('Ali Raza', 1)
    // Cancelled before confirmation: refunded in full.
    await must('POST', `${A}/admin/bookings/${gone.id ?? gone.booking?.id}/cancel`, undefined, admin)

    // A table earlier today, completed and paid out to the restaurant for the month.
    const soon = new Date(Date.now() + 5 * 3_600_000 + 3 * 3_600_000).toISOString()
    const brunch = await must('POST', `${A}/restaurants/${rid}/interest-tables`, {
      name: 'Brunch Club', maxGuests: 6, startDate: soon.slice(0, 10), startTime: soon.slice(11, 16), durationMinutes: 120,
      availabilityMode: 'AVAILABLE_NOW', publish: true, topicId, restaurantTableId: table.id, menuOptionIds: [menu.comboId],
    }, admin)
    await book('Zara Ali', 3, brunch.id)
    const past = new Date(Date.now() + 5 * 3_600_000 - 60_000).toISOString()
    await s.database.pool.query('UPDATE interest_tables SET start_date = $1, start_time = $2 WHERE id = $3', [past.slice(0, 10), past.slice(11, 16), brunch.id])
    await must('POST', `${A}/admin/bookings/booking-check`, undefined, admin)
    await must('POST', `${A}/escrow/release-batch`, { restaurantId: rid, period: 'MONTH', month: past.slice(0, 7) }, admin)
  })
  afterAll(async () => {
    await s?.close()
  })

  it('gives the partner its own bookings, seats, money and upcoming tables', async () => {
    const d = (await call('GET', `${P}/dashboard?days=7`, undefined, partner)).json.data
    expect(d.days).toBe(7)
    expect(d.daily).toHaveLength(7)
    expect(d.kpis.bookings).toEqual({ value: 4, previous: 0 })
    expect(d.kpis.seats.value).toBe(10)
    // 10 seats × 3,500 were paid upfront (1 later refunded); Zara's 3 were paid out after the 12% fee.
    expect(d.kpis.collectedPkr.value).toBe(35_000)
    expect(d.kpis.paidOutPkr.value).toBe(9_240)
    expect(d.kpis.feesPkr.value).toBe(1_260)
    expect(d.outcome).toEqual({ pending: 2, confirmed: 0, completed: 1, cancelled: 1 })
    expect(d.kpis.upcomingTables).toBe(1)
    expect(d.kpis.upcomingSeats).toEqual({ booked: 6, capacity: 8 })
    expect(d.upcoming[0]).toMatchObject({ name: 'Startup Mixer', maxGuests: 8, bookedSeats: 6, restaurantName: 'Kolachi Seafront' })
    expect(d.escrow).toMatchObject({ inEscrowPkr: 21_000, paidOutPkr: 9_240, refundedPkr: 3_500, feePct: 12 })
    // Everything happened today (Pakistan time): the last day carries it all.
    const today = d.daily.at(-1)
    expect(today).toMatchObject({ date: d.to, bookings: 4, seats: 10, collectedPkr: 35_000, paidOutPkr: 9_240, feesPkr: 1_260 })
    expect(d.daily.slice(0, -1).every((x: { bookings: number; collectedPkr: number }) => x.bookings === 0 && x.collectedPkr === 0)).toBe(true)
    // A restaurant never sees the platform's restaurant ranking.
    expect(d.topRestaurants).toBeUndefined()
  })

  it('gives the admin the platform view, with restaurant counts and the ranking', async () => {
    const d = (await call('GET', `/admin/api/dashboard/overview?days=30`, undefined, admin)).json.data
    expect(d.daily).toHaveLength(30)
    expect(d.kpis.bookings.value).toBe(4)
    expect(d.kpis.collectedPkr.value).toBe(35_000)
    expect(d.restaurants).toEqual({ active: 1, suspended: 0, pendingApproval: 0 })
    expect(d.topRestaurants).toEqual([{ id: rid, name: 'Kolachi Seafront', bookings: 4, collectedPkr: 35_000 }])
  })

  it('falls back to 30 days for an unknown range, and needs a token', async () => {
    expect((await call('GET', `${P}/dashboard?days=999`, undefined, partner)).json.data.days).toBe(30)
    expect((await call('GET', `${P}/dashboard`, undefined, partner)).json.data.days).toBe(30)
    expect((await call('GET', `${P}/dashboard`)).status).toBe(401)
    expect((await call('GET', `/admin/api/dashboard/overview`)).status).toBe(401)
    expect((await call('GET', `/admin/api/dashboard/overview`, undefined, partner)).status).toBe(401)
  })
})
