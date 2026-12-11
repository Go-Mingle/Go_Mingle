import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/utils/formatters.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/restaurant_detail_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/widgets/map_widgets.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/widgets/restaurant_card.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/widgets/table_cards.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

/// A restaurant's profile (GM-12; Figma: Restaurant Details).
class RestaurantDetailPage extends StatelessWidget {
  const RestaurantDetailPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RestaurantDetailCubit, RestaurantDetailState>(
      builder: (context, state) => switch (state) {
        RestaurantDetailSuccess(:final restaurant) => _Detail(r: restaurant),
        RestaurantDetailFailure(:final message, :final isNotFound) => Scaffold(
            appBar: AppBar(leading: const _Back()),
            body: isNotFound
                ? GmMessageView(icon: Icons.storefront_outlined, title: 'restaurant.unavailable'.tr(), message: message)
                : GmErrorView(message: message, onRetry: () => context.read<RestaurantDetailCubit>().load(id)),
          ),
        RestaurantDetailInitial() || RestaurantDetailLoading() => Scaffold(appBar: AppBar(leading: const _Back()), body: const GmLoadingView()),
      },
    );
  }
}

class _Back extends StatelessWidget {
  const _Back();

  @override
  Widget build(BuildContext context) => const Center(child: GmBackButton(size: 44));
}

class _Detail extends StatelessWidget {
  const _Detail({required this.r});

