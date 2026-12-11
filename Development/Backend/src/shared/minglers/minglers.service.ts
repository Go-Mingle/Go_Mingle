import crypto from 'node:crypto'
import { Inject, Injectable } from '@nestjs/common'
import { and, eq, inArray, ne } from 'drizzle-orm'
import { DB, type Db } from '../../db/database'
import { bookings, interests, minglers, preferenceOptions, preferenceQuestions, type MinglerAbout } from '../../db/schema'
import { apiError } from '../../common/errors'
import { BookingsService } from '../bookings/bookings.service'
import { bucketObjectUrl } from '../../admin/uploads.controller'

export type Mingler = typeof minglers.$inferSelect

/** The choices of the Mingler app's onboarding and profile screens (Figma: GoMingle-Mobile-App-Designs). */
export const GENDERS = ['MALE', 'FEMALE', 'PREFER_NOT_TO_SAY'] as const
export const RESTRICTIONS = ['Halal', 'Vegetarian', 'Vegan', 'No beef'] as const
export const CUISINES = ['Pakistani', 'Thai', 'French', 'Korean', 'Italian'] as const
export const ENERGY_DRIVES = ['Introvert', 'Extrovert'] as const
const INTERESTS_MIN = 3
const INTERESTS_MAX = 10
const CUISINES_MAX = 3
const ABOUT_TEXT_KEYS = ['energyDrive', 'relationshipStatus', 'professionIndustry', 'profession', 'footballTeam', 'cricketTeam', 'pets', 'budget', 'enneagramType'] as const
const AVATAR_COLORS = ['#FF6F5A', '#6E5BD6', '#14A38B', '#E0912F', '#3A7BD5', '#C2457A']
const MIN_AGE = 18

const notFound = () => apiError(404, 'ERR_MINGLER_NOT_FOUND', 'Mingler not found.')
const invalid = (fields: Record<string, string>) => apiError(422, 'ERR_VALIDATION', 'Please correct the highlighted fields.', { fields })

/** Pakistani mobile numbers, stored as +923XXXXXXXXX. Accepts 03XX…, 3XX…, 923XX… and +92 3XX…. */
export function normalisePhone(raw: unknown): string | null {
  const digits = String(raw ?? '').replace(/[\s()-]/g, '')
  const m = digits.match(/^(?:\+?92|0)?(3\d{9})$/)
  return m ? `+92${m[1]}` : null
}

const initialsOf = (name: string) =>
  name
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((w) => w[0]!.toUpperCase())
    .join('')

const strings = (v: unknown, max = 20): string[] | null => {
  if (v === undefined) return null
  if (!Array.isArray(v)) return null
  return [...new Set(v.map((x) => String(x ?? '').trim()).filter(Boolean))].slice(0, max)
}

export interface MinglerInput {
  fullName?: unknown
  email?: unknown
  phone?: unknown
  dateOfBirth?: unknown
  gender?: unknown
  city?: unknown
  area?: unknown
  interestIds?: unknown
  restrictions?: unknown
  favouriteCuisines?: unknown
  about?: unknown
  preferences?: unknown
  isProMingler?: unknown
}

/**
 * Minglers and their accounts. The Admin Panel adds, edits, suspends and
 * deletes them; the Mingler app will sign them up through the same rules.
 */
@Injectable()
export class MinglersService {
  constructor(
    @Inject(DB) private readonly db: Db,
    private readonly bookingsService: BookingsService,
  ) {}

  // ── Reads ─────────────────────────────────────────────────────────────────

  async find(id: string): Promise<Mingler | null> {
    const [m] = await this.db.select().from(minglers).where(eq(minglers.id, id))
    return m && m.status !== 'DELETED' ? m : null
  }

  async get(id: string): Promise<Mingler> {
    const m = await this.find(id)
    if (!m) throw notFound()
    return m
  }

  /** A Mingler who can be booked for: active, not suspended. */
  async bookable(id: string): Promise<Mingler> {
    const m = await this.find(id)
    if (!m) throw apiError(422, 'ERR_VALIDATION', 'Choose a Mingler.', { fields: { minglerId: 'This Mingler was not found.' } })
    if (m.status !== 'ACTIVE') throw apiError(409, 'ERR_MINGLER_SUSPENDED', `${m.fullName} is suspended and can't be booked.`)
    return m
  }

