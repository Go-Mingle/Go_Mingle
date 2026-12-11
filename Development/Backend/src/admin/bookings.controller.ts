import { Controller, Get, HttpCode, Param, Patch, Post, UseGuards, UseInterceptors } from '@nestjs/common'
import { rawError, apiError } from '../common/errors'
import { Body, num, Query } from '../common/http'
import { BookingsService, confirmsAt, type Booking } from '../shared/bookings/bookings.service'
import { MinglersService } from '../shared/minglers/minglers.service'
import { AuditInterceptor } from '../shared/changelog/audit.interceptor'
import { InterestTablesService, to12h, type InterestTable } from '../shared/interest-tables/interest-tables.service'
import { AdminGuard, CurrentAdmin } from './access/admin.guard'
import type { AdminSession } from './access/admin-accounts.service'

const notFound = () => rawError(404, { success: false, error: { code: 'ERR_BOOKING_NOT_FOUND', message: 'Booking not found.' } })

/**
 * Bookings in the Admin Panel: /admin/api/v1/admin/bookings
 * Lists are always scoped to a Mingler or an interest table.
 */
@Controller('admin/api/v1/admin/bookings')
@UseGuards(AdminGuard)
@UseInterceptors(AuditInterceptor)
export class BookingsController {
  constructor(
    private readonly bookings: BookingsService,
    private readonly tables: InterestTablesService,
    private readonly minglers: MinglersService,
  ) {}

  private async row(b: Booking, t: InterestTable | null, restaurantName: string) {
    return {
      id: b.id,
      bookingRef: b.bookingRef,
      minglerId: b.minglerId ?? '',
      minglerName: b.minglerName,
      isCaptain: false,
      isCrownProMingler: false,
      isTickProMingler: false,
      prominglerLabel: null,
      interestTableId: b.interestTableId,
      interestTableName: t?.name ?? '',
      topic: t?.topic?.name ?? '',
      restaurantId: b.restaurantId,
      restaurantName,
      menuOption: b.menuOption,
      date: t?.startDate ?? '',
      time: to12h(t?.startTime),
      status: b.status,
      seatPricePkr: b.seatPricePkr,
      seats: b.seats,
      amountPkr: b.amountPkr,
      paymentStatus: await this.bookings.paymentState(b),
      confirmedAt: b.confirmedAt,
      confirmsAt: t ? new Date(confirmsAt(t)).toISOString() : null,
      cancellable: this.bookings.cancellable(b),
    }
  }

  @Get()
  async list(@Query() q: Record<string, string>) {
    if (!q.minglerId && !q.interestTableId) {
      throw rawError(400, { success: false, error: { code: 'ERR_VALIDATION', message: 'A booking scope filter is required.', details: {} } })
    }
    const page = num(q.page, 1)
    const pageSize = num(q.pageSize, 10)
    const statuses = (q.status ?? '').split(',').filter(Boolean)
    const names = await this.tables.restaurantNames()
    const scoped = q.interestTableId ? await this.bookings.ofTable(q.interestTableId) : await this.bookings.ofMingler(q.minglerId)
    const rows = q.interestTableId && q.minglerId ? scoped.filter((b) => b.minglerId === q.minglerId) : scoped
    const tables = new Map<string, InterestTable | null>()
    for (const b of rows) if (!tables.has(b.interestTableId)) tables.set(b.interestTableId, await this.tables.find(b.interestTableId))
    let items = await Promise.all(rows.map((b) => this.row(b, tables.get(b.interestTableId) ?? null, names.get(b.restaurantId) ?? '')))
    if (statuses.length) items = items.filter((b) => statuses.includes(b.status))
    const key = (b: (typeof items)[number]) => (q.sortBy === 'status' ? b.status : q.sortBy === 'mingler' ? b.minglerName : q.sortBy === 'restaurant' ? b.restaurantName : b.date)
    items.sort((a, b) => {
      const cmp = key(a) < key(b) ? -1 : key(a) > key(b) ? 1 : 0
      return q.sortOrder === 'asc' ? cmp : -cmp
    })
    const totalRecords = items.length
    const start = (page - 1) * pageSize
    return {
      success: true,
      data: { items: items.slice(start, start + pageSize), pagination: { page, pageSize, totalRecords, totalPages: Math.max(1, Math.ceil(totalRecords / pageSize)) } },
    }
  }

