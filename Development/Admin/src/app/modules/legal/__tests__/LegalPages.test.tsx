import { describe, it, expect } from 'vitest'
import { screen } from '@testing-library/react'
import { renderWithProviders } from '../../../../test-utils/renderWithProviders'
import { PrivacyPage } from '../PrivacyPage'
import { TermsPage } from '../TermsPage'
import { PRIVACY_POLICY } from '../content/privacyPolicy'
import { TERMS_OF_SERVICE } from '../content/termsOfService'

describe('Legal pages', () => {
  it('renders the privacy policy with a contents entry for every section', () => {
    renderWithProviders(<PrivacyPage />)
    expect(
      screen.getByRole('heading', { level: 1, name: 'GoMingle Privacy Policy' }),
    ).toBeInTheDocument()
    for (const s of PRIVACY_POLICY.sections) {
      expect(
        screen.getByRole('heading', { level: 2, name: new RegExp(s.title) }),
      ).toBeInTheDocument()
    }
    expect(
      screen.getByRole('link', { name: 'Google API Services User Data Policy' }),
    ).toHaveAttribute('href', 'https://developers.google.com/terms/api-services-user-data-policy')
  })

  it('renders the terms with the refund policy', () => {
    renderWithProviders(<TermsPage />)
    expect(
      screen.getByRole('heading', { level: 1, name: 'GoMingle Terms of Service' }),
    ).toBeInTheDocument()
    expect(screen.getByText('Our refund policy in short')).toBeInTheDocument()
    expect(screen.getAllByRole('heading', { level: 2 })).toHaveLength(
      TERMS_OF_SERVICE.sections.length,
    )
  })

  it('gives every section a unique anchor id', () => {
    for (const doc of [PRIVACY_POLICY, TERMS_OF_SERVICE]) {
      const ids = doc.sections.map((s) => s.id)
      expect(new Set(ids).size).toBe(ids.length)
    }
  })
})
