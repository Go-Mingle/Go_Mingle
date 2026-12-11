import { Link, NavLink } from 'react-router-dom'
import { GoMingleLogo } from '../../../atoms/GoMingleLogo'
import { ThemeToggle } from '../../../atoms/ThemeToggle'
import { ROUTES } from '../../../../configs/routes'

const TAB =
  'flex min-h-11 items-center rounded-[var(--radius-pill)] px-4 text-sm font-semibold no-underline transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--color-accent)]'

const tabClass = ({ isActive }: { isActive: boolean }) =>
  isActive
    ? `${TAB} bg-[var(--color-accent-light)] text-[var(--color-accent-dark)]`
    : `${TAB} text-[var(--color-text-muted)] hover:bg-[var(--color-hover-neutral)] hover:text-[var(--color-text)]`

/** Sticky top bar shared by the public legal pages. */
export function LegalHeader() {
  return (
    <header className="sticky top-0 z-10 border-b border-[var(--color-border)] bg-[var(--color-topbar)]/90 backdrop-blur">
      <div className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-3 px-5 py-3 sm:px-8">
        <Link
          to={ROUTES.PRIVACY}
          aria-label="GoMingle"
          className="flex rounded-[var(--radius-sm)] focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-[var(--color-accent)]"
        >
          <GoMingleLogo height={30} />
        </Link>
        <nav aria-label="Legal" className="flex items-center gap-1">
          <NavLink to={ROUTES.PRIVACY} className={tabClass}>
            Privacy
          </NavLink>
          <NavLink to={ROUTES.TERMS} className={tabClass}>
            Terms
          </NavLink>
          <ThemeToggle />
        </nav>
      </div>
    </header>
  )
}
