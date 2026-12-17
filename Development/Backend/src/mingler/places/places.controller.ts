import { Controller, Get, Query } from '@nestjs/common'
import { PlacesService } from './places.service'

/**
 * /mingler/api/v1/places: the address at a point (GM-375), for Home's
 * location line and for filling city and area on the profile. Public, so a
 * guest's Home can name where they are too.
 *
 *   GET places/reverse?lat=24.81&lng=67.03
 */
@Controller('mingler/api/v1/places')
export class MinglerPlacesController {
  constructor(private readonly places: PlacesService) {}

  @Get('reverse')
  async reverse(@Query('lat') lat: string, @Query('lng') lng: string) {
    return { success: true, data: await this.places.reverse(lat, lng) }
  }
}
