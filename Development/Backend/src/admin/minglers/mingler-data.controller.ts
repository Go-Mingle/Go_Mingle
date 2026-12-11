import { Controller, Delete, Get, HttpCode, Param, Patch, Post, UseGuards, UseInterceptors } from '@nestjs/common'
import { rawError } from '../../common/errors'
import { Body, num, Query } from '../../common/http'
import { AuditInterceptor } from '../../shared/changelog/audit.interceptor'
import { MinglersService, type Mingler, type MinglerInput } from '../../shared/minglers/minglers.service'
import { AdminGuard, CurrentAdmin } from '../access/admin.guard'
import type { AdminSession } from '../access/admin-accounts.service'
import { config } from '../../config'
import { BOOKING_POLICY } from '../../shared/bookings/bookings.service'

/**
 * Minglers (managed by admins) and the screens whose records the Mingler app
 * will create: reviews. Nothing writes reviews yet, so those lists are empty
 * with the envelopes the screens were built against.
 */

const fail = (status: number, code: string, message: string, details: unknown = {}) =>
  rawError(status, { success: false, error: { code, message, details } })
const emptyPage = (page: number, pageSize: number, totalKey: 'totalItems' | 'totalRecords') => ({
  items: [],
  pagination: { page, pageSize, [totalKey]: 0, totalPages: 1 },
})

const SORTS: Record<string, (m: Mingler, bookings: number) => string | number> = {
  name: (m) => m.fullName.toLowerCase(),
  phone: (m) => m.phone ?? '',
  email: (m) => m.email ?? '',
  joined_at: (m) => m.createdAt,
  bookings: (_m, n) => n,
  loyalty_points: (m) => m.loyaltyPoints,
  status: (m) => m.status,
}

/**
 * Minglers: /admin/api/v1/minglers
 * Admins add, edit, suspend, reactivate, delete and mark Pro Minglers here.
 */
@Controller('admin/api/v1/minglers')
@UseGuards(AdminGuard)
@UseInterceptors(AuditInterceptor)
export class MinglersController {
  constructor(private readonly minglers: MinglersService) {}

  @Get()
  async list(@Query() q: Record<string, string | string[]>) {
    const one = (k: string) => (Array.isArray(q[k]) ? (q[k] as string[])[0] : (q[k] as string | undefined)) ?? ''
    const page = Math.max(1, num(one('page'), 1))
    const pageSize = Math.min(100, Math.max(1, num(one('pageSize'), 25)))
    const statuses = ([] as string[]).concat(q.statuses ?? []).flatMap((x) => String(x).split(',')).filter(Boolean)
    const has = (value: string | null, term: string) => !term || (value ?? '').toLowerCase().includes(term.trim().toLowerCase())
    const from = one('joinedFrom')
    const to = one('joinedTo')
    let rows = (await this.minglers.live()).filter(
      (m) =>
        has(m.fullName, one('name')) &&
        has(m.phone, one('phone').replace(/\s/g, '')) &&
        has(m.email, one('email')) &&
        (!statuses.length || statuses.includes(m.status)) &&
        (!from || m.createdAt.slice(0, 10) >= from) &&
        (!to || m.createdAt.slice(0, 10) <= to),
    )
    const counts = await this.minglers.bookingCounts(rows.map((m) => m.id))
    const key = SORTS[one('sortBy')] ?? SORTS.joined_at!
    const dir = one('sortOrder') === 'asc' ? 1 : one('sortBy') ? (one('sortOrder') === 'desc' ? -1 : 1) : -1
    rows = rows.sort((a, b) => {
      const x = key(a, counts.get(a.id) ?? 0)
      const y = key(b, counts.get(b.id) ?? 0)
      return (x < y ? -1 : x > y ? 1 : 0) * dir
    })
    const totalItems = rows.length
    const items = rows.slice((page - 1) * pageSize, page * pageSize).map((m) => this.minglers.listItem(m, counts.get(m.id) ?? 0))
    return { success: true, data: { items, pagination: { page, pageSize, totalItems, totalPages: Math.max(1, Math.ceil(totalItems / pageSize)) } } }
  }

