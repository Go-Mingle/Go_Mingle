/**
 * OpenStreetMap's free place search and reverse lookup (Nominatim): no key, no
 * bill (GM-374). A pin set on the map also fills the address, area and city
 * (GM-375).
 */
const SEARCH_URL = 'https://nominatim.openstreetmap.org/search'
const REVERSE_URL = 'https://nominatim.openstreetmap.org/reverse'

/** The address fields of the Location & address card that a pin can fill. */
export interface PlaceAddress {
  fullAddress: string
  areaDistrict: string
  city: string
}

export interface PlaceResult {
  label: string
  latitude: number
  longitude: number
  address: PlaceAddress
}

/** Nominatim's answer for one place (`format=jsonv2`, `addressdetails=1`). */
interface NominatimPlace {
  display_name?: string
  name?: string
  lat?: string
  lon?: string
  address?: Record<string, string | undefined>
}

const first = (a: Record<string, string | undefined>, keys: string[]) =>
  keys.map((k) => a[k]?.trim()).find((v): v is string => !!v) ?? ''

/**
 * Turns Nominatim's address parts into the card's fields. Area is the
 * neighbourhood a Karachi diner would name (e.g. "DHA Phase 6", "Clifton");
 * the full address drops the country, postcode and province, which every
 * address in the app shares and nobody writes on a sign.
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
  return { fullAddress: parts.join(', '), areaDistrict, city }
}

const BASE_PARAMS = { format: 'jsonv2', addressdetails: '1', 'accept-language': 'en' }

/**
 * Looks a place up on OpenStreetMap (Nominatim), inside Pakistan. Only called
 * when the partner presses Search, which keeps well inside Nominatim's
 * one-request-a-second rule.
 */
export async function searchPlaces(query: string, fetcher: typeof fetch = fetch): Promise<PlaceResult[]> {
  const params = new URLSearchParams({ ...BASE_PARAMS, q: query, countrycodes: 'pk', limit: '5' })
  const res = await fetcher(`${SEARCH_URL}?${params.toString()}`, { headers: { Accept: 'application/json' } })
  if (!res.ok) throw new Error(`search ${res.status}`)
  const rows = (await res.json()) as NominatimPlace[]
  return rows
    .map((r) => ({ label: r.display_name ?? '', latitude: Number(r.lat), longitude: Number(r.lon), address: toPlaceAddress(r) }))
    .filter((r) => r.label && Number.isFinite(r.latitude) && Number.isFinite(r.longitude))
}

/** The address at a point, for a pin placed by clicking, dragging, "Use my location" or a pasted link. */
export async function reversePlace(latitude: number, longitude: number, fetcher: typeof fetch = fetch): Promise<PlaceAddress> {
  const params = new URLSearchParams({ ...BASE_PARAMS, lat: String(latitude), lon: String(longitude), zoom: '18' })
  const res = await fetcher(`${REVERSE_URL}?${params.toString()}`, { headers: { Accept: 'application/json' } })
  if (!res.ok) throw new Error(`reverse ${res.status}`)
  return toPlaceAddress((await res.json()) as NominatimPlace)
}
