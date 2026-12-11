import { afterAll, beforeAll, describe, expect, it } from 'vitest'
import { Parity, type StepResult } from '../helpers/parity'
import { outbox } from '../../src/shared/email/mail-transport'

const P = '/partner/api/v1/partner'
const R = `${P}/restaurant`
const AD = '/admin/api/v1'
const BK = `${AD}/admin/bookings`
const MG = `${AD}/minglers`
const ESC = `${AD}/escrow`
const JPEG = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 4])

/** Karachi date and time, `minutes` from now. */
function karachi(minutes: number) {
  const k = new Date(Date.now() + 5 * 3_600_000 + minutes * 60_000).toISOString()
  return { startDate: k.slice(0, 10), startTime: k.slice(11, 16) }
}

/**
 * Minglers managed by admins, and bookings under the upfront-payment policy:
 * paid in full and held in escrow, refundable until confirmed 24 hours before
 * the start, never refunded after, completed on their own once the table
 * starts, then paid out to the restaurant in batches.
 */
describe('minglers, bookings and escrow', () => {
  let p: Parity
  beforeAll(async () => {
    p = await Parity.start('booking-escrow', { newOnly: true })
  })
  afterAll(async () => {
    await p?.stop()
  })

  it('works end to end', async () => {
    await p.loginPartner()
    await p.loginAdmin()
    const A = { as: 'partner' }
    const AA = { as: 'admin' }
    const data = (r: StepResult) => r.neu.json.data
    const status = (r: StepResult) => r.neu.status

    // ── Minglers ─────────────────────────────────────────────────────────
    const interests = data(await p.req('interests', 'GET', `${AD}/interests/active`, { ...AA, compare: false })) as { id: string; name: string }[] | { items: { id: string }[] }
    const interestIds = (Array.isArray(interests) ? interests : interests.items).slice(0, 3).map((i) => i.id)
    const questions = data(await p.req('preference questions', 'GET', `${AD}/preference-questions/active`, { ...AA, compare: false })).items as {
      id: string
      type: string
      options: { id: string; text: string }[]
    }[]
    const single = questions.find((q) => q.type !== 'MULTI_SELECT')!
    const multi = questions.find((q) => q.type === 'MULTI_SELECT')!

    expect(status(await p.req('mingler: empty', 'POST', MG, { ...AA, body: {} }))).toBe(422)
    const bad = await p.req('mingler: invalid', 'POST', MG, {
      ...AA,
      body: { fullName: 'A', email: 'nope', phone: '12345', dateOfBirth: `${new Date().getFullYear() - 10}-01-01`, gender: 'X', interestIds: ['int-nope'] },
    })
    expect(Object.keys(bad.neu.json.error.details.fields).sort()).toEqual(['dateOfBirth', 'email', 'fullName', 'gender', 'interestIds', 'phone'])
    const sana = data(
      await p.req('mingler: create', 'POST', MG, {
        ...AA,
        ignore: ['data.id', 'data.joinedAt', 'data.avatarColor'],
        body: {
          fullName: ' Sana  Khan ',
          email: 'Sana@Example.com',
          phone: '0300 1234567',
          dateOfBirth: '1996-04-12',
          gender: 'FEMALE',
          city: 'Karachi',
          area: 'DHA',
          interestIds,
          restrictions: ['Halal'],
          favouriteCuisines: ['Pakistani', 'Thai'],
          about: { energyDrive: 'Extrovert', children: 0, profession: 'Architect' },
          preferences: { [single.id]: [single.options[0].id], [multi.id]: multi.options.slice(0, 2).map((o) => o.id) },
        },
      }),
    )
    expect(sana).toMatchObject({ fullName: 'Sana Khan', email: 'sana@example.com', phone: '+923001234567', status: 'ACTIVE', isPromingler: false, totalBookings: 0, initials: 'SK' })
    expect(status(await p.req('mingler: same email', 'POST', MG, { ...AA, body: { fullName: 'Other', email: 'sana@example.com', phone: '03009999999' } }))).toBe(409)
    expect(status(await p.req('mingler: same phone', 'POST', MG, { ...AA, body: { fullName: 'Other', email: 'o@example.com', phone: '+92 300 1234567' } }))).toBe(409)
    expect(status(await p.req('mingler: two answers to a single question', 'POST', MG, {
      ...AA,
      body: { fullName: 'Other', email: 'o@example.com', phone: '03009999999', preferences: { [single.id]: single.options.slice(0, 2).map((o) => o.id) } },
    }))).toBe(422)
    const osama = data(await p.req('mingler: create pro', 'POST', MG, { ...AA, compare: false, body: { fullName: 'Osama Siddiqui', email: 'osama@example.com', phone: '03211234567', isProMingler: true } }))
    expect(osama).toMatchObject({ isPromingler: true })
    const hina = data(await p.req('mingler: create 3', 'POST', MG, { ...AA, compare: false, body: { fullName: 'Hina Raza', email: 'hina@example.com', phone: '03331234567' } }))

    const list = data(await p.req('minglers: list', 'GET', `${MG}?sortBy=name&sortOrder=asc`, { ...AA, compare: false }))
    expect(list.items.map((m: { fullName: string }) => m.fullName)).toEqual(['Hina Raza', 'Osama Siddiqui', 'Sana Khan'])
    expect(list.pagination).toMatchObject({ totalItems: 3, totalPages: 1 })
    expect(data(await p.req('minglers: search', 'GET', `${MG}?name=sana`, { ...AA, compare: false })).items).toHaveLength(1)
    const detail = data(await p.req('mingler: detail', 'GET', `${MG}/${sana.id}`, { ...AA, compare: false }))
    expect(detail.about).toMatchObject({ birthdate: '1996-04-12', location: 'DHA, Karachi', energyDrive: 'Extrovert', dietaryRestrictions: 'Halal' })
    expect(detail.profile.preferences[multi.id]).toHaveLength(2)
    const prefs = data(await p.req('mingler: eating preferences', 'GET', `${MG}/${sana.id}/eating-preferences`, { ...AA, compare: false })).items
    expect(prefs.map((x: { questionId: string }) => x.questionId).sort()).toEqual([single.id, multi.id].sort())
    expect(status(await p.req('mingler: unknown', 'GET', `${MG}/mg-nope`, AA))).toBe(404)

    const edited = data(await p.req('mingler: edit', 'PATCH', `${MG}/${hina.id}`, { ...AA, compare: false, body: { fullName: 'Hina Raza Khan', city: 'Lahore' } }))
    expect(edited).toMatchObject({ fullName: 'Hina Raza Khan', about: { location: 'Lahore' } })
    expect(status(await p.req('mingler: edit to a taken email', 'PATCH', `${MG}/${hina.id}`, { ...AA, body: { email: 'osama@example.com' } }))).toBe(409)
    expect(data(await p.req('mingler: make pro', 'PATCH', `${MG}/${sana.id}/promingler`, { ...AA, body: { isPromingler: true } }))).toEqual({ id: sana.id, isPromingler: true })
    expect(data(await p.req('prominglers', 'GET', `${MG}/prominglers/active`, { ...AA, compare: false })).items).toHaveLength(2)
    expect(data(await p.req('mingler: not pro', 'PATCH', `${MG}/${sana.id}/promingler`, { ...AA, body: { isPromingler: false } }))).toEqual({ id: sana.id, isPromingler: false })

    // ── A live restaurant with a priced menu ─────────────────────────────
    await p.req('profile', 'PATCH', R, {
      ...A,
      compare: false,
      body: {
        name: 'Kolachi',
        cuisine: 'Pakistani',
        description: 'Seafront barbecue.',
        location: { areaDistrict: 'DHA', city: 'Karachi', fullAddress: 'Do Darya, Karachi', latitude: 24.78, longitude: 67.06 },
        owner: { name: 'Raees Khan', email: 'o@kolachi.pk', phone: '+923001112233' },
        restaurant: { phone: '+922135250000', email: 'hi@kolachi.pk' },
      },
    })
    const photo = await p.req('photo target', 'POST', `${R}/photos/upload-url`, { ...A, compare: false, body: { name: 'dining.jpg', contentType: 'image/jpeg' } })
    await p.req('photo put', 'PUT', () => data(photo).uploadUrl, { raw: { old: JPEG, neu: JPEG }, contentType: 'image/jpeg', compare: false })
    await p.req('photo commit', 'POST', `${R}/photos`, { ...A, compare: false, body: { uploadRef: data(photo).uploadRef } })
    await p.req('payout account', 'PUT', `${R}/payout-account`, { ...A, compare: false, body: { accountTitle: 'Kolachi Pvt', bankName: 'HBL', iban: 'PK36SCBL0000001123456702' } })
    await p.req('submit', 'POST', `${R}/submit`, { ...A, compare: false })
    const cat = (await p.req('category', 'POST', `${AD}/categories`, { ...AA, compare: false, body: { name: 'Premium', commissionRate: 12, interestTablesPerMonth: 8 } })).neu.json.id
    expect(status(await p.req('approve', 'POST', `${AD}/admin/approvals/rest1/approve`, { ...AA, compare: false, body: { categoryId: cat } }))).toBe(200)
    const courses = [{ course: 'Main Course', choose: 1, options: ['Chicken Karahi', 'Grilled Fish'] }]
    await p.req('menu option', 'POST', `${R}/menu-options`, { ...A, compare: false, body: { name: 'Seafront Set', pricePkr: 3200, courses } })
    // The no-show policy is gone: one policy for every restaurant.
    expect(status(await p.req('no-show policy is gone', 'GET', `${R}/no-show-policy`, { ...A, compare: false }))).toBe(404)

    const moveTo = (tableId: string, minutesFromNow: number) => {
      const k = karachi(minutesFromNow)
      return p.neu.database.pool.query('UPDATE interest_tables SET start_date = $1, start_time = $2 WHERE id = $3', [k.startDate, k.startTime, tableId])
    }
    const table = async (step: string, name: string, minutesFromNow: number) => {
      const r = await p.req(step, 'POST', `${AD}/restaurants/rest1/interest-tables`, {
        ...AA,
        compare: false,
        body: { name, maxGuests: 8, durationMinutes: 120, availabilityMode: 'AVAILABLE_NOW', publish: true, menuOptionIds: ['c-1'], ...karachi(minutesFromNow) },
      })
      expect(r.neu.status, step).toBe(201)
      return data(r).id as string
    }
    type Pay = { id: string; amount: number; status: string; kind: string; seatNo: number }
    const book = async (step: string, interestTableId: string, minglerId: string, seats: number) => {
      const r = await p.req(step, 'POST', `${ESC}/test-booking`, { ...AA, compare: false, body: { interestTableId, minglerId, seats } })
      expect(r.neu.status, step).toBe(201)
      return data(r) as { bookingId: string; bookingRef: string; status: string; amountPkr: number; items: Pay[] }
    }
    const console_ = async () => data(await p.req('escrow console', 'GET', ESC, { ...AA, compare: false }))
    const paymentsOf = async (bookingId: string) =>
      ((await console_()).items as (Pay & { bookingId?: string })[])
        .filter((h) => h.bookingId === bookingId)
        .sort((a, b) => a.seatNo - b.seatNo)
        .map((h) => [h.seatNo, h.status, h.amount])
    const rows = async (step: string, tableId: string) => data(await p.req(step, 'GET', `${P}/interest-tables/${tableId}/bookings`, { ...A, compare: false })).items as Record<string, unknown>[]
    const check = async (step: string) => data(await p.req(step, 'POST', `${BK}/booking-check`, { ...AA, compare: false }))

    // ── Booking: paid in full upfront, held in escrow ────────────────────
    const friday = await table('table in four days', 'Seafront Supper', 4 * 24 * 60)
    expect(status(await p.req('test booking: no mingler', 'POST', `${ESC}/test-booking`, { ...AA, body: { interestTableId: friday } }))).toBe(422)
    expect(status(await p.req('test booking: unknown mingler', 'POST', `${ESC}/test-booking`, { ...AA, body: { interestTableId: friday, minglerId: 'mg-nope' } }))).toBe(422)
    const s1 = await book('booking: sana', friday, sana.id, 2)
    expect(s1).toMatchObject({ status: 'PENDING', amountPkr: 6400 })
    expect(s1.items.map((h) => [h.seatNo, h.amount, h.status, h.kind])).toEqual([
      [1, 3200, 'IN_ESCROW', 'BOOKING'],
      [2, 3200, 'IN_ESCROW', 'BOOKING'],
    ])
    const o1 = await book('booking: osama', friday, osama.id, 3)
    // A booking payment is settled by its booking, never by hand.
    expect(status(await p.req('refund a booking payment by hand', 'POST', `${ESC}/${o1.items[0].id}/refund`, { ...AA, body: { reason: 'Customer asked' } }))).toBe(409)
    expect(status(await p.req('capture a booking payment by hand', 'POST', `${ESC}/${o1.items[0].id}/capture`, AA))).toBe(409)
    expect((await rows('partner bookings', friday)).map((b) => [b.minglerName, b.seats, b.amountPkr, b.status, b.paymentStatus, b.cancellable])).toEqual([
      ['Sana Khan', 2, 6400, 'PENDING', 'PAID', true],
      ['Osama Siddiqui', 3, 9600, 'PENDING', 'PAID', true],
    ])
    expect(data(await p.req('mingler bookings', 'GET', `${BK}?minglerId=${sana.id}`, { ...AA, compare: false })).items).toHaveLength(1)
    expect(data(await p.req('mingler booking count', 'GET', `${MG}/${sana.id}/bookings/count-active`, { ...AA, compare: false }))).toEqual({ count: 1, pending: 1, confirmed: 0 })

    // Before confirmation: seats can change and the booking can be cancelled, refunded in full.
    const fewer = data(await p.req('booking: fewer seats', 'PATCH', `${BK}/${o1.bookingId}`, { ...AA, compare: false, body: { seats: 2 } }))
    expect(fewer).toMatchObject({ seats: 2 })
    expect(await paymentsOf(o1.bookingId)).toEqual([
      [1, 'IN_ESCROW', 3200],
      [2, 'IN_ESCROW', 3200],
      [3, 'REFUNDED', 3200],
    ])
    expect(status(await p.req('booking: cancel before confirmation', 'POST', `${P}/bookings/${o1.bookingId}/cancel`, { ...A, compare: false }))).toBe(200)
    expect(await paymentsOf(o1.bookingId)).toEqual([
      [1, 'REFUNDED', 3200],
      [2, 'REFUNDED', 3200],
      [3, 'REFUNDED', 3200],
    ])
    expect(status(await p.req('booking: cancel twice', 'POST', `${P}/bookings/${o1.bookingId}/cancel`, { ...A, compare: false }))).toBe(409)

    // An unpaid booking: the card step is still to do.
    process.env.GM_SIMULATE_PENDING_CARD = '1'
    let h1: Awaited<ReturnType<typeof book>>
    try {
      h1 = await book('booking: awaiting the card', friday, hina.id, 1)
    } finally {
      delete process.env.GM_SIMULATE_PENDING_CARD
    }
    expect(h1.items.map((h) => h.status)).toEqual(['PENDING_PAYMENT'])

    // A second, paid booking: the table now has 3 paid seats, the minimum to go ahead.
    const o2 = await book('booking: osama again', friday, osama.id, 1)
    expect(o2.items.map((h) => h.status)).toEqual(['IN_ESCROW'])

    // ── 24 hours before: the table is decided ────────────────────────────
    // With at least 3 paid seats, paid bookings are confirmed (no refund after)
    // and bookings still unpaid are cancelled.
    await moveTo(friday, 20 * 60)
    expect(await check('booking check: confirm')).toMatchObject({ confirmed: 2, completed: 0, cancelledUnpaid: 1, tablesCancelled: 0 })
    expect((await rows('partner bookings confirmed', friday)).map((b) => [b.minglerName, b.status, b.cancellable])).toEqual([
      ['Sana Khan', 'CONFIRMED', false],
      ['Osama Siddiqui', 'CANCELLED', false],
      ['Hina Raza Khan', 'CANCELLED', false],
      ['Osama Siddiqui', 'CONFIRMED', false],
    ])
    expect(await paymentsOf(h1.bookingId)).toEqual([[1, 'VOIDED', 3200]])
    expect(data(await p.req('table confirmed', 'GET', `${P}/interest-tables/${friday}`, { ...A, compare: false })).status).toBe('CONFIRMED')
    const confirmMail = outbox.find((m) => m.to === 'sana@example.com')
    expect(confirmMail?.email.subject).toMatch(/^Your booking at Kolachi is confirmed \(GM-\d{6}\)$/)
    expect(confirmMail?.email.text).toContain('can no longer be cancelled or refunded')
    const late = await p.req('booking: cancel after confirmation', 'POST', `${BK}/${s1.bookingId}/cancel`, { ...AA, compare: false })
    expect([late.neu.status, late.neu.json.error.code]).toEqual([409, 'ERR_BOOKING_CONFIRMED'])
    expect(status(await p.req('booking: seats after confirmation', 'PATCH', `${BK}/${s1.bookingId}`, { ...AA, compare: false, body: { seats: 1 } }))).toBe(409)
    // Suspending a Mingler cancels only bookings that are not yet confirmed.
    expect(data(await p.req('mingler: suspend', 'POST', `${MG}/${sana.id}/suspend`, { ...AA, compare: false, body: { reason: 'Reported twice' } }))).toMatchObject({ status: 'SUSPENDED', bookingsCancelled: 0 })
    expect(status(await p.req('booking for a suspended mingler', 'POST', `${ESC}/test-booking`, { ...AA, body: { interestTableId: friday, minglerId: sana.id, seats: 1 } }))).toBe(409)
    expect(data(await p.req('mingler: options', 'GET', `${MG}/options`, { ...AA, compare: false })).items.map((m: { fullName: string }) => m.fullName)).toEqual(['Hina Raza Khan', 'Osama Siddiqui'])
    expect(data(await p.req('mingler: reactivate', 'POST', `${MG}/${sana.id}/reactivate`, { ...AA, compare: false }))).toMatchObject({ status: 'ACTIVE' })

    // A booking made after the table was confirmed: confirmed at the next check once paid.
    process.env.GM_SIMULATE_PENDING_CARD = '1'
    let h2: Awaited<ReturnType<typeof book>>
    try {
      h2 = await book('booking: after confirmation, card to do', friday, hina.id, 1)
    } finally {
      delete process.env.GM_SIMULATE_PENDING_CARD
    }
    const visa = { cardNumber: '4111 1111 1111 1111', expMonth: 12, expYear: new Date().getFullYear() + 2, cvc: '123' }
    const paid = data(await p.req('card: added', 'POST', `${ESC}/${h2.items[0].id}/test-card`, { ...AA, compare: false, body: visa }))
    expect(paid.items.map((h: Pay & { testCard: object }) => [h.status, h.testCard])).toEqual([['IN_ESCROW', { brand: 'Visa', last4: '1111' }]])
    expect(await check('booking check: confirm the late booking')).toMatchObject({ confirmed: 1 })

    // ── Too few seats 24 hours before: the table is cancelled, all refunded ─
    const tonight = await table('table later today', 'Chai & Conversations', 6 * 60)
    const t1 = await book('booking: paid, at a table that falls short', tonight, hina.id, 2)
    process.env.GM_SIMULATE_PENDING_CARD = '1'
    let never: Awaited<ReturnType<typeof book>>
    try {
      never = await book('booking: never paid', tonight, osama.id, 2)
    } finally {
      delete process.env.GM_SIMULATE_PENDING_CARD
    }

    // ── 4 hours before: the table closes and is marked completed ─────────
    await moveTo(friday, 3 * 60)
    const closed = await p.req('booking: after the table closed', 'POST', `${ESC}/test-booking`, { ...AA, compare: false, body: { interestTableId: friday, minglerId: osama.id, seats: 1 } })
    expect([closed.neu.status, closed.neu.json.error.code]).toEqual([409, 'ERR_TABLE_STARTED'])
    const ran = await check('booking check: close and fall short')
    expect(ran).toMatchObject({ completed: 3, cancelledUnpaid: 1, tablesCompleted: 1, tablesCancelled: 1 })
    expect((await rows('completed bookings', friday)).map((b) => [b.minglerName, b.status])).toEqual([
      ['Sana Khan', 'COMPLETED'],
      ['Osama Siddiqui', 'CANCELLED'],
      ['Hina Raza Khan', 'CANCELLED'],
      ['Osama Siddiqui', 'COMPLETED'],
      ['Hina Raza Khan', 'COMPLETED'],
    ])
    expect(data(await p.req('table completed', 'GET', `${P}/interest-tables/${friday}`, { ...A, compare: false })).status).toBe('COMPLETED')
    expect(data(await p.req('table cancelled: too few seats', 'GET', `${P}/interest-tables/${tonight}`, { ...A, compare: false })).status).toBe('CANCELLED')
    expect(await paymentsOf(t1.bookingId)).toEqual([
      [1, 'REFUNDED', 3200],
      [2, 'REFUNDED', 3200],
    ])
    expect(await paymentsOf(never.bookingId)).toEqual([
      [1, 'VOIDED', 3200],
      [2, 'VOIDED', 3200],
    ])
    const shortNote = data(await p.req('partner notifications', 'GET', `${P}/notifications`, { ...A, compare: false })).items.find((n: { title: string }) => /too few seats/.test(n.title))
    expect(shortNote?.body).toMatch(/had 2 of the 3 seats it needed 24 hours before the start, so it was cancelled\. 1 booking was refunded in full/)
    expect(status(await p.req('guests arrived is gone', 'POST', `${P}/interest-tables/${friday}/guests-arrived`, { ...A, compare: false }))).toBe(404)
    // The dinner then takes place.
    await moveTo(friday, -30)

    // ── Finances: one row per paid booking ───────────────────────────────
    const fee = (n: number) => Math.round(n * 12) / 100 // the Premium category takes 12%
    const fin = data(await p.req('finances', 'GET', `${AD}/admin/finances`, { ...AA, compare: false })).items as Record<string, unknown>[]
    expect(fin.map((r) => [r.interestTableName, r.seats, r.totalAmountPkr, r.gomingleSharePkr, r.paidOut]).sort()).toEqual(
      [
        ['Seafront Supper', 2, 6400, fee(6400), false],
        ['Seafront Supper', 1, 3200, fee(3200), false],
        ['Seafront Supper', 1, 3200, fee(3200), false],
      ].sort(),
    )
    expect(fin.every((r) => !('mingler' in r))).toBe(true)

    // ── Payouts: released in batches, by period or by table ──────────────
    const upcoming = await table('table next week', 'Friday Wine Evening', 7 * 24 * 60)
    await book('booking: next week', upcoming, hina.id, 1)
    // The events above took place a moment ago: their month and half-month, Pakistan time.
    const today = karachi(-30).startDate
    const month = today.slice(0, 7)
    const half = Number(today.slice(8, 10)) <= 15 ? 1 : 2
    const preview = data(await p.req('releasable: this month', 'GET', `${ESC}/releasable?restaurantId=rest1&period=MONTH&month=${month}`, { ...AA, compare: false }))
    // The event next week has not taken place, so its payment is not releasable yet.
    expect(preview).toMatchObject({ count: 4, gross: 12800, platformFee: fee(12800), net: 12800 - fee(12800), hasPayoutAccount: true })
    expect(data(await p.req('releasable: this half', 'GET', `${ESC}/releasable?restaurantId=rest1&period=HALF_MONTH&month=${month}&half=${half}`, { ...AA, compare: false })).count).toBe(4)
    expect(data(await p.req('releasable: the other half', 'GET', `${ESC}/releasable?restaurantId=rest1&period=HALF_MONTH&month=${month}&half=${3 - half}`, { ...AA, compare: false })).count).toBe(0)
    expect(data(await p.req('releasable: another month', 'GET', `${ESC}/releasable?restaurantId=rest1&period=MONTH&month=2020-01`, { ...AA, compare: false })).count).toBe(0)
    expect(status(await p.req('releasable: no period', 'GET', `${ESC}/releasable?restaurantId=rest1&month=${month}`, AA))).toBe(422)
    expect(status(await p.req('releasable: bad month', 'GET', `${ESC}/releasable?restaurantId=rest1&period=MONTH&month=2026-13`, AA))).toBe(422)
    expect(status(await p.req('releasable: no half', 'GET', `${ESC}/releasable?restaurantId=rest1&period=HALF_MONTH&month=${month}`, AA))).toBe(422)
    // Booking payments are only paid out by period, never one by one.
    expect(status(await p.req('release one booking payment', 'POST', `${ESC}/${s1.items[0].id}/release`, { ...AA, compare: false }))).toBe(409)
    const monthly = { restaurantId: 'rest1', period: 'MONTH', month }
    const batch = data(await p.req('release: this month', 'POST', `${ESC}/release-batch`, { ...AA, compare: false, body: monthly }))
    expect(batch).toMatchObject({ count: 4, gross: 12800, platformFee: fee(12800), net: 12800 - fee(12800), bank: 'HBL', from: `${month}-01` })
    expect(batch.reference).toMatch(/^PO-[0-9A-F]{6}$/)
    const released = ((await console_()).items as { status: string; payout?: { reference: string } }[]).filter((h) => h.status === 'RELEASED')
    expect(released.map((h) => h.payout?.reference)).toEqual([batch.reference, batch.reference, batch.reference, batch.reference])
    expect(status(await p.req('release: nothing left', 'POST', `${ESC}/release-batch`, { ...AA, compare: false, body: monthly }))).toBe(409)
    expect((await p.req('dashboard revenue', 'GET', '/admin/api/dashboard/revenue-chart', { ...AA, compare: false })).neu.json).toMatchObject({ total: fee(12800), commissions: fee(12800) })

    // ── A cancelled table refunds everyone, confirmed or not ─────────────
    const sunday = await table('table on sunday', 'Sunday Brunch', 30 * 60)
    const z = await book('booking: confirmed at a table that gets cancelled', sunday, sana.id, 3)
    await moveTo(sunday, 20 * 60)
    await check('booking check: confirm sunday')
    expect(status(await p.req('cancel the table', 'POST', `${AD}/interest-tables/${sunday}/cancel`, { ...AA, compare: false, body: { reason: 'Kitchen closed for repairs' } }))).toBe(200)
    expect(await paymentsOf(z.bookingId)).toEqual([
      [1, 'REFUNDED', 3200],
      [2, 'REFUNDED', 3200],
      [3, 'REFUNDED', 3200],
    ])

    // ── A refund the gateway refuses is never lost ───────────────────────
    const later = await table('table in a week', 'Book Club', 8 * 24 * 60)
    const f1 = await book('booking whose refund fails', later, osama.id, 1)
    process.env.GM_SIMULATE_REFUND_FAILURE = '1'
    try {
      expect(status(await p.req('cancel, gateway down', 'POST', `${BK}/${f1.bookingId}/cancel`, { ...AA, compare: false }))).toBe(200)
      const failures = (await console_()).paymentFailures as { id: number; action: string; minglerName: string }[]
      expect(failures.map((f) => [f.action, f.minglerName])).toEqual([['refund', 'Osama Siddiqui']])
      expect((await p.req('retry while still failing', 'POST', `${ESC}/failures/${failures[0].id}/retry`, { ...AA, compare: false, allowServerError: true })).neu.status).toBe(502)
      delete process.env.GM_SIMULATE_REFUND_FAILURE
      expect(status(await p.req('retry', 'POST', `${ESC}/failures/${failures[0].id}/retry`, { ...AA, compare: false }))).toBe(200)
    } finally {
      delete process.env.GM_SIMULATE_REFUND_FAILURE
    }
    expect(await paymentsOf(f1.bookingId)).toEqual([[1, 'REFUNDED', 3200]])
    expect((await console_()).paymentFailures).toEqual([])

    // ── Deleting a Mingler keeps their booking history ───────────────────
    const g1 = await book('booking: pending when deleted', later, hina.id, 1)
    expect(data(await p.req('mingler: delete', 'DELETE', `${MG}/${hina.id}`, { ...AA, compare: false }))).toEqual({ id: hina.id, deleted: true, bookingsCancelled: 2 })
    expect(await paymentsOf(g1.bookingId)).toEqual([[1, 'REFUNDED', 3200]])
    expect(status(await p.req('mingler: deleted is gone', 'GET', `${MG}/${hina.id}`, { ...AA, compare: false }))).toBe(404)
    expect((await rows('history kept', friday)).map((b) => b.minglerName)).toContain('Hina Raza Khan')
    // The number is free again for a new account.
    expect(status(await p.req('mingler: reuse a deleted number', 'POST', MG, { ...AA, compare: false, body: { fullName: 'Hina Raza', email: 'hina@example.com', phone: '03331234567' } }))).toBe(201)

    expect(p.differences, p.report()).toEqual([])
  }, 240_000)
})
