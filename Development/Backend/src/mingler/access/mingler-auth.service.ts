import { Injectable } from '@nestjs/common'
import { apiError } from '../../common/errors'
import { CodesService } from '../../auth/codes.service'
import { MINGLER_AUDIENCE, TokensService } from '../../auth/tokens.service'
import { MailService } from '../../shared/email/mail.service'
import { SmsService } from '../../shared/sms/sms.service'
import { MinglersService, normalisePhone, type Mingler } from '../../shared/minglers/minglers.service'

/** How a Mingler identifies themselves: the phone number or the email they typed. */
export type Identity = { kind: 'phone'; value: string } | { kind: 'email'; value: string }

export type Intent = 'signup' | 'signin'

const CODE_PURPOSE = 'mingler-code'
const SMS_PURPOSE = 'mingler_sign_in_code'
const EMAIL_TEMPLATE = 'mingler_sign_in_code'
const SIGNUP_PURPOSE = 'mingler-signup'
/** Minutes a code works. */
export const CODE_MINUTES = 10
/** Seconds before the app offers "Request another code". */
export const RESEND_AFTER_SECONDS = 30
/** Codes one number or address can be sent per window. */
const MAX_CODES_PER_WINDOW = 5
const WINDOW_MINUTES = 15
/** Minutes a verified sign-up stays open to finish the profile steps. */
const SIGNUP_MINUTES = 30

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/

/** +92 300 •••• 567 */
export const maskPhone = (p: string) => `${p.slice(0, 3)} ${p.slice(3, 6)} •••• ${p.slice(-3)}`
/** sa••••@gmail.com */
export const maskEmail = (e: string) => {
  const [user, domain] = e.split('@')
  return `${user!.slice(0, 2)}••••@${domain}`
}

/**
 * Passwordless sign-in for the Mingler app (GM-1, GM-2): a Mingler types a
 * mobile number or an email, gets a 6-digit code, and is in. The code goes to
 * every way the account can be reached (text message and email).
 */
@Injectable()
export class MinglerAuthService {
  constructor(
    private readonly minglers: MinglersService,
    private readonly codes: CodesService,
    private readonly tokens: TokensService,
    private readonly mail: MailService,
    private readonly sms: SmsService,
  ) {}

  /** Reads `{ phone }` or `{ email }` from a request body. */
  identity(body: { phone?: unknown; email?: unknown }): Identity {
    const hasPhone = body.phone !== undefined && body.phone !== null && String(body.phone).trim() !== ''
    const hasEmail = body.email !== undefined && body.email !== null && String(body.email).trim() !== ''
    if (hasPhone === hasEmail) {
      throw apiError(422, 'ERR_VALIDATION', 'Enter a mobile number or an email address.', { fields: { phone: 'Enter a mobile number or an email address.' } })
    }
    if (hasPhone) {
      const phone = normalisePhone(body.phone)
      if (!phone) throw apiError(422, 'ERR_VALIDATION', 'Enter a valid mobile number.', { fields: { phone: 'Enter a Pakistani mobile number, e.g. 300 1234567.' } })
      return { kind: 'phone', value: phone }
    }
    const email = String(body.email).trim().toLowerCase()
    if (!EMAIL_RE.test(email) || email.length > 120) throw apiError(422, 'ERR_VALIDATION', 'Enter a valid email address.', { fields: { email: 'Enter a valid email address.' } })
    return { kind: 'email', value: email }
  }

  intent(raw: unknown): Intent {
    if (raw === 'signup' || raw === 'signin') return raw
    throw apiError(422, 'ERR_VALIDATION', 'Say whether this is a sign-up or a log-in.', { fields: { intent: 'Send signup or signin.' } })
  }

  account(id: Identity): Promise<Mingler | null> {
    return id.kind === 'phone' ? this.minglers.byPhone(id.value) : this.minglers.byEmail(id.value)
  }

  /** Refuses a sign-in for an account that doesn't exist, or a sign-up for one that does. */
  private checkIntent(intent: Intent, id: Identity, account: Mingler | null): void {
    const what = id.kind === 'phone' ? 'number' : 'email'
    if (intent === 'signin' && !account) {
      throw apiError(404, 'ERR_NO_ACCOUNT', `No GoMingle account uses this ${what}. Sign up to create one.`)
    }
    if (intent === 'signup' && account) {
      throw apiError(409, 'ERR_ALREADY_REGISTERED', `This ${what} already has a GoMingle account. Log in instead.`)
    }
    if (account && account.status !== 'ACTIVE') {
      throw apiError(403, 'ERR_ACCOUNT_SUSPENDED', 'Your account is suspended.', { reason: account.suspendedReason })
    }
  }

  /** The key a code is stored under: the account once there is one, else what was typed. */
  private codeKey(id: Identity, account: Mingler | null): string {
    return account ? `id:${account.id}` : `${id.kind}:${id.value}`
  }

