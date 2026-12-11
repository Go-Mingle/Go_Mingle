import { Inject, Injectable } from '@nestjs/common'
import { and, count, eq, gt } from 'drizzle-orm'
import { DB, type Db } from '../../db/database'
import { smsLog } from '../../db/schema'

export type SmsStatus = 'SENT' | 'FAILED' | 'LOGGED'

/**
 * Text messages to Minglers' phones.
 *
 * GoMingle is used on the team's own phones and no SMS provider is paid for,
 * so a message is printed in the server log and recorded as LOGGED. A provider
 * can be added here later without touching the callers.
 */
@Injectable()
export class SmsService {
  constructor(@Inject(DB) private readonly db: Db) {}

  async send(purpose: string, toPhone: string, text: string): Promise<SmsStatus> {
    const status: SmsStatus = 'LOGGED'
    if (process.env.NODE_ENV !== 'test') console.log(`[sms] to ${toPhone}: ${text}`)
    await this.db
      .insert(smsLog)
      .values({ purpose, toPhone, status, provider: 'none', createdAt: new Date().toISOString() })
      .catch(() => undefined)
    return status
  }

  /** How many messages for `purpose` went to this number since `sinceIso`. */
  async sentSince(purpose: string, toPhone: string, sinceIso: string): Promise<number> {
    const [row] = await this.db
      .select({ n: count() })
      .from(smsLog)
      .where(and(eq(smsLog.purpose, purpose), eq(smsLog.toPhone, toPhone), gt(smsLog.createdAt, sinceIso)))
    return row?.n ?? 0
  }
}
