import crypto from 'node:crypto'
import { Inject, Injectable } from '@nestjs/common'
import { and, desc, eq, inArray } from 'drizzle-orm'
import { config } from '../../config'
import { DB, type Db } from '../../db/database'
import { bookings, categories, escrowHolds, interestTables, paymentFailures, restaurants } from '../../db/schema'
import { apiError } from '../../common/errors'
import { maskIban, PayoutService } from './payout.service'
import { SafepayService } from './safepay.service'

export type Hold = typeof escrowHolds.$inferSelect

const round = (n: number) => Math.round(n * 100) / 100
export const newBookingRef = () => `GM-${Math.floor(100000 + Math.random() * 900000)}`
const escrowError = (status: number, code: string, message: string) => apiError(status, code, message)

/** The escrow ledger. Every state change is written with who did it and when. */
@Injectable()
export class EscrowService {
  constructor(
    @Inject(DB) private readonly db: Db,
    private readonly safepay: SafepayService,
    private readonly payouts: PayoutService,
  ) {}

  /** A hold as the Escrow screens show it: with the fee split and where the payout goes. */
  async view(h: Hold) {
    const [restaurant] = await this.db.select({ name: restaurants.name }).from(restaurants).where(eq(restaurants.id, h.restaurantId))
    const account = await this.payouts.account(h.restaurantId)
    const platformFee = round((h.amount * h.platformFeePct) / 100)
    const { seq: _seq, payout, kind, bookingId, seatNo, idempotencyKey: _key, testCard, checkout, ...rest } = h
    return {
      ...rest,
      ...(payout ? { payout } : {}),
      // Only on booking seats, so stand-alone payments read as they always have.
      ...(kind !== 'PAYMENT' ? { kind, bookingId, seatNo } : {}),
      ...(testCard ? { testCard } : {}),
      ...(checkout ? { checkout } : {}),
      restaurantName: restaurant?.name ?? h.restaurantId,
      platformFee,
      restaurantNet: round(h.amount - platformFee),
      payoutTo: payout?.ibanMasked ?? (account ? maskIban(account.iban) : null),
    }
  }

  /**
   * GoMingle's share of what is collected for a restaurant: the commission
   * rate of its category, or the platform default when it has none. Noted on
   * each entry when it is created, so later rate changes never touch it.
   */
  private async feePct(restaurantId: string): Promise<number> {
    const [r] = await this.db.select({ categoryId: restaurants.categoryId }).from(restaurants).where(eq(restaurants.id, restaurantId))
    const [c] = r?.categoryId ? await this.db.select({ rate: categories.commissionRate }).from(categories).where(eq(categories.id, r.categoryId)) : []
    return typeof c?.rate === 'number' && c.rate >= 0 && c.rate <= 100 ? c.rate : config.platformFeePct
  }

  private async find(id: string): Promise<Hold> {
    const [h] = await this.db.select().from(escrowHolds).where(eq(escrowHolds.id, id))
    if (!h) throw escrowError(404, 'ERR_NOT_FOUND', 'Escrow transaction not found.')
    return h
  }

  private expect(h: Hold, status: string, action: string) {
    if (h.status !== status) {
      throw escrowError(409, 'ERR_INVALID_STATE', `Cannot ${action} a transaction that is ${h.status.replace('_', ' ').toLowerCase()}.`)
    }
  }

  private async move(h: Hold, status: string, by: string, note?: string, extra: Partial<Hold> = {}): Promise<Hold> {
    const at = new Date().toISOString()
    const [updated] = await this.db
      .update(escrowHolds)
      .set({ status, updatedAt: at, timeline: [...h.timeline, { status, at, by, ...(note ? { note } : {}) }], ...extra })
      .where(eq(escrowHolds.id, h.id))
      .returning()
    return updated
  }

