import { Inject, Injectable } from '@nestjs/common'
import { and, asc, eq, inArray, isNull } from 'drizzle-orm'
import { apiError } from '../../common/errors'
import { DB, type Db } from '../../db/database'
import { amenities, interestTables, menuOptions, restaurantMedia, restaurants, restaurantTables, topics } from '../../db/schema'
import type { WeekAvailability } from '../../db/schema/venue'
import { coverPhotoUrl, cdnUrl, displayPhone, profilePhotoUrl, type Restaurant } from '../../shared/restaurants/restaurants.service'
import { menuPdfUrl } from '../../partner/venue/menu.controller'

type Table = typeof interestTables.$inferSelect

/** Interest tables a Mingler can see and book in the app. */
const OPEN_TABLE_STATUSES = ['PENDING', 'COMING_SOON', 'CONFIRMED']
const DAY_NAMES = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday']
/** Karachi is UTC+5 all year. */
const KARACHI_OFFSET_MS = 5 * 60 * 60_000

export interface Point {
  lat: number
  lng: number
}

/** Great-circle distance in kilometres. */
export function distanceKm(a: Point, b: Point): number {
  const rad = (d: number) => (d * Math.PI) / 180
  const dLat = rad(b.lat - a.lat)
  const dLng = rad(b.lng - a.lng)
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(rad(a.lat)) * Math.cos(rad(b.lat)) * Math.sin(dLng / 2) ** 2
  return 2 * 6371 * Math.asin(Math.min(1, Math.sqrt(h)))
}

/** `{ lat, lng }` from query strings, or null when absent; 422 when malformed. */
export function readPoint(q: Record<string, string>): Point | null {
  if (q.lat === undefined && q.lng === undefined) return null
  const lat = Number(q.lat)
  const lng = Number(q.lng)
  if (!Number.isFinite(lat) || !Number.isFinite(lng) || Math.abs(lat) > 90 || Math.abs(lng) > 180) {
    throw apiError(422, 'ERR_VALIDATION', 'Send a valid location.', { fields: { lat: 'Latitude and longitude must be valid coordinates.' } })
  }
  return { lat, lng }
}

/** Today's date in Karachi, YYYY-MM-DD. */
const karachiToday = (now = Date.now()) => new Date(now + KARACHI_OFFSET_MS).toISOString().slice(0, 10)
const addDays = (ymd: string, days: number) => new Date(Date.parse(`${ymd}T00:00:00Z`) + days * 86_400_000).toISOString().slice(0, 10)

const round1 = (n: number) => Math.round(n * 10) / 10

/**
 * What the Mingler app shows of restaurants (GM-9 to GM-13): the ones admins
 * approved and partners made visible, nearest first, searchable, on a map and
 * in detail with their upcoming interest tables.
 */
@Injectable()
export class DiscoveryService {
  constructor(@Inject(DB) private readonly db: Db) {}

  /** Live restaurants: approved, not suspended or archived, visible on the app, with a name. */
  async visible(): Promise<Restaurant[]> {
    const rows = await this.db
      .select()
      .from(restaurants)
      .where(and(eq(restaurants.status, 'ACTIVE'), eq(restaurants.suspended, false), eq(restaurants.visibleOnApp, true), isNull(restaurants.archivedAt)))
      .orderBy(asc(restaurants.seq))
    return rows.filter((r) => Boolean(r.name))
  }

  async visibleOne(id: string): Promise<Restaurant> {
    const [r] = await this.db.select().from(restaurants).where(eq(restaurants.id, id))
    if (!r || r.status !== 'ACTIVE' || r.suspended || !r.visibleOnApp || r.archivedAt || !r.name) {
      throw apiError(404, 'ERR_RESTAURANT_NOT_FOUND', 'This restaurant is not available right now.')
    }
    return r
  }

  /** Bookable interest tables from today on, soonest first; for the given restaurants, or all. */
  async openTables(restaurantIds?: string[], untilYmd?: string): Promise<Table[]> {
    if (restaurantIds && restaurantIds.length === 0) return []
    const rows = await this.db
      .select()
      .from(interestTables)
      .where(and(inArray(interestTables.status, OPEN_TABLE_STATUSES), eq(interestTables.inviteOnly, false), ...(restaurantIds ? [inArray(interestTables.restaurantId, restaurantIds)] : [])))
    const from = karachiToday()
    return rows
      .filter((t) => t.startDate && t.startDate >= from && (!untilYmd || t.startDate <= untilYmd))
      .sort((a, b) => `${a.startDate}T${a.startTime ?? '00:00'}`.localeCompare(`${b.startDate}T${b.startTime ?? '00:00'}`))
  }

