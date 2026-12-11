import crypto from 'node:crypto'
import { Inject, Injectable, Logger, OnModuleDestroy, OnModuleInit } from '@nestjs/common'
import { and, asc, eq, inArray, sql } from 'drizzle-orm'
import { DB, type Db } from '../../db/database'
import { bookings, interestTables, menuOptions } from '../../db/schema'
import { apiError } from '../../common/errors'
import { InterestTablesService, type InterestTable } from '../interest-tables/interest-tables.service'
import { NotificationsService } from '../notifications/notifications.service'
import { EscrowService, newBookingRef } from '../payments/escrow.service'
import { MailService } from '../email/mail.service'

export type Booking = typeof bookings.$inferSelect

const ACTIVE = ['PENDING', 'CONFIRMED']
const CHECK_EVERY_MS = 15 * 60_000

/**
 * The booking policy, the same for every restaurant:
 *
 * - A booking is paid in full when it is made and the money is held in escrow.
 * - 24 hours before the start the table is decided. With fewer than 3 paid
 *   seats it is cancelled and every Mingler is refunded in full. Otherwise its
 *   paid bookings are confirmed: from then on they can't be cancelled and
 *   nothing is refunded. Bookings still unpaid then are cancelled.
 * - 4 hours before the start the table closes: it is marked completed, no one
 *   else can book it, and it leaves the Mingler App's feed (it stays visible to
 *   the Minglers who booked it).
 * - There is no no-show penalty: the full amount has already been paid.
 */
export const BOOKING_POLICY = { confirmHoursBefore: 24, closeHoursBefore: 4, minSeatsToConfirm: 3 } as const

const pkDateTime = (ms: number) =>
  new Intl.DateTimeFormat('en-GB', {
    timeZone: 'Asia/Karachi',
    weekday: 'short',
    day: 'numeric',
    month: 'short',
    year: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
    hour12: true,
  })
    .format(new Date(ms))
    .replace(' at ', ', ')
const fmtPkr = (n: number) => `PKR ${Number(n).toLocaleString('en-PK', { maximumFractionDigits: 2 })}`
const round = (n: number) => Math.round(n * 100) / 100

/** When a table starts. Dates and times of interest tables are Karachi time. */
export function startsAt(t: Pick<InterestTable, 'startDate' | 'startTime'>): number {
  return Date.parse(`${t.startDate}T${t.startTime ?? '00:00'}:00+05:00`)
}

/** When bookings at a table are confirmed and stop being refundable. */
export function confirmsAt(t: Pick<InterestTable, 'startDate' | 'startTime'>): number {
  return startsAt(t) - BOOKING_POLICY.confirmHoursBefore * 3_600_000
}

/** When a table closes: marked completed, no more bookings, gone from the Mingler App's feed. */
export function closesAt(t: Pick<InterestTable, 'startDate' | 'startTime'>): number {
  return startsAt(t) - BOOKING_POLICY.closeHoursBefore * 3_600_000
}

/** PAID: every seat is in escrow (or already paid out). AWAITING: a seat still waits for the card. */
export type PaymentState = 'PAID' | 'AWAITING_PAYMENT' | 'REFUNDED' | 'NOT_DUE'

/**
 * Bookings under the upfront-payment policy.
 *
 *   booked ──► one payment per seat (seat price), held in escrow once paid
 *     │
 *     ├─ cancelled before confirmation ─► every seat refunded in full
 *     ├─ 24 hours before the start, paid ─► CONFIRMED (no refund from here on)
 *     ├─ start time reached, still unpaid ─► CANCELLED, seats back on sale
 *     └─ start time reached, confirmed ─► COMPLETED; the table completes too
 *
 * The check runs every 15 minutes (on Vercel, on incoming requests). Money in
 * escrow is paid to the restaurant when an admin releases it.
 */
@Injectable()
export class BookingsService implements OnModuleInit, OnModuleDestroy {
  private readonly log = new Logger('BookingCheck')
  private timer: NodeJS.Timeout | null = null

  constructor(
    @Inject(DB) private readonly db: Db,
    private readonly tables: InterestTablesService,
    private readonly escrow: EscrowService,
    private readonly notifications: NotificationsService,
    private readonly mail: MailService,
  ) {}