  /**
   * Starts a payment. A BOOKING seat is paid in full and goes straight into
   * escrow once the card step is done; until then it waits as PENDING_PAYMENT.
   * A stand-alone PAYMENT is a card hold (AUTHORIZED) that an admin captures.
   */
  async createHold(input: {
    restaurantId: string
    minglerName: string
    guests: unknown
    amountPerGuest: unknown
    eventName?: unknown
    eventAt?: string
    by: string
    kind?: 'PAYMENT' | 'BOOKING'
    bookingId?: string
    bookingRef?: string
    seatNo?: number
  }) {
    const amount = round(Number(input.guests) * Number(input.amountPerGuest))
    if (!(amount > 0)) throw escrowError(422, 'ERR_VALIDATION', 'Amount must be greater than zero.')
    const id = `esc-${crypto.randomBytes(4).toString('hex')}`
    const auth = await this.safepay.authorize(amount, id)
    const at = new Date().toISOString()
    const status = auth.state === 'AUTHORIZED' ? 'AUTHORIZED' : 'PENDING_PAYMENT'
    const [h] = await this.db
      .insert(escrowHolds)
      .values({
        id,
        bookingRef: input.bookingRef ?? newBookingRef(),
        kind: input.kind ?? 'PAYMENT',
        bookingId: input.bookingId ?? null,
        seatNo: input.seatNo ?? null,
        restaurantId: input.restaurantId,
        minglerName: input.minglerName,
        guests: Number(input.guests),
        amount,
        platformFeePct: await this.feePct(input.restaurantId),
        eventName: typeof input.eventName === 'string' && input.eventName ? input.eventName : 'Interest Table',
        eventAt: input.eventAt ?? at,
        gateway: this.safepay.gateway.name,
        tracker: auth.tracker,
        status,
        createdAt: at,
        updatedAt: at,
        timeline: [{ status, at, by: input.by }],
      })
      .returning()
    if (h.kind === 'BOOKING' && h.status === 'AUTHORIZED') return this.view(await this.intoEscrow(h, input.by, 'Paid in full; held in escrow'))
    return this.view(h)
  }

  /** A booking seat whose card step is done: the money is taken and held. */
  private async intoEscrow(h: Hold, by: string, note: string, extra: Partial<Hold> = {}) {
    const ready = { ...h, ...extra }
    await this.take(ready)
    return this.move(ready, 'IN_ESCROW', by, note, extra)
  }

  /** Settled inside GoMingle only: a test card, or an old simulated bill. Never sent to Safepay. */
  private local(h: Hold) {
    return Boolean(h.testCard) || h.kind === 'BILL'
  }

  /** Paid in full on Safepay's checkout page. */
  private paidOnSafepay(h: Hold) {
    return Boolean(h.checkout?.paidAt)
  }

  /** A hold waiting for a Safepay checkout that has meanwhile been paid moves on by itself. */
  private async caughtUp(h: Hold): Promise<Hold> {
    if (h.status !== 'PENDING_PAYMENT' || !h.checkout || h.checkout.paidAt) return h
    if (!(await this.safepay.isPaid(h.tracker).catch(() => false))) return h
    await this.markCheckoutPaid(h.tracker)
    return this.find(h.id)
  }

  private async markCheckoutPaid(tracker: string): Promise<Hold[]> {
    const rows = (await this.db.select().from(escrowHolds).where(eq(escrowHolds.tracker, tracker))).filter((h) => h.status === 'PENDING_PAYMENT' && h.checkout)
    const paidAt = new Date().toISOString()
    const done: Hold[] = []
    for (const h of rows) {
      const note = `Paid on Safepay checkout (${tracker})`
      const extra = { checkout: { ...h.checkout!, paidAt } }
      done.push(h.kind === 'BOOKING' ? await this.intoEscrow(h, 'Safepay', `${note}; held in escrow`, extra) : await this.move(h, 'AUTHORIZED', 'Safepay', note, extra))
    }
    return done
  }

