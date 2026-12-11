import { memo } from 'react'
import { Info } from '@phosphor-icons/react'
import type { LegalBlock, LegalSection } from '../legalTypes'
import { LegalText } from './LegalText'

const P = 'm-0 text-base leading-relaxed text-[var(--color-text-secondary)]'

function Block({ block }: { block: LegalBlock }) {
  if (block.kind === 'p') {
    return (
      <p className={P}>
        <LegalText text={block.text} />
      </p>
    )
  }
  if (block.kind === 'list') {
    return (
      <ul className="m-0 flex list-disc flex-col gap-2 pl-6 marker:text-[var(--color-accent)]">
        {block.items.map((item) => (
          <li key={item} className={`${P} pl-1`}>
            <LegalText text={item} />
          </li>
        ))}
      </ul>
    )
  }
  return (
    <div className="flex gap-3 rounded-[var(--radius-lg)] border border-[var(--color-success-border)] bg-[var(--color-success-bg)] p-4">
      <Info
        size={22}
        weight="duotone"
        aria-hidden
        className="mt-0.5 shrink-0 text-[var(--color-success)]"
      />
      <div className="flex flex-col gap-1">
        <p className="m-0 text-base font-bold text-[var(--color-text)]">{block.title}</p>
        <p className={P}>
          <LegalText text={block.text} />
        </p>
      </div>
    </div>
  )
}

interface LegalSectionViewProps {
  section: LegalSection
  index: number
}

/** One numbered section. `scroll-mt` keeps the heading clear of the sticky header. */
export const LegalSectionView = memo(function LegalSectionView({
  section,
  index,
}: LegalSectionViewProps) {
  return (
    <section
      id={section.id}
      aria-labelledby={`${section.id}-title`}
      className="flex scroll-mt-24 flex-col gap-4 border-t border-[var(--color-divider)] pt-8 first:border-t-0 first:pt-0"
    >
      <h2
        id={`${section.id}-title`}
        className="m-0 flex items-baseline gap-3 font-[var(--font-display)] text-xl font-semibold text-[var(--color-text)] text-balance"
      >
        <span aria-hidden className="text-base text-[var(--color-accent)] tabular-nums">
          {String(index + 1).padStart(2, '0')}
        </span>
        {section.title}
      </h2>
      {section.blocks.map((block, i) => (
        <Block key={i} block={block} />
      ))}
    </section>
  )
})