  onModuleInit() {
    // On Vercel the check runs on incoming requests instead (see serverless.ts).
    if (process.env.NODE_ENV === 'test' || process.env.VERCEL) return
    this.timer = setInterval(() => {
      this.runBookingCheck().catch((err) => this.log.error(`Booking check failed: ${err?.message ?? err}`))
    }, CHECK_EVERY_MS)
    this.timer.unref()
  }

  onModuleDestroy() {
    if (this.timer) clearInterval(this.timer)
  }

  // ── Reads ─────────────────────────────────────────────────────────────────

  ofTable(interestTableId: string): Promise<Booking[]> {
    return this.db.select().from(bookings).where(eq(bookings.interestTableId, interestTableId)).orderBy(asc(bookings.seq))
  }

  ofMingler(minglerId: string): Promise<Booking[]> {
    return this.db.select().from(bookings).where(eq(bookings.minglerId, minglerId)).orderBy(asc(bookings.seq))
  }

  /** By id or by booking reference. */
  async find(idOrRef: string): Promise<Booking | null> {
    const [byId] = await this.db.select().from(bookings).where(eq(bookings.id, idOrRef))
    if (byId) return byId
    const [byRef] = await this.db.select().from(bookings).where(eq(bookings.bookingRef, idOrRef))
    return byRef ?? null
  }

  // ── Booking ───────────────────────────────────────────────────────────────

  /** The booking's money, read from its seat payments. */
  async paymentState(b: Booking): Promise<PaymentState> {
    if (!(b.amountPkr > 0)) return 'NOT_DUE'
    const seats = await this.escrow.holdsOfBooking(b.id)
    if (seats.length > 0 && seats.every((h) => h.status === 'REFUNDED' || h.status === 'VOIDED')) return 'REFUNDED'
    const live = seats.filter((h) => !['REFUNDED', 'VOIDED'].includes(h.status))
    return live.length > 0 && live.every((h) => h.status === 'IN_ESCROW' || h.status === 'RELEASED') ? 'PAID' : 'AWAITING_PAYMENT'
  }

  /** True while the Mingler can still cancel for a full refund. */
  cancellable(b: Booking): boolean {
    return b.status === 'PENDING'
  }

  /**
   * Books seats at an interest table. The full amount (seat price × seats) is
   * asked for at once, one payment per seat, and held in escrow when paid.
   */
  async book(input: {
    interestTableId: string
    minglerId?: string | null
    minglerName: string
    minglerEmail?: string | null
    seats: unknown
    menuOption?: string
    fallbackSeatPricePkr?: number
    by: string
  }) {
    const table = await this.tables.find(input.interestTableId)
    if (!table) throw apiError(404, 'ERR_INTEREST_TABLE_NOT_FOUND', 'Interest table not found.')
    if (!['PENDING', 'CONFIRMED'].includes(table.status)) {
      throw apiError(409, 'ERR_TABLE_NOT_BOOKABLE', 'This interest table is not open for booking.', { status: table.status })
    }
    const seats = Number(input.seats)
    if (!Number.isInteger(seats) || seats < 1) throw apiError(422, 'ERR_VALIDATION', 'Seats must be a whole number of 1 or more.')
    // A quick answer from what was just read; the claim below is the real check.
    const seatsLeft = Math.max(0, (table.maxGuests ?? 0) - table.seatsBooked)
    if (seats > seatsLeft) throw apiError(409, 'ERR_TABLE_FULL', `Only ${seatsLeft} seat${seatsLeft === 1 ? '' : 's'} left at this table.`, { seatsLeft })
    if (Date.now() >= closesAt(table)) {
      throw apiError(
        409,
        'ERR_TABLE_STARTED',
        `Booking for this interest table closed ${BOOKING_POLICY.closeHoursBefore} hours before its start at ${table.startTime} Pakistan time.`,
        { startsAt: new Date(startsAt(table)).toISOString(), closesAt: new Date(closesAt(table)).toISOString() },
      )
    }

    // Claim the seats first, in one statement that only succeeds while they are
    // free. Two people reaching for the last seat at the same moment cannot both
    // get it: the database applies one update, and the other finds the table full.
    const claimed = await this.db
      .update(interestTables)
      .set({ seatsBooked: sql`${interestTables.seatsBooked} + ${seats}` })
      .where(and(eq(interestTables.id, table.id), sql`${interestTables.seatsBooked} + ${seats} <= coalesce(${interestTables.maxGuests}, 0)`))
      .returning({ seatsBooked: interestTables.seatsBooked })
    if (claimed.length === 0) {
      const now = await this.tables.find(table.id)
      const left = Math.max(0, (now?.maxGuests ?? 0) - (now?.seatsBooked ?? 0))
      throw apiError(409, 'ERR_TABLE_FULL', `Only ${left} seat${left === 1 ? '' : 's'} left at this table.`, { seatsLeft: left })
    }
    const giveSeatsBack = () => this.returnSeats(table.id, seats)

    const menu = await this.menuOptionFor(table, input.menuOption)
    // A table without a menu option has no price of its own; a test booking may bring one.
    // Rounded to the paisa first, so the seat payments add up to exactly the booking's amount.
    const seatPrice = round(menu?.pricePkr ?? (input.fallbackSeatPricePkr && input.fallbackSeatPricePkr > 0 ? input.fallbackSeatPricePkr : 0))
    const id = `bk-${crypto.randomBytes(4).toString('hex')}`
    const bookingRef = newBookingRef()
    const now = new Date().toISOString()
    const payments: Awaited<ReturnType<EscrowService['createHold']>>[] = []
    try {
      for (let seatNo = 1; seatPrice > 0 && seatNo <= seats; seatNo++) {
        payments.push(await this.escrow.createHold(this.seatPayment(table, { id, bookingRef, minglerName: input.minglerName, restaurantId: table.restaurantId }, seatPrice, seatNo, input.by)))
      }
    } catch (err) {
      for (const h of payments) await this.escrow.giveBackSeat(h.id, input.by, 'Booking could not be completed').catch(() => undefined)
      await giveSeatsBack()
      throw err
    }
    let booking: Booking
    try {
      ;[booking] = await this.db
        .insert(bookings)
        .values({
          id,
          bookingRef,
          interestTableId: table.id,
          restaurantId: table.restaurantId,
          minglerId: input.minglerId ?? null,
          minglerName: input.minglerName,
          minglerEmail: input.minglerEmail?.trim() || null,
          seats,
          menuOption: menu?.name ?? input.menuOption ?? '',
          seatPricePkr: seatPrice,
          amountPkr: round(seatPrice * seats),
          status: 'PENDING',
          createdAt: now,
          updatedAt: now,
        })
        .returning()
    } catch (err) {
      for (const h of payments) await this.escrow.giveBackSeat(h.id, input.by, 'Booking could not be completed').catch(() => undefined)
      await giveSeatsBack()
      throw err
    }
    return { booking, payments, amountPkr: booking.amountPkr }
  }

