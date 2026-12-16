import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { act, fireEvent, screen } from '@testing-library/react'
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

function renderPicker(over: { latitude?: string; longitude?: string; error?: string } = {}) {
  const onChange = vi.fn()
  const view = renderWithProviders(
    <LocationMapPicker latitude={over.latitude ?? ''} longitude={over.longitude ?? ''} error={over.error} onChange={onChange} />,
  )
  return { onChange, ...view }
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
          { display_name: 'Cafe Flo, Clifton, Karachi', lat: '24.8135', lon: '67.0302' },
          { display_name: '', lat: '1', lon: '2' },
        ])
      }),
    )
    const { onChange } = renderPicker()
    fireEvent.change(screen.getByLabelText("Search for your restaurant's location"), { target: { value: 'Cafe Flo' } })
    fireEvent.click(screen.getByRole('button', { name: /Search/ }))
    fireEvent.click(await screen.findByRole('button', { name: 'Cafe Flo, Clifton, Karachi' }))
    expect(asked).toContain('countrycodes=pk')
    expect(asked).toContain('q=Cafe+Flo')
    expect(onChange).toHaveBeenCalledWith('24.813500', '67.030200')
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
    const { onChange } = renderPicker()

    getCurrentPosition.mockImplementationOnce((ok: PositionCallback) => ok({ coords: { latitude: 24.86, longitude: 67.0 } } as GeolocationPosition))
    fireEvent.click(screen.getByRole('button', { name: /Use my location/ }))
    expect(onChange).toHaveBeenCalledWith('24.860000', '67.000000')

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

describe('searchPlaces', () => {
  it('keeps only usable places', async () => {
    const fetcher = vi.fn(async () =>
      HttpResponse.json([
        { display_name: 'Do Darya, Karachi', lat: '24.78', lon: '67.06' },
        { display_name: 'Broken', lat: 'x', lon: '67' },
      ]),
    )
    await expect(searchPlaces('do darya', fetcher as unknown as typeof fetch)).resolves.toEqual([
      { label: 'Do Darya, Karachi', latitude: 24.78, longitude: 67.06 },
    ])
  })

  it('throws on a failed answer', async () => {
    const fetcher = vi.fn(async () => new HttpResponse(null, { status: 500 }))
    await expect(searchPlaces('x', fetcher as unknown as typeof fetch)).rejects.toThrow('search 500')
  })
})