  final RestaurantDetail r;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final card = r.card;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: c.bgPrimary,
            leading: const _Back(),
            leadingWidth: 72,
            flexibleSpace: FlexibleSpaceBar(background: _Gallery(photos: r.photos)),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(GmSpace.l, GmSpace.l, GmSpace.l, GmSpace.xxxl),
            sliver: SliverList.list(
              children: [
                if (card.cuisine != null) Align(alignment: Alignment.centerLeft, child: GmBadge(label: card.cuisine!)),
                const SizedBox(height: GmSpace.m),
                Text(card.name, style: GmText.h3.copyWith(color: c.contentPrimary)),
                const SizedBox(height: GmSpace.xs),
                Wrap(
                  spacing: GmSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    RatingLabel(rating: card.rating, reviewCount: card.reviewCount),
                    if (card.location.isNotEmpty) ...[
                      Text('•', style: GmText.micro.copyWith(color: c.contentTertiary)),
                      MetaItem(icon: Icons.location_on_outlined, label: card.location),
                    ],
                    if (card.distanceKm != null) ...[
                      Text('•', style: GmText.micro.copyWith(color: c.contentTertiary)),
                      MetaItem(icon: Icons.near_me_outlined, label: 'table.away'.tr(args: [GmFormat.distance(card.distanceKm!)])),
                    ],
                  ],
                ),
                const SizedBox(height: GmSpace.xxl),
                _Block(
                  title: 'restaurant.tables'.tr(),
                  child: r.tables.isEmpty
                      ? Text('restaurant.noTables'.tr(), style: GmText.bodyS.copyWith(color: c.contentSecondary))
                      : Column(
                          children: [
                            for (final t in r.tables) ...[
                              _TableSlot(table: t),
                              const SizedBox(height: GmSpace.ml),
                            ],
                          ],
                        ),
                ),
                _Block(
                  title: 'restaurant.about'.tr(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (r.description != null) ...[
                        Text(r.description!, style: GmText.bodyS.copyWith(color: c.contentSecondary)),
                        const SizedBox(height: GmSpace.l),
                      ],
                      if (r.houseRules != null) _Fact(icon: Icons.rule_rounded, title: 'restaurant.houseRules'.tr(), value: r.houseRules!),
                      if (r.dressCode != null) _Fact(icon: Icons.checkroom_outlined, title: 'restaurant.dressCode'.tr(), value: r.dressCode!),
                      if (r.servesAlcohol != null)
                        _Fact(
                          icon: Icons.local_bar_outlined,
                          title: 'restaurant.alcohol'.tr(),
                          value: (r.servesAlcohol! ? 'restaurant.served' : 'restaurant.notAllowed').tr(),
                        ),
                      if (card.cuisine != null) _Fact(icon: Icons.restaurant_outlined, title: 'restaurant.cuisine'.tr(), value: card.cuisine!),
                    ],
                  ),
                ),
                _Block(
                  title: 'restaurant.reviews'.tr(),
                  child: Text('restaurant.noReviews'.tr(), style: GmText.bodyS.copyWith(color: c.contentSecondary)),
                ),
                if (r.amenities.isNotEmpty)
                  _Block(
                    title: 'restaurant.amenities'.tr(),
                    child: Column(
                      children: [
                        for (final a in r.amenities)
                          Padding(
                            padding: const EdgeInsets.only(bottom: GmSpace.ml),
                            child: Row(
                              children: [
                                Icon(Icons.check_circle_outline_rounded, size: 18, color: c.accentSoft),
                                const SizedBox(width: GmSpace.ml),
                                Expanded(child: Text(a.name, style: GmText.bodyS.copyWith(color: c.contentPrimary))),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                if (r.openingHours.any((d) => d.isOpen)) _Block(title: 'restaurant.hours'.tr(), child: _Hours(days: r.openingHours)),
                if (r.menuOptions.isNotEmpty || r.menuPdfUrl != null) _Block(title: 'restaurant.menu'.tr(), child: _Menu(r: r)),
                _Block(title: 'restaurant.contact'.tr(), child: _Contact(r: r)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Container(
      margin: const EdgeInsets.only(bottom: GmSpace.l),
      padding: const EdgeInsets.all(GmSpace.l),
      decoration: BoxDecoration(
        color: c.bgSecondary,
        borderRadius: BorderRadius.circular(GmRadius.l),
        border: Border.all(color: c.borderSecondary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GmText.h5.copyWith(color: c.contentPrimary)),
          const SizedBox(height: GmSpace.l),
          child,
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.title, required this.value});

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Padding(
      padding: const EdgeInsets.only(bottom: GmSpace.ml),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: c.contentSecondary),
          const SizedBox(width: GmSpace.ml),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GmText.h6.copyWith(color: c.contentPrimary)),
                const SizedBox(height: GmSpace.xxs),
                Text(value, style: GmText.micro.copyWith(color: c.contentSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Gallery extends StatefulWidget {
  const _Gallery({required this.photos});

  final List<String> photos;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    if (widget.photos.isEmpty) return const GmNetworkImage(url: null, radius: 0);
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: widget.photos.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) => GmNetworkImage(url: widget.photos[i], radius: 0),
        ),
        if (widget.photos.length > 1)
          Positioned(
            bottom: GmSpace.l,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < widget.photos.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 10 : 7,
                    height: i == _page ? 10 : 7,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: i == _page ? c.brand : c.contentTertiary),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// An upcoming interest table on the restaurant page.
class _TableSlot extends StatelessWidget {
  const _TableSlot({required this.table});

  final InterestTableCard table;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Container(
      padding: const EdgeInsets.all(GmSpace.ml),
      decoration: BoxDecoration(color: c.bgInput, borderRadius: BorderRadius.circular(GmRadius.m), border: Border.all(color: c.borderSecondary)),
      child: Row(
        children: [
          GmNetworkImage(url: table.imageUrl, width: 56, height: 56),
          const SizedBox(width: GmSpace.ml),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(table.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GmText.h6.copyWith(color: c.contentPrimary)),
                const SizedBox(height: GmSpace.xxs),
                Text(tableWhen(table), style: GmText.micro.copyWith(color: c.contentSecondary)),
                const SizedBox(height: GmSpace.xxs),
                TableStatusLine(table: table),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Hours extends StatelessWidget {
  const _Hours({required this.days});

  final List<OpeningDay> days;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Column(
      children: [
        for (final d in days)
          Padding(
            padding: const EdgeInsets.only(bottom: GmSpace.s),
            child: Row(
              children: [
                Expanded(child: Text('days.${d.day}'.tr(), style: GmText.bodyS.copyWith(color: c.contentPrimary))),
                Text(
                  d.isOpen ? d.ranges.map((r) => '${GmFormat.time(r.$1)} – ${GmFormat.time(r.$2)}').join(', ') : 'restaurant.closed'.tr(),
                  style: GmText.bodyS.copyWith(color: d.isOpen ? c.contentSecondary : c.contentTertiary),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu({required this.r});

  final RestaurantDetail r;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (r.menuPdfUrl != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.picture_as_pdf_outlined, color: c.brand),
            title: Text('restaurant.menuPdf'.tr(), style: GmText.h6.copyWith(color: c.contentPrimary)),
            trailing: Icon(Icons.open_in_new_rounded, color: c.contentSecondary, size: 20),
            onTap: () => launchUrl(Uri.parse(r.menuPdfUrl!), mode: LaunchMode.externalApplication),
          ),
        for (final o in r.menuOptions)
          Padding(
            padding: const EdgeInsets.only(top: GmSpace.ml),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(o.name, style: GmText.h6.copyWith(color: c.contentPrimary))),
                    Text(GmFormat.price(o.pricePkr), style: GmText.bodySEm.copyWith(color: c.brand)),
                  ],
                ),
                for (final (course, dishes) in o.courses)
                  Padding(
                    padding: const EdgeInsets.only(top: GmSpace.xs),
                    child: Text('$course: ${dishes.join(', ')}', style: GmText.micro.copyWith(color: c.contentSecondary)),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Contact extends StatelessWidget {
  const _Contact({required this.r});

  final RestaurantDetail r;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final lat = r.card.latitude;
    final lng = r.card.longitude;
    final rows = <(IconData, String, Uri)>[
      if (r.phone != null) (Icons.call_outlined, r.phone!, Uri(scheme: 'tel', path: r.phone!.replaceAll(' ', ''))),
      if (r.website != null) (Icons.language_rounded, r.website!, Uri.parse(r.website!.startsWith('http') ? r.website! : 'https://${r.website!}')),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (lat != null && lng != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(GmRadius.m),
            child: SizedBox(
              height: 160,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(lat, lng),
                  initialZoom: 15,
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                ),
                children: [
                  gmTileLayer(context),
                  MarkerLayer(markers: [Marker(point: LatLng(lat, lng), width: 40, height: 48, child: const MapPin(isSelected: true))]),
                ],
              ),
            ),
          ),
          const SizedBox(height: GmSpace.ml),
        ],
        if (r.address != null) Text(r.address!, style: GmText.bodyS.copyWith(color: c.contentSecondary)),
        if (lat != null && lng != null)
          TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => launchUrl(
              Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'),
              mode: LaunchMode.externalApplication,
            ),
            icon: Icon(Icons.directions_outlined, color: c.brand, size: 18),
            label: Text('restaurant.directions'.tr()),
          ),
        for (final (icon, label, uri) in rows)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon, color: c.contentSecondary),
            title: Text(label, style: GmText.bodyS.copyWith(color: c.contentPrimary)),
            onTap: () => launchUrl(uri),
          ),
      ],
    );
  }
}