  /**
   * Cancels a booking that is not yet confirmed: the seats go back to the
   * table and every seat's payment is refunded in full. A confirmed booking
   * can't be cancelled (no refund after confirmation). `tableCancelled` is the
   * exception: when the restaurant or GoMingle cancels the whole table, every
   * Mingler is refunded, confirmed or not.
   */
  async cancel(b: Booking, by: string, opts: { tableCancelled?: boolean } = {}): Promise<Booking> {
    if (b.status === 'CONFIRMED' && !opts.tableCancelled) {
      throw apiError(409, 'ERR_BOOKING_CONFIRMED', 'This booking is confirmed, so it can no longer be cancelled or refunded.', { status: b.status, confirmedAt: b.confirmedAt })
    }
    const allowed = opts.tableCancelled ? ACTIVE : ['PENDING']
    const [claimed] = await this.db
      .update(bookings)
      .set({ status: 'CANCELLED', cancelledAt: new Date().toISOString(), cancelledBy: by, updatedAt: new Date().toISOString() })
      .where(and(eq(bookings.id, b.id), inArray(bookings.status, allowed)))
      .returning()
    if (!claimed) throw apiError(409, 'ERR_BOOKING_NOT_CANCELLABLE', 'This booking can no longer be cancelled.', { status: b.status })
    await this.returnSeats(b.interestTableId, b.seats)
    await this.refundSeats(claimed, by, opts.tableCancelled ? 'Interest table cancelled' : 'Booking cancelled before confirmation')
    return claimed
  }

