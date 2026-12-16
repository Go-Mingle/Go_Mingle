import { useState } from 'react'
import { Input } from 'antd'
import { MapPin, Warning } from '@phosphor-icons/react'
import { useTranslation } from 'react-i18next'
import { buildMapLink, parseMapLink } from '../mapLink'

const LABEL = 'text-xs font-medium text-[var(--color-text-muted)]'

interface MapLinkInputProps {
  latitude: string
  longitude: string
  onChange: (latitude: string, longitude: string) => void
  error?: string
}

/** True when `text` already points at (about) this latitude and longitude. */
function pointsAt(text: string, latitude: string, longitude: string): boolean {
  const p = parseMapLink(text)
  return p.ok && Math.abs(p.latitude - Number(latitude)) < 1e-5 && Math.abs(p.longitude - Number(longitude)) < 1e-5
}

/**
 * The restaurant's map link, kept in step with the pin (GM-374): picking a spot
 * on the map writes the link here, and pasting a Google Maps or OpenStreetMap
 * link (or plain coordinates) moves the pin.
 */
export function MapLinkInput({ latitude, longitude, onChange, error }: MapLinkInputProps) {
  const { t } = useTranslation('restaurants')
  const pinned = latitude.trim() !== '' && longitude.trim() !== ''
  const [text, setText] = useState(() => (pinned ? buildMapLink(Number(latitude), Number(longitude)) : ''))
  // The pin moved on the map: show its link, unless the text already says so.
  // Adjusted while rendering (not in an effect) so the link never lags a frame.
  const [shown, setShown] = useState({ latitude, longitude })
  if (shown.latitude !== latitude || shown.longitude !== longitude) {
    setShown({ latitude, longitude })
    if (pinned && !pointsAt(text, latitude, longitude)) setText(buildMapLink(Number(latitude), Number(longitude)))
  }
  const parsed = parseMapLink(text)

  const handleChange = (next: string) => {
    setText(next)
    const p = parseMapLink(next)
    if (p.ok) onChange(p.latitude.toFixed(6), p.longitude.toFixed(6))
  }

  const problem =
    !parsed.ok && parsed.reason !== 'empty' ? t(`profile.mapLink.errors.${parsed.reason}`) : error

  return (
    <div>
      <label htmlFor="map-link" className={LABEL}>
        {t('profile.mapLink.label')}
      </label>
      <Input
        id="map-link"
        size="large"
        className="mt-2"
        value={text}
        status={problem ? 'error' : undefined}
        placeholder={t('profile.mapLink.placeholder')}
        onChange={(e) => handleChange(e.target.value)}
      />
      <div className="mt-1 text-[12px] text-[var(--color-text-subtle)]">
        {t('profile.mapLink.hint')}
      </div>
      {problem && <div className="mt-1 text-[12px] text-[var(--color-error)]">{problem}</div>}
      {parsed.ok && !parsed.precise && (
        <div className="mt-1 flex items-start gap-1 text-[12px] text-[var(--color-warning)]">
          <Warning size={14} className="mt-px shrink-0" />
          {t('profile.mapLink.approximate')}
        </div>
      )}
      {pinned && (
        <div className="mt-1.5 flex items-center gap-1 text-[12px] text-[var(--color-text-secondary)]">
          <MapPin size={14} weight="fill" className="text-[var(--color-accent)]" />
          {t('profile.mapLink.pinned', {
            latitude: Number(latitude).toFixed(5),
            longitude: Number(longitude).toFixed(5),
          })}
        </div>
      )}
    </div>
  )
}
