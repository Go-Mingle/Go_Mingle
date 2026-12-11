import { http, HttpResponse } from 'msw'
import { mockMinglers, mockMinglerBookings, mockPaymentMethods } from '../data/index'
import type { MinglerProfileInput } from '../../app/modules/minglers/types'

const BASE = '/api/v1/minglers'

type MockMingler = (typeof mockMinglers)[number]

function envelope<T>(data: T) {
  return { success: true as const, data }
}

function errorEnvelope(code: string, message: string, status: number, details: unknown = {}) {
  return HttpResponse.json({ success: false, error: { code, message, details } }, { status })
}

// Mock `mockMinglers` items derive isPromingler from `points`; this override
// map lets the PATCH .../promingler mock persist a toggle within a session.
const prominglerOverrides = new Map<string, boolean>()

function resolveIsPromingler(m: MockMingler): boolean {
  return prominglerOverrides.get(m.id) ?? m.points > 1500
}

function toMinglerListItem(m: MockMingler) {
  return {
    id: m.id,
    fullName: m.name,
    avatarUrl: null,
    avatarColor: m.color,
    initials: m.initials,
    phone: m.phone,
    email: m.email,
    joinedAt: m.joined,
    totalBookings: m.bookings,
    loyaltyPoints: m.points,
    status: m.status as 'ACTIVE' | 'SUSPENDED',
    isPromingler: resolveIsPromingler(m),
  }
}

/** Profiles saved through the Create and Edit Mingler form, by Mingler id. */
const savedProfiles = new Map<string, MinglerProfileInput>()

function profileOf(m: MockMingler): MinglerProfileInput {
  const saved = savedProfiles.get(m.id)
  if (saved) return saved
  const energy = m.identity?.energyDrive
  return {
    fullName: m.name,
    email: m.email,
    phone: m.phone,
    dateOfBirth: m.identity?.birthdate ?? null,
    gender: null,
    city: null,
    area: null,
    interestIds: [],
    restrictions: [],
    favouriteCuisines: [],
    about: {
      ...(energy === 'Introvert' || energy === 'Extrovert' ? { energyDrive: energy } : {}),
      profession: m.identity?.profession,
      professionIndustry: m.identity?.professionIndustry,
      footballTeam: m.identity?.footballTeam,
      pets: m.identity?.pets,
      budget: m.identity?.budget,
      enneagramType: m.identity?.enneagramType,
    },
    preferences: {},
    isProMingler: resolveIsPromingler(m),
  }
}

const initialsOf = (name: string) =>
  name
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((w) => w[0]!.toUpperCase())
    .join('')

/** 409 when another Mingler already has this email or phone. */
function duplicateOf(body: MinglerProfileInput, exceptId?: string) {
  const digits = (p: string) => p.replace(/\D/g, '').slice(-10)
  const fields: Record<string, string> = {}
  for (const m of mockMinglers) {
    if (m.id === exceptId) continue
    if (m.email.toLowerCase() === body.email.trim().toLowerCase())
      fields.email = 'Another Mingler already uses this email.'
    if (digits(m.phone) === digits(body.phone))
      fields.phone = 'Another Mingler already uses this number.'
  }
  return Object.keys(fields).length
    ? errorEnvelope('ERR_MINGLER_EXISTS', 'A Mingler with these details already exists.', 409, {
        fields,
      })
    : null
}

function toMinglerDetail(m: MockMingler) {
  const identity = m.identity
  const childrenNum = identity?.children ? parseInt(identity.children, 10) : NaN
  return {
    profile: profileOf(m),
    id: m.id,
    fullName: m.name,
    avatarUrl: null,
    avatarColor: m.color,
    initials: m.initials,
    email: m.email,
    phone: m.phone,
    status: m.status as 'ACTIVE' | 'SUSPENDED',
    isPromingler: resolveIsPromingler(m),
    suspendedAt: null,
    joinedAt: m.joined,
    totalBookings: m.bookings,
    loyaltyPoints: m.points,
    about: identity
      ? {
          birthdate: identity.birthdate,
          energyDrive: identity.energyDrive,
          relationshipStatus: identity.relationshipStatus,
          children: Number.isNaN(childrenNum) ? undefined : childrenNum,
          professionIndustry: identity.professionIndustry,
          profession: identity.profession,
          personalInterests: identity.personalInterests?.join(', '),
          footballTeam: identity.footballTeam,
          pets: identity.pets,
          budget: identity.budget,
          enneagramType: identity.enneagramType,
        }
      : undefined,
  }
}

