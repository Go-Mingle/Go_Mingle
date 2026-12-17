import { describe, expect, it, vi } from 'vitest'
import { HttpResponse } from 'msw'
import { reversePlace, toPlaceAddress } from '../placeSearch'

describe('toPlaceAddress', () => {
  it('keeps the street, area and city, and drops the country, postcode and province', () => {
    expect(
      toPlaceAddress({
        display_name: 'The Patio, 14th Commercial Street, Phase 2 Extension, DHA, Karachi, Karachi Division, Sindh, 75500, Pakistan',
        address: { road: '14th Commercial Street', suburb: 'Phase 2 Extension', city: 'Karachi', state_district: 'Karachi Division', state: 'Sindh', postcode: '75500', country: 'Pakistan' },
      }),
    ).toEqual({ fullAddress: 'The Patio, 14th Commercial Street, Phase 2 Extension, DHA, Karachi', areaDistrict: 'Phase 2 Extension', city: 'Karachi' })
  })

  it('falls back to a town, a neighbourhood or the district when a part is missing', () => {
    expect(toPlaceAddress({ display_name: 'Main Bazaar, Hyderabad', address: { neighbourhood: 'Saddar', town: 'Hyderabad' } })).toMatchObject({
      areaDistrict: 'Saddar',
      city: 'Hyderabad',
    })
    expect(toPlaceAddress({ display_name: 'Somewhere', address: { state_district: 'Lahore District' } })).toMatchObject({ city: 'Lahore', areaDistrict: '' })
    expect(toPlaceAddress({})).toEqual({ fullAddress: '', areaDistrict: '', city: '' })
  })

  it('does not repeat a name that appears twice', () => {
    expect(toPlaceAddress({ display_name: 'Clifton, Clifton, Karachi', address: { suburb: 'Clifton', city: 'Karachi' } }).fullAddress).toBe('Clifton, Karachi')
  })
})

describe('reversePlace', () => {
  it('asks for the address at the point', async () => {
    const fetcher = vi.fn<(url: string) => Promise<Response>>(async () => HttpResponse.json({ display_name: 'Clifton, Karachi', address: { suburb: 'Clifton', city: 'Karachi' } }))
    await expect(reversePlace(24.81, 67.03, fetcher as unknown as typeof fetch)).resolves.toEqual({ fullAddress: 'Clifton, Karachi', areaDistrict: 'Clifton', city: 'Karachi' })
    expect(fetcher.mock.calls[0][0]).toContain('/reverse?')
    expect(fetcher.mock.calls[0][0]).toContain('lat=24.81')
  })

  it('throws on a failed answer', async () => {
    const fetcher = vi.fn(async () => new HttpResponse(null, { status: 429 }))
    await expect(reversePlace(1, 2, fetcher as unknown as typeof fetch)).rejects.toThrow('reverse 429')
  })
})
