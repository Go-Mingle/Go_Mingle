import { afterAll, beforeAll, describe, expect, it } from 'vitest'
import { call, startTestServer, type TestServer } from '../helpers/server'
import { amenities, interestTables, menuOptions, restaurantTables, restaurants, topics } from '../../src/db/schema'
import { distanceKm } from '../../src/mingler/discovery/discovery.service'

const M = '/mingler/api/v1'
/** Clifton, Karachi: where the Mingler stands in these tests. */
const HERE = { lat: 24.8138, lng: 67.0300 }
const ymd = (days: number) => new Date(Date.now() + 5 * 3_600_000 + days * 86_400_000).toISOString().slice(0, 10)
const week = (start: string, end: string) => Object.fromEntries([0, 1, 2, 3, 4, 5, 6].map((d) => [String(d), d === 1 ? [] : [{ start, end }]]))

/** Restaurant discovery in the Mingler app (GM-9 to GM-13). */
describe('Mingler app discovery', () => {
  let s: TestServer
  let amenityId = ''

  async function restaurant(id: string, values: Partial<typeof restaurants.$inferInsert>) {
    await s.database.db.insert(restaurants).values({
      id,
      createdAt: new Date().toISOString(),
      status: 'ACTIVE',
      visibleOnApp: true,
      city: 'Karachi',
      ...values,
    })
  }

  beforeAll(async () => {
    s = await startTestServer()
    const [a] = await s.database.db.select().from(amenities).limit(1)
    amenityId = a?.id ?? ''
    const db = s.database.db
    await restaurant('r-near', { name: 'Kolachi', cuisine: 'Pakistani', areaDistrict: 'Do Darya', latitude: 24.7835, longitude: 67.0640, description: 'Seafood by the sea', amenityIds: amenityId ? [amenityId] : [], fullAddress: 'Do Darya, DHA Phase 8', restaurantPhone: '+922135252500' })
    await restaurant('r-closest', { name: 'Xander’s', cuisine: 'Italian', areaDistrict: 'Clifton', latitude: 24.8150, longitude: 67.0310 })
    await restaurant('r-far', { name: 'Lal Qila', cuisine: 'Pakistani', areaDistrict: 'Shahrah-e-Faisal', latitude: 24.8790, longitude: 67.1590 })
    // Not shown: hidden by the partner, suspended, waiting for approval.
    await restaurant('r-hidden', { name: 'Hidden Café', cuisine: 'Thai', latitude: 24.81, longitude: 67.03, visibleOnApp: false })
    await restaurant('r-suspended', { name: 'Closed Grill', cuisine: 'Thai', latitude: 24.81, longitude: 67.03, suspended: true })
    await restaurant('r-pending', { name: 'New Place', cuisine: 'Thai', latitude: 24.81, longitude: 67.03, status: 'PENDING' })

    await db.insert(restaurantTables).values([
      { restaurantId: 'r-near', tableId: 't-1', name: 'Terrace', availability: week('19:00', '23:00') },
      { restaurantId: 'r-near', tableId: 't-2', name: 'Hall', availability: week('12:00', '20:00') },
    ])
    await db.insert(menuOptions).values([
      { restaurantId: 'r-near', comboId: 'c-1', name: 'Seafood platter', pricePkr: 4500, courses: [{ course: 'Main', choose: 1, options: ['Prawns', 'Fish'] }] },
      { restaurantId: 'r-near', comboId: 'c-2', name: 'BBQ set', pricePkr: 3200, courses: [] },
    ])
    await db.insert(topics).values({ id: 'tp-1', name: 'Entrepreneurship', interests: [{ id: 'int-biz', name: 'Business', groupName: null, createdAt: '', updatedAt: null }], createdAt: new Date().toISOString() })
    const table = (id: string, values: Partial<typeof interestTables.$inferInsert>) =>
      db.insert(interestTables).values({ id, restaurantId: 'r-near', timeLeft: '', status: 'PENDING', created: new Date().toISOString(), maxGuests: 6, startTime: '20:00', durationMinutes: 120, comboIds: ['c-1', 'c-2'], ...values })
    await table('it-soon', { name: 'Startup Mixer', topic: { id: 'tp-1', name: 'Entrepreneurship', graphicUrl: null }, startDate: ymd(2), seatsBooked: 4 })
    await table('it-later', { name: 'Book Club Dinner', startDate: ymd(20) })
    await table('it-invite', { name: 'Private', startDate: ymd(1), inviteOnly: true })
    await table('it-past', { name: 'Old', startDate: ymd(-3) })
    await table('it-cancelled', { name: 'Cancelled', startDate: ymd(3), status: 'CANCELLED' })
  })
  afterAll(async () => {
    await s?.close()
  })

  it('lists only live, visible restaurants, nearest first, with distance in km', async () => {
    const r = await call(s.base, 'GET', `${M}/restaurants?lat=${HERE.lat}&lng=${HERE.lng}`)
    expect(r.status).toBe(200)
    const items = r.json.data.items
    expect(items.map((i: { id: string }) => i.id)).toEqual(['r-closest', 'r-near', 'r-far'])
    expect(r.json.data).toMatchObject({ total: 3, sortedBy: 'distance' })
    expect(items[1].distanceKm).toBeCloseTo(distanceKm(HERE, { lat: 24.7835, lng: 67.064 }), 1)
    expect(items[1]).toMatchObject({ name: 'Kolachi', cuisine: 'Pakistani', area: 'Do Darya', rating: null, reviewCount: 0, upcomingTables: 2 })
    // The next public table, its seats and the cheapest menu option.
    expect(items[1].nextTable).toMatchObject({ id: 'it-soon', seatsLeft: 2, isFull: false, priceFromPkr: 3200, topic: { name: 'Entrepreneurship' } })
  })

  it('works for guests without a location, filters by radius, cuisine and amenity, and pages', async () => {
    const all = await call(s.base, 'GET', `${M}/restaurants`)
    expect(all.json.data.items.every((i: { distanceKm: unknown }) => i.distanceKm === null)).toBe(true)
    const near = await call(s.base, 'GET', `${M}/restaurants?lat=${HERE.lat}&lng=${HERE.lng}&radiusKm=6`)
    expect(near.json.data.items.map((i: { id: string }) => i.id)).toEqual(['r-closest', 'r-near'])
    const pak = await call(s.base, 'GET', `${M}/restaurants?cuisine=pakistani`)
    expect(pak.json.data.items.map((i: { id: string }) => i.id).sort()).toEqual(['r-far', 'r-near'])
    if (amenityId) {
      const withAmenity = await call(s.base, 'GET', `${M}/restaurants?amenityIds=${amenityId}`)
      expect(withAmenity.json.data.items.map((i: { id: string }) => i.id)).toEqual(['r-near'])
    }
    const page = await call(s.base, 'GET', `${M}/restaurants?lat=${HERE.lat}&lng=${HERE.lng}&limit=1&offset=1`)
    expect(page.json.data.items.map((i: { id: string }) => i.id)).toEqual(['r-near'])
    expect((await call(s.base, 'GET', `${M}/restaurants?lat=500&lng=1`)).status).toBe(422)
  })

  it('searches names, cuisines, areas and the interests of upcoming tables', async () => {
    const ids = async (q: string) => (await call(s.base, 'GET', `${M}/restaurants?q=${encodeURIComponent(q)}`)).json.data.items.map((i: { id: string }) => i.id).sort()
    expect(await ids('kola')).toEqual(['r-near'])
    expect(await ids('ITALIAN')).toEqual(['r-closest'])
    expect(await ids('clifton')).toEqual(['r-closest'])
    expect(await ids('entrepreneur')).toEqual(['r-near'])
    expect(await ids('startup')).toEqual(['r-near'])
    expect(await ids('closed grill')).toEqual([])
  })

  it('returns the pins inside the map area', async () => {
    const r = await call(s.base, 'GET', `${M}/restaurants/map?north=24.83&south=24.77&east=67.07&west=67.00`)
    expect(r.status).toBe(200)
    expect(r.json.data.items.map((i: { id: string }) => i.id).sort()).toEqual(['r-closest', 'r-near'])
    expect((await call(s.base, 'GET', `${M}/restaurants/map?north=1&south=2&east=3&west=4`)).status).toBe(422)
  })

  it('shows a restaurant in detail: hours, menu, amenities and next 7 days of tables', async () => {
    const r = await call(s.base, 'GET', `${M}/restaurants/r-near?lat=${HERE.lat}&lng=${HERE.lng}`)
    expect(r.status, JSON.stringify(r.json)).toBe(200)
    const d = r.json.data
    expect(d).toMatchObject({ name: 'Kolachi', address: 'Do Darya, DHA Phase 8', phone: '+92 21 3525 2500', description: 'Seafood by the sea' })
    expect(d.distanceKm).toBeGreaterThan(0)
    expect(d.tables.map((t: { id: string }) => t.id)).toEqual(['it-soon'])
    expect(d.menu.options.map((o: { name: string }) => o.name)).toEqual(['Seafood platter', 'BBQ set'])
    expect(d.openingHours[0]).toEqual({ day: 'Sunday', open: true, ranges: [{ start: '12:00', end: '23:00' }] })
    expect(d.openingHours[1]).toEqual({ day: 'Monday', open: false, ranges: [] })
    if (amenityId) expect(d.amenities.map((a: { id: string }) => a.id)).toEqual([amenityId])
    expect(d.ratingSummary.total).toBe(0)

    for (const id of ['r-hidden', 'r-suspended', 'r-pending', 'nope']) {
      const missing = await call(s.base, 'GET', `${M}/restaurants/${id}`)
      expect(missing.status, id).toBe(404)
      expect(missing.json.error.code).toBe('ERR_RESTAURANT_NOT_FOUND')
    }
  })
  it('feeds the Home tabs with interest tables: by date window, interest, text and distance', async () => {
    const ids = async (qs: string) => (await call(s.base, 'GET', `${M}/tables?${qs}`)).json.data.items.map((i: { id: string }) => i.id)
    expect(await ids('')).toEqual(['it-soon', 'it-later'])
    expect(await ids('when=week')).toEqual(['it-soon'])
    expect(await ids('when=today')).toEqual([])
    expect(await ids('interestIds=int-biz')).toEqual(['it-soon'])
    expect(await ids('q=book')).toEqual(['it-later'])
    expect(await ids(`lat=${HERE.lat}&lng=${HERE.lng}&radiusKm=1`)).toEqual([])
    const r = await call(s.base, 'GET', `${M}/tables?lat=${HERE.lat}&lng=${HERE.lng}&sort=distance`)
    expect(r.json.data.items[0]).toMatchObject({ id: 'it-soon', restaurant: { id: 'r-near', name: 'Kolachi', area: 'Do Darya' }, interests: [{ id: 'int-biz', name: 'Business' }], seatsLeft: 2 })
    expect(r.json.data.items[0].distanceKm).toBeGreaterThan(4)
    expect((await call(s.base, 'GET', `${M}/tables?when=year`)).status).toBe(422)
  })
})
