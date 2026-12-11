import { useEffect } from 'react'
import { EnvelopeSimple } from '@phosphor-icons/react'
import type { LegalDocument } from './legalTypes'
import { LEGAL_CONTACT_EMAIL } from './legalTypes'
import { LegalHeader } from './components/LegalHeader'
import { LegalToc } from './components/LegalToc'
import { LegalSectionView } from './components/LegalSectionView'

interface LegalPageProps {
  doc: LegalDocument
}

/**
 * Public, unauthenticated page for a legal document. Lives outside the
 * AuthGuard so Google, app stores and anyone without an account can read it.
 */
export function LegalPage({ doc }: LegalPageProps) {
  useEffect(() => {
    const previous = document.title
    document.title = `${doc.title} · GoMingle`
    return () => {
      document.title = previous
    }
  }, [doc.title])

  return (
    <div className="min-h-screen bg-[var(--color-page)] font-[var(--font-ui)] text-[var(--color-text)]">
      <a
        href="#legal-content"
        className="sr-only focus:not-sr-only focus:absolute focus:left-4 focus:top-4 focus:z-20 focus:rounded-[var(--radius-sm)] focus:bg-[var(--color-card)] focus:px-4 focus:py-2"
      >
        Skip to content
      </a>
      <LegalHeader />
      <main id="legal-content" className="mx-auto max-w-6xl px-5 pb-20 pt-10 sm:px-8 sm:pt-14">
        <div className="mb-10 flex max-w-3xl flex-col gap-4">
          <p className="m-0 text-sm font-bold uppercase tracking-wide text-[var(--color-accent)]">
            Legal
          </p>
          <h1 className="m-0 font-[var(--font-display)] text-3xl font-semibold leading-tight text-balance sm:text-4xl">
            {doc.title}
          </h1>
          <p className="m-0 text-lg leading-relaxed text-[var(--color-text-muted)]">
            {doc.summary}
          </p>
          <p className="m-0 text-sm text-[var(--color-text-subtle)]">
            Last updated <time dateTime={doc.updatedIso}>{doc.updated}</time>
          </p>
        </div>
        <div className="grid gap-8 lg:grid-cols-[16rem_minmax(0,1fr)] lg:gap-12">
          <aside className="lg:order-none">
            <LegalToc sections={doc.sections} />
          </aside>
          <article className="flex max-w-3xl flex-col gap-8 rounded-[var(--radius-xl)] border border-[var(--color-border)] bg-[var(--color-card)] p-6 sm:p-10">
            {doc.sections.map((section, i) => (
              <LegalSectionView key={section.id} section={section} index={i} />
            ))}
          </article>
        </div>
        <footer className="mt-12 flex flex-wrap items-center gap-2 text-sm text-[var(--color-text-muted)]">
          <EnvelopeSimple size={18} aria-hidden />
          Questions? Write to
          <a
            href={`mailto:${LEGAL_CONTACT_EMAIL}`}
            className="font-semibold text-[var(--color-accent)] underline underline-offset-2"
          >
            {LEGAL_CONTACT_EMAIL}
          </a>
        </footer>
      </main>
    </div>
  )
}
