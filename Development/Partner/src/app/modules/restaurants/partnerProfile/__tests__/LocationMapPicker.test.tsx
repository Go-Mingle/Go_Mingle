import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { act, fireEvent, screen, waitFor } from '@testing-library/react'
import { http, HttpResponse } from 'msw'
import { server } from '../../../../../mocks/server'
import { renderWithProviders } from '../../../../../test-utils/renderWithProviders'
import { LocationMapPicker } from '../components/LocationMapPicker'
import { searchPlaces } from '../placeSearch'
import { buildMapLink } from '../mapLink'

/**
 * Leaflet needs a laid-out page to draw tiles, which jsdom does not have, so a
 * small stand-in records what the picker asks of the map and lets a test fire
 * the map's events.
 */
type Handler = (event?: unknown) => void
const h = vi.hoisted(() => {
  const state = {
    mapOptions: null as null | { center: unknown; zoom: number },
    mapHandlers: {} as Record<string, (event?: unknown) => void>,
    markers: [] as { at: { lat: number; lng: number }; handlers: Record<string, () => void> }[],
    setView: vi.fn(),
    remove: vi.fn(),
    zoom: 11,
  }
  return { state }
})

vi.mock('leaflet', () => {
  const { state } = h
  const L = {
    map: (_node: unknown, options: { center: unknown; zoom: number }) => {
      state.mapOptions = options
      state.zoom = options.zoom
      return {
        on: (event: string, cb: Handler) => {
          state.mapHandlers[event] = cb
        },
        setView: (...args: unknown[]) => {
          state.setView(...args)
        },
        getZoom: () => state.zoom,
        remove: state.remove,
      }
    },
    tileLayer: () => ({ addTo: () => undefined }),
    divIcon: () => ({}),
    marker: ([lat, lng]: [number, number]) => {
      const m = { at: { lat, lng }, handlers: {} as Record<string, () => void> }
      state.markers.push(m)
      const api = {
        addTo: () => api,
        on: (event: string, cb: () => void) => {
          m.handlers[event] = cb
        },
        getLatLng: () => m.at,
        setLatLng: ([la, ln]: [number, number]) => {
          m.at = { lat: la, lng: ln }
        },
      }
      return api
    },
  }
  return { default: L }
})
vi.mock('leaflet/dist/leaflet.css', () => ({}))

const SEARCH = 'https://nominatim.openstreetmap.org/search'
const REVERSE = 'https://nominatim.openstreetmap.org/reverse'

const DO_DARYA = {
  display_name: 'Kolachi, Do Darya, Phase 8, DHA, Karachi, Karachi Division, Sindh, 75500, Pakistan',
  address: { amenity: 'Kolachi', road: 'Do Darya', suburb: 'Phase 8', city: 'Karachi', state_district: 'Karachi Division', state: 'Sindh', postcode: '75500', country: 'Pakistan', country_code: 'pk' },
}

function renderPicker(over: { latitude?: string; longitude?: string; error?: string } = {}) {
  const onChange = vi.fn()
  const onAddress = vi.fn()
  const view = renderWithProviders(
    <LocationMapPicker latitude={over.latitude ?? ''} longitude={over.longitude ?? ''} error={over.error} onChange={onChange} onAddress={onAddress} />,
  )
  return { onChange, onAddress, ...view }
}

beforeEach(() => {
  h.state.mapOptions = null
  h.state.mapHandlers = {}
  h.state.markers = []
  h.state.zoom = 11
})

afterEach(() => {
  vi.clearAllMocks()
})

