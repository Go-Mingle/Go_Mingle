import { Controller, Get, Param } from '@nestjs/common'
import { Query } from '../../common/http'
import { DiscoveryService } from './discovery.service'

/**
 * Restaurant discovery for the Mingler app (GM-9 to GM-13). Public, so guests
 * can browse before signing up.
 *
 *   GET tables                 ?when&interestIds&q&lat&lng&radiusKm&sort
 *   GET restaurants            ?lat&lng&q&cuisine&amenityIds&radiusKm&limit&offset
 *   GET restaurants/map        ?north&south&east&west[&lat&lng]
 *   GET restaurants/:id        [?lat&lng]
 */
@Controller('mingler/api/v1')
export class MinglerDiscoveryController {
  constructor(private readonly discovery: DiscoveryService) {}

  /** Interest tables for the Home feed: ?when=today|week|month&interestIds&q&lat&lng&radiusKm&sort=distance */
  @Get('tables')
  async tables(@Query() q: Record<string, string>) {
    return { success: true, data: await this.discovery.tables(q) }
  }

  @Get('restaurants')
  async list(@Query() q: Record<string, string>) {
    return { success: true, data: await this.discovery.search(q) }
  }

  @Get('restaurants/map')
  async map(@Query() q: Record<string, string>) {
    return { success: true, data: await this.discovery.inBounds(q) }
  }

  @Get('restaurants/:id')
  async detail(@Param('id') id: string, @Query() q: Record<string, string>) {
    return { success: true, data: await this.discovery.detail(id, q) }
  }
}
