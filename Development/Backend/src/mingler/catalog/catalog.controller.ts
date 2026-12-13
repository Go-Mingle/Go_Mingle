import { Controller, Get, Inject } from '@nestjs/common'
import { asc } from 'drizzle-orm'
import { DB, type Db } from '../../db/database'
import { amenities, interests, preferenceOptions, preferenceQuestions } from '../../db/schema'
import { CUISINES, ENERGY_DRIVES, GENDERS, RESTRICTIONS } from '../../shared/minglers/minglers.service'

/**
 * The lists the Mingler app's onboarding, profile and filters choose from:
 * /mingler/api/v1/catalog. Public, so a guest can browse and filter too.
 */
@Controller('mingler/api/v1/catalog')
export class MinglerCatalogController {
  constructor(@Inject(DB) private readonly db: Db) {}

  @Get()
  async catalog() {
    const [interestRows, amenityRows, questions, options] = await Promise.all([
      this.db.select().from(interests).orderBy(asc(interests.seq)),
      this.db.select().from(amenities).orderBy(asc(amenities.seq)),
      this.db.select().from(preferenceQuestions),
      this.db.select().from(preferenceOptions),
    ])
    return {
      success: true,
      data: {
        interests: interestRows.map((i) => ({ id: i.id, name: i.name, groupName: i.groupName })),
        // No upper limit: a Mingler may pick as many interests as they like.
        interestLimits: { min: 3, max: null },
        restrictions: RESTRICTIONS,
        cuisines: CUISINES,
        cuisineLimit: 3,
        genders: GENDERS,
        energyDrives: ENERGY_DRIVES,
        amenities: amenityRows.map((a) => ({ id: a.id, name: a.name, iconUrl: a.iconUrl })),
        preferenceQuestions: questions
          .sort((a, b) => a.questionOrder - b.questionOrder)
          .map((q) => ({
            id: q.id,
            question: q.question,
            type: q.type === 'MULTI_SELECT' ? 'MULTI_SELECT' : 'SINGLE_SELECT',
            options: options
              .filter((o) => o.questionId === q.id)
              .sort((a, b) => a.displayOrder - b.displayOrder)
              .map((o) => ({ id: o.id, text: o.text })),
          })),
      },
    }
  }
}