  /** The live (not deleted) Mingler with this phone number, in any format, or null. */
  async byPhone(raw: unknown): Promise<Mingler | null> {
    const phone = normalisePhone(raw)
    if (!phone) return null
    const [m] = await this.db.select().from(minglers).where(and(eq(minglers.phone, phone), ne(minglers.status, 'DELETED')))
    return m ?? null
  }

  /** The live (not deleted) Mingler with this email, or null. */
  async byEmail(raw: unknown): Promise<Mingler | null> {
    const email = String(raw ?? '').trim().toLowerCase()
    if (!email) return null
    const [m] = await this.db.select().from(minglers).where(and(eq(minglers.email, email), ne(minglers.status, 'DELETED')))
    return m ?? null
  }

  async recordSignIn(id: string): Promise<void> {
    await this.db.update(minglers).set({ lastSignInAt: new Date().toISOString() }).where(eq(minglers.id, id))
  }

  /** Every Mingler that is not deleted. */
  live(): Promise<Mingler[]> {
    return this.db.select().from(minglers).where(ne(minglers.status, 'DELETED'))
  }

  /** How many bookings each Mingler has made, cancelled ones included. */
  async bookingCounts(ids: string[]): Promise<Map<string, number>> {
    const counts = new Map<string, number>()
    if (ids.length === 0) return counts
    for (const b of await this.db.select({ minglerId: bookings.minglerId }).from(bookings).where(inArray(bookings.minglerId, ids))) {
      if (b.minglerId) counts.set(b.minglerId, (counts.get(b.minglerId) ?? 0) + 1)
    }
    return counts
  }

  /** Bookings that are still open (pending or confirmed). */
  async openBookings(id: string) {
    return (await this.bookingsService.ofMingler(id)).filter((b) => b.status === 'PENDING' || b.status === 'CONFIRMED')
  }

  listItem(m: Mingler, totalBookings: number) {
    return {
      id: m.id,
      fullName: m.fullName,
      avatarUrl: null,
      avatarColor: m.avatarColor,
      initials: initialsOf(m.fullName),
      phone: m.phone,
      email: m.email,
      joinedAt: m.createdAt,
      totalBookings,
      loyaltyPoints: m.loyaltyPoints,
      status: m.status as 'ACTIVE' | 'SUSPENDED',
      isPromingler: m.isProMingler,
    }
  }

  async detail(m: Mingler) {
    const total = (await this.bookingCounts([m.id])).get(m.id) ?? 0
    const interestNames = await this.interestNames(m.interestIds)
    return {
      ...this.listItem(m, total),
      suspendedAt: m.suspendedAt,
      suspendedReason: m.suspendedReason,
      proMinglerSince: m.proMinglerSince,
      createdBy: m.createdBy,
      // The editable record, for the Edit Mingler form.
      profile: {
        fullName: m.fullName,
        email: m.email,
        phone: m.phone,
        dateOfBirth: m.dateOfBirth,
        gender: m.gender,
        city: m.city,
        area: m.area,
        interestIds: m.interestIds,
        restrictions: m.restrictions,
        favouriteCuisines: m.favouriteCuisines,
        about: m.about,
        preferences: m.preferences,
        isProMingler: m.isProMingler,
      },
      about: {
        birthdate: m.dateOfBirth ?? undefined,
        gender: m.gender ?? undefined,
        location: [m.area, m.city].filter(Boolean).join(', ') || undefined,
        personalInterests: interestNames.join(', ') || undefined,
        dietaryRestrictions: m.restrictions.join(', ') || undefined,
        favouriteCuisines: m.favouriteCuisines.join(', ') || undefined,
        ...m.about,
      },
    }
  }

