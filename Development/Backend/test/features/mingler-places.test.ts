import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest'
import { PlacesService, toPlaceAddress } from '../../src/mingler/places/places.service'
import { call, startTestServer, type TestServer } from '../helpers/server'

const M = '/mingler/api/v1'

const DO_DARYA = {
  display_name: 'Kolachi, Do Darya, Phase 8, DHA, Karachi, Karachi Division, Sindh, 75500, Pakistan',
  address: { amenity: 'Kolachi', road: 'Do Darya', suburb: 'Phase 8', city: 'Karachi', state_district: 'Karachi Division', state: 'Sindh', postcode: '75500', country: 'Pakistan', country_code: 'pk' },
}

/** GM-375: the address at a point, for Home and the profile. */
describe('Mingler app: places', () => {
  let s: TestServer
  let places: PlacesService
  const fetcher = vi.fn<typeof fetch>()

  beforeAll(async () => {
    s = await startTestServer()
    places = s.app.get(PlacesService)
    places.fetcher = fetcher
  })
  afterAll(async () => {
    await s?.close()
  })

  it('names the area and city at a point, and asks OpenStreetMap only once for it', async () => {
    fetcher.mockResolvedValueOnce(Response.json(DO_DARYA))
    const r = await call(s.base, 'GET', `${M}/places/reverse?lat=24.7856&lng=67.0621`)
    expect(r.status, JSON.stringify(r.json)).toBe(200)
    expect(r.json.data).toEqual({ label: 'Phase 8, Karachi', fullAddress: 'Kolachi, Do Darya, Phase 8, DHA, Karachi', areaDistrict: 'Phase 8', city: 'Karachi' })
    const [url, init] = fetcher.mock.calls[0]
    expect(String(url)).toContain('/reverse?')
    expect(String(url)).toContain('lat=24.7856')
    expect((init?.headers as Record<string, string>)['User-Agent']).toMatch(/^GoMingle/)

    const again = await call(s.base, 'GET', `${M}/places/reverse?lat=24.78561&lng=67.06209`)
    expect(again.json.data.label).toBe('Phase 8, Karachi')
    expect(fetcher).toHaveBeenCalledTimes(1)
  })

  it('refuses a bad point and says when OpenStreetMap is unavailable', async () => {
    expect((await call(s.base, 'GET', `${M}/places/reverse?lat=abc&lng=67`)).status).toBe(422)
    expect((await call(s.base, 'GET', `${M}/places/reverse?lat=95&lng=67`)).status).toBe(422)
    fetcher.mockResolvedValueOnce(new Response(null, { status: 429 }))
    const r = await call(s.base, 'GET', `${M}/places/reverse?lat=24.9&lng=67.1`)
    expect(r.status).toBe(503)
    expect(r.json.error.code).toBe('PLACE_LOOKUP_UNAVAILABLE')
  })

  it('falls back to a town or the full address when parts are missing', () => {
    expect(toPlaceAddress({ display_name: 'Main Bazaar, Hyderabad', address: { neighbourhood: 'Saddar', town: 'Hyderabad' } })).toMatchObject({ label: 'Saddar, Hyderabad' })
    expect(toPlaceAddress({ display_name: 'Highway, Pakistan', address: { country: 'Pakistan' } })).toEqual({ label: 'Highway', fullAddress: 'Highway', areaDistrict: '', city: '' })
  })
})