  /** Gives the money of a hold back, the way its card step calls for. */
  private async giveBack(h: Hold) {
    if (this.local(h)) return
    if (this.paidOnSafepay(h)) await this.safepay.refund(h.tracker, h.amount)
    else await this.safepay.void(h.tracker)
  }

  /** Takes the money of a hold. A Safepay checkout payment is already taken. */
  private async take(h: Hold) {
    if (this.local(h) || this.paidOnSafepay(h)) return
    await this.safepay.capture(h.tracker)
  }

  /**
   * Opens Safepay's checkout page for a hold that is waiting for a card. One
   * payment covers every waiting seat of the same booking.
   */
  async startCheckout(id: string, returnUrl: string, by: string) {
    const first = await this.find(id)
    const waiting = (first.bookingId ? await this.holdsOfBooking(first.bookingId) : [first]).filter((h) => h.status === 'PENDING_PAYMENT')
    if (waiting.length === 0) {
      throw escrowError(409, 'ERR_INVALID_STATE', `This hold is ${first.status.replace('_', ' ').toLowerCase()}; it is not waiting for a card.`)
    }
    const totalPkr = round(waiting.reduce((t, h) => t + h.amount, 0))
    const { tracker, url } = await this.safepay.startCheckout(totalPkr, first.bookingRef, returnUrl, returnUrl)
    const startedAt = new Date().toISOString()
    for (const h of waiting) {
      await this.db
        .update(escrowHolds)
        .set({
          tracker,
          checkout: { totalPkr, startedAt, paidAt: null },
          updatedAt: startedAt,
          timeline: [...h.timeline, { status: 'PENDING_PAYMENT', at: startedAt, by, note: `Safepay checkout opened (${tracker})` }],
        })
        .where(eq(escrowHolds.id, h.id))
    }
    return { url, tracker, totalPkr, seats: waiting.length, bookingRef: first.bookingRef }
  }

  /** Asks Safepay whether the checkout was paid and, if so, places the holds. */
  async confirmCheckout(id: string) {
    const h = await this.find(id)
    if (h.status !== 'PENDING_PAYMENT') return { paid: true, state: 'ALREADY_CONFIRMED', items: [await this.view(h)] }
    if (!h.checkout) throw escrowError(409, 'ERR_INVALID_STATE', 'No Safepay checkout has been opened for this hold yet.')
    const state = await this.safepay.trackerState(h.tracker)
    if (!['TRACKER_ENDED', 'PAID'].includes(state)) return { paid: false, state, items: [] }
    const done = await this.markCheckoutPaid(h.tracker)
    return { paid: true, state, items: await Promise.all(done.map((x) => this.view(x))) }
  }

  /** A booking seat is settled by its booking (paid, cancelled, released), never captured, voided or refunded by hand. */
  private notBookingSeat(h: Hold, action: string) {
    if (h.kind === 'BOOKING') {
      throw escrowError(409, 'ERR_INVALID_STATE', `A booking payment can't be ${action} here. Cancel the booking instead; it is refunded in full while the booking is not yet confirmed.`)
    }
  }

  async capture(id: string, by: string) {
    let h = await this.find(id)
    this.notBookingSeat(h, 'captured')
    h = await this.caughtUp(h)
    this.expect(h, 'AUTHORIZED', 'capture')
    await this.take(h)
    return this.view(await this.move(h, 'IN_ESCROW', by))
  }

  async void(id: string, by: string, reason?: string) {
    const h = await this.find(id)
    this.notBookingSeat(h, 'voided')
    this.expect(h, 'AUTHORIZED', 'void')
    await this.giveBack(h)
    return this.view(await this.move(h, 'VOIDED', by, reason))
  }

  async refund(id: string, by: string, reason?: string) {
    const h = await this.find(id)
    this.notBookingSeat(h, 'refunded')
    this.expect(h, 'IN_ESCROW', 'refund')
    if (!reason) throw escrowError(422, 'ERR_VALIDATION', 'A reason is required to refund.')
    if (!this.local(h)) await this.safepay.refund(h.tracker, h.amount)
    return this.view(await this.move(h, 'REFUNDED', by, reason))
  }

