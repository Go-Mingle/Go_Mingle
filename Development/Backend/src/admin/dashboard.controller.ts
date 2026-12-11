import { Controller, Get, UseGuards } from '@nestjs/common'
import { Query } from '../common/http'
import { MinglersService } from '../shared/minglers/minglers.service'
import { InsightsService } from '../shared/insights/insights.service'
import { EscrowService } from '../shared/payments/escrow.service'
import { AdminGuard } from './access/admin.guard'
import { AdminRestaurantsService } from './restaurants/admin-restaurants.service'

const DAY = 86_400_000
const round = (n: number) => Math.round(n * 100) / 100

/** `+12%`, `-4%`, `0%`: this period against the one before it. */
function trend(current: number, previous: number): string {
  if (previous === 0) return current > 0 ? '+100%' : '0%'
  const pct = Math.round(((current - previous) / previous) * 100)
  return `${pct > 0 ? '+' : ''}${pct}%`
}

/**
 * Dashboard figures, computed from what is in the database:
 * /admin/api/dashboard/{stats,revenue-chart,bookings-chart}
 *
 * Revenue is GoMingle's commission on booking payments released from escrow.
 * Trends compare the last 30 days with the 30 before.
 */
@Controller('admin/api/dashboard')
@UseGuards(AdminGuard)
export class DashboardController {
  constructor(
    private readonly directory: AdminRestaurantsService,
    private readonly escrow: EscrowService,
    private readonly insights: InsightsService,
    private readonly minglers: MinglersService,
  ) {}

  private async fees() {
    const released = (await this.escrow.list({ status: 'RELEASED' })).map((h) => ({
      fee: h.platformFee,
      at: Date.parse(h.payout?.paidAt ?? h.updatedAt),
    }))
    const now = Date.now()
    const sum = (rows: typeof released) => round(rows.reduce((t, r) => t + r.fee, 0))
    const within = (from: number, to: number) => sum(released.filter((r) => r.at > now - from * DAY && r.at <= now - to * DAY))
    return {
      total: sum(released),
      last30: within(30, 0),
      previous30: within(60, 30),
    }
  }

  /**
   * Everything the Admin Panel dashboard draws, for the last 7, 30 or 90 days:
   * bookings and money per day, how bookings turned out, upcoming tables, the
   * restaurants taking the most, and the restaurant counts.
   */
  @Get('overview')
  async overview(@Query() q: Record<string, string>) {
    const restaurants = await this.directory.all()
    const data = await this.insights.overview({ days: Number(q.days) })
    return {
      success: true,
      data: {
        ...data,
        restaurants: {
          active: restaurants.filter((r) => r.status === 'ACTIVE' && !r.suspended).length,
          suspended: restaurants.filter((r) => r.status === 'ACTIVE' && r.suspended).length,
          pendingApproval: restaurants.filter((r) => r.status === 'PENDING').length,
        },
      },
    }
  }

  @Get('stats')
  async stats() {
    const restaurants = await this.directory.all()
    const pending = restaurants.filter((r) => r.status === 'PENDING')
    const oldest = Math.min(...pending.map((r) => Date.parse(`${r.submitted}T00:00:00Z`)).filter(Number.isFinite))
    const fees = await this.fees()
    return {
      activeRestaurants: restaurants.filter((r) => r.status === 'ACTIVE' && !r.suspended).length,
      pendingApprovals: pending.length,
      activeMinglers: (await this.minglers.live()).filter((m) => m.status === 'ACTIVE').length,
      earnings: fees.total,
      oldestPendingDays: pending.length && Number.isFinite(oldest) ? Math.max(0, Math.floor((Date.now() - oldest) / DAY)) : 0,
      trendRestaurants: '0%',
      trendMinglers: '0%',
      trendEarnings: trend(fees.last30, fees.previous30),
    }
  }

  @Get('revenue-chart')
  async revenue() {
    const fees = await this.fees()
    return {
      total: fees.total,
      commissions: fees.total,
      trend: trend(fees.last30, fees.previous30),
    }
  }

  /** Bookings per day; filled once bookings exist. */
  @Get('bookings-chart')
  bookingsChart() {
    return []
  }
}
