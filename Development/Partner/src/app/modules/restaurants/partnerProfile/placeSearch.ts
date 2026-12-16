/** OpenStreetMap's free place search (Nominatim): no key, no bill (GM-374). */
const SEARCH_URL = 'https://nominatim.openstreetmap.org/search'

export interface PlaceResult {
  label: string
  latitude: number
  longitude: number
}

/**
 * Looks a place up on OpenStreetMap (Nominatim), inside Pakistan. Only called
 * when the partner presses Search, which keeps well inside Nominatim's
 * one-request-a-second rule.
 */
export async function searchPlaces(query: string, fetcher: typeof fetch = fetch): Promise<PlaceResult[]> {
  const params = new URLSearchParams({ q: query, format: 'jsonv2', countrycodes: 'pk', limit: '5', 'accept-language': 'en' })
  const res = await fetcher(`${SEARCH_URL}?${params.toString()}`, { headers: { Accept: 'application/json' } })
  if (!res.ok) throw new Error(`search ${res.status}`)
  const rows = (await res.json()) as { display_name?: string; lat?: string; lon?: string }[]
  return rows
    .map((r) => ({ label: r.display_name ?? '', latitude: Number(r.lat), longitude: Number(r.lon) }))
    .filter((r) => r.label && Number.isFinite(r.latitude) && Number.isFinite(r.longitude))
}