  /** The Mingler's own profile, as the Mingler app shows and edits it. */
  async appProfile(m: Mingler) {
    return {
      id: m.id,
      fullName: m.fullName,
      initials: initialsOf(m.fullName),
      avatarColor: m.avatarColor,
      photoUrl: m.photoId ? bucketObjectUrl(m.photoId) : null,
      email: m.email,
      phone: m.phone,
      dateOfBirth: m.dateOfBirth,
      gender: m.gender,
      city: m.city,
      area: m.area,
      interestIds: m.interestIds,
      interests: (await this.interestRows(m.interestIds)).map((r) => ({ id: r.id, name: r.name })),
      restrictions: m.restrictions,
      favouriteCuisines: m.favouriteCuisines,
      about: m.about,
      preferences: m.preferences,
      isProMingler: m.isProMingler,
      loyaltyPoints: m.loyaltyPoints,
      joinedAt: m.createdAt,
    }
  }

  /** Sets or clears the profile photo (a key in the upload bucket). */
  async setPhoto(id: string, key: string | null): Promise<Mingler> {
    const [m] = await this.db.update(minglers).set({ photoId: key, updatedAt: new Date().toISOString() }).where(eq(minglers.id, id)).returning()
    return m
  }

  /** The Mingler's answers to the onboarding preference questions, with their text. */
  async eatingPreferences(m: Mingler) {
    const questions = await this.db.select().from(preferenceQuestions)
    const options = await this.db.select().from(preferenceOptions)
    return questions
      .sort((a, b) => a.questionOrder - b.questionOrder)
      .filter((q) => (m.preferences[q.id] ?? []).length > 0)
      .map((q) => ({
        questionId: q.id,
        question: q.question,
        type: (q.type === 'MULTI_SELECT' ? 'MULTI_SELECT' : 'SINGLE_SELECT') as 'SINGLE_SELECT' | 'MULTI_SELECT',
        selectedOptions: options
          .filter((o) => o.questionId === q.id && m.preferences[q.id]!.includes(o.id))
          .sort((a, b) => a.displayOrder - b.displayOrder)
          .map((o) => ({ id: o.id, text: o.text })),
      }))
  }

  private async interestNames(ids: string[]): Promise<string[]> {
    return (await this.interestRows(ids)).map((r) => r.name)
  }

  /** The interests with these ids, in the order given; unknown ids are skipped. */
  private async interestRows(ids: string[]): Promise<{ id: string; name: string }[]> {
    if (ids.length === 0) return []
    const rows = await this.db.select({ id: interests.id, name: interests.name }).from(interests).where(inArray(interests.id, ids))
    const byId = new Map(rows.map((r) => [r.id, r]))
    return ids.map((id) => byId.get(id)).filter((x): x is { id: string; name: string } => Boolean(x))
  }

  // ── Writes ────────────────────────────────────────────────────────────────

  /**
   * Adds a Mingler. Admins give both email and phone; an app sign-up gives the
   * one it verified and may add the other (`fromApp`).
   */
  async create(input: MinglerInput, by: string, opts: { fromApp?: boolean } = {}): Promise<Mingler> {
    const values = await this.validate(input, null, opts.fromApp === true)
    const now = new Date().toISOString()
    const id = `mg-${crypto.randomBytes(5).toString('hex')}`
    const pro = values.isProMingler === true
    try {
      const [m] = await this.db
        .insert(minglers)
        .values({
          id,
          fullName: values.fullName!,
          email: values.email ?? null,
          phone: values.phone ?? null,
          dateOfBirth: values.dateOfBirth ?? null,
          gender: values.gender ?? null,
          city: values.city ?? null,
          area: values.area ?? null,
          interestIds: values.interestIds ?? [],
          restrictions: values.restrictions ?? [],
          favouriteCuisines: values.favouriteCuisines ?? [],
          about: values.about ?? {},
          preferences: values.preferences ?? {},
          isProMingler: pro,
          proMinglerSince: pro ? now : null,
          avatarColor: AVATAR_COLORS[crypto.randomInt(AVATAR_COLORS.length)]!,
          status: 'ACTIVE',
          createdBy: by,
          createdAt: now,
          updatedAt: now,
        })
        .returning()
      return m
    } catch (err) {
      throw this.duplicate(err) ?? err
    }
  }

