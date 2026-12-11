import { afterAll, beforeAll, describe, expect, it } from 'vitest'
import { Parity } from '../helpers/parity'

const P = '/partner/api/v1/partner'
const R = `${P}/restaurant`
const AD = '/admin/api/v1'
const E = `${AD}/escrow`
const JPEG = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 4])

/**
 * The escrow console: what admins and restaurants see of booking payments,
 * the console's own validation, and the dashboard figures built on it. The
 * booking flow itself (pay, refund, confirm, release) is in booking-escrow.test.ts.
 */
describe('escrow console', () => {
  let p: Parity
  beforeAll(async () => {
    p = await Parity.start('escrow', { newOnly: true })
  })
  afterAll(async () => {
    await p?.stop()
  })

  it('works end to end', async () => {
    await p.loginPartner()
    await p.loginAdmin()
    const A = { as: 'partner' }
    const AA = { as: 'admin' }
    const ignoreRefs = (prefix: string) => [`${prefix}bookingRef`, `${prefix}payout.reference`, `${prefix}id`, `${prefix}bookingId`, `${prefix}tracker`]

    await p.req('console empty', 'GET', E, AA)
    await p.req('partner escrow empty', 'GET', `${P}/escrow`, A)
    await p.req('no token', 'GET', E)
    await p.req('partner token', 'GET', E, A)
    await p.req('test booking without a table', 'POST', `${E}/test-booking`, { ...AA, body: { minglerId: 'mg-x' } })
    await p.req('test booking without a mingler', 'POST', `${E}/test-booking`, { ...AA, body: { interestTableId: 'it-x' } })
    await p.req('capture unknown', 'POST', `${E}/esc-nope/capture`, AA)
    await p.req('unknown action', 'POST', `${E}/esc-nope/settle`, AA)
    await p.req('releasable without a restaurant', 'GET', `${E}/releasable`, AA)
    await p.req('release without a period', 'POST', `${E}/release-batch`, { ...AA, body: { restaurantId: 'rest1' } })

    // A live restaurant with a priced menu, and a Mingler to book for.
    await p.req('profile', 'PATCH', R, {
      ...A,
      body: {
        name: 'Kolachi',
        cuisine: 'Pakistani',
        description: 'Seafront barbecue.',
        location: { areaDistrict: 'DHA', city: 'Karachi', fullAddress: 'Do Darya, Karachi', latitude: 24.78, longitude: 67.06 },
        owner: { name: 'Raees Khan', email: 'o@kolachi.pk', phone: '+923001112233' },
        restaurant: { phone: '+922135250000', email: 'hi@kolachi.pk' },
      },
    })
    const photo = await p.req('photo target', 'POST', `${R}/photos/upload-url`, { ...A, body: { name: 'dining.jpg', contentType: 'image/jpeg' } })
    await p.req('photo put', 'PUT', (s) => photo.get('data.uploadUrl')[s], { raw: { old: JPEG, neu: JPEG }, contentType: 'image/jpeg', compare: false })
    await p.req('photo commit', 'POST', `${R}/photos`, { ...A, body: (s) => ({ uploadRef: photo.get('data.uploadRef')[s] }) })
    await p.req('payout', 'PUT', `${R}/payout-account`, { ...A, body: { accountTitle: 'Kolachi Pvt', bankName: 'HBL', iban: 'PK36SCBL0000001123456702' } })
    await p.req('menu option', 'POST', `${R}/menu-options`, { ...A, body: { name: 'Seafront Set', pricePkr: 3333.335, courses: [{ course: 'Main', choose: 1, options: ['Karahi', 'Fish'] }] } })
    const submitted = await p.req('submit', 'POST', `${R}/submit`, A)
    const cat = (await p.req('category', 'POST', `${AD}/categories`, { ...AA, body: { name: 'Premium', commissionRate: 10, interestTablesPerMonth: 4 } })).get('id')
    const approved = await p.req('approve', 'POST', `${AD}/admin/approvals/rest1/approve`, { ...AA, body: (s) => ({ categoryId: cat[s] }) })
    expect([submitted.neu.status, approved.neu.status]).toEqual([200, 200])
    await p.req('console lists the restaurant', 'GET', E, AA)
    const sana = (await p.req('mingler', 'POST', `${AD}/minglers`, { ...AA, compare: false, body: { fullName: 'Sana Khan', email: 'sana@example.com', phone: '03001234567' } })).neu.json.data.id
    const k = new Date(Date.now() + 5 * 3_600_000 + 3 * 86_400_000).toISOString()
    const table = (await p.req('table', 'POST', `${AD}/restaurants/rest1/interest-tables`, {
      ...AA,
      compare: false,
      body: { name: 'Startup Mixer', maxGuests: 8, durationMinutes: 120, availabilityMode: 'AVAILABLE_NOW', publish: true, menuOptionIds: ['c-1'], startDate: k.slice(0, 10), startTime: k.slice(11, 16) },
    })).neu.json.data.id

    // Four seats paid upfront: one escrow entry per seat, each held in escrow.
    const booked = await p.req('test booking', 'POST', `${E}/test-booking`, {
      ...AA,
      ignore: ['data.bookingId', 'data.bookingRef', ...[0, 1, 2, 3].flatMap((i) => ignoreRefs(`data.items.${i}.`))],
      body: { interestTableId: table, minglerId: sana, seats: 4 },
    })
    expect(booked.neu.status).toBe(201)
    expect(booked.neu.json.data).toMatchObject({ status: 'PENDING', seats: 4, amountPkr: 13333.36 })
    const items = (prefix: string) => [0, 1, 2, 3].flatMap((i) => ignoreRefs(`${prefix}.${i}.`))
    await p.req('console', 'GET', E, { ...AA, ignore: items('data.items') })
    for (const status of ['PENDING_PAYMENT', 'IN_ESCROW', 'RELEASED', 'REFUNDED', 'VOIDED', 'NOPE']) {
      await p.req(`console ${status}`, 'GET', `${E}?status=${status}`, { ...AA, ignore: items('data.items') })
    }
    await p.req('partner escrow', 'GET', `${P}/escrow`, { ...A, ignore: items('data.items') })
    await p.req('change log', 'GET', `${AD}/change-log`, { ...AA, compare: false })

    // Dashboard: nothing paid out yet, one active Mingler.
    const revenue = await p.req('dashboard revenue', 'GET', '/admin/api/dashboard/revenue-chart', { ...AA, compare: false })
    expect(revenue.neu.json).toEqual({ total: 0, commissions: 0, trend: '0%' })
    const stats = await p.req('dashboard stats', 'GET', '/admin/api/dashboard/stats', { ...AA, compare: false })
    expect(stats.neu.json).toMatchObject({ activeRestaurants: 1, pendingApprovals: 0, activeMinglers: 1, earnings: 0, oldestPendingDays: 0 })
    await p.req('dashboard bookings chart', 'GET', '/admin/api/dashboard/bookings-chart', AA)
    await p.req('dashboard no token', 'GET', '/admin/api/dashboard/stats')

    expect(p.differences, p.report()).toEqual([])
  }, 180_000)
})