  /** Interest names each topic covers, for searching by interest. */
  private async topicInterests(): Promise<Map<string, string[]>> {
    const rows = await this.db.select({ id: topics.id, name: topics.name, interests: topics.interests }).from(topics)
    return new Map(rows.map((t) => [t.id, [t.name, ...t.interests.map((i) => i.name)]]))
  }

  private async priceFrom(tables: Table[]): Promise<Map<string, number | null>> {
    const ids = [...new Set(tables.flatMap((t) => t.comboIds))]
    const restIds = [...new Set(tables.map((t) => t.restaurantId))]
    const combos = ids.length ? await this.db.select().from(menuOptions).where(inArray(menuOptions.restaurantId, restIds)) : []
    const price = new Map(combos.map((c) => [`${c.restaurantId}/${c.comboId}`, c.pricePkr]))
    return new Map(
      tables.map((t) => {
        const prices = t.comboIds.map((id) => price.get(`${t.restaurantId}/${id}`)).filter((p): p is number => typeof p === 'number')
        return [t.id, prices.length ? Math.min(...prices) : null]
      }),
    )
  }

  tableCard(t: Table, priceFromPkr: number | null) {
    const seatsLeft = Math.max(0, (t.maxGuests ?? 0) - t.seatsBooked)
    return {
      id: t.id,
      name: t.name,
      topic: t.topic ? { id: t.topic.id, name: t.topic.name } : null,
      imageUrl: t.eventImageUrl ?? t.topic?.graphicUrl ?? null,
      date: t.startDate,
      time: t.startTime,
      durationMinutes: t.durationMinutes,
      maxGuests: t.maxGuests,
      seatsBooked: t.seatsBooked,
      seatsLeft,
      isFull: seatsLeft === 0,
      status: t.status,
      isConfirmed: t.status === 'CONFIRMED',
      proMinglerTable: t.prominglerEnabled,
      priceFromPkr,
    }
  }

  card(r: Restaurant, from: Point | null, next: ReturnType<DiscoveryService['tableCard']> | null, upcoming: number) {
    const located = r.latitude !== null && r.longitude !== null
    return {
      id: r.id,
      name: r.name!,
      cuisine: r.cuisine,
      area: r.areaDistrict,
      city: r.city,
      coverPhotoUrl: coverPhotoUrl(r),
      logoUrl: profilePhotoUrl(r),
      latitude: r.latitude,
      longitude: r.longitude,
      distanceKm: from && located ? round1(distanceKm(from, { lat: r.latitude!, lng: r.longitude! })) : null,
      // Verified reviews arrive with bookings in a later sprint; until then nothing is rated.
      rating: null as number | null,
      reviewCount: 0,
      upcomingTables: upcoming,
      nextTable: next,
    }
  }

  /**
   * Restaurants for the Home feed, Near By and Search. Filters: free text
   * (name, cuisine, area, description and the interests of its upcoming
   * tables), cuisine, amenities, a radius around the location.
   */
  async search(q: Record<string, string>) {
    const from = readPoint(q)
    const text = (q.q ?? '').trim().toLowerCase()
    if (text.length > 80) throw apiError(422, 'ERR_VALIDATION', 'Keep the search under 80 characters.', { fields: { q: 'Too long.' } })
    const cuisines = (q.cuisine ?? '').split(',').map((s) => s.trim().toLowerCase()).filter(Boolean)
    const amenityIds = (q.amenityIds ?? '').split(',').map((s) => s.trim()).filter(Boolean)
    const radiusKm = q.radiusKm !== undefined ? Number(q.radiusKm) : null
    if (radiusKm !== null && (!Number.isFinite(radiusKm) || radiusKm <= 0)) throw apiError(422, 'ERR_VALIDATION', 'Send a valid radius.', { fields: { radiusKm: 'Must be a positive number of kilometres.' } })
    const limit = Math.min(50, Math.max(1, Number.parseInt(q.limit ?? '20', 10) || 20))
    const offset = Math.max(0, Number.parseInt(q.offset ?? '0', 10) || 0)

    const list = await this.visible()
    const tables = await this.openTables(list.map((r) => r.id))
    const prices = await this.priceFrom(tables)
    const topicWords = text ? await this.topicInterests() : new Map<string, string[]>()
    const byRestaurant = new Map<string, Table[]>()
    for (const t of tables) byRestaurant.set(t.restaurantId, [...(byRestaurant.get(t.restaurantId) ?? []), t])

    const matchesText = (r: Restaurant) => {
      if (!text) return true
      const fields = [r.name, r.cuisine, r.areaDistrict, r.city, r.description]
      const tableWords = (byRestaurant.get(r.id) ?? []).flatMap((t) => [t.name, ...(t.topic ? (topicWords.get(t.topic.id) ?? [t.topic.name]) : [])])
      return [...fields, ...tableWords].some((f) => (f ?? '').toLowerCase().includes(text))
    }

    let rows = list
      .filter(matchesText)
      .filter((r) => !cuisines.length || cuisines.includes((r.cuisine ?? '').toLowerCase()))
      .filter((r) => amenityIds.every((a) => r.amenityIds.includes(a)))
      .map((r) => {
        const own = byRestaurant.get(r.id) ?? []
        return this.card(r, from, own[0] ? this.tableCard(own[0], prices.get(own[0].id) ?? null) : null, own.length)
      })
    if (from && radiusKm !== null) rows = rows.filter((c) => c.distanceKm !== null && c.distanceKm <= radiusKm)
    if (from) rows.sort((a, b) => (a.distanceKm ?? Infinity) - (b.distanceKm ?? Infinity))

    return { items: rows.slice(offset, offset + limit), total: rows.length, limit, offset, sortedBy: from ? 'distance' : 'newest' }
  }

