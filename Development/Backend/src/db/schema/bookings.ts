import { doublePrecision, integer, pgTable, serial, text, index } from 'drizzle-orm/pg-core'

/**
 * A Mingler's seats at an interest table, paid in full when booked.
 *
 *   PENDING ──(24 hours before the start, paid)──► CONFIRMED ──(start time)──► COMPLETED
 *      │                                              no refund from here on
 *      └─ cancelled before confirmation, or unpaid at confirmation ─► CANCELLED (full refund)
 *
 * The same policy applies to every restaurant (see BOOKING_POLICY).
 */
export const bookings = pgTable(
  'bookings',
  {
    id: text('id').primaryKey(),
    seq: serial('seq').notNull(),
    bookingRef: text('booking_ref').notNull(),
    interestTableId: text('interest_table_id').notNull(),
    restaurantId: text('restaurant_id').notNull(),
    /** Null until the Mingler app creates bookings for real accounts. */
    minglerId: text('mingler_id'),
    minglerName: text('mingler_name').notNull(),
    /** Where the Mingler's booking emails go. */
    minglerEmail: text('mingler_email'),
    seats: integer('seats').notNull(),
    menuOption: text('menu_option').notNull().default(''),
    /** Price of one seat (the prix-fixe menu option), copied when the booking is made. 0 when the table has no menu option. */
    seatPricePkr: doublePrecision('seat_price_pkr').notNull().default(0),
    /** The full amount: seat price × seats, paid upfront and held in escrow. */
    amountPkr: doublePrecision('amount_pkr').notNull().default(0),
    status: text('status').notNull(),
    /** When the booking was confirmed (24 hours before the start); null before that. */
    confirmedAt: text('confirmed_at'),
    /** When and by whom it was cancelled; null otherwise. */
    cancelledAt: text('cancelled_at'),
    cancelledBy: text('cancelled_by'),
    createdAt: text('created_at').notNull(),
    updatedAt: text('updated_at').notNull(),
  },
  (t) => [
    index('bookings_interest_table').on(t.interestTableId),
    index('bookings_restaurant').on(t.restaurantId),
    index('bookings_status').on(t.status),
    index('bookings_ref').on(t.bookingRef),
  ],
)
