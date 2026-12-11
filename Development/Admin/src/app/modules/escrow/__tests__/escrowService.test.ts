import { beforeEach, describe, expect, it } from 'vitest'
import { resetMockEscrow } from '../../../../mocks/handlers/escrow'
import { escrowService } from '../services'
import { HttpError } from '../../../../shared/api/httpClient'

describe('escrowService', () => {
  beforeEach(() => resetMockEscrow())

  it('loads the overview and filters by status', async () => {
    const all = await escrowService.getOverview()
    expect(all.items).toHaveLength(6)
    expect(all.summary.platformFeePct).toBe(10)
    const refunded = await escrowService.getOverview('REFUNDED')
    expect(refunded.items.map((i) => i.status)).toEqual(['REFUNDED'])
  })

  it('creates a test booking paid upfront, one payment per seat held in escrow', async () => {
    const booking = await escrowService.createTestBooking({
      restaurantId: 'rest1',
      interestTableId: 'it-1',
      minglerId: 'mg-sana',
      seats: 2,
      seatPricePkr: 3000,
    })
    expect(booking).toMatchObject({ status: 'PENDING', seats: 2, amountPkr: 6000 })
    expect(booking.items.map((i) => [i.kind, i.seatNo, i.status, i.amount])).toEqual([
      ['BOOKING', 1, 'IN_ESCROW', 3000],
      ['BOOKING', 2, 'IN_ESCROW', 3000],
    ])
    expect(booking.items[0]).toMatchObject({
      minglerName: 'Sana Khan',
      platformFee: 300,
      restaurantNet: 2700,
    })
  })

  it('previews and releases a payout by month or half month', async () => {
    await escrowService.createTestBooking({
      restaurantId: 'rest1',
      interestTableId: 'it-1',
      minglerId: 'mg-osama',
      seats: 1,
      seatPricePkr: 3000,
    })
    const month = new Date().toISOString().slice(0, 7)
    const preview = await escrowService.previewPayout({
      restaurantId: 'rest1',
      period: 'MONTH',
      month,
    })
    expect(preview).toMatchObject({ hasPayoutAccount: true, label: month })
    await expect(
      escrowService.previewPayout({ restaurantId: 'rest1', period: 'HALF_MONTH', month }),
    ).rejects.toMatchObject({ status: 422 })
    await expect(
      escrowService.releasePayout({ restaurantId: 'rest1', period: 'MONTH', month: '2020-01' }),
    ).rejects.toMatchObject({ status: 409 })
  })

  it('rejects invalid transitions, unknown Minglers and refunds without a reason', async () => {
    await expect(escrowService.act('esc-000101', 'capture')).rejects.toMatchObject({ status: 409 })
    await expect(escrowService.act('esc-000102', 'refund')).rejects.toBeInstanceOf(HttpError)
    await expect(escrowService.act('missing', 'capture')).rejects.toMatchObject({ status: 404 })
    await expect(
      escrowService.createTestBooking({
        restaurantId: 'rest1',
        interestTableId: 'it-1',
        minglerId: 'mg-nope',
        seats: 1,
      }),
    ).rejects.toMatchObject({ status: 422 })
    const refunded = await escrowService.act('esc-000102', 'refund', 'Cancelled')
    expect(refunded.timeline.at(-1)).toMatchObject({ status: 'REFUNDED', note: 'Cancelled' })
  })
})
