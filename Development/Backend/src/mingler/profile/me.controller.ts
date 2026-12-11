import crypto from 'node:crypto'
import { Controller, Delete, Get, HttpCode, Inject, Patch, Put, Req, UseGuards } from '@nestjs/common'
import type { Request } from 'express'
import { eq } from 'drizzle-orm'
import { apiError } from '../../common/errors'
import { Body } from '../../common/http'
import { DB, type Db } from '../../db/database'
import { bucketObjects } from '../../db/schema'
import { MinglersService, type Mingler } from '../../shared/minglers/minglers.service'
import { CurrentMingler, MinglerGuard } from '../access/mingler.guard'

/** Profile photos: JPEG, PNG or WebP up to 5 MB, recognised by their first bytes. */
const PHOTO_MAX_BYTES = 5 * 1024 * 1024
const PHOTO_TYPES: { type: string; ext: string; magic: (b: Buffer) => boolean }[] = [
  { type: 'image/jpeg', ext: 'jpg', magic: (b) => b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff },
  { type: 'image/png', ext: 'png', magic: (b) => b.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) },
  { type: 'image/webp', ext: 'webp', magic: (b) => b.subarray(0, 4).toString('latin1') === 'RIFF' && b.subarray(8, 12).toString('latin1') === 'WEBP' },
]

/** What a Mingler may change about themselves (not loyalty points, status or Pro). */
const EDITABLE = ['fullName', 'email', 'phone', 'dateOfBirth', 'gender', 'city', 'area', 'interestIds', 'restrictions', 'favouriteCuisines', 'about', 'preferences'] as const

/** The signed-in Mingler's own profile (GM-3): /mingler/api/v1/me */
@Controller('mingler/api/v1/me')
@UseGuards(MinglerGuard)
export class MinglerMeController {
  constructor(
    private readonly minglers: MinglersService,
    @Inject(DB) private readonly db: Db,
  ) {}

  @Get()
  async me(@CurrentMingler() m: Mingler) {
    return { success: true, data: await this.minglers.appProfile(m) }
  }

  @Patch()
  async update(@CurrentMingler() m: Mingler, @Body() body: Record<string, unknown>) {
    const input = Object.fromEntries(EDITABLE.filter((k) => body[k] !== undefined).map((k) => [k, body[k]]))
    const updated = await this.minglers.update(m.id, input)
    return { success: true, data: await this.minglers.appProfile(updated) }
  }

  /** The photo's bytes as the request body, with its Content-Type. */
  @Put('photo')
  @HttpCode(200)
  async photo(@CurrentMingler() m: Mingler, @Req() req: Request) {
    const bytes = Buffer.isBuffer(req.body) ? req.body : Buffer.alloc(0)
    const kind = PHOTO_TYPES.find((t) => t.type === String(req.headers['content-type'] ?? '').split(';')[0]!.trim())
    if (!kind || !kind.magic(bytes)) throw apiError(415, 'ERR_UNSUPPORTED_TYPE', 'Choose a JPEG, PNG or WebP photo.')
    if (bytes.length > PHOTO_MAX_BYTES) throw apiError(413, 'ERR_FILE_TOO_LARGE', 'Choose a photo under 5 MB.')
    const key = `minglers/${m.id}/${crypto.randomUUID()}.${kind.ext}`
    await this.db.insert(bucketObjects).values({ key, bytes, contentType: kind.type })
    if (m.photoId) await this.db.delete(bucketObjects).where(eq(bucketObjects.key, m.photoId))
    const updated = await this.minglers.setPhoto(m.id, key)
    return { success: true, data: await this.minglers.appProfile(updated) }
  }

  @Delete('photo')
  async removePhoto(@CurrentMingler() m: Mingler) {
    if (m.photoId) await this.db.delete(bucketObjects).where(eq(bucketObjects.key, m.photoId))
    const updated = await this.minglers.setPhoto(m.id, null)
    return { success: true, data: await this.minglers.appProfile(updated) }
  }
}
