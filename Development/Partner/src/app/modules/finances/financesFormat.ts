/**
 * Monetary and date display for the Finances surface.
 *
 * Amounts arrive as raw numbers — `2012`, not `"2012.00"` — so the PKR prefix
 * and thousands separators are the client's job.
 *
 * BR-13 asks for the stored precision preserved with no rounding, and its own
 * examples are `PKR 2,012` and `PKR 934.5` — i.e. trailing zeros are *not*
 * padded on. (The backend hand-off says "two decimals"; that applies to the CSV,
 * which the server already formats. Following the spec's rule and examples here.
 * Flagged for confirmation.)
 */
const PKR_FORMAT = new Intl.NumberFormat('en-US', {
  minimumFractionDigits: 0,
  maximumFractionDigits: 2,
})

/** `2012` → `PKR 2,012`; `934.5` → `PKR 934.5`; `1069.25` → `PKR 1,069.25`. */
export function formatPkr(value: number): string {
  if (!Number.isFinite(value)) return '—'
  return `PKR ${PKR_FORMAT.format(value)}`
}

/**
 * The loyalty line (BR-11): `PKR {n} ({p} pts)` when anything was redeemed, and
 * an em dash when nothing was. The row is always rendered, never hidden, and the
 * value is positive and in the default colour — not a red negative.
 */
export function formatLoyaltyDeduction(pkr: number, points: number): string {
  if (!(pkr > 0)) return '—'
  return `${formatPkr(pkr)} (${points.toLocaleString('en-US')} pts)`
}

const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec']

/**
 * Dates arrive as `YYYY-MM-DD` in Asia/Karachi (BR-09) and are shown in the
 * portal's date format, `1 Dec 2026`. The day is rewritten as text, never parsed
 * into a Date, so no timezone can move a booking to the wrong day. Anything that
 * is not a plain calendar date is shown as received.
 */
export function formatLedgerDate(date: string | null | undefined): string {
  const raw = date?.trim()
  if (!raw) return '—'
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(raw)
  if (!m) return raw
  const month = MONTHS[Number(m[2]) - 1]
  return month ? `${Number(m[3])} ${month} ${m[1]}` : raw
}