  /** Active Minglers, for pickers (Create a test booking). */
  @Get('options')
  async options() {
    const items = (await this.minglers.live())
      .filter((m) => m.status === 'ACTIVE')
      .sort((a, b) => a.fullName.localeCompare(b.fullName))
      .map((m) => ({ id: m.id, fullName: m.fullName, email: m.email, phone: m.phone, isPromingler: m.isProMingler }))
    return { success: true, data: { items } }
  }

  /** Pro Minglers who can host an interest table. */
  @Get('prominglers/active')
  async prominglers() {
    const items = (await this.minglers.live())
      .filter((m) => m.status === 'ACTIVE' && m.isProMingler)
      .map((m) => ({ id: m.id, fullName: m.fullName, avatarUrl: null, initials: m.fullName.split(/\s+/).slice(0, 2).map((w) => w[0]).join('').toUpperCase() }))
    return { success: true, data: { items } }
  }

  @Post()
  @HttpCode(201)
  async create(@Body() body: MinglerInput, @CurrentAdmin() admin: AdminSession) {
    const m = await this.minglers.create(body, admin.fullName)
    return { success: true, data: await this.minglers.detail(m) }
  }

  @Get(':id')
  async one(@Param('id') id: string) {
    return { success: true, data: await this.minglers.detail(await this.minglers.get(id)) }
  }

  @Patch(':id')
  async update(@Param('id') id: string, @Body() body: MinglerInput) {
    return { success: true, data: await this.minglers.detail(await this.minglers.update(id, body)) }
  }

  @Delete(':id')
  async remove(@Param('id') id: string, @CurrentAdmin() admin: AdminSession) {
    return { success: true, data: await this.minglers.remove(id, admin.fullName) }
  }

  @Get(':id/bookings/count-active')
  async activeBookings(@Param('id') id: string) {
    await this.minglers.get(id)
    const open = await this.minglers.openBookings(id)
    return { success: true, data: { count: open.length, pending: open.filter((b) => b.status === 'PENDING').length, confirmed: open.filter((b) => b.status === 'CONFIRMED').length } }
  }

  @Post(':id/suspend')
  @HttpCode(200)
  async suspend(@Param('id') id: string, @Body() body: { reason?: unknown }, @CurrentAdmin() admin: AdminSession) {
    return { success: true, data: await this.minglers.suspend(id, body.reason, admin.fullName) }
  }

  @Post(':id/reactivate')
  @HttpCode(200)
  async reactivate(@Param('id') id: string) {
    return { success: true, data: await this.minglers.reactivate(id) }
  }

  @Patch(':id/promingler')
  async promingler(@Param('id') id: string, @Body() body: { isPromingler?: unknown }) {
    return { success: true, data: await this.minglers.setProMingler(id, body.isPromingler) }
  }

  @Get(':id/eating-preferences')
  async eatingPreferences(@Param('id') id: string) {
    return { success: true, data: { items: await this.minglers.eatingPreferences(await this.minglers.get(id)) } }
  }

  /** Cards are saved by the Mingler app (on Safepay); GoMingle stores none. */
  @Get(':id/payment-methods')
  async paymentMethods(@Param('id') id: string) {
    await this.minglers.get(id)
    return { success: true, data: { items: [] } }
  }

  @Post(':id/payment-methods/:pmId/set-default')
  @HttpCode(200)
  setDefaultPaymentMethod() {
    throw fail(404, 'ERR_PAYMENT_METHOD_NOT_FOUND', 'Payment method not found.')
  }
}