  /** Where the code goes: every channel the account has, or the one being signed up with. */
  private channels(id: Identity, account: Mingler | null): { phone: string | null; email: string | null } {
    if (account) return { phone: account.phone, email: account.email }
    return id.kind === 'phone' ? { phone: id.value, email: null } : { phone: null, email: id.value }
  }

  private async throttle(to: { phone: string | null; email: string | null }): Promise<void> {
    const since = new Date(Date.now() - WINDOW_MINUTES * 60_000).toISOString()
    const sent = Math.max(
      to.phone ? await this.sms.sentSince(SMS_PURPOSE, to.phone, since) : 0,
      to.email ? await this.mail.sentSince(EMAIL_TEMPLATE, to.email, since) : 0,
    )
    if (sent >= MAX_CODES_PER_WINDOW) {
      throw apiError(429, 'ERR_TOO_MANY_REQUESTS', `Too many codes requested. Please wait ${WINDOW_MINUTES} minutes and try again.`)
    }
  }

  async sendCode(body: { phone?: unknown; email?: unknown; intent?: unknown }) {
    const intent = this.intent(body.intent)
    const id = this.identity(body)
    const account = await this.account(id)
    this.checkIntent(intent, id, account)
    const to = this.channels(id, account)
    await this.throttle(to)
    const code = await this.codes.issue(CODE_PURPOSE, this.codeKey(id, account), CODE_MINUTES)
    const name = account?.fullName.split(' ')[0] ?? 'there'
    if (to.phone) await this.sms.send(SMS_PURPOSE, to.phone, `${code} is your GoMingle code. It works for ${CODE_MINUTES} minutes. Don't share it with anyone.`)
    if (to.email) await this.mail.send(EMAIL_TEMPLATE, { email: to.email, name: account?.fullName ?? null }, { code, minutes: CODE_MINUTES, name })
    return {
      sentTo: { phone: to.phone ? maskPhone(to.phone) : null, email: to.email ? maskEmail(to.email) : null },
      expiresInSeconds: CODE_MINUTES * 60,
      resendAfterSeconds: RESEND_AFTER_SECONDS,
    }
  }

  async verify(body: { phone?: unknown; email?: unknown; intent?: unknown; code?: unknown }) {
    const intent = this.intent(body.intent)
    const id = this.identity(body)
    const code = String(body.code ?? '').trim()
    if (!/^\d{6}$/.test(code)) throw apiError(422, 'ERR_VALIDATION', 'Enter the 6-digit code.', { fields: { code: 'Enter the 6-digit code.' } })
    const account = await this.account(id)
    this.checkIntent(intent, id, account)
    const key = this.codeKey(id, account)
    const result = await this.codes.check(CODE_PURPOSE, key, code)
    if (result === 'expired') throw apiError(400, 'CODE_EXPIRED', 'This code has expired. Request another code.')
    if (result === 'mismatch') throw apiError(400, 'CODE_MISMATCH', 'That code is incorrect. Check it and try again.')
    await this.codes.clear(CODE_PURPOSE, key)

    if (account) {
      await this.minglers.recordSignIn(account.id)
      return { isNew: false as const, ...(await this.issue(account)) }
    }
    const signupToken = this.tokens.issueStepToken(`${id.kind}:${id.value}`, SIGNUP_PURPOSE, SIGNUP_MINUTES * 60)
    return { isNew: true as const, signupToken, verified: { [id.kind]: id.value } }
  }

  /** Finishes a sign-up: the verified number or email plus the onboarding answers. */
  async register(body: Record<string, unknown>) {
    const subject = this.tokens.verifyStepToken(body.signupToken, SIGNUP_PURPOSE)
    if (!subject) throw apiError(401, 'SIGNUP_EXPIRED', 'Your sign-up has expired. Start again to get a new code.')
    const [kind, ...rest] = subject.split(':')
    const value = rest.join(':')
    const { signupToken: _t, isProMingler: _p, ...answers } = body
    const input = { ...answers, [kind === 'phone' ? 'phone' : 'email']: value }
    const existing = await this.account(kind === 'phone' ? { kind: 'phone', value } : { kind: 'email', value })
    if (existing) throw apiError(409, 'ERR_ALREADY_REGISTERED', 'This account already exists. Log in instead.')
    const m = await this.minglers.create(input, 'Mingler app', { fromApp: true })
    await this.minglers.recordSignIn(m.id)
    return this.issue(m)
  }

  async refresh(refreshToken: unknown) {
    const id = await this.tokens.consume(refreshToken, MINGLER_AUDIENCE)
    const m = id ? await this.minglers.find(id) : null
    if (!m || m.status !== 'ACTIVE') throw apiError(401, 'REFRESH_FAILED', 'Session expired')
    return this.issue(m)
  }

  private async issue(m: Mingler) {
    const pair = await this.tokens.issue({ id: m.id, email: m.email ?? '', fullName: m.fullName, roleName: 'mingler' }, MINGLER_AUDIENCE)
    return { ...pair, mingler: await this.minglers.appProfile(m) }
  }
}