  async update(id: string, input: MinglerInput): Promise<Mingler> {
    const m = await this.get(id)
    const values = await this.validate(input, m)
    const changes: Partial<Mingler> = { ...values, updatedAt: new Date().toISOString() }
    if (values.isProMingler !== undefined) changes.proMinglerSince = values.isProMingler ? (m.proMinglerSince ?? new Date().toISOString()) : null
    try {
      const [updated] = await this.db.update(minglers).set(changes).where(eq(minglers.id, id)).returning()
      // Bookings keep the name the Mingler had, except those still to come.
      if (values.fullName && values.fullName !== m.fullName) {
        await this.db
          .update(bookings)
          .set({ minglerName: values.fullName })
          .where(and(eq(bookings.minglerId, id), inArray(bookings.status, ['PENDING', 'CONFIRMED'])))
      }
      return updated
    } catch (err) {
      throw this.duplicate(err) ?? err
    }
  }

  /**
   * Suspends a Mingler: they can't sign in or book. Their bookings that are not
   * yet confirmed are cancelled and refunded in full; confirmed bookings stand.
   */
  async suspend(id: string, reason: unknown, by: string) {
    const m = await this.get(id)
    const text = String(reason ?? '').trim()
    if (text.length < 5) throw invalid({ reason: 'Give a reason of at least 5 characters.' })
    if (text.length > 500) throw invalid({ reason: 'Keep the reason under 500 characters.' })
    if (m.status === 'SUSPENDED') throw apiError(409, 'ERR_ALREADY_SUSPENDED', 'This Mingler is already suspended.')
    const at = new Date().toISOString()
    await this.db.update(minglers).set({ status: 'SUSPENDED', suspendedAt: at, suspendedReason: text, updatedAt: at }).where(eq(minglers.id, id))
    const bookingsCancelled = await this.cancelPending(id, `${by} (Mingler suspended)`)
    return { id, status: 'SUSPENDED' as const, suspendedAt: at, suspendedReason: text, bookingsCancelled }
  }

  async reactivate(id: string) {
    const m = await this.get(id)
    if (m.status !== 'SUSPENDED') throw apiError(409, 'ERR_NOT_SUSPENDED', 'This Mingler is not suspended.')
    const at = new Date().toISOString()
    await this.db.update(minglers).set({ status: 'ACTIVE', suspendedAt: null, suspendedReason: null, updatedAt: at }).where(eq(minglers.id, id))
    return { id, status: 'ACTIVE' as const, reactivatedAt: at }
  }

  async setProMingler(id: string, value: unknown) {
    const m = await this.get(id)
    if (typeof value !== 'boolean') throw invalid({ isPromingler: 'Send true or false.' })
    const at = new Date().toISOString()
    await this.db
      .update(minglers)
      .set({ isProMingler: value, proMinglerSince: value ? (m.proMinglerSince ?? at) : null, updatedAt: at })
      .where(eq(minglers.id, id))
    return { id, isPromingler: value }
  }

  /**
   * Deletes a Mingler: the account and its profile details go, the name stays
   * on past bookings and escrow entries for the records. Bookings not yet
   * confirmed are cancelled and refunded; confirmed bookings stand.
   */
  async remove(id: string, by: string) {
    const m = await this.get(id)
    const bookingsCancelled = await this.cancelPending(id, `${by} (Mingler deleted)`)
    const at = new Date().toISOString()
    await this.db
      .update(minglers)
      .set({
        status: 'DELETED',
        deletedAt: at,
        updatedAt: at,
        dateOfBirth: null,
        gender: null,
        city: null,
        area: null,
        interestIds: [],
        restrictions: [],
        favouriteCuisines: [],
        about: {},
        preferences: {},
        isProMingler: false,
        proMinglerSince: null,
      })
      .where(eq(minglers.id, m.id))
    return { id, deleted: true, bookingsCancelled }
  }

  private async cancelPending(id: string, by: string): Promise<number> {
    let n = 0
    for (const b of (await this.openBookings(id)).filter((x) => x.status === 'PENDING')) {
      try {
        await this.bookingsService.cancel(b, by)
        n += 1
      } catch {
        // Already moved on (confirmed or cancelled meanwhile): leave it.
      }
    }
    return n
  }

  // ── Validation ────────────────────────────────────────────────────────────