  /** Restaurants inside the map's visible area (GM-13). */
  async inBounds(q: Record<string, string>) {
    const [north, south, east, west] = ['north', 'south', 'east', 'west'].map((k) => Number(q[k]))
    if (![north, south, east, west].every(Number.isFinite) || north! < south!) {
      throw apiError(422, 'ERR_VALIDATION', 'Send the map area as north, south, east and west.', { fields: { bounds: 'Invalid map area.' } })
    }
    const from = readPoint(q)
    // A map crossing the antimeridian has west > east.
    const inLng = (lng: number) => (west! <= east! ? lng >= west! && lng <= east! : lng >= west! || lng <= east!)
    const list = (await this.visible()).filter((r) => r.latitude !== null && r.longitude !== null && r.latitude <= north! && r.latitude >= south! && inLng(r.longitude))
    const tables = await this.openTables(list.map((r) => r.id))
    const prices = await this.priceFrom(tables)
    return {
      items: list.map((r) => {
        const own = tables.filter((t) => t.restaurantId === r.id)
        return this.card(r, from, own[0] ? this.tableCard(own[0], prices.get(own[0].id) ?? null) : null, own.length)
      }),
    }
  }

  /**
   * Interest tables for the Home feed (Happening Now, Curated for you, Near
   * Me): open tables from today on, each with its restaurant. Filters: a date
   * window (today, week, month), interests, free text, a radius.
   */
  async tables(q: Record<string, string>) {
    const from = readPoint(q)
    const when = q.when ?? 'all'
    if (!['today', 'week', 'month', 'all'].includes(when)) throw apiError(422, 'ERR_VALIDATION', 'Choose today, week or month.', { fields: { when: 'Invalid.' } })
    const interestIds = (q.interestIds ?? '').split(',').map((s) => s.trim()).filter(Boolean)
    const text = (q.q ?? '').trim().toLowerCase()
    const radiusKm = q.radiusKm !== undefined ? Number(q.radiusKm) : null
    if (radiusKm !== null && (!Number.isFinite(radiusKm) || radiusKm <= 0)) throw apiError(422, 'ERR_VALIDATION', 'Send a valid radius.', { fields: { radiusKm: 'Must be a positive number of kilometres.' } })
    const limit = Math.min(50, Math.max(1, Number.parseInt(q.limit ?? '20', 10) || 20))
    const offset = Math.max(0, Number.parseInt(q.offset ?? '0', 10) || 0)

    const today = karachiToday()
    const until = when === 'today' ? today : when === 'week' ? addDays(today, 6) : when === 'month' ? addDays(today, 29) : undefined
    const places = new Map((await this.visible()).map((r) => [r.id, r]))
    const tables = (await this.openTables([...places.keys()], until))
    const topicRows = await this.db.select({ id: topics.id, name: topics.name, interests: topics.interests }).from(topics)
    const topicById = new Map(topicRows.map((t) => [t.id, t]))
    const prices = await this.priceFrom(tables)

    let items = tables
      .map((t) => {
        const r = places.get(t.restaurantId)!
        const topic = t.topic ? topicById.get(t.topic.id) : undefined
        const interests = (topic?.interests ?? []).map((i) => ({ id: i.id, name: i.name }))
        const card = this.tableCard(t, prices.get(t.id) ?? null)
        const place = this.card(r, from, null, 0)
        return {
          ...card,
          imageUrl: card.imageUrl ?? place.coverPhotoUrl,
          interests,
          restaurant: { id: r.id, name: place.name, area: place.area, city: place.city, coverPhotoUrl: place.coverPhotoUrl, latitude: r.latitude, longitude: r.longitude },
          distanceKm: place.distanceKm,
        }
      })
      .filter((t) => !interestIds.length || t.interests.some((i) => interestIds.includes(i.id)))
      .filter((t) => !text || [t.name, t.topic?.name, t.restaurant.name, t.restaurant.area, ...t.interests.map((i) => i.name)].some((f) => (f ?? '').toLowerCase().includes(text)))
    if (from && radiusKm !== null) items = items.filter((t) => t.distanceKm !== null && t.distanceKm <= radiusKm)
    if (from && q.sort === 'distance') items.sort((a, b) => (a.distanceKm ?? Infinity) - (b.distanceKm ?? Infinity))
    return { items: items.slice(offset, offset + limit), total: items.length, limit, offset }
  }

