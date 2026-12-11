import { LegalPage } from './LegalPage'
import { TERMS_OF_SERVICE } from './content/termsOfService'

/** Public Terms of Service at /terms. */
export function TermsPage() {
  return <LegalPage doc={TERMS_OF_SERVICE} />
}