describe('LocationMapPicker (OpenStreetMap)', () => {
  it('opens on Karachi with no pin when the profile has no location', () => {
    renderPicker()
    expect(screen.getByTestId('location-map')).toBeInTheDocument()
    expect(h.state.mapOptions).toMatchObject({ center: [24.8607, 67.0011], zoom: 11 })
    expect(h.state.markers).toHaveLength(0)
    expect(screen.getByLabelText<HTMLInputElement>('Map link').value).toBe('')
  })

  it('opens on the saved pin and shows its link, without reporting a change', () => {
    const { onChange } = renderPicker({ latitude: '24.9214', longitude: '67.0937' })
    expect(h.state.mapOptions).toMatchObject({ center: [24.9214, 67.0937], zoom: 16 })
    expect(h.state.markers).toHaveLength(1)
    expect(screen.getByLabelText<HTMLInputElement>('Map link').value).toBe(buildMapLink(24.9214, 67.0937))
    expect(onChange).not.toHaveBeenCalled()
  })

  it('places the pin where the map is clicked and reports both coordinates', () => {
    const { onChange } = renderPicker()
    act(() => h.state.mapHandlers.click({ latlng: { lat: 24.81, lng: 67.03 } }))
    expect(h.state.markers).toHaveLength(1)
    expect(onChange).toHaveBeenCalledWith('24.810000', '67.030000')
  })

  it('reports the new position when the pin is dragged', () => {
    const { onChange } = renderPicker({ latitude: '24.9214', longitude: '67.0937' })
    const pin = h.state.markers[0]
    pin.at = { lat: 24.95, lng: 67.1 }
    act(() => pin.handlers.dragend())
    expect(onChange).toHaveBeenCalledWith('24.950000', '67.100000')
  })

  it('moves the pin to a pasted link', () => {
    const { onChange, rerender } = renderPicker({ latitude: '24.9214', longitude: '67.0937' })
    fireEvent.change(screen.getByLabelText('Map link'), { target: { value: '24.8, 67.05' } })
    expect(onChange).toHaveBeenCalledWith('24.800000', '67.050000')
    rerender(<LocationMapPicker latitude="24.800000" longitude="67.050000" onChange={onChange} />)
    expect(h.state.markers[0].at).toEqual({ lat: 24.8, lng: 67.05 })
    expect(h.state.setView).toHaveBeenLastCalledWith([24.8, 67.05], 16)
  })

  it('searches OpenStreetMap and moves the pin to the chosen place', async () => {
    let asked = ''
    server.use(
      http.get(SEARCH, ({ request }) => {
        asked = request.url
        return HttpResponse.json([
          {
            display_name: 'Cafe Flo, Khayaban-e-Seher, Clifton, Karachi, Karachi Division, Sindh, 75600, Pakistan',
            lat: '24.8135',
            lon: '67.0302',
            address: { suburb: 'Clifton', city: 'Karachi', state: 'Sindh', postcode: '75600', country: 'Pakistan' },
          },
          { display_name: '', lat: '1', lon: '2' },
        ])
      }),
    )
    const { onChange, onAddress } = renderPicker()
    fireEvent.change(screen.getByLabelText("Search for your restaurant's location"), { target: { value: 'Cafe Flo' } })
    fireEvent.click(screen.getByRole('button', { name: /Search/ }))
    fireEvent.click(await screen.findByRole('button', { name: /^Cafe Flo, Khayaban-e-Seher/ }))
    expect(asked).toContain('countrycodes=pk')
    expect(asked).toContain('q=Cafe+Flo')
    expect(asked).toContain('addressdetails=1')
    expect(onChange).toHaveBeenCalledWith('24.813500', '67.030200')
    // The search result already carries its address: no second lookup.
    expect(onAddress).toHaveBeenCalledWith({ fullAddress: 'Cafe Flo, Khayaban-e-Seher, Clifton, Karachi', areaDistrict: 'Clifton', city: 'Karachi' })
    expect(screen.getByText(/filled in from the map/)).toBeInTheDocument()
    expect(screen.getByLabelText<HTMLInputElement>("Search for your restaurant's location").value).toBe('Cafe Flo')
  })

  it('says when a search finds nothing or fails', async () => {
    server.use(http.get(SEARCH, () => HttpResponse.json([])))
    renderPicker()
    const box = screen.getByLabelText("Search for your restaurant's location")
    fireEvent.change(box, { target: { value: 'Nowhere' } })
    fireEvent.submit(box)
    expect(await screen.findByText(/No places found/)).toBeInTheDocument()

    server.use(http.get(SEARCH, () => new HttpResponse(null, { status: 503 })))
    fireEvent.submit(box)
    expect(await screen.findByText(/Search isn't available right now/)).toBeInTheDocument()
  })

  it('does not search for an empty box', () => {
    const fetcher = vi.fn()
    server.use(http.get(SEARCH, () => fetcher()))
    renderPicker()
    fireEvent.submit(screen.getByLabelText("Search for your restaurant's location"))
    expect(fetcher).not.toHaveBeenCalled()
  })

  it("uses the browser's location, and explains when it is refused", async () => {
    const getCurrentPosition = vi.fn()
    Object.defineProperty(navigator, 'geolocation', { value: { getCurrentPosition }, configurable: true })
    server.use(http.get(REVERSE, () => HttpResponse.json(DO_DARYA)))
    const { onChange, onAddress } = renderPicker()

    getCurrentPosition.mockImplementationOnce((ok: PositionCallback) => ok({ coords: { latitude: 24.86, longitude: 67.0 } } as GeolocationPosition))
    fireEvent.click(screen.getByRole('button', { name: /Use my location/ }))
    expect(onChange).toHaveBeenCalledWith('24.860000', '67.000000')
    await waitFor(() => expect(onAddress).toHaveBeenCalled())

    getCurrentPosition.mockImplementationOnce((_ok: PositionCallback, fail: PositionErrorCallback) => fail({} as GeolocationPositionError))
    fireEvent.click(screen.getByRole('button', { name: /Use my location/ }))
    expect(await screen.findByText(/did not share your location/)).toBeInTheDocument()

    Object.defineProperty(navigator, 'geolocation', { value: undefined, configurable: true })
  })

  it('explains when the browser has no location at all', async () => {
    Object.defineProperty(navigator, 'geolocation', { value: undefined, configurable: true })
    renderPicker()
    fireEvent.click(screen.getByRole('button', { name: /Use my location/ }))
    expect(await screen.findByText(/did not share your location/)).toBeInTheDocument()
  })

  it('shows a server error against the location, and frees the map on unmount', () => {
    const { unmount } = renderPicker({ error: 'Enter both latitude and longitude.' })
    expect(screen.getByText('Enter both latitude and longitude.')).toBeInTheDocument()
    unmount()
    expect(h.state.remove).toHaveBeenCalled()
  })
})

describe('LocationMapPicker fills the address', () => {
  it('looks up the address where the map is clicked', async () => {
    let asked = ''
    server.use(
      http.get(REVERSE, ({ request }) => {
        asked = request.url
        return HttpResponse.json(DO_DARYA)
      }),
    )
    const { onAddress } = renderPicker()
    act(() => h.state.mapHandlers.click({ latlng: { lat: 24.7856, lng: 67.0621 } }))
    expect(screen.getByRole('status')).toHaveTextContent(/Finding the address/)
    await waitFor(() => expect(onAddress).toHaveBeenCalledWith({ fullAddress: 'Kolachi, Do Darya, Phase 8, DHA, Karachi', areaDistrict: 'Phase 8', city: 'Karachi' }))
    expect(asked).toContain('lat=24.7856')
    expect(asked).toContain('lon=67.0621')
  })

  it('uses only the newest pin when it is moved again before the address arrives', async () => {
    const asked: string[] = []
    server.use(
      http.get(REVERSE, ({ request }) => {
        asked.push(new URL(request.url).searchParams.get('lat') ?? '')
        return HttpResponse.json(DO_DARYA)
      }),
    )
    const { onAddress } = renderPicker({ latitude: '24.9214', longitude: '67.0937' })
    const pin = h.state.markers[0]
    pin.at = { lat: 24.95, lng: 67.1 }
    act(() => pin.handlers.dragend())
    pin.at = { lat: 24.7856, lng: 67.0621 }
    act(() => pin.handlers.dragend())
    await waitFor(() => expect(onAddress).toHaveBeenCalledTimes(1))
    expect(asked).toEqual(['24.7856'])
  })

  it('looks up a pasted link, and says so when the lookup fails', async () => {
    server.use(http.get(REVERSE, () => new HttpResponse(null, { status: 503 })))
    const { onAddress, rerender } = renderPicker({ latitude: '24.9214', longitude: '67.0937' })
    rerender(<LocationMapPicker latitude="24.800000" longitude="67.050000" onChange={vi.fn()} onAddress={onAddress} />)
    expect(await screen.findByText(/Couldn't find the address/)).toBeInTheDocument()
    expect(onAddress).not.toHaveBeenCalled()
  })

  it('does not look anything up for the saved pin on opening', async () => {
    const reverse = vi.fn(() => HttpResponse.json(DO_DARYA))
    server.use(http.get(REVERSE, reverse))
    renderPicker({ latitude: '24.9214', longitude: '67.0937' })
    await new Promise((r) => setTimeout(r, 500))
    expect(reverse).not.toHaveBeenCalled()
  })
})

describe('searchPlaces', () => {
  it('keeps only usable places', async () => {
    const fetcher = vi.fn(async () =>
      HttpResponse.json([
        { display_name: 'Do Darya, Karachi', lat: '24.78', lon: '67.06' },
        { display_name: 'Broken', lat: 'x', lon: '67' },
      ]),
    )
    await expect(searchPlaces('do darya', fetcher as unknown as typeof fetch)).resolves.toEqual([
      { label: 'Do Darya, Karachi', latitude: 24.78, longitude: 67.06, address: { fullAddress: 'Do Darya, Karachi', areaDistrict: '', city: '' } },
    ])
  })

  it('throws on a failed answer', async () => {
    const fetcher = vi.fn(async () => new HttpResponse(null, { status: 500 }))
    await expect(searchPlaces('x', fetcher as unknown as typeof fetch)).rejects.toThrow('search 500')
  })
})

