import { index, pgTable, serial, text } from 'drizzle-orm/pg-core'

/**
 * Every text message the API tried to send, newest last. No SMS provider is
 * paid for yet, so messages are LOGGED (printed in the server log); the log
 * also limits how many codes one number can be sent.
 */
export const smsLog = pgTable(
  'sms_log',
  {
    id: serial('id').primaryKey(),
    /** What the message was for, e.g. mingler_sign_in_code. */
    purpose: text('purpose').notNull(),
    /** +923XXXXXXXXX */
    toPhone: text('to_phone').notNull(),
    /** SENT | FAILED | LOGGED (no provider configured) */
    status: text('status').notNull(),
    provider: text('provider').notNull(),
    error: text('error'),
    createdAt: text('created_at').notNull(),
  },
  (t) => [index('sms_log_phone_created').on(t.toPhone, t.createdAt)],
)
