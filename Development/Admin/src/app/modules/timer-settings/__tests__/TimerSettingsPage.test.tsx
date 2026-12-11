import { describe, it, expect, vi } from 'vitest'
import { screen } from '@testing-library/react'
import { renderWithProviders } from '../../../../test-utils/renderWithProviders'
import { TimerSettingsPage } from '../TimerSettingsPage'
import { timerSettingsService } from '../services'

vi.mock('../services', () => ({ timerSettingsService: { getAll: vi.fn() } }))

describe('TimerSettingsPage', () => {
  it('shows every timer and booking rule by group, with its value and who sets it', async () => {
    vi.mocked(timerSettingsService.getAll).mockResolvedValue([
      {
        key: 'confirm-window',
        group: 'Bookings',
        name: 'Table confirmation',
        value: 24,
        unit: 'hours',
        appliesTo: 'A table needs at least 3 paid seats this long before the start.',
        source: 'PLATFORM_FIXED',
      },
      {
        key: 'min-seats',
        group: 'Bookings',
        name: 'Seats needed to confirm a table',
        value: 3,
        unit: 'seats',
        appliesTo: 'Whatever the table size.',
        source: 'PLATFORM_FIXED',
      },
      {
        key: 'close-window',
        group: 'Bookings',
        name: 'Table closes',
        value: 4,
        unit: 'hours',
        appliesTo: 'The table is marked completed and booking stops.',
        source: 'PLATFORM_FIXED',
      },
      {
        key: 'reset-code',
        group: 'Sign-in',
        name: 'Password reset code',
        value: 10,
        unit: 'minutes',
        appliesTo: 'How long an emailed reset code stays valid.',
        source: 'PLATFORM_FIXED',
      },
    ])
    renderWithProviders(<TimerSettingsPage />)
    expect(await screen.findByRole('heading', { name: 'Bookings' })).toBeInTheDocument()
    expect(screen.getByRole('heading', { name: 'Sign-in' })).toBeInTheDocument()
    expect(screen.getByTestId('timer-confirm-window')).toHaveTextContent('24 hours')
    expect(screen.getByTestId('timer-confirm-window')).toHaveTextContent('Platform-fixed')
    expect(screen.getByTestId('timer-min-seats')).toHaveTextContent('3 seats')
    expect(screen.getByTestId('timer-close-window')).toHaveTextContent('4 hours')
    expect(screen.getByTestId('timer-reset-code')).toHaveTextContent('10 minutes')
  })
})
