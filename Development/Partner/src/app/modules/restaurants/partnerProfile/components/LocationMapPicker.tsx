import { useCallback, useEffect, useRef, useState, type FormEvent } from 'react'
import L from 'leaflet'
import 'leaflet/dist/leaflet.css'
import { Button } from 'antd'
import { Crosshair, MagnifyingGlass } from '@phosphor-icons/react'
import { useTranslation } from 'react-i18next'
import { MapLinkInput } from './MapLinkInput'
import { reversePlace, searchPlaces, type PlaceAddress, type PlaceResult } from '../placeSearch'

/** Karachi: a sensible opening view for a restaurant with no pin yet. */
const FALLBACK_CENTER: L.LatLngTuple = [24.8607, 67.0011]
const PINNED_ZOOM = 16
const UNPINNED_ZOOM = 11

/** OpenStreetMap's free tiles and place search: no key, no bill (GM-374). */
const TILE_URL = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'
const ATTRIBUTION = '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
/** The pin, drawn in CSS (`.gm-map-pin__dot` in styles/index.css) so no marker image has to be bundled. */
const PIN = L.divIcon({
  className: 'gm-map-pin',
  html: '<span class="gm-map-pin__dot"></span>',
  iconSize: [22, 22],
  iconAnchor: [11, 22],
})

interface LocationMapPickerProps {
  /** Held as strings to match `LocationForm`; empty means "no pin yet". */
  latitude: string
  longitude: string
  onChange: (latitude: string, longitude: string) => void
  /**
   * The address at the pin, whenever the partner moves it (search, click,
   * drag, "Use my location" or a pasted link), to fill the card's address,
   * area and city (GM-375).
   */
  onAddress?: (address: PlaceAddress) => void
  /** Surfaced only when the server rejects the pair. */
  error?: string
}

/** Wait this long after a click or drag before asking for the address. */
const LOOKUP_DELAY_MS = 400

/**
 * The restaurant's position for the Location & Address card, on OpenStreetMap.
 *
 * The pin is set by clicking the map, dragging the pin, searching for a place,
 * using the browser's location, or pasting a link. Whichever way, the map link
 * below fills itself in, and both coordinates always move together, so the
 * "one coordinate without the other" case the server guards stays unreachable.
 */
