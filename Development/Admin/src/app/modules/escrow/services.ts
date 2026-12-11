import { httpClient } from '../../../shared/api/httpClient'
import { ESCROW_ENDPOINTS } from './constants'
import type {
  EscrowAction,
  EscrowItem,
  EscrowOverview,
  EscrowStatus,
  InterestTableOption,
  MinglerOption,
  PayoutPreview,
  PayoutRequest,
  PayoutResult,
  TestBookingRequest,
  TestBookingResult,
  TestCardRequest,
  CheckoutStart,
  CheckoutConfirmation,
} from './types'

export const escrowService = {
  getOverview: (status?: EscrowStatus): Promise<EscrowOverview> =>
    httpClient.get<EscrowOverview>(
      status ? `${ESCROW_ENDPOINTS.overview}?status=${status}` : ESCROW_ENDPOINTS.overview,
    ),

  /** A real booking for an Admin-added Mingler: paid upfront, one payment per seat. */
  createTestBooking: (req: TestBookingRequest): Promise<TestBookingResult> => {
    // The restaurant only narrows the form's table list; the API takes the table.
    const body: Omit<TestBookingRequest, 'restaurantId'> & { restaurantId?: string } = { ...req }
    delete body.restaurantId
    return httpClient.post<TestBookingResult>(ESCROW_ENDPOINTS.testBooking, body)
  },

  listMinglers: (): Promise<{ items: MinglerOption[] }> =>
    httpClient.get<{ items: MinglerOption[] }>(ESCROW_ENDPOINTS.minglerOptions),

  /** What a monthly or 15-day payout to a restaurant would release. */
  previewPayout: (req: PayoutRequest): Promise<PayoutPreview> => {
    const qs = new URLSearchParams({
      restaurantId: req.restaurantId,
      period: req.period,
      month: req.month,
    })
    if (req.half) qs.set('half', String(req.half))
    return httpClient.get<PayoutPreview>(`${ESCROW_ENDPOINTS.releasable}?${qs.toString()}`)
  },

  releasePayout: (req: PayoutRequest): Promise<PayoutResult> =>
    httpClient.post<PayoutResult>(ESCROW_ENDPOINTS.releaseBatch, req),

  listInterestTables: (restaurantId: string): Promise<{ items: InterestTableOption[] }> =>
    httpClient.get<{ items: InterestTableOption[] }>(ESCROW_ENDPOINTS.interestTables(restaurantId)),

  /** TEMPORARY (GM-255): covers every waiting hold of the same booking. */
  addTestCard: (id: string, body: TestCardRequest): Promise<{ items: EscrowItem[] }> =>
    httpClient.post<{ items: EscrowItem[] }>(ESCROW_ENDPOINTS.testCard(id), body),

  /** Opens Safepay's checkout for every waiting seat of the booking. */
  startCheckout: (id: string, returnUrl: string): Promise<CheckoutStart> =>
    httpClient.post<CheckoutStart>(ESCROW_ENDPOINTS.checkout(id), { returnUrl }),

  /** Asks Safepay whether that checkout was paid. */
  confirmCheckout: (id: string): Promise<CheckoutConfirmation> =>
    httpClient.post<CheckoutConfirmation>(ESCROW_ENDPOINTS.confirmCheckout(id), {}),

  retryFailure: (id: number): Promise<{ id: number; resolved: boolean }> =>
    httpClient.post<{ id: number; resolved: boolean }>(ESCROW_ENDPOINTS.retryFailure(id), {}),

  resolveFailure: (id: number, note: string): Promise<{ id: number; resolved: boolean }> =>
    httpClient.post<{ id: number; resolved: boolean }>(ESCROW_ENDPOINTS.resolveFailure(id), {
      note,
    }),

  act: (id: string, action: EscrowAction, reason?: string): Promise<EscrowItem> =>
    httpClient.post<EscrowItem>(ESCROW_ENDPOINTS.action(id, action), reason ? { reason } : {}),
}