  /**
   * Changes how many seats a booking has (GM-342, admin), only before it is
   * confirmed. Fewer seats: the extra seats are refunded and go back to the
   * table. More seats: claimed first (only while free), then one payment per
   * new seat; if any payment can't be started, everything added is undone.
   */
  async changeSeats(b: Booking, seatsInput: unknown, by: string): Promise<Booking> {
    if (b.status !== 'PENDING') {
      throw apiError(409, 'ERR_BOOKING_NOT_EDITABLE', b.status === 'CONFIRMED' ? 'This booking is confirmed, so its seats can no longer be changed.' : 'Only an open booking can be changed.', { status: b.status })
    }
    const seats = Number(seatsInput)
    if (!Number.isInteger(seats) || seats < 1) throw apiError(422, 'ERR_VALIDATION', 'Seats must be a whole number of 1 or more.')
    if (seats === b.seats) return b
    const table = await this.tables.find(b.interestTableId)
    if (!table) throw apiError(404, 'ERR_INTEREST_TABLE_NOT_FOUND', 'Interest table not found.')
    if (Date.now() >= startsAt(table)) throw apiError(409, 'ERR_TABLE_STARTED', "This table has already started, so its bookings can't be changed.")
    const live = (await this.escrow.holdsOfBooking(b.id)).filter((h) => !['REFUNDED', 'VOIDED'].includes(h.status))

    if (seats < b.seats) {
      const drop = b.seats - seats
      for (const h of live.slice(-drop)) await this.refundSeat(h.id, b.id, by, `Booking reduced to ${seats} seat${seats === 1 ? '' : 's'}`)
      await this.returnSeats(table.id, drop)
    } else {
      const add = seats - b.seats
      const claimed = await this.db
        .update(interestTables)
        .set({ seatsBooked: sql`${interestTables.seatsBooked} + ${add}` })
        .where(and(eq(interestTables.id, table.id), sql`${interestTables.seatsBooked} + ${add} <= coalesce(${interestTables.maxGuests}, 0)`))
        .returning({ seatsBooked: interestTables.seatsBooked })
      if (claimed.length === 0) {
        const left = Math.max(0, (table.maxGuests ?? 0) - table.seatsBooked)
        throw apiError(409, 'ERR_TABLE_FULL', `Only ${left} more seat${left === 1 ? '' : 's'} can be added at this table.`, { seatsLeft: left })
      }
      const added: string[] = []
      try {
        const lastSeat = Math.max(0, ...live.map((h) => h.seatNo ?? 0), b.seats)
        for (let i = 1; b.seatPricePkr > 0 && i <= add; i++) {
          const h = await this.escrow.createHold(this.seatPayment(table, b, b.seatPricePkr, lastSeat + i, by))
          added.push(h.id)
        }
      } catch (err) {
        for (const id of added) await this.escrow.giveBackSeat(id, by, 'Seats could not be added').catch(() => undefined)
        await this.returnSeats(table.id, add)
        throw err
      }
    }
    const [updated] = await this.db
      .update(bookings)
      .set({ seats, amountPkr: round(b.seatPricePkr * seats), updatedAt: new Date().toISOString() })
      .where(eq(bookings.id, b.id))
      .returning()
    return updated
  }

  /**
   * Cancels every open booking of a table that is being cancelled, confirmed
   * ones included, and refunds every Mingler in full. Returns how many
   * bookings were cancelled and how much was refunded.
   */
  async cancelAllOfTable(interestTableId: string, by: string) {
    let cancelled = 0
    let refundedPkr = 0
    for (const b of (await this.ofTable(interestTableId)).filter((x) => ACTIVE.includes(x.status))) {
      const paid = (await this.escrow.holdsOfBooking(b.id)).filter((h) => h.status === 'IN_ESCROW').reduce((t, h) => t + h.amount, 0)
      try {
        await this.cancel(b, by, { tableCancelled: true })
      } catch {
        continue
      }
      cancelled += 1
      refundedPkr = round(refundedPkr + paid)
    }
    return { cancelled, refundedPkr }
  }

  // ── The booking check ─────────────────────────────────────────────────────