  /**
   * TEMPORARY (GM-255): completes the card step of holds that are waiting for
   * it, with a test card typed in the Admin Panel. Covers every waiting hold of
   * the same booking, so a booking needs the card once, not once per seat.
   * From then on these holds are settled by the simulator, not by Safepay.
   */
  async addTestCard(id: string, card: { brand: string; last4: string }, by: string) {
    const first = await this.find(id)
    const holds = first.bookingId ? await this.holdsOfBooking(first.bookingId) : [first]
    const waiting = holds.filter((h) => h.status === 'PENDING_PAYMENT')
    if (waiting.length === 0) {
      throw escrowError(409, 'ERR_INVALID_STATE', `This hold is ${first.status.replace('_', ' ').toLowerCase()}; it is not waiting for a card.`)
    }
    const note = `Test card ${card.brand} •••• ${card.last4} (simulated, not sent to Safepay)`
    const done: Hold[] = []
    for (const h of waiting) {
      const extra = { testCard: card, checkout: null }
      done.push(h.kind === 'BOOKING' ? await this.intoEscrow(h, by, `${note}; held in escrow`, extra) : await this.move(h, 'AUTHORIZED', by, note, extra))
    }
    return Promise.all(done.map((h) => this.view(h)))
  }

  /** The payments of a booking, by seat. */
  async holdsOfBooking(bookingId: string): Promise<Hold[]> {
    const rows = await this.db.select().from(escrowHolds).where(eq(escrowHolds.bookingId, bookingId))
    return rows.sort((x, y) => (x.seatNo ?? 0) - (y.seatNo ?? 0))
  }

  /**
   * Gives a booking seat's money back in full: refunded when it was paid,
   * voided when the card step was never done. Anything already settled is
   * left as it is. Safe to call twice.
   */
  async giveBackSeat(id: string, by: string, note: string) {
    const h = await this.caughtUp(await this.find(id))
    if (h.status === 'PENDING_PAYMENT') return this.view(await this.move(h, 'VOIDED', by, `${note} (never paid)`))
    if (h.status === 'AUTHORIZED') {
      await this.giveBack(h)
      return this.view(await this.move(h, 'VOIDED', by, note))
    }
    if (h.status !== 'IN_ESCROW') return this.view(h)
    if (!this.local(h)) await this.safepay.refund(h.tracker, h.amount)
    return this.view(await this.move(h, 'REFUNDED', by, note))
  }

  /** Records a gateway failure for a person to resolve. */
  async recordFailure(f: { holdId: string | null; bookingId: string | null; action: string; amount: number | null; message: string }) {
    await this.db.insert(paymentFailures).values({ ...f, at: new Date().toISOString() })
  }

  /** Failures still waiting for a person, newest first, with what they concern. */
  async openFailures() {
    const rows = (await this.db.select().from(paymentFailures).orderBy(desc(paymentFailures.seq))).filter((f) => !f.resolvedAt)
    return Promise.all(
      rows.map(async (f) => {
        const [h] = f.holdId ? await this.db.select().from(escrowHolds).where(eq(escrowHolds.id, f.holdId)) : []
        const [restaurant] = h ? await this.db.select({ name: restaurants.name }).from(restaurants).where(eq(restaurants.id, h.restaurantId)) : []
        return {
          id: f.seq,
          action: f.action,
          amount: f.amount,
          message: f.message,
          at: f.at,
          attempts: f.attempts,
          holdId: f.holdId,
          bookingId: f.bookingId,
          bookingRef: h?.bookingRef ?? null,
          seatNo: h?.seatNo ?? null,
          minglerName: h?.minglerName ?? null,
          restaurantName: restaurant?.name ?? null,
          eventName: h?.eventName ?? null,
        }
      }),
    )
  }

