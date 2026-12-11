import { Controller, HttpCode, Post, Req, Res } from '@nestjs/common'
import type { Request, Response } from 'express'
import { Body } from '../../common/http'
import { bearer, MINGLER_AUDIENCE, TokensService } from '../../auth/tokens.service'
import { MinglerAuthService } from './mingler-auth.service'

/**
 * Mingler app sign-up and log-in: /mingler/api/v1/auth/*
 *
 *   POST code      { phone | email, intent }       sends a 6-digit code
 *   POST verify    { phone | email, intent, code } signs in, or opens a sign-up
 *   POST register  { signupToken, ...profile }     creates the account
 *   POST refresh   { refreshToken }
 *   POST logout
 */
@Controller('mingler/api/v1/auth')
export class MinglerAuthController {
  constructor(
    private readonly auth: MinglerAuthService,
    private readonly tokens: TokensService,
  ) {}

  @Post('code')
  @HttpCode(200)
  async code(@Body() body: Record<string, unknown>) {
    return { success: true, data: await this.auth.sendCode(body) }
  }

  @Post('verify')
  @HttpCode(200)
  async verify(@Body() body: Record<string, unknown>) {
    return { success: true, data: await this.auth.verify(body) }
  }

  @Post('register')
  @HttpCode(201)
  async register(@Body() body: Record<string, unknown>) {
    return { success: true, data: await this.auth.register(body) }
  }

  @Post('refresh')
  @HttpCode(200)
  async refresh(@Body() body: { refreshToken?: unknown }) {
    return { success: true, data: await this.auth.refresh(body.refreshToken) }
  }

  @Post('logout')
  async logout(@Req() req: Request, @Res() res: Response) {
    const { claims } = this.tokens.verify(bearer(req), MINGLER_AUDIENCE)
    if (claims) await this.tokens.revokeUser(claims.sub)
    res.status(204).end()
  }
}