  /**
   * Runs every 15 minutes and applies BOOKING_POLICY to every open table:
   *
   *   24 h before ─ fewer than 3 paid seats: the table is cancelled, all refunded
   *               └ otherwise: paid bookings confirmed, unpaid ones cancelled
   *   4 h before  ─ the table and its paid bookings are completed, unpaid ones cancelled
   *
   * A paid booking made after the table was confirmed is confirmed at the next run.
   */
  async runBookingCheck(now = Date.now()) {
    const result = { checked: 0, confirmed: 0, completed: 0, cancelledUnpaid: 0, tablesCompleted: 0, tablesCancelled: 0 }
    // Bookings left open on a table that was cancelled: cancel them so the Mingler is refunded.
    for (const b of await this.db.select().from(bookings).where(inArray(bookings.status, ACTIVE))) {
      const table = await this.tables.find(b.interestTableId)
      if (table?.status === 'CANCELLED') {
        await this.cancel(b, 'Table cancelled', { tableCancelled: true }).catch(() => undefined)
      }
    }
    const open = await this.db.select().from(interestTables).where(inArray(interestTables.status, ['PENDING', 'CONFIRMED']))
    for (const row of open) {
      const table = row as InterestTable
      if (now < confirmsAt(table)) continue
      try {
        const active = (await this.ofTable(table.id)).filter((b) => ACTIVE.includes(b.status))
        result.checked += active.length
        const states = await Promise.all(active.map(async (b) => ({ b, paid: ['PAID', 'NOT_DUE'].includes(await this.paymentState(b)) })))
        const closing = now >= closesAt(table)

        // Bookings that were never paid can't be confirmed.
        for (const { b, paid } of states) {
          if (paid || b.status !== 'PENDING') continue
          await this.cancel(b, closing ? 'Booking check: not paid before booking closed' : 'Booking check: not paid before confirmation')
          result.cancelledUnpaid += 1
        }
        const paid = states.filter((x) => x.paid).map((x) => x.b)

        // The table is decided once, when it reaches the confirmation window.
        if (table.status === 'PENDING') {
          const seats = paid.reduce((n, b) => n + b.seats, 0)
          if (seats < BOOKING_POLICY.minSeatsToConfirm) {
            await this.cancelForTooFewSeats(table, seats)
            result.tablesCancelled += 1
            continue
          }
          await this.tables.update(table.id, { status: 'CONFIRMED' })
        }

        for (const b of paid) {
          if (b.status === 'PENDING') {
            const done = await this.move(b, ['PENDING'], { status: 'CONFIRMED', confirmedAt: new Date(now).toISOString() })
            if (done) {
              result.confirmed += 1
              await this.confirmed(done, table)
            }
          }
          if (closing) {
            await this.move(b, ['PENDING', 'CONFIRMED'], { status: 'COMPLETED' })
            result.completed += 1
          }
        }
        if (closing) {
          await this.tables.update(table.id, { status: 'COMPLETED' })
          result.tablesCompleted += 1
        }
      } catch (err) {
        this.log.error(`Interest table ${table.id}: ${err instanceof Error ? err.message : err}`)
      }
    }
    return result
  }

  /** Cancels a table that reached its confirmation time with too few paid seats, refunding everyone. */
  private async cancelForTooFewSeats(table: InterestTable, seats: number) {
    const reason = `Fewer than ${BOOKING_POLICY.minSeatsToConfirm} seats booked ${BOOKING_POLICY.confirmHoursBefore} hours before the start`
    const { cancelled, refundedPkr } = await this.cancelAllOfTable(table.id, `Booking check (${reason.toLowerCase()})`)
    await this.tables.update(table.id, { status: 'CANCELLED' })
    const when = pkDateTime(startsAt(table))
    const name = table.name ?? 'Your interest table'
    const body = `${name} on ${when} had ${seats} of the ${BOOKING_POLICY.minSeatsToConfirm} seats it needed ${BOOKING_POLICY.confirmHoursBefore} hours before the start, so it was cancelled. ${cancelled} booking${cancelled === 1 ? ' was' : 's were'} refunded in full (${fmtPkr(refundedPkr)}).`
    await this.notifications.notifyPartner(table.restaurantId, {
      type: 'INTEREST_TABLE_CANCELLED',
      title: 'Interest table cancelled: too few seats booked',
      body,
      deepLink: `/interest-tables/${table.id}`,
      metadata: { interestTableId: table.id, seatsBooked: seats },
    })
    await this.notifications.notifyAdmins({
      type: 'INTEREST_TABLE_CANCELLED',
      title: 'Interest table cancelled: too few seats booked',
      body,
      deepLink: `/interest-tables/${table.id}`,
      metadata: { interestTableId: table.id, seatsBooked: seats },
    })
  }