export function LocationMapPicker({ latitude, longitude, onChange, onAddress, error }: LocationMapPickerProps) {
  const { t } = useTranslation('restaurants')
  const mapNode = useRef<HTMLDivElement>(null)
  const map = useRef<L.Map | null>(null)
  const marker = useRef<L.Marker | null>(null)
  const [query, setQuery] = useState('')
  const [results, setResults] = useState<PlaceResult[] | null>(null)
  const [searching, setSearching] = useState(false)
  const [notice, setNotice] = useState<string | null>(null)
  const [locating, setLocating] = useState(false)
  const [lookingUp, setLookingUp] = useState(false)

  // Read through a ref so the map can be built once and keep its own state.
  const onChangeRef = useRef(onChange)
  const onAddressRef = useRef(onAddress)
  useEffect(() => {
    onChangeRef.current = onChange
    onAddressRef.current = onAddress
  }, [onChange, onAddress])
  // Only the newest pin's address is used; an older lookup that answers late is dropped.
  const lookupSeq = useRef(0)
  const lookupTimer = useRef<ReturnType<typeof setTimeout> | null>(null)
  const initial = useRef({ latitude, longitude })

  const publish = useCallback((lat: number, lng: number) => {
    onChangeRef.current(lat.toFixed(6), lng.toFixed(6))
  }, [])

  /** Hands the address at the pin to the form: straight away when known, else from a lookup. */
  const fillAddress = useCallback(
    (lat: number, lng: number, known?: PlaceAddress) => {
      if (!onAddressRef.current) return
      const seq = ++lookupSeq.current
      if (lookupTimer.current) clearTimeout(lookupTimer.current)
      if (known) {
        setLookingUp(false)
        onAddressRef.current(known)
        setNotice(t('profile.form.mapAddressFilled'))
        return
      }
      setLookingUp(true)
      lookupTimer.current = setTimeout(() => {
        reversePlace(lat, lng)
          .then((address) => {
            if (seq !== lookupSeq.current) return
            onAddressRef.current?.(address)
            setNotice(t('profile.form.mapAddressFilled'))
          })
          .catch(() => {
            if (seq === lookupSeq.current) setNotice(t('profile.form.mapAddressFailed'))
          })
          .finally(() => {
            if (seq === lookupSeq.current) setLookingUp(false)
          })
      }, LOOKUP_DELAY_MS)
    },
    [t],
  )

  useEffect(
    () => () => {
      if (lookupTimer.current) clearTimeout(lookupTimer.current)
    },
    [],
  )

  /** Moves (or first places) the pin and tells the form. */
  const placePin = useCallback(
    (lat: number, lng: number, { recenter = true, notify = true, lookup = notify, address }: { recenter?: boolean; notify?: boolean; lookup?: boolean; address?: PlaceAddress } = {}) => {
      const m = map.current
      if (!m) return
      if (!marker.current) {
        marker.current = L.marker([lat, lng], { draggable: true, icon: PIN, keyboard: true, title: t('profile.form.mapLabel') }).addTo(m)
        marker.current.on('dragend', () => {
          const p = marker.current?.getLatLng()
          if (!p) return
          publish(p.lat, p.lng)
          fillAddress(p.lat, p.lng)
        })
      } else {
        marker.current.setLatLng([lat, lng])
      }
      if (recenter) m.setView([lat, lng], Math.max(m.getZoom(), PINNED_ZOOM))
      if (notify) publish(lat, lng)
      if (lookup) fillAddress(lat, lng, address)
    },
    [publish, fillAddress, t],
  )

  useEffect(() => {
    if (!mapNode.current || map.current) return
    const { latitude: lat0, longitude: lng0 } = initial.current
    const pinned = lat0.trim() !== '' && lng0.trim() !== ''
    const m = L.map(mapNode.current, {
      center: pinned ? [Number(lat0), Number(lng0)] : FALLBACK_CENTER,
      zoom: pinned ? PINNED_ZOOM : UNPINNED_ZOOM,
      scrollWheelZoom: false,
    })
    L.tileLayer(TILE_URL, { attribution: ATTRIBUTION, maxZoom: 19 }).addTo(m)
    m.on('click', (event: L.LeafletMouseEvent) => placePin(event.latlng.lat, event.latlng.lng, { recenter: false }))
    map.current = m
    if (pinned) placePin(Number(lat0), Number(lng0), { notify: false, lookup: false })
    return () => {
      m.remove()
      map.current = null
      marker.current = null
    }
    // Built once; the pin is moved by the effect below.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  // The coordinates changed from outside the map (a pasted link): follow them,
  // and fill the address for the new spot.
  useEffect(() => {
    if (latitude.trim() === '' || longitude.trim() === '') return
    const lat = Number(latitude)
    const lng = Number(longitude)
    const at = marker.current?.getLatLng()
    if (at && Math.abs(at.lat - lat) < 1e-6 && Math.abs(at.lng - lng) < 1e-6) return
    placePin(lat, lng, { notify: false, lookup: true })
  }, [latitude, longitude, placePin])

  const search = async (event?: FormEvent) => {
    event?.preventDefault()
    const q = query.trim()
    if (!q || searching) return
    setSearching(true)
    setNotice(null)
    try {
      const found = await searchPlaces(q)
      setResults(found)
      if (!found.length) setNotice(t('profile.form.mapNoResults'))
    } catch {
      setResults(null)
      setNotice(t('profile.form.mapSearchFailed'))
    } finally {
      setSearching(false)
    }
  }

  const choose = (place: PlaceResult) => {
    setResults(null)
    setQuery(place.label.split(',')[0] ?? place.label)
    placePin(place.latitude, place.longitude, { address: place.address })
  }

  const useMyLocation = () => {
    if (!navigator.geolocation) {
      setNotice(t('profile.form.mapLocationDenied'))
      return
    }
    setLocating(true)
    setNotice(null)
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        setLocating(false)
        placePin(pos.coords.latitude, pos.coords.longitude)
      },
      () => {
        setLocating(false)
        setNotice(t('profile.form.mapLocationDenied'))
      },
      { enableHighAccuracy: true, timeout: 10000 },
    )
  }

  return (
    // One tinted, bordered panel holding search, map and link, so they read as one control.
    <div className="rounded-[var(--radius-lg)] border border-[var(--color-border)] bg-[var(--color-page)] p-[14px]">
      <form role="search" onSubmit={search} className="mb-3 flex flex-wrap gap-2">
        <label className="sr-only" htmlFor="location-map-search">
          {t('profile.form.mapSearch')}
        </label>
        <input
          id="location-map-search"
          type="search"
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          placeholder={t('profile.form.mapSearchPlaceholder')}
          className="h-10 min-w-0 flex-1 rounded-[var(--radius-md)] border border-[var(--color-border)] bg-[var(--color-card)] px-3 text-[14px] text-[var(--color-text)] outline-none focus:border-[var(--color-accent)]"
        />
        <Button htmlType="submit" size="large" icon={<MagnifyingGlass size={16} />} loading={searching}>
          {searching ? t('profile.form.mapSearching') : t('profile.form.mapSearchButton')}
        </Button>
        <Button size="large" icon={<Crosshair size={16} />} loading={locating} onClick={useMyLocation}>
          {locating ? t('profile.form.mapLocating') : t('profile.form.mapMyLocation')}
        </Button>
      </form>

      {results && results.length > 0 && (
        <ul
          aria-label={t('profile.form.mapSearch')}
          className="mb-3 overflow-hidden rounded-[var(--radius-md)] border border-[var(--color-border)] bg-[var(--color-card)]"
        >
          {results.map((place) => (
            <li key={`${place.latitude},${place.longitude}`}>
              <button
                type="button"
                onClick={() => choose(place)}
                className="w-full px-3 py-2 text-left text-[13px] text-[var(--color-text)] hover:bg-[var(--color-page)] focus:bg-[var(--color-page)] focus:outline-none"
              >
                {place.label}
              </button>
            </li>
          ))}
        </ul>
      )}
      {(lookingUp || notice) && (
        <p role="status" className="mb-2 text-[12px] text-[var(--color-text-secondary)]">
          {lookingUp ? t('profile.form.mapLookingUp') : notice}
        </p>
      )}

      <div
        ref={mapNode}
        data-testid="location-map"
        aria-label={t('profile.form.mapLabel')}
        role="application"
        className="relative z-0 h-[280px] w-full overflow-hidden rounded-[var(--radius-md)] border border-[var(--color-border)] bg-[var(--color-page)]"
      />
      <p className="mt-1.5 text-[12px] text-[var(--color-text-subtle)]">{t('profile.form.mapHint')}</p>

      <div className="mt-3">
        <MapLinkInput latitude={latitude} longitude={longitude} onChange={onChange} error={error} />
      </div>
    </div>
  )
}
