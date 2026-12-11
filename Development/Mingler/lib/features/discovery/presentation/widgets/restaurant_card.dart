import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/utils/formatters.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/widgets/table_cards.dart';

/// A restaurant in a list (GM-11): cover photo, name, cuisine, rating,
/// distance and its next interest table.
class RestaurantListCard extends StatelessWidget {
  const RestaurantListCard({required this.restaurant, required this.onTap, super.key});

  final RestaurantCard restaurant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final r = restaurant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(GmRadius.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              GmNetworkImage(url: r.coverPhotoUrl, height: 160, width: double.infinity),
              if (r.cuisine != null) Positioned(left: GmSpace.ml, top: GmSpace.ml, child: GmBadge(label: r.cuisine!)),
            ],
          ),
          const SizedBox(height: GmSpace.m),
          Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GmText.h5.copyWith(color: c.contentPrimary)),
          const SizedBox(height: GmSpace.xs),
          Wrap(
            spacing: GmSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RatingLabel(rating: r.rating, reviewCount: r.reviewCount),
              if (r.location.isNotEmpty) ...[
                Text('•', style: GmText.micro.copyWith(color: c.contentTertiary)),
                MetaItem(icon: Icons.location_on_outlined, label: r.location),
              ],
              if (r.distanceKm != null) ...[
                Text('•', style: GmText.micro.copyWith(color: c.contentTertiary)),
                MetaItem(icon: Icons.near_me_outlined, label: 'table.away'.tr(args: [GmFormat.distance(r.distanceKm!)])),
              ],
            ],
          ),
          if (r.nextTable != null) ...[
            const SizedBox(height: GmSpace.xs),
            MetaItem(
              icon: Icons.table_restaurant_outlined,
              label: 'restaurant.nextTable'.tr(args: [r.nextTable!.title, tableWhen(r.nextTable!)]),
              color: c.brand,
            ),
          ],
        ],
      ),
    );
  }
}

/// "★ 4.6 (128)", or "New" while there are no verified reviews yet.
class RatingLabel extends StatelessWidget {
  const RatingLabel({required this.rating, required this.reviewCount, super.key});

  final double? rating;
  final int reviewCount;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    if (rating == null || reviewCount == 0) {
      return MetaItem(icon: Icons.star_outline_rounded, label: 'restaurant.new'.tr(), color: c.gold);
    }
    return MetaItem(icon: Icons.star_rounded, label: '${rating!.toStringAsFixed(1)} ($reviewCount)', color: c.gold);
  }
}