  async failure(id: number) {
    const [f] = Number.isInteger(id) ? await this.db.select().from(paymentFailures).where(eq(paymentFailures.seq, id)) : []
    if (!f || f.resolvedAt) throw escrowError(404, 'ERR_NOT_FOUND', 'This failure was not found or is already resolved.')
    return f
  }

  async failedAgain(id: number, message: string) {
    const f = await this.failure(id)
    await this.db.update(paymentFailures).set({ attempts: f.attempts + 1, message, at: new Date().toISOString() }).where(eq(paymentFailures.seq, id))
  }

  async resolveFailure(id: number, by: string, resolution: 'RETRIED' | 'DISMISSED', note?: string) {
    await this.db
      .update(paymentFailures)
      .set({ resolvedAt: new Date().toISOString(), resolvedBy: by, resolution, resolutionNote: note ?? null })
      .where(eq(paymentFailures.seq, id))
  }

  /** Pays the restaurant's share of one entry out of escrow to its registered bank account. */
  async release(id: string, by: string) {
    const h = await this.find(id)
    this.expect(h, 'IN_ESCROW', 'release')
    if (h.kind === 'BOOKING') throw escrowError(409, 'ERR_INVALID_STATE', 'Booking payments are paid out together, for a month or for half a month. Use Release payout instead.')
    const [released] = await this.releaseAll([h], by)
    return this.view(released)
  }

  /**
   * The payout period a release covers: a whole month, or its first or second
   * half (1st–15th, 16th–end), Pakistan time. Returns YYYY-MM-DD bounds.
   */
  static period(input: { period?: unknown; month?: unknown; half?: unknown }) {
    const month = String(input.month ?? '')
    const m = month.match(/^(\d{4})-(0[1-9]|1[0-2])$/)
    if (!m) throw escrowError(422, 'ERR_VALIDATION', 'Choose a month (YYYY-MM).')
    const last = new Date(Date.UTC(Number(m[1]), Number(m[2]), 0)).getUTCDate()
    if (input.period === 'MONTH') return { from: `${month}-01`, to: `${month}-${last}`, label: month }
    if (input.period === 'HALF_MONTH') {
      if (Number(input.half) === 1) return { from: `${month}-01`, to: `${month}-15`, label: `${month} (1–15)` }
      if (Number(input.half) === 2) return { from: `${month}-16`, to: `${month}-${last}`, label: `${month} (16–${last})` }
      throw escrowError(422, 'ERR_VALIDATION', 'Choose the first or second half of the month.')
    }
    throw escrowError(422, 'ERR_VALIDATION', 'Choose a payout period: a month or half a month.')
  }

  /**
   * What a payout to one restaurant for a period would release: every payment
   * still in escrow whose event took place within the period (YYYY-MM-DD,
   * Pakistan time, inclusive) and has already happened. Admins pay out
   * monthly or every 15 days.
   */
  async releasable(filter: { restaurantId: string; from: string; to: string }) {
    const now = Date.now()
    const fromMs = Date.parse(`${filter.from}T00:00:00+05:00`)
    const toMs = Date.parse(`${filter.to}T23:59:59.999+05:00`)
    const held = (await this.db
      .select()
      .from(escrowHolds)
      .where(and(eq(escrowHolds.restaurantId, filter.restaurantId), eq(escrowHolds.status, 'IN_ESCROW')))).filter((h) => h.kind === 'BOOKING' && h.bookingId)
    // When the event happens is read from its interest table, which may have moved since the booking.
    const ids = [...new Set(held.map((h) => h.bookingId!))]
    const tableOf = new Map<string, string>()
    if (ids.length) for (const b of await this.db.select({ id: bookings.id, t: bookings.interestTableId }).from(bookings).where(inArray(bookings.id, ids))) tableOf.set(b.id, b.t)
    const tids = [...new Set(tableOf.values())]
    const startOf = new Map<string, number>()
    if (tids.length) {
      for (const t of await this.db.select({ id: interestTables.id, d: interestTables.startDate, s: interestTables.startTime }).from(interestTables).where(inArray(interestTables.id, tids))) {
        startOf.set(t.id, Date.parse(`${t.d}T${t.s ?? '00:00'}:00+05:00`))
      }
    }
    const rows = held.filter((h) => {
      const tableId = tableOf.get(h.bookingId!)
      const at = tableId !== undefined ? (startOf.get(tableId) ?? Date.parse(h.eventAt)) : Date.parse(h.eventAt)
      return at <= now && at >= fromMs && at <= toMs
    })
    const items = await Promise.all(rows.map((h) => this.view(h)))
    const gross = round(items.reduce((t, h) => t + h.amount, 0))
    const platformFee = round(items.reduce((t, h) => t + h.platformFee, 0))
    return { rows, items, count: items.length, gross, platformFee, net: round(gross - platformFee) }
  }

