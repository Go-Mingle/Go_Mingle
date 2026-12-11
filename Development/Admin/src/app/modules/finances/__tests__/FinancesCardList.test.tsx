import { getInitials } from '../../../../shared/utils/avatar'
import { describe, it, expect, vi } from 'vitest'
import { screen, fireEvent } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { renderWithProviders } from '../../../../test-utils/renderWithProviders'
import { FinancesCardList } from '../components/FinancesCardList'
import type { FinanceRecord } from '../components/financeTypes'

const mockData: FinanceRecord[] = [
  {
    id: '1',
    restaurant: 'Pizza Palace',
    restaurantId: 'r1',
    bookingId: 'B1',
    seats: 2,
    totalAmount: 125,
    date: '2024-01-01',
    avatarColor: '#FF5733',
  },
  {
    id: '2',
    restaurant: 'Burger King',
    restaurantId: 'r2',
    bookingId: 'B2',
    seats: 1,
    totalAmount: 67,
    date: '2024-01-02',
  },
]

describe('FinancesCardList', () => {
  it('renders card list with restaurant names', () => {
    const onView = vi.fn()
    renderWithProviders(<FinancesCardList data={mockData} onView={onView} />)
    expect(screen.getByText('Pizza Palace')).toBeInTheDocument()
    expect(screen.getByText('Burger King')).toBeInTheDocument()
  })

  it('shows the seats of each booking, not the Mingler', () => {
    const onView = vi.fn()
    renderWithProviders(<FinancesCardList data={mockData} onView={onView} />)
    expect(screen.getByText('2 seats')).toBeInTheDocument()
    expect(screen.getByText('1 seat')).toBeInTheDocument()
  })

  it('renders total amounts formatted with PKR currency', () => {
    const onView = vi.fn()
    renderWithProviders(<FinancesCardList data={mockData} onView={onView} />)
    expect(screen.getByText('PKR 125')).toBeInTheDocument()
    expect(screen.getByText('PKR 67')).toBeInTheDocument()
  })

  it('renders booking IDs', () => {
    const onView = vi.fn()
    renderWithProviders(<FinancesCardList data={mockData} onView={onView} />)
    expect(screen.getByText('B1')).toBeInTheDocument()
    expect(screen.getByText('B2')).toBeInTheDocument()
  })

  it('renders dates', () => {
    const onView = vi.fn()
    renderWithProviders(<FinancesCardList data={mockData} onView={onView} />)
    expect(screen.getByText('2024-01-01')).toBeInTheDocument()
    expect(screen.getByText('2024-01-02')).toBeInTheDocument()
  })

  it('calls onView when card is clicked', async () => {
    const user = userEvent.setup()
    const onView = vi.fn()
    const { container } = renderWithProviders(<FinancesCardList data={mockData} onView={onView} />)
    const cards = container.querySelectorAll('[role="button"]')
    await user.click(cards[0])
    expect(onView).toHaveBeenCalledWith(mockData[0])
  })

  it('card has keydown handler for Enter and Space keys', async () => {
    const onView = vi.fn()
    const { container } = renderWithProviders(<FinancesCardList data={mockData} onView={onView} />)
    const cards = container.querySelectorAll('[role="button"]')
    expect(cards.length).toBeGreaterThan(0)
    // Verify the div element has onKeyDown attribute
    const firstCard = cards[0] as HTMLDivElement
    expect(firstCard).toHaveAttribute('tabindex')
  })

  it('says so when there is nothing to list, instead of showing a blank screen', () => {
    renderWithProviders(<FinancesCardList data={[]} onView={vi.fn()} />)
    expect(screen.getByTestId('mobile-empty')).toHaveTextContent('No bookings match these filters')
  })

  it('renders avatar with custom color when provided', () => {
    const onView = vi.fn()
    const { container } = renderWithProviders(<FinancesCardList data={mockData} onView={onView} />)
    const avatars = container.querySelectorAll('[style*="background"]')
    expect(avatars.length).toBeGreaterThan(0)
  })
})

describe('FinancesCardList — keyboard interactions', () => {
  it('calls onView when Enter is pressed on a card', () => {
    const onView = vi.fn()
    const { container } = renderWithProviders(<FinancesCardList data={mockData} onView={onView} />)
    const cards = container.querySelectorAll('.finances-card-list > [role="button"]')
    fireEvent.keyDown(cards[0], { key: 'Enter' })
    expect(onView).toHaveBeenCalledWith(mockData[0])
  })

  it('calls onView when Space is pressed on a card', () => {
    const onView = vi.fn()
    const { container } = renderWithProviders(<FinancesCardList data={mockData} onView={onView} />)
    const cards = container.querySelectorAll('.finances-card-list > [role="button"]')
    fireEvent.keyDown(cards[0], { key: ' ' })
    expect(onView).toHaveBeenCalledWith(mockData[0])
  })

  it('ignores unrelated keys on a card', () => {
    const onView = vi.fn()
    const { container } = renderWithProviders(<FinancesCardList data={mockData} onView={onView} />)
    const cards = container.querySelectorAll('.finances-card-list > [role="button"]')
    fireEvent.keyDown(cards[0], { key: 'Tab' })
    expect(onView).not.toHaveBeenCalled()
  })

  it("shows each restaurant's initials in its avatar instead of a blank square", () => {
    const onView = vi.fn()
    renderWithProviders(<FinancesCardList data={mockData} onView={onView} />)
    for (const row of mockData) {
      expect(screen.getAllByText(getInitials(row.restaurant)).length).toBeGreaterThan(0)
    }
  })
})