  /** Lets the Mingler and the restaurant know a booking is confirmed and no longer refundable. */
  private async confirmed(b: Booking, table: InterestTable) {
    await this.notifications.notifyPartner(b.restaurantId, {
      type: 'BOOKING_CONFIRMED',
      title: 'Booking confirmed',
      body: `${b.minglerName} (${b.bookingRef}) is confirmed for ${b.seats} seat${b.seats === 1 ? '' : 's'} at ${table.name ?? 'your interest table'} on ${pkDateTime(startsAt(table))}.`,
      deepLink: `/interest-tables/${table.id}`,
      metadata: { bookingId: b.id, interestTableId: table.id },
    })
    if (b.minglerEmail) {
      await this.mail
        .send(
          'mingler_booking_confirmed',
          { email: b.minglerEmail, name: b.minglerName },
          {
            name: b.minglerName,
            restaurantName: (await this.tables.restaurantNames()).get(b.restaurantId) ?? 'the restaurant',
            eventName: table.name ?? 'your interest table',
            eventDate: pkDateTime(startsAt(table)),
            seats: b.seats,
            bookingAmount: fmtPkr(b.amountPkr),
            bookingRef: b.bookingRef,
          },
        )
        .catch((err) => this.log.error(`Confirmation email for ${b.bookingRef}: ${err instanceof Error ? err.message : err}`))
    }
  }

  // ── Internals ─────────────────────────────────────────────────────────────

  /** Moves a booking from one of `from` exactly once; null when someone else already did. */
  private async move(b: Booking, from: string[], changes: Partial<Booking>): Promise<Booking | null> {
    const [row] = await this.db
      .update(bookings)
      .set({ ...changes, updatedAt: new Date().toISOString() })
      .where(and(eq(bookings.id, b.id), inArray(bookings.status, from)))
      .returning()
    return row ?? null
  }

  private returnSeats(interestTableId: string, seats: number) {
    return this.db
      .update(interestTables)
      .set({ seatsBooked: sql`greatest(0, ${interestTables.seatsBooked} - ${seats})` })
      .where(eq(interestTables.id, interestTableId))
      .catch(() => undefined)
  }

  private seatPayment(table: InterestTable, b: { id: string; bookingRef: string; minglerName: string; restaurantId: string }, seatPrice: number, seatNo: number, by: string) {
    return {
      restaurantId: b.restaurantId,
      minglerName: b.minglerName,
      guests: 1,
      amountPerGuest: seatPrice,
      eventName: table.name ?? 'Interest Table',
      eventAt: new Date(startsAt(table)).toISOString(),
      by,
      kind: 'BOOKING' as const,
      bookingId: b.id,
      bookingRef: b.bookingRef,
      seatNo,
    }
  }

  /**
   * The menu option a booking is priced at: the one asked for (by id or name)
   * when the table offers it, otherwise the table's first menu option.
   */
  private async menuOptionFor(table: InterestTable, asked?: string) {
    const ids = table.comboIds ?? []
    if (ids.length === 0) return null
    const offered = (await this.db.select().from(menuOptions).where(eq(menuOptions.restaurantId, table.restaurantId))).filter((m) => ids.includes(m.comboId))
    const wanted = (asked ?? '').trim().toLowerCase()
    const match = wanted ? offered.find((m) => m.comboId.toLowerCase() === wanted || m.name.toLowerCase() === wanted) : undefined
    return match ?? ids.map((id) => offered.find((m) => m.comboId === id)).find(Boolean) ?? null
  }

  /** Refunds every seat of a booking that still holds money. */
  private async refundSeats(b: Booking, by: string, note: string) {
    for (const h of await this.escrow.holdsOfBooking(b.id)) {
      if (['PENDING_PAYMENT', 'AUTHORIZED', 'IN_ESCROW'].includes(h.status)) await this.refundSeat(h.id, b.id, by, note)
    }
  }

  /** A refund that fails at the gateway is never silent: it waits in Failed refunds for a person. */
  private async refundSeat(holdId: string, bookingId: string, by: string, note: string) {
    try {
      await this.escrow.giveBackSeat(holdId, by, note)
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err)
      await this.escrow.recordFailure({ holdId, bookingId, action: 'refund', amount: null, message })
    }
  }

  // ── Failed refunds ────────────────────────────────────────────────────────

  /** Tries a failed refund again. */
  async retryFailure(id: number, by: string) {
    const f = await this.escrow.failure(id)
    if (!f.holdId) throw apiError(409, 'ERR_INVALID_STATE', 'This failure has no payment to retry.')
    try {
      await this.escrow.giveBackSeat(f.holdId, by, 'Refunded on retry')
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err)
      await this.escrow.failedAgain(id, message)
      throw apiError(502, 'ERR_GATEWAY', `Still failing: ${message}`)
    }
    await this.escrow.resolveFailure(id, by, 'RETRIED')
    return { id, resolved: true }
  }
}
