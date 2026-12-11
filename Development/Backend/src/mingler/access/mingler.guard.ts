import { CanActivate, createParamDecorator, ExecutionContext, Injectable } from '@nestjs/common'
import type { Request } from 'express'
import { apiError } from '../../common/errors'
import { bearer, MINGLER_AUDIENCE, TokensService } from '../../auth/tokens.service'
import { MinglersService, type Mingler } from '../../shared/minglers/minglers.service'

export type MinglerRequest = Request & { mingler?: Mingler }

/** The signed-in Mingler for a request; throws the app's auth errors. */
export async function resolveMingler(req: Request, tokens: TokensService, minglers: MinglersService): Promise<Mingler> {
  const { claims, error } = tokens.verify(bearer(req), MINGLER_AUDIENCE)
  if (!claims) throw apiError(401, error ?? 'ERR_TOKEN_INVALID', 'Authentication required')
  const m = await minglers.find(claims.sub)
  if (!m) throw apiError(401, 'ERR_TOKEN_INVALID', 'Unknown account')
  if (m.status !== 'ACTIVE') throw apiError(403, 'ERR_ACCOUNT_SUSPENDED', 'Your account is suspended.', { reason: m.suspendedReason })
  return m
}

/** Mingler app routes that need a signed-in, active Mingler. */
@Injectable()
export class MinglerGuard implements CanActivate {
  constructor(
    private readonly tokens: TokensService,
    private readonly minglers: MinglersService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const req = context.switchToHttp().getRequest<MinglerRequest>()
    req.mingler = await resolveMingler(req, this.tokens, this.minglers)
    return true
  }
}

/** The signed-in Mingler (set by MinglerGuard). */
export const CurrentMingler = createParamDecorator((_d: unknown, ctx: ExecutionContext) => {
  return ctx.switchToHttp().getRequest<MinglerRequest>().mingler as Mingler
})
