import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/utils/formatters.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';

/// "Sat, Oct 24 • 4:00 PM – 5:00 PM"
String tableWhen(InterestTableCard t) {
  final parts = [
    if (t.date != null) GmFormat.day(t.date!),
    if (t.time != null) GmFormat.timeRange(t.time!, t.durationMinutes),
  ];
  return parts.join(' • ');
}

/// An icon and a short label, as in the card meta lines.
class MetaItem extends StatelessWidget {
  const MetaItem({required this.icon, required this.label, this.color, super.key});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final tint = color ?? c.contentSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: tint),
        const SizedBox(width: GmSpace.xxs + 1),
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GmText.micro.copyWith(color: tint))),
      ],
    );
  }
}

/// The status line under a table: coming soon, seats left, full or confirmed.
class TableStatusLine extends StatelessWidget {
  const TableStatusLine({required this.table, super.key});

  final InterestTableCard table;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final items = <Widget>[
      if (table.isFull)
        MetaItem(icon: Icons.event_busy_rounded, label: 'table.full'.tr(), color: c.brand)
      else if (table.isComingSoon)
        MetaItem(icon: Icons.calendar_today_outlined, label: 'table.comingSoon'.tr(), color: c.brand)
      else
        MetaItem(icon: Icons.people_outline_rounded, label: 'table.seatsLeft'.plural(table.seatsLeft), color: c.brand),
      if (table.priceFromPkr != null) MetaItem(icon: Icons.payments_outlined, label: 'table.from'.tr(args: [GmFormat.price(table.priceFromPkr!)])),
      if (table.distanceKm != null) MetaItem(icon: Icons.near_me_outlined, label: 'table.away'.tr(args: [GmFormat.distance(table.distanceKm!)])),
      if (table.proMinglerTable) MetaItem(icon: Icons.star_outline_rounded, label: 'table.proMingler'.tr(), color: c.gold),
    ];
    return Wrap(
      spacing: GmSpace.xs,
      runSpacing: GmSpace.xxs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) Text('•', style: GmText.micro.copyWith(color: c.contentTertiary)),
          items[i],
        ],
      ],
    );
  }
}

/// The wide card of the horizontal rails ("Happening Now", "Near Me").
class TableRailCard extends StatelessWidget {
  const TableRailCard({required this.table, required this.onTap, this.width = 242, super.key});

  final InterestTableCard table;
  final VoidCallback onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(GmRadius.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                GmNetworkImage(url: table.imageUrl ?? table.place?.coverPhotoUrl, width: width, height: 160),
                if (table.badge != null) Positioned(left: GmSpace.ml, top: GmSpace.ml, child: GmBadge(label: table.badge!)),
              ],
            ),
            const SizedBox(height: GmSpace.m),
            Text(table.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GmText.h6.copyWith(color: c.contentPrimary)),
            const SizedBox(height: GmSpace.xs),
            Text(tableWhen(table), maxLines: 1, overflow: TextOverflow.ellipsis, style: GmText.micro.copyWith(color: c.contentSecondary)),
            if (table.place != null)
              Text(
                [table.place!.name, table.place!.area].whereType<String>().join(' • '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GmText.micro.copyWith(color: c.contentSecondary),
              ),
            const SizedBox(height: GmSpace.xs),
            TableStatusLine(table: table),
          ],
        ),
      ),
    );
  }
}

/// The list card of "Curated for you" and search results: thumbnail, topic,
/// date, place, status and the "Join Table" button.
class TableListCard extends StatelessWidget {
  const TableListCard({required this.table, required this.onTap, super.key});

  final InterestTableCard table;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(GmRadius.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GmNetworkImage(url: table.imageUrl ?? table.place?.coverPhotoUrl, width: 76, height: 76),
              const SizedBox(width: GmSpace.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (table.badge != null) GmBadge(label: table.badge!),
                        const Spacer(),
                        if (table.date != null) MetaItem(icon: Icons.calendar_today_outlined, label: GmFormat.day(table.date!)),
                      ],
                    ),
                    const SizedBox(height: GmSpace.m),
                    Text(table.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GmText.h6.copyWith(color: c.contentPrimary)),
                    const SizedBox(height: GmSpace.xs),
                    Text(
                      [table.place?.name, table.place?.area, if (table.time != null) GmFormat.time(table.time!)].whereType<String>().join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GmText.micro.copyWith(color: c.contentSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: GmSpace.m),
          TableStatusLine(table: table),
          const SizedBox(height: GmSpace.ml),
          SizedBox(width: double.infinity, child: GmSoftButton(label: 'table.join'.tr(), onPressed: table.isFull ? null : onTap)),
        ],
      ),
    );
  }
}
