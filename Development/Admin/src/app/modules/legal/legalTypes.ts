/**
 * Shape of a public legal document (Privacy Policy, Terms of Service).
 *
 * Text may contain inline links written as `[label](https://…)` or
 * `[label](mailto:…)`; {@link LegalText} turns them into anchors.
 */
export type LegalBlock =
  | { kind: 'p'; text: string }
  | { kind: 'list'; items: readonly string[] }
  | { kind: 'callout'; title: string; text: string }

export interface LegalSection {
  /** Anchor id, used in the table of contents and the URL hash. */
  id: string
  title: string
  blocks: readonly LegalBlock[]
}

export interface LegalDocument {
  /** Shown as the page heading and in the browser tab. */
  title: string
  /** One-line plain-language summary under the heading. */
  summary: string
  /** Human-readable "last updated" date. */
  updated: string
  /** Machine-readable date for the <time> element (YYYY-MM-DD). */
  updatedIso: string
  sections: readonly LegalSection[]
}

/** Who to write to about either document. */
export const LEGAL_CONTACT_EMAIL = 'rahimahmed111@gmail.com'
