import { LegalPage } from './LegalPage'
import { PRIVACY_POLICY } from './content/privacyPolicy'

/** Public Privacy Policy at /privacy. */
export function PrivacyPage() {
  return <LegalPage doc={PRIVACY_POLICY} />
}