const SORT_GETTERS: Record<string, (m: MockMingler) => string | number> = {
  name: (m) => m.name,
  phone: (m) => m.phone,
  email: (m) => m.email,
  joined_at: (m) => m.joined,
  bookings: (m) => m.bookings,
  loyalty_points: (m) => m.points,
  status: (m) => m.status,
}

const ACTIVE_BOOKING_STATUSES = new Set(['PENDING', 'CONFIRMED'])

function countActiveBookings(): number {
  return mockMinglerBookings.filter((b) => ACTIVE_BOOKING_STATUSES.has(b.status.toUpperCase()))
    .length
}

// ── Eating preferences — a dynamic Q&A catalogue (mirrors the J6 Preference
// Questions module); reuses a couple of real question texts for realism.
const EATING_PREFERENCES_FIXTURE = [
  {
    questionId: 'pq1',
    question: 'How often do you eat out?',
    type: 'SINGLE_SELECT' as const,
    selectedOptions: [{ id: 'pq1-opt2', text: '4-6 times a month' }],
  },
  {
    questionId: 'pq2',
    question: 'What are your favourite cuisines?',
    type: 'MULTI_SELECT' as const,
    selectedOptions: [
      { id: 'pq2-opt1', text: 'Italian' },
      { id: 'pq2-opt2', text: 'Lebanese' },
    ],
  },
  {
    questionId: 'pq5',
    question: 'Do you have any dietary requirements?',
    type: 'MULTI_SELECT' as const,
    selectedOptions: [],
  },
  {
    questionId: 'pq7',
    question: 'Are you open to group dining?',
    type: 'SINGLE_SELECT' as const,
    selectedOptions: [{ id: 'pq7-opt1', text: 'Yes' }],
  },
]

// ── Payment methods — mutable in-memory store so set-default persists. ──
function parseExpiry(expiry: string): { expiryMonth: number; expiryYear: number } {
  const [mm, yy] = expiry.split('/')
  return { expiryMonth: Number(mm), expiryYear: 2000 + Number(yy) }
}

const paymentMethodsStore = mockPaymentMethods.map((pm) => {
  const cardType: 'CREDIT' | 'DEBIT' = pm.type.toLowerCase().includes('debit') ? 'DEBIT' : 'CREDIT'
  return {
    paymentMethodId: pm.id,
    brand: pm.network.toUpperCase(),
    last4: pm.last4,
    ...parseExpiry(pm.expiry),
    isDefault: pm.isDefault,
    cardType,
  }
})

