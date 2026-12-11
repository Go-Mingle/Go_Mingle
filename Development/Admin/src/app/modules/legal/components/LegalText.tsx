import { Fragment } from 'react'

const LINK = /\[([^\]]+)\]\(((?:https:\/\/|mailto:)[^)\s]+)\)/g

const LINK_CLASS =
  'font-semibold text-[var(--color-accent)] underline decoration-[var(--color-accent-mid)] underline-offset-2 hover:text-[var(--color-accent-dark)] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--color-accent)] rounded-[var(--radius-xs)]'

interface LegalTextProps {
  text: string
}

/** Renders legal copy, turning `[label](url)` into links. Plain text otherwise. */
export function LegalText({ text }: LegalTextProps) {
  const parts: React.ReactNode[] = []
  let last = 0
  for (const match of text.matchAll(LINK)) {
    const [whole, label, href] = match
    const at = match.index ?? 0
    if (at > last) parts.push(text.slice(last, at))
    const external = href.startsWith('https://')
    parts.push(
      <a
        key={at}
        href={href}
        className={LINK_CLASS}
        {...(external ? { target: '_blank', rel: 'noopener noreferrer' } : {})}
      >
        {label}
      </a>,
    )
    last = at + whole.length
  }
  if (last < text.length) parts.push(text.slice(last))
  return <Fragment>{parts}</Fragment>
}