/** Reviews: /admin/api/v1/{restaurants/:rid/reviews, admin/reviews, reviews/:id} */
@Controller('admin/api/v1')
@UseGuards(AdminGuard)
export class ReviewsController {
  /** A restaurant's reviews with the rating summary. */
  @Get('restaurants/:rid/reviews')
  ofRestaurant(@Query() q: Record<string, string>) {
    const summary = { average: 0, total: 0, distribution: { '1': 0, '2': 0, '3': 0, '4': 0, '5': 0 }, positive: 0, neutral: 0, negative: 0 }
    return { success: true, data: { summary, ...emptyPage(num(q.page, 1), num(q.pageSize, 10), 'totalRecords') } }
  }

  /** A Mingler's reviews. */
  @Get('admin/reviews')
  ofMingler(@Query() q: Record<string, string>) {
    return { success: true, data: emptyPage(num(q.page, 1), num(q.pageSize, 10), 'totalRecords') }
  }

  @Get('reviews/:id')
  one() {
    throw fail(404, 'ERR_REVIEW_NOT_FOUND', 'Review not found.')
  }

  @Delete('reviews/:id')
  remove() {
    throw fail(404, 'ERR_REVIEW_NOT_FOUND', 'Review not found.')
  }
}

/**
 * Timer Settings (GM-342): every timer the platform runs, with its value and
 * where it applies. The booking policy is the same for every restaurant, so
 * this screen shows the timers rather than offering to change them.
 */
@Controller('admin/api')
@UseGuards(AdminGuard)
export class TimerSettingsController {
  @Get('timer-settings')
  timerSettings() {
    const hours = (s: number) => Math.round(s / 3600)
    const t = (key: string, group: string, name: string, value: number, unit: 'minutes' | 'hours' | 'days' | 'seats', appliesTo: string, source: 'PLATFORM_FIXED' | 'PER_RESTAURANT') => ({
      key,
      group,
      name,
      value,
      unit,
      appliesTo,
      source,
    })
    return [
      t('confirm-window', 'Bookings', 'Table confirmation', BOOKING_POLICY.confirmHoursBefore, 'hours', `This long before the start a table needs at least ${BOOKING_POLICY.minSeatsToConfirm} paid seats, or it is cancelled and every Mingler refunded. If it has them, its paid bookings are confirmed: until then a Mingler can cancel for a full refund; after it, bookings can't be cancelled or refunded.`, 'PLATFORM_FIXED'),
      t('min-seats', 'Bookings', 'Seats needed to confirm a table', BOOKING_POLICY.minSeatsToConfirm, 'seats', `Paid seats a table needs ${BOOKING_POLICY.confirmHoursBefore} hours before the start, whatever its size (4 to 8).`, 'PLATFORM_FIXED'),
      t('close-window', 'Bookings', 'Table closes', BOOKING_POLICY.closeHoursBefore, 'hours', 'This long before the start the table is marked completed and booking stops. It leaves the Mingler App feed and stays visible only to the Minglers who booked it.', 'PLATFORM_FIXED'),
      t('booking-check', 'Bookings', 'Booking check', 15, 'minutes', 'How often tables are confirmed or cancelled, unpaid bookings cancelled, and closing tables completed.', 'PLATFORM_FIXED'),
      t('reset-code', 'Sign-in', 'Password reset code', 10, 'minutes', 'How long an emailed reset code stays valid.', 'PLATFORM_FIXED'),
      t('lockout', 'Sign-in', 'Account lockout', config.lockout.lockMinutes, 'minutes', `After ${config.lockout.maxFailures} wrong passwords in a row, sign-in is blocked for this long.`, 'PLATFORM_FIXED'),
      t('session', 'Sign-in', 'Session length', hours(config.accessTokenTtlSeconds), 'hours', 'A sign-in renews itself silently within this time.', 'PLATFORM_FIXED'),
      t('remember', 'Sign-in', 'Stay signed in', Math.round(config.refreshTokenTtlSeconds / 86400), 'days', 'After this long without using the portal, people sign in again.', 'PLATFORM_FIXED'),
    ]
  }
}
