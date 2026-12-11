import { memo } from 'react'
import type { LegalSection } from '../legalTypes'

interface LegalTocProps {
  sections: readonly LegalSection[]
}

/** "On this page" list. Sticky beside the text on wide screens, inline above it on small ones. */
export const LegalToc = memo(function LegalToc({ sections }: LegalTocProps) {
  return (
    <nav
      aria-label="On this page"
      className="rounded-[var(--radius-lg)] border border-[var(--color-border)] bg-[var(--color-card)] p-5 lg:sticky lg:top-24 lg:max-h-[calc(100vh-7rem)] lg:overflow-y-auto"
    >
      <p className="m-0 mb-3 text-sm font-bold text-[var(--color-text)]">On this page</p>
      <ol className="m-0 flex list-none flex-col gap-0.5 p-0">
        {sections.map((s, i) => (
          <li key={s.id}>
            <a
              href={`#${s.id}`}
              className="flex min-h-11 items-center gap-2 rounded-[var(--radius-sm)] px-2 text-sm text-[var(--color-text-muted)] no-underline transition-colors hover:bg-[var(--color-accent-light)] hover:text-[var(--color-accent-dark)] focus-visible:outline-2 focus-visible:outline-[var(--color-accent)] lg:min-h-9"
            >
              <span
                aria-hidden
                className="w-5 shrink-0 tabular-nums text-[var(--color-text-subtle)]"
              >
                {i + 1}.
              </span>
              {s.title}
            </a>
          </li>
        ))}
      </ol>
    </nav>
  )
})