  /** Checks a create (current = null, everything required) or an edit (only what is sent). */
  private async validate(input: MinglerInput, current: Mingler | null, fromApp = false): Promise<Partial<Mingler>> {
    const creating = current === null
    const fields: Record<string, string> = {}
    const out: Partial<Mingler> = {}
    const blank = (k: keyof MinglerInput) => input[k] === undefined || input[k] === null || input[k] === ''
    // App sign-ups need only one way to sign in; admins enter both.
    const optionalContact = (k: 'email' | 'phone') => (fromApp || !creating) && blank(k) && !(current && current[k] && input[k] !== undefined)
    const has = (k: keyof MinglerInput) => {
      if ((k === 'email' || k === 'phone') && optionalContact(k)) return false
      return creating || input[k] !== undefined
    }

    if (has('fullName')) {
      const name = String(input.fullName ?? '').trim().replace(/\s+/g, ' ')
      if (name.length < 2) fields.fullName = 'Enter the full name.'
      else if (name.length > 80) fields.fullName = 'Keep the name under 80 characters.'
      else if (!/^[\p{L}][\p{L} .'-]*$/u.test(name)) fields.fullName = 'Use letters, spaces, dots, apostrophes and hyphens only.'
      else out.fullName = name
    }
    if (has('email')) {
      const email = String(input.email ?? '').trim().toLowerCase()
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email) || email.length > 120) fields.email = 'Enter a valid email address.'
      else out.email = email
    }
    if (has('phone')) {
      const phone = normalisePhone(input.phone)
      if (!phone) fields.phone = 'Enter a Pakistani mobile number, e.g. 0300 1234567.'
      else out.phone = phone
    }
    if (input.dateOfBirth !== undefined && input.dateOfBirth !== null && input.dateOfBirth !== '') {
      const dob = String(input.dateOfBirth)
      const ms = Date.parse(`${dob}T00:00:00Z`)
      const adultBy = new Date()
      adultBy.setUTCFullYear(adultBy.getUTCFullYear() - MIN_AGE)
      if (!/^\d{4}-\d{2}-\d{2}$/.test(dob) || Number.isNaN(ms)) fields.dateOfBirth = 'Enter a valid date of birth.'
      else if (ms > adultBy.getTime()) fields.dateOfBirth = `Minglers must be at least ${MIN_AGE} years old.`
      else if (ms < Date.parse('1900-01-01T00:00:00Z')) fields.dateOfBirth = 'Enter a valid date of birth.'
      else out.dateOfBirth = dob
    } else if (input.dateOfBirth === null || input.dateOfBirth === '') out.dateOfBirth = null
    if (input.gender !== undefined) {
      if (input.gender === null || input.gender === '') out.gender = null
      else if (!(GENDERS as readonly string[]).includes(String(input.gender))) fields.gender = 'Choose a gender from the list.'
      else out.gender = String(input.gender)
    }
    for (const key of ['city', 'area'] as const) {
      if (input[key] === undefined) continue
      const v = String(input[key] ?? '').trim()
      if (v.length > 80) fields[key] = 'Keep this under 80 characters.'
      else out[key] = v || null
    }
    if (input.interestIds !== undefined) {
      const ids = strings(input.interestIds, 30)
      if (!ids) fields.interestIds = 'Choose interests from the list.'
      else if (ids.length > 0 && ids.length < INTERESTS_MIN) fields.interestIds = `Choose at least ${INTERESTS_MIN} interests.`
      else if (ids.length > INTERESTS_MAX) fields.interestIds = `Choose at most ${INTERESTS_MAX} interests.`
      else {
        const known = ids.length ? new Set((await this.db.select({ id: interests.id }).from(interests).where(inArray(interests.id, ids))).map((r) => r.id)) : new Set<string>()
        if (ids.some((x) => !known.has(x))) fields.interestIds = 'One of the interests no longer exists. Refresh and choose again.'
        else out.interestIds = ids
      }
    }
    if (input.restrictions !== undefined) {
      const list = strings(input.restrictions)
      if (!list || list.some((x) => !(RESTRICTIONS as readonly string[]).includes(x))) fields.restrictions = `Choose from: ${RESTRICTIONS.join(', ')}.`
      else out.restrictions = list
    }
    if (input.favouriteCuisines !== undefined) {
      const list = strings(input.favouriteCuisines)
      if (!list || list.some((x) => !(CUISINES as readonly string[]).includes(x))) fields.favouriteCuisines = `Choose from: ${CUISINES.join(', ')}.`
      else if (list.length > CUISINES_MAX) fields.favouriteCuisines = `Choose up to ${CUISINES_MAX} cuisines.`
      else out.favouriteCuisines = list
    }
    if (input.about !== undefined) {
      const about = (input.about ?? {}) as Record<string, unknown>
      if (typeof about !== 'object' || Array.isArray(about)) fields.about = 'Invalid profile details.'
      else {
        const clean: MinglerAbout = {}
        for (const k of ABOUT_TEXT_KEYS) {
          const v = about[k]
          if (v === undefined || v === null || v === '') continue
          const text = String(v).trim()
          if (text.length > 80) fields[`about.${k}`] = 'Keep this under 80 characters.'
          else if (k === 'energyDrive' && !(ENERGY_DRIVES as readonly string[]).includes(text)) fields['about.energyDrive'] = 'Choose Introvert or Extrovert.'
          else clean[k] = text
        }
        if (about.children !== undefined && about.children !== null && about.children !== '') {
          const n = Number(about.children)
          if (!Number.isInteger(n) || n < 0 || n > 20) fields['about.children'] = 'Enter a whole number from 0 to 20.'
          else clean.children = n
        }
        out.about = clean
      }
    }
    if (input.preferences !== undefined) {
      const answers = (input.preferences ?? {}) as Record<string, unknown>
      if (typeof answers !== 'object' || Array.isArray(answers)) fields.preferences = 'Invalid preference answers.'
      else {
        const questions = new Map((await this.db.select().from(preferenceQuestions)).map((q) => [q.id, q]))
        const options = await this.db.select().from(preferenceOptions)
        const clean: Record<string, string[]> = {}
        for (const [qid, raw] of Object.entries(answers)) {
          const q = questions.get(qid)
          const chosen = strings(raw, 20) ?? []
          if (!q) {
            fields.preferences = 'One of the questions no longer exists. Refresh and answer again.'
            continue
          }
          if (chosen.length === 0) continue
          const valid = new Set(options.filter((o) => o.questionId === qid).map((o) => o.id))
          if (chosen.some((o) => !valid.has(o))) fields[`preferences.${qid}`] = 'Choose from the listed answers.'
          else if (q.type !== 'MULTI_SELECT' && chosen.length > 1) fields[`preferences.${qid}`] = 'Choose one answer.'
          else clean[qid] = chosen
        }
        out.preferences = clean
      }
    }
    if (input.isProMingler !== undefined) {
      if (typeof input.isProMingler !== 'boolean') fields.isProMingler = 'Send true or false.'
      else out.isProMingler = input.isProMingler
    }
    if (creating && fromApp && !out.email && !out.phone && !fields.email && !fields.phone) {
      fields.phone = 'Enter a mobile number or an email address.'
    }
    if (Object.keys(fields).length) throw invalid(fields)

    // Unique among accounts that are not deleted.
    const taken = async (col: typeof minglers.email | typeof minglers.phone, value: string) =>
      (await this.db.select({ id: minglers.id }).from(minglers).where(and(eq(col, value), ne(minglers.status, 'DELETED')))).some((r) => r.id !== current?.id)
    if (out.email && (await taken(minglers.email, out.email))) fields.email = 'Another Mingler already uses this email.'
    if (out.phone && (await taken(minglers.phone, out.phone))) fields.phone = 'Another Mingler already uses this number.'
    if (Object.keys(fields).length) throw apiError(409, 'ERR_MINGLER_EXISTS', 'This Mingler already exists.', { fields })
    return out
  }

  /** Two saves at once can both pass the check above; the unique index decides. */
  private duplicate(err: unknown) {
    const msg = err instanceof Error ? err.message : String(err)
    if (!/minglers_(email|phone)_live/.test(msg)) return null
    const field = /email/.test(msg) ? 'email' : 'phone'
    return apiError(409, 'ERR_MINGLER_EXISTS', 'This Mingler already exists.', {
      fields: { [field]: field === 'email' ? 'Another Mingler already uses this email.' : 'Another Mingler already uses this number.' },
    })
  }
}