  /**
   * A test booking at an interest table for a Mingler added in the Admin
   * Panel, so the payment, escrow and confirmation flow can be tried before
   * the Mingler app exists.
   */
  @Post('sandbox')
  @HttpCode(201)
  async sandbox(@Body() body: Record<string, unknown>, @CurrentAdmin() admin: AdminSession) {
    if (!body.interestTableId) throw apiError(422, 'ERR_VALIDATION', 'Choose an interest table.')
    if (!body.minglerId) throw apiError(422, 'ERR_VALIDATION', 'Choose a Mingler.')
    const mingler = await this.minglers.bookable(String(body.minglerId))
    const { booking, payments, amountPkr } = await this.bookings.book({
      interestTableId: String(body.interestTableId),
      minglerId: mingler.id,
      minglerName: mingler.fullName,
      minglerEmail: mingler.email,
      seats: body.seats ?? 2,
      menuOption: typeof body.menuOption === 'string' ? body.menuOption : '',
      fallbackSeatPricePkr: typeof body.seatPricePkr === 'number' && Number.isFinite(body.seatPricePkr) && body.seatPricePkr <= 1_000_000 ? body.seatPricePkr : undefined,
      by: `${admin.fullName} (test booking)`,
    })
    const table = await this.tables.find(booking.interestTableId)
    const names = await this.tables.restaurantNames()
    // One payment per seat, so seats can be refunded one by one before confirmation.
    return { success: true, data: { booking: await this.row(booking, table, names.get(booking.restaurantId) ?? ''), payments, amountPkr } }
  }

  /** Runs the booking check now (it also runs by itself every 15 minutes). */
  @Post('booking-check')
  @HttpCode(200)
  async bookingCheck() {
    return { success: true, data: await this.bookings.runBookingCheck() }
  }

  @Get(':id')
  async one(@Param('id') id: string) {
    const b = await this.bookings.find(id)
    if (!b) throw notFound()
    const table = await this.tables.find(b.interestTableId)
    const row = await this.row(b, table, (await this.tables.restaurantNames()).get(b.restaurantId) ?? '')
    return {
      success: true,
      data: {
        id: row.id,
        bookingRef: row.bookingRef,
        interestTableId: row.interestTableId,
        restaurantId: row.restaurantId,
        interestTableName: row.interestTableName,
        topic: row.topic,
        restaurantName: row.restaurantName,
        date: row.date,
        time: row.time,
        menuOption: row.menuOption,
        isCrownProMingler: false,
        isTickProMingler: false,
        prominglerLabel: null,
        status: row.status,
        seats: row.seats,
        amountPkr: row.amountPkr,
        paymentStatus: row.paymentStatus,
        confirmedAt: row.confirmedAt,
        confirmsAt: row.confirmsAt,
        cancellable: row.cancellable,
      },
    }
  }

  @Post(':id/cancel')
  @HttpCode(200)
  async cancel(@Param('id') id: string, @CurrentAdmin() admin: AdminSession) {
    const b = await this.bookings.find(id)
    if (!b) throw notFound()
    await this.bookings.cancel(b, admin.fullName)
    return { success: true, data: { id: b.id, status: 'CANCELLED' } }
  }

  /** Changes a booking's seats (GM-342). The booking's time is its table's time. */
  @Patch(':id')
  async update(@Param('id') id: string, @Body() body: { seats?: unknown }, @CurrentAdmin() admin: AdminSession) {
    const b = await this.bookings.find(id)
    if (!b) throw notFound()
    if (body.seats === undefined) {
      throw rawError(422, { success: false, error: { code: 'ERR_VALIDATION', message: 'Nothing to change: send seats.' } })
    }
    const updated = await this.bookings.changeSeats(b, body.seats, admin.fullName)
    return { success: true, data: { id: updated.id, bookingRef: updated.bookingRef, seats: updated.seats, status: updated.status } }
  }
}
