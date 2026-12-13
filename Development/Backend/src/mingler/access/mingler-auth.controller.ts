import { Controller, Get, HttpCode, Post, Query, Req, Res } from '@nestjs/common'
import type { Request, Response } from 'express'
import { Body } from '../../common/http'
import { bearer, MINGLER_AUDIENCE, TokensService } from '../../auth/tokens.service'
import { config } from '../../config'
import { MinglerAuthService } from './mingler-auth.service'
import { googlePage } from './google-page'

/**
 * Mingler app sign-up and log-in: /mingler/api/v1/auth/*
 *
 *   POST code      { phone | email, intent }       sends a 6-digit code
 *   POST verify    { phone | email, intent, code } signs in, or opens a sign-up
 *   POST register  { signupToken, ...profile }     creates the account
 *   GET  google?state=…           the "Continue with Google" page the app opens in the browser
 *   POST google/complete { state, credential }  that page hands Google's answer over
 *   POST google/claim    { state }              the app collects it (404 GOOGLE_PENDING until then)
 *   POST google    { credential }   the same, for a Google ID token the app got itself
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

  @Get('google')
  googlePage(@Query('state') state: unknown, @Res() res: Response) {
    res.setHeader('Cache-Control', 'no-store')
    res.setHeader('Referrer-Policy', 'no-referrer')
    try {
      this.auth.handoffState(state)
    } catch {
      return res.status(400).type('html').send(googlePage({ kind: 'invalid' }))
    }
    if (!config.googleClientId) return res.status(503).type('html').send(googlePage({ kind: 'off' }))
    return res.type('html').send(googlePage({ kind: 'ready', clientId: config.googleClientId, state: String(state) }))
  }

  @Post('google')
  @HttpCode(200)
  async google(@Body() body: { credential?: unknown }) {
    return { success: true, data: await this.auth.google(body.credential) }
  }

  @Post('google/complete')
  @HttpCode(200)
  async googleComplete(@Body() body: { state?: unknown; credential?: unknown }) {
    await this.auth.completeHandoff(body.state, body.credential)
    return { success: true, data: { done: true } }
  }

  @Post('google/claim')
  async googleClaim(@Body() body: { state?: unknown }, @Res() res: Response) {
    const result = await this.auth.claimHandoff(body.state)
    res.status(result.status).json(result.body)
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
