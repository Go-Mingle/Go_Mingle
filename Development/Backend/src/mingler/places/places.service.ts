import { Injectable } from '@nestjs/common'
import { apiError } from '../../common/errors'

/** The parts of an address the app shows or fills (GM-375). */
export interface PlaceAddress {
  /** "Phase 8, Karachi": the short name for where someone is. */
  label: string
  fullAddress: string
  areaDistrict: string
  city: string
}

interface NominatimPlace {
  display_name?: string
  address?: Record<string, string | undefined>
}

const REVERSE_URL = 'https://nominatim.openstreetmap.org/reverse'
/** Nominatim asks every app to name itself. */
const USER_AGENT = 'GoMingle/1.0 (+https://gomingle-api.vercel.app)'
const CACHE_LIMIT = 500

const first = (a: Record<string, string | undefined>, keys: string[]) =>
  keys.map((k) => a[k]?.trim()).find((v): v is string => !!v) ?? ''

/**
 * Nominatim's address parts as the app's fields. Area is the neighbourhood a
 * Karachi diner would name ("Phase 8", "Clifton"); the full address drops the
 * country, postcode and province. Kept in step with the Partner Portal's copy.
 */
export function toPlaceAddress(place: NominatimPlace): PlaceAddress {
  const a = place.address ?? {}
  const city = first(a, ['city', 'town', 'village', 'municipality', 'state_district', 'county']).replace(/\s+(Division|District)$/i, '')
  const areaDistrict = first(a, ['suburb', 'neighbourhood', 'quarter', 'city_district', 'residential', 'hamlet', 'district'])
  const dropped = new Set(
    [a.country, a.postcode, a.state, a.state_district, a.country_code, a.ISO3166_2_lvl4]
      .filter((v): v is string => !!v)
      .map((v) => v.trim().toLowerCase()),
  )
  const seen = new Set<string>()
  const parts = (place.display_name ?? '')
    .split(',')
    .map((p) => p.trim())
    .filter((p) => {
      const key = p.toLowerCase()
      if (!p || dropped.has(key) || /^\d{4,6}$/.test(p) || /\s(Division|District)$/i.test(p) || seen.has(key)) return false
      seen.add(key)
      return true
    })
  const fullAddress = parts.join(', ')
  const label = [areaDistrict, city].filter(Boolean).join(', ') || fullAddress
  return { label, fullAddress, areaDistrict, city }
}

/**
 * Where a point is, from OpenStreetMap (free, no key). Answers are cached per
 * ~10 m so a Mingler opening Home again does not ask twice.
 */
@Injectable()
export class PlacesService {
  /** Replaced in tests. */
  fetcher: typeof fetch = (input, init) => fetch(input, init)
  private readonly cache = new Map<string, PlaceAddress>()

  async reverse(latRaw: unknown, lngRaw: unknown): Promise<PlaceAddress> {
    const lat = Number(latRaw)
    const lng = Number(lngRaw)
    if (!Number.isFinite(lat) || !Number.isFinite(lng) || Math.abs(lat) > 90 || Math.abs(lng) > 180 || latRaw === '' || lngRaw === '') {
      throw apiError(422, 'ERR_VALIDATION', 'Give a valid latitude and longitude.')
    }
    const key = `${lat.toFixed(4)},${lng.toFixed(4)}`
    const cached = this.cache.get(key)
    if (cached) return cached

    const params = new URLSearchParams({ format: 'jsonv2', addressdetails: '1', 'accept-language': 'en', zoom: '18', lat: String(lat), lon: String(lng) })
    let place: NominatimPlace
    try {
      const res = await this.fetcher(`${REVERSE_URL}?${params.toString()}`, { headers: { Accept: 'application/json', 'User-Agent': USER_AGENT } })
      if (!res.ok) throw new Error(String(res.status))
      place = (await res.json()) as NominatimPlace
    } catch {
      throw apiError(503, 'PLACE_LOOKUP_UNAVAILABLE', "Couldn't find the address for this spot right now.")
    }
    const address = toPlaceAddress(place)
    if (this.cache.size >= CACHE_LIMIT) this.cache.delete(this.cache.keys().next().value as string)
    this.cache.set(key, address)
    return address
  }
}