export const minglersHandlers = [
  // GET /api/v1/minglers — paginated directory (search/sort/filter)
  http.get(BASE, ({ request }) => {
    const url = new URL(request.url)
    const page = Number(url.searchParams.get('page') ?? 1)
    const pageSize = Number(url.searchParams.get('pageSize') ?? 25)
    const sortBy = url.searchParams.get('sortBy') ?? 'joined_at'
    const sortOrder = url.searchParams.get('sortOrder') === 'asc' ? 'asc' : 'desc'
    const name = (url.searchParams.get('name') ?? '').trim().slice(0, 100)
    const phone = (url.searchParams.get('phone') ?? '').trim().slice(0, 100)
    const email = (url.searchParams.get('email') ?? '').trim().slice(0, 100)
    const joinedFrom = url.searchParams.get('joinedFrom')
    const joinedTo = url.searchParams.get('joinedTo')
    const statuses = url.searchParams.getAll('statuses')

    let items = [...mockMinglers]

    if (name) items = items.filter((m) => m.name.toLowerCase().includes(name.toLowerCase()))
    if (phone) items = items.filter((m) => m.phone.toLowerCase().includes(phone.toLowerCase()))
    if (email) items = items.filter((m) => m.email.toLowerCase().includes(email.toLowerCase()))
    if (joinedFrom) items = items.filter((m) => m.joined >= joinedFrom)
    if (joinedTo) items = items.filter((m) => m.joined <= joinedTo)
    if (statuses.length) items = items.filter((m) => statuses.includes(m.status))

    const sortGetter = SORT_GETTERS[sortBy] ?? SORT_GETTERS.joined_at
    items = [...items].sort((a, b) => {
      const [va, vb] = [sortGetter(a), sortGetter(b)]
      const cmp = va < vb ? -1 : va > vb ? 1 : 0
      return sortOrder === 'asc' ? cmp : -cmp
    })

    const totalItems = items.length
    const totalPages = Math.max(1, Math.ceil(totalItems / pageSize))
    const start = (page - 1) * pageSize

    return HttpResponse.json(
      envelope({
        items: items.slice(start, start + pageSize).map(toMinglerListItem),
        pagination: { page, pageSize, totalItems, totalPages },
      }),
    )
  }),

  // GET /api/v1/minglers/prominglers/active — active Pro Minglers lookup for
  // the interest-table Promingler select. Registered before `:id` (distinct
  // 2-segment path, so no collision, but kept explicit).
  http.get(`${BASE}/prominglers/active`, () => {
    const items = mockMinglers
      .filter((m) => resolveIsPromingler(m))
      .map((m) => ({ id: m.id, fullName: m.name, phone: m.phone, email: m.email }))
    return HttpResponse.json(envelope({ items }))
  }),

  // POST /api/v1/minglers — the admin adds a Mingler
  http.post(BASE, async ({ request }) => {
    const body = (await request.json()) as MinglerProfileInput
    const taken = duplicateOf(body)
    if (taken) return taken
    const id = `m-new-${String(mockMinglers.length + 1)}`
    const m = {
      ...mockMinglers[0],
      id,
      name: body.fullName,
      email: body.email,
      phone: body.phone,
      joined: new Date().toISOString().slice(0, 10),
      bookings: 0,
      points: 0,
      status: 'ACTIVE',
      initials: initialsOf(body.fullName),
      identity: undefined,
    } as unknown as MockMingler
    mockMinglers.unshift(m)
    savedProfiles.set(id, body)
    prominglerOverrides.set(id, Boolean(body.isProMingler))
    return HttpResponse.json(envelope(toMinglerDetail(m)), { status: 201 })
  }),

  // PATCH /api/v1/minglers/:id — the admin edits a Mingler
  http.patch(`${BASE}/:id`, async ({ params, request }) => {
    const m = mockMinglers.find((x) => x.id === params.id)
    if (!m) return errorEnvelope('ERR_MINGLER_NOT_FOUND', 'Mingler not found.', 404)
    const body = { ...profileOf(m), ...((await request.json()) as Partial<MinglerProfileInput>) }
    const taken = duplicateOf(body, m.id)
    if (taken) return taken
    Object.assign(m, {
      name: body.fullName,
      email: body.email,
      phone: body.phone,
      initials: initialsOf(body.fullName),
    })
    savedProfiles.set(m.id, body)
    if (body.isProMingler !== undefined) prominglerOverrides.set(m.id, body.isProMingler)
    return HttpResponse.json(envelope(toMinglerDetail(m)))
  }),

  // DELETE /api/v1/minglers/:id — removes the account; past bookings keep the name
  http.delete(`${BASE}/:id`, ({ params }) => {
    const index = mockMinglers.findIndex((x) => x.id === params.id)
    if (index < 0) return errorEnvelope('ERR_MINGLER_NOT_FOUND', 'Mingler not found.', 404)
    mockMinglers.splice(index, 1)
    return HttpResponse.json(
      envelope({ id: String(params.id), deleted: true, bookingsCancelled: 1 }),
    )
  }),

  // GET /api/v1/minglers/:id — full detail record
  http.get(`${BASE}/:id`, ({ params }) => {
    const m = mockMinglers.find((x) => x.id === params.id)
    return m
      ? HttpResponse.json(envelope(toMinglerDetail(m)))
      : HttpResponse.json({ message: 'Not found' }, { status: 404 })
  }),

  http.get(`${BASE}/:id/bookings`, () => HttpResponse.json(mockMinglerBookings)),

  // GET /api/v1/minglers/:id/bookings/count-active — Suspend modal warning
  http.get(`${BASE}/:id/bookings/count-active`, ({ params }) => {
    const m = mockMinglers.find((x) => x.id === params.id)
    if (!m) return errorEnvelope('ERR_MINGLER_NOT_FOUND', 'Mingler not found.', 404)
    return HttpResponse.json(envelope({ count: countActiveBookings() }))
  }),

  // POST /api/v1/minglers/:id/suspend
  http.post(`${BASE}/:id/suspend`, async ({ params, request }) => {
    const m = mockMinglers.find((x) => x.id === params.id)
    if (!m) return errorEnvelope('ERR_MINGLER_NOT_FOUND', 'Mingler not found.', 404)
    if (m.status !== 'ACTIVE') {
      return errorEnvelope(
        'ERR_MINGLER_ALREADY_ACTIONED',
        'This Mingler has already been actioned by another admin.',
        409,
        { currentStatus: m.status },
      )
    }
    const body = (await request.json()) as { reason: string }
    const bookingsCancelled = countActiveBookings()
    m.status = 'SUSPENDED'
    return HttpResponse.json(
      envelope({
        id: m.id,
        status: 'SUSPENDED' as const,
        suspendedAt: new Date().toISOString(),
        suspendedReason: body.reason,
        bookingsCancelled,
      }),
    )
  }),

  // POST /api/v1/minglers/:id/reactivate
  http.post(`${BASE}/:id/reactivate`, ({ params }) => {
    const m = mockMinglers.find((x) => x.id === params.id)
    if (!m) return errorEnvelope('ERR_MINGLER_NOT_FOUND', 'Mingler not found.', 404)
    if (m.status !== 'SUSPENDED') {
      return errorEnvelope(
        'ERR_MINGLER_ALREADY_ACTIONED',
        'This Mingler has already been actioned by another admin.',
        409,
        { currentStatus: m.status },
      )
    }
    m.status = 'ACTIVE'
    return HttpResponse.json(
      envelope({ id: m.id, status: 'ACTIVE' as const, reactivatedAt: new Date().toISOString() }),
    )
  }),

  // PATCH /api/v1/minglers/:id/promingler
  http.patch(`${BASE}/:id/promingler`, async ({ params, request }) => {
    const m = mockMinglers.find((x) => x.id === params.id)
    if (!m) return errorEnvelope('ERR_MINGLER_NOT_FOUND', 'Mingler not found.', 404)
    const body = (await request.json()) as { isPromingler: boolean }
    prominglerOverrides.set(m.id, body.isPromingler)
    return HttpResponse.json(envelope({ id: m.id, isPromingler: body.isPromingler }))
  }),

  // GET /api/v1/minglers/:id/eating-preferences
  http.get(`${BASE}/:id/eating-preferences`, ({ params }) => {
    const m = mockMinglers.find((x) => x.id === params.id)
    if (!m) return errorEnvelope('ERR_MINGLER_NOT_FOUND', 'Mingler not found.', 404)
    return HttpResponse.json(envelope({ items: EATING_PREFERENCES_FIXTURE }))
  }),

  // GET /api/v1/minglers/:id/payment-methods
  http.get(`${BASE}/:id/payment-methods`, ({ params }) => {
    const m = mockMinglers.find((x) => x.id === params.id)
    if (!m) return errorEnvelope('ERR_MINGLER_NOT_FOUND', 'Mingler not found.', 404)
    return HttpResponse.json(envelope({ items: paymentMethodsStore }))
  }),

  // POST /api/v1/minglers/:id/payment-methods/:pmId/set-default
  http.post(`${BASE}/:id/payment-methods/:pmId/set-default`, ({ params }) => {
    const target = paymentMethodsStore.find((pm) => pm.paymentMethodId === params.pmId)
    if (!target) {
      return errorEnvelope('ERR_PAYMENT_METHOD_NOT_FOUND', 'Payment method not found.', 404)
    }
    paymentMethodsStore.forEach((pm) => {
      pm.isDefault = pm.paymentMethodId === target.paymentMethodId
    })
    return HttpResponse.json(envelope({ paymentMethodId: target.paymentMethodId, isDefault: true }))
  }),
]