  /** Releases everything `releasable` finds, as one payout with one reference. */
  async releaseBatch(filter: { restaurantId: string; from: string; to: string }, by: string) {
    const found = await this.releasable(filter)
    if (found.count === 0) throw escrowError(409, 'ERR_NOTHING_TO_RELEASE', 'There are no held payments for events that have already taken place in this period.')
    const released = await this.releaseAll(found.rows, by)
    const payout = released[0].payout!
    return { reference: payout.reference, count: released.length, gross: found.gross, platformFee: found.platformFee, net: found.net, accountTitle: payout.accountTitle, bank: payout.bank, ibanMasked: payout.ibanMasked, paidAt: payout.paidAt }
  }

  private async releaseAll(rows: Hold[], by: string): Promise<Hold[]> {
    const restaurantId = rows[0].restaurantId
    const account = await this.payouts.account(restaurantId)
    if (!account) throw escrowError(409, 'ERR_NO_PAYOUT_ACCOUNT', 'This restaurant has not added a payout bank account yet.')
    const reference = `PO-${crypto.randomBytes(3).toString('hex').toUpperCase()}`
    const paidAt = new Date().toISOString()
    const note = rows.length > 1 ? `Released in payout ${reference} (${rows.length} payments)` : undefined
    const out: Hold[] = []
    for (const h of rows) {
      const platformFee = round((h.amount * h.platformFeePct) / 100)
      const payout = { reference, amount: round(h.amount - platformFee), platformFee, accountTitle: account.accountTitle, bank: account.bankName, ibanMasked: maskIban(account.iban), paidAt }
      out.push(await this.move(h, 'RELEASED', by, note, { payout }))
    }
    return out
  }

  /** Newest first. */
  async list(filter: { restaurantId?: string; status?: string } = {}) {
    const rows = await this.db.select().from(escrowHolds).orderBy(desc(escrowHolds.seq))
    return Promise.all(
      rows.filter((h) => (!filter.restaurantId || h.restaurantId === filter.restaurantId) && (!filter.status || h.status === filter.status)).map((h) => this.view(h)),
    )
  }

  async summary(restaurantId?: string) {
    const all = await this.list({ restaurantId })
    const sum = (status: string, pick: (h: (typeof all)[number]) => number = (h) => h.amount) =>
      round(all.filter((h) => h.status === status).reduce((t, h) => t + pick(h), 0))
    // The rate the screens quote: the restaurant's own; across restaurants, what was actually taken.
    const gross = sum('RELEASED')
    const fees = sum('RELEASED', (h) => h.platformFee)
    const pct = restaurantId ? await this.feePct(restaurantId) : gross > 0 ? round((fees / gross) * 100) : config.platformFeePct
    return {
      currency: 'PKR',
      authorized: sum('AUTHORIZED'),
      inEscrow: sum('IN_ESCROW'),
      released: sum('RELEASED', (h) => h.restaurantNet),
      refunded: sum('REFUNDED'),
      platformFees: fees,
      platformFeePct: pct,
      count: all.length,
    }
  }
}
