import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { ESCROW_QUERY_KEY } from '../constants'
import { escrowService } from '../services'
import type {
  EscrowAction,
  EscrowStatus,
  PayoutRequest,
  TestBookingRequest,
  TestCardRequest,
} from '../types'

export function useEscrowQuery(status?: EscrowStatus) {
  return useQuery({
    queryKey: [...ESCROW_QUERY_KEY, status ?? 'all'],
    queryFn: () => escrowService.getOverview(status),
  })
}

export function useEscrowActionMutation() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, action, reason }: { id: string; action: EscrowAction; reason?: string }) =>
      escrowService.act(id, action, reason),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ESCROW_QUERY_KEY })
    },
  })
}

export function useTestBookingMutation() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (body: TestBookingRequest) => escrowService.createTestBooking(body),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ESCROW_QUERY_KEY })
    },
  })
}

/** The interest tables of the restaurant chosen in the sandbox booking form. */
export function useInterestTableOptions(restaurantId: string | undefined) {
  return useQuery({
    queryKey: [...ESCROW_QUERY_KEY, 'interest-tables', restaurantId ?? ''],
    queryFn: () => escrowService.listInterestTables(restaurantId ?? ''),
    enabled: Boolean(restaurantId),
  })
}

/** Active Minglers for the test booking form. */
export function useMinglerOptions(enabled: boolean) {
  return useQuery({
    queryKey: [...ESCROW_QUERY_KEY, 'minglers'],
    queryFn: () => escrowService.listMinglers(),
    enabled,
  })
}

/** What the chosen payout would release; refetched when the choice changes. */
export function usePayoutPreview(req: PayoutRequest | null) {
  return useQuery({
    queryKey: [...ESCROW_QUERY_KEY, 'payout-preview', req],
    queryFn: () => escrowService.previewPayout(req!),
    enabled: req !== null,
  })
}

export function useReleasePayoutMutation() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (req: PayoutRequest) => escrowService.releasePayout(req),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ESCROW_QUERY_KEY })
    },
  })
}

/** Tries a failed refund again. */
export function useRetryFailureMutation() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: number) => escrowService.retryFailure(id),
    // Refetched either way: a failed retry still bumps the attempt count and reason.
    onSettled: () => {
      void qc.invalidateQueries({ queryKey: ESCROW_QUERY_KEY })
    },
  })
}

/** Closes a failure that was settled another way. */
export function useResolveFailureMutation() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, note }: { id: number; note: string }) =>
      escrowService.resolveFailure(id, note),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ESCROW_QUERY_KEY })
    },
  })
}

/** TEMPORARY (GM-255): the admin's test-card step for holds waiting for a card. */
export function useTestCardMutation() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, body }: { id: string; body: TestCardRequest }) =>
      escrowService.addTestCard(id, body),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ESCROW_QUERY_KEY })
    },
  })
}

/** Opens Safepay's own checkout page for a hold that is waiting for a card. */
export function useStartCheckoutMutation() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, returnUrl }: { id: string; returnUrl: string }) =>
      escrowService.startCheckout(id, returnUrl),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ESCROW_QUERY_KEY })
    },
  })
}

/** Asks Safepay whether a checkout was paid. */
export function useConfirmCheckoutMutation() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: string) => escrowService.confirmCheckout(id),
    onSettled: () => {
      void qc.invalidateQueries({ queryKey: ESCROW_QUERY_KEY })
    },
  })
}