  /** Opening hours per weekday: the union of the restaurant's bookable table areas. */
  private hours(tables: { availability: WeekAvailability; isHidden: boolean }[]) {
    return DAY_NAMES.map((day, i) => {
      const ranges = tables.filter((t) => !t.isHidden).flatMap((t) => t.availability[String(i)] ?? [])
      const sorted = ranges.sort((a, b) => a.start.localeCompare(b.start))
      const merged: { start: string; end: string }[] = []
      for (const r of sorted) {
        const last = merged[merged.length - 1]
        if (last && r.start <= last.end) last.end = r.end > last.end ? r.end : last.end
        else merged.push({ ...r })
      }
      return { day, open: merged.length > 0, ranges: merged }
    })
  }

  /** A restaurant's full profile for the detail page (GM-12). */
  async detail(id: string, q: Record<string, string>) {
    const r = await this.visibleOne(id)
    const from = readPoint(q)
    const [photos, amenityRows, venueTables, combos] = await Promise.all([
      this.db.select().from(restaurantMedia).where(and(eq(restaurantMedia.restaurantId, r.id), eq(restaurantMedia.kind, 'photo'))),
      r.amenityIds.length ? this.db.select().from(amenities).where(inArray(amenities.id, r.amenityIds)) : Promise.resolve([]),
      this.db.select().from(restaurantTables).where(eq(restaurantTables.restaurantId, r.id)),
      this.db.select().from(menuOptions).where(and(eq(menuOptions.restaurantId, r.id), eq(menuOptions.isHidden, false))).orderBy(asc(menuOptions.seq)),
    ])
    // The interest tables of the next 7 days (the detail page's "available slots").
    const tables = await this.openTables([r.id], addDays(karachiToday(), 7))
    const prices = await this.priceFrom(tables)
    const upcoming = tables.map((t) => this.tableCard(t, prices.get(t.id) ?? null))
    const coverKey = r.mainPhotoKey
    const gallery = photos
      .sort((a, b) => (a.sortOrder ?? a.position) - (b.sortOrder ?? b.position))
      .map((p) => ({ id: p.mediaId, url: cdnUrl(r.id, `${p.mediaId}.jpg`), isCover: coverKey === `photos/${p.mediaId}.jpg` }))
      .sort((a, b) => Number(b.isCover) - Number(a.isCover))

    return {
      ...this.card(r, from, upcoming[0] ?? null, upcoming.length),
      description: r.description,
      address: r.fullAddress,
      phone: r.restaurantPhone ? displayPhone(r.restaurantPhone) : null,
      website: r.website,
      houseRules: r.houseRules,
      dressCode: r.dressCode,
      servesAlcohol: r.servesAlcohol,
      photos: gallery,
      amenities: amenityRows.map((a) => ({ id: a.id, name: a.name, iconUrl: a.iconUrl })),
      openingHours: this.hours(venueTables),
      menu: {
        pdfUrl: menuPdfUrl(r),
        options: combos.map((c) => ({ id: c.comboId, name: c.name, pricePkr: c.pricePkr, courses: c.courses })),
      },
      ratingSummary: { average: null as number | null, total: 0, distribution: { '1': 0, '2': 0, '3': 0, '4': 0, '5': 0 } },
      reviews: [] as unknown[],
      tables: upcoming,
    }
  }
}
