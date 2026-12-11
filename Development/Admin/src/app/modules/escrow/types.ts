/** Escrow transaction state — mirrors the Safepay authorize/capture lifecycle. */
export type EscrowStatus =
  | 'PENDING_PAYMENT'
  | 'AUTHORIZED'
  | 'IN_ESCROW'
  | 'RELEASED'
  | 'REFUNDED'
  | 'VOIDED'

export type EscrowAction = 'capture' | 'void' | 'release' | 'refund'

export interface EscrowTimelineEntry {
  status: EscrowStatus
  at: string
  by: string
  note?: string
}

export interface EscrowPayout {
  reference: string
  amount: number
  platformFee: number
  accountTitle: string
  bank: string
  ibanMasked: string
  paidAt: string
}

export interface EscrowItem {
  id: string
  bookingRef: string
  restaurantId: string
  restaurantName: string
  minglerName: string
  guests: number
  amount: number
  currency: 'PKR'
  platformFeePct: number
  platformFee: number
  restaurantNet: number
  eventName: string
  eventAt: string
  gateway: string
  tracker: string
  status: EscrowStatus
  createdAt: string
  updatedAt: string
  timeline: EscrowTimelineEntry[]
  payout?: EscrowPayout
  payoutTo: string | null
  /**
   * BOOKING: one seat of a booking, paid upfront and held in escrow. It is
   * refunded with its booking, or paid out with the restaurant's monthly or
   * 15-day payout, never by hand. NO_SHOW_HOLD and BILL are old entries.
   */
  kind?: 'BOOKING' | 'NO_SHOW_HOLD' | 'BILL'
  bookingId?: string | null
  seatNo?: number | null
  /** TEMPORARY (GM-255): a test card an admin added; such a hold is settled by the simulator. */
  testCard?: { brand: string; last4: string }
  /** A payment opened on Safepay's own checkout page; `paidAt` is set once Safepay confirms it. */
  checkout?: { totalPkr: number; startedAt: string; paidAt: string | null }
}

/** Where to send the payer: Safepay's hosted checkout for every waiting seat of the booking. */
export interface CheckoutStart {
  url: string
  tracker: string
  totalPkr: number
  seats: number
  bookingRef: string
}

/** What Safepay says about a checkout. `state` is Safepay's own word for it. */
export interface CheckoutConfirmation {
  paid: boolean
  state: string
  items: EscrowItem[]
}

/** TEMPORARY (GM-255). Test card numbers only; never stored. */
export interface TestCardRequest {
  cardNumber: string
  expMonth: number
  expYear: number
  cvc: string
}

/** A collection or release the gateway refused, waiting for a person. */
export interface PaymentFailure {
  id: number
  /** `refund`: a cancelled booking's payment was not refunded. Older entries may say `capture` or `void`. */
  action: 'refund' | 'capture' | 'void'
  amount: number | null
  message: string
  at: string
  attempts: number
  holdId: string | null
  bookingId: string | null
  bookingRef: string | null
  seatNo: number | null
  minglerName: string | null
  restaurantName: string | null
  eventName: string | null
}

export interface EscrowSummary {
  currency: 'PKR'
  authorized: number
  inEscrow: number
  released: number
  refunded: number
  platformFees: number
  platformFeePct: number
  count: number
}

export interface EscrowGateway {
  name: string
  environment: 'sandbox' | 'production'
  mode: 'simulator' | 'live'
}

export interface EscrowRestaurantOption {
  id: string
  name: string
  hasPayoutAccount: boolean
}

export interface EscrowOverview {
  gateway: EscrowGateway
  summary: EscrowSummary
  items: EscrowItem[]
  restaurants: EscrowRestaurantOption[]
  /** Absent on older servers. */
  paymentFailures?: PaymentFailure[]
}

/** A test booking: a real booking at an interest table for a Mingler added in the Admin Panel. */
export interface TestBookingRequest {
  restaurantId: string
  interestTableId: string
  minglerId: string
  seats: number
  /** Only for a table without a menu option: the price of one seat. */
  seatPricePkr?: number
}

export interface InterestTableOption {
  interestTableId: string
  interestTableName: string
}

/** A Mingler to book for. */
export interface MinglerOption {
  id: string
  fullName: string
  email: string
  phone: string
  isPromingler: boolean
}

export interface TestBookingResult {
  bookingId: string
  bookingRef: string
  status: 'PENDING'
  seats: number
  amountPkr: number
  items: EscrowItem[]
}

/** Payouts are released monthly or every 15 days. */
export type PayoutPeriod = 'MONTH' | 'HALF_MONTH'

export interface PayoutRequest {
  restaurantId: string
  period: PayoutPeriod
  /** YYYY-MM */
  month: string
  /** 1: the 1st–15th, 2: the 16th–end. HALF_MONTH only. */
  half?: 1 | 2
}

/** What a payout would release: payments in escrow for events in the period that have taken place. */
export interface PayoutPreview {
  from: string
  to: string
  label: string
  count: number
  gross: number
  platformFee: number
  net: number
  hasPayoutAccount: boolean
  items: EscrowItem[]
}

export interface PayoutResult {
  reference: string
  count: number
  gross: number
  platformFee: number
  net: number
  bank: string
  ibanMasked: string
  label: string
}
