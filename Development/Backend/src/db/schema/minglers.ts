import { boolean, integer, jsonb, pgTable, serial, text, uniqueIndex } from 'drizzle-orm/pg-core'
import { sql } from 'drizzle-orm'

/** The "about" answers from onboarding and the profile (Figma: Onboarding, Profile). */
export interface MinglerAbout {
  energyDrive?: string
  relationshipStatus?: string
  children?: number
  professionIndustry?: string
  profession?: string
  footballTeam?: string
  cricketTeam?: string
  pets?: string
  budget?: string
  enneagramType?: string
}

/**
 * Minglers: the people who book seats in the Mingler app. Admins can also add,
 * edit, suspend and delete them from the Admin Panel.
 *
 * status  ACTIVE | SUSPENDED | DELETED
 *
 * Deleting removes the account and its profile details, but keeps the row (and
 * the name) so past bookings and escrow entries still read correctly.
 */
export const minglers = pgTable(
  'minglers',
  {
    id: text('id').primaryKey(),
    seq: serial('seq').notNull(),
    fullName: text('full_name').notNull(),
    /** Optional for app sign-ups that started with a phone number; at least one of email and phone is set. */
    email: text('email'),
    /** +92 format, as entered. Optional for app sign-ups that started with an email. */
    phone: text('phone'),
    /** YYYY-MM-DD */
    dateOfBirth: text('date_of_birth'),
    /** MALE | FEMALE | PREFER_NOT_TO_SAY */
    gender: text('gender'),
    city: text('city'),
    area: text('area'),
    /** Interest ids from the Interests catalogue: 3 to 10, or none yet. */
    interestIds: jsonb('interest_ids').$type<string[]>().notNull().default([]),
    /** Culinary restrictions: Halal, Vegetarian, Vegan, No beef. */
    restrictions: jsonb('restrictions').$type<string[]>().notNull().default([]),
    /** Up to 3 of Pakistani, Thai, French, Korean, Italian. */
    favouriteCuisines: jsonb('favourite_cuisines').$type<string[]>().notNull().default([]),
    about: jsonb('about').$type<MinglerAbout>().notNull().default({}),
    /** Eating preferences: preference question id → chosen option ids. */
    preferences: jsonb('preferences').$type<Record<string, string[]>>().notNull().default({}),
    isProMingler: boolean('is_pro_mingler').notNull().default(false),
    proMinglerSince: text('pro_mingler_since'),
    loyaltyPoints: integer('loyalty_points').notNull().default(0),
    avatarColor: text('avatar_color').notNull().default('#FF6F5A'),
    status: text('status').notNull().default('ACTIVE'),
    suspendedAt: text('suspended_at'),
    suspendedReason: text('suspended_reason'),
    deletedAt: text('deleted_at'),
    /** Profile photo shown in the app: an uploaded file id (served by the API), or null for the initials avatar. */
    photoId: text('photo_id'),
    lastSignInAt: text('last_sign_in_at'),
    /** Who added the account: an admin's name, or "Mingler app". */
    createdBy: text('created_by').notNull(),
    createdAt: text('created_at').notNull(),
    updatedAt: text('updated_at').notNull(),
  },
  (t) => [
    uniqueIndex('minglers_email_live')
      .on(t.email)
      .where(sql`${t.status} <> 'DELETED'`),
    uniqueIndex('minglers_phone_live')
      .on(t.phone)
      .where(sql`${t.status} <> 'DELETED'`),
  ],
)
