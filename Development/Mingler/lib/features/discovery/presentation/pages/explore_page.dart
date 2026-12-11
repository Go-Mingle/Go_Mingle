import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/explore_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/home_cubit.dart' show SectionStatus;
import 'package:gomingle_customer_mobile/features/discovery/presentation/widgets/map_widgets.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/widgets/restaurant_card.dart';
import 'package:latlong2/latlong.dart';

/// Explore (GM-13; Figma: Explore): restaurants on a map around the Mingler.
class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _map = MapController();
  Timer? _idle;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    context.read<ExploreCubit>().locate().then((_) {
      if (!mounted) return;
      final here = context.read<ExploreCubit>().state.location;
      if (_ready && here != null) _map.move(LatLng(here.lat, here.lng), 14);
      _fetch();
    });
  }

  @override
  void dispose() {
    _idle?.cancel();
    _map.dispose();
    super.dispose();
  }

  void _fetch() {
    if (!_ready) return;
    final b = _map.camera.visibleBounds;
    context.read<ExploreCubit>().boundsChanged(GeoBounds(north: b.north, south: b.south, east: b.east, west: b.west));
  }

  /// Loads the new area once the map stops moving.
  void _onMove(MapCamera camera, bool hasGesture) {
    _idle?.cancel();
    _idle = Timer(const Duration(milliseconds: 400), _fetch);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Scaffold(
      body: BlocBuilder<ExploreCubit, ExploreState>(
        builder: (context, state) {
          final centre = state.location ?? karachi;
          final selected = state.selected;
          return Stack(
            children: [
              FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCenter: LatLng(centre.lat, centre.lng),
                  initialZoom: state.location == null ? 11 : 14,
                  onMapReady: () {
                    _ready = true;
                    _fetch();
                  },
                  onPositionChanged: _onMove,
                  onTap: (_, __) => context.read<ExploreCubit>().select(null),
                ),
                children: [
                  gmTileLayer(context),
                  if (state.location != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(state.location!.lat, state.location!.lng),
                          width: 22,
                          height: 22,
                          child: Container(
                            decoration: BoxDecoration(
                              color: c.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: c.bgInverse, width: 3),
                            ),
                          ),
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      for (final r in state.restaurants.where((r) => r.latitude != null && r.longitude != null))
                        Marker(
                          point: LatLng(r.latitude!, r.longitude!),
                          width: 40,
                          height: 48,
                          alignment: Alignment.topCenter,
                          child: GestureDetector(
                            onTap: () => context.read<ExploreCubit>().select(r.id),
                            child: Semantics(label: r.name, button: true, child: MapPin(isSelected: r.id == state.selectedId)),
                          ),
                        ),
                    ],
                  ),
                  const MapAttribution(),
                ],
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(GmSpace.l),
                  child: Column(
                    children: [
                      Material(
                        color: c.bgSecondary,
                        shape: StadiumBorder(side: BorderSide(color: c.borderSecondary)),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () => context.push(AppRoutes.search),
                          child: SizedBox(
                            height: 56,
                            child: Row(
                              children: [
                                const SizedBox(width: GmSpace.l),
                                Icon(Icons.search_rounded, color: c.contentPrimary),
                                const SizedBox(width: GmSpace.m),
                                Text('explore.searchHint'.tr(), style: GmText.bodyL.copyWith(color: c.contentTertiary)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (state.isLocationOff) ...[
                        const SizedBox(height: GmSpace.m),
                        _Notice(text: 'explore.noLocation'.tr(), onTap: () => context.read<ExploreCubit>().locate()),
                      ],
                      if (state.status == SectionStatus.failure && state.errorMessage != null) ...[
                        const SizedBox(height: GmSpace.m),
                        _Notice(text: state.errorMessage!, onTap: _fetch),
                      ],
                    ],
                  ),
                ),
              ),
              Positioned(
                right: GmSpace.l,
                bottom: (selected == null ? 0 : 200) + GmSpace.l,
                child: GmIconButton(
                  icon: Icons.my_location_rounded,
                  tooltip: 'explore.myLocation'.tr(),
                  size: 48,
                  onPressed: () async {
                    final cubit = context.read<ExploreCubit>();
                    await cubit.locate();
                    final here = cubit.state.location;
                    if (here != null) _map.move(LatLng(here.lat, here.lng), 14);
                  },
                ),
              ),
              if (selected != null)
                Positioned(
                  left: GmSpace.l,
                  right: GmSpace.l,
                  bottom: GmSpace.l,
                  child: Material(
                    color: c.bgSecondary,
                    borderRadius: BorderRadius.circular(GmRadius.l),
                    child: Padding(
                      padding: const EdgeInsets.all(GmSpace.ml),
                      child: _PinPreview(restaurant: selected, onOpen: () => context.push(AppRoutes.restaurant(selected.id))),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Material(
      color: c.bgSecondary,
      borderRadius: BorderRadius.circular(GmRadius.m),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(GmRadius.m),
        child: Padding(
          padding: const EdgeInsets.all(GmSpace.ml),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, color: c.brand, size: 18),
              const SizedBox(width: GmSpace.m),
              Expanded(child: Text(text, style: GmText.micro.copyWith(color: c.contentSecondary))),
            ],
          ),
        ),
      ),
    );
  }
}

/// The card shown when a pin is tapped (Figma: Clicking on a Pin).
class _PinPreview extends StatelessWidget {
  const _PinPreview({required this.restaurant, required this.onOpen});

  final RestaurantCard restaurant;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final r = restaurant;
    return InkWell(
      onTap: onOpen,
      child: Row(
        children: [
          GmNetworkImage(url: r.coverPhotoUrl, width: 96, height: 96),
          const SizedBox(width: GmSpace.ml),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (r.cuisine != null) GmBadge(label: r.cuisine!),
                const SizedBox(height: GmSpace.xs),
                Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GmText.h6.copyWith(color: c.contentPrimary)),
                const SizedBox(height: GmSpace.xxs),
                RatingLabel(rating: r.rating, reviewCount: r.reviewCount),
                const SizedBox(height: GmSpace.xs),
                Text(
                  [if (r.location.isNotEmpty) r.location, if (r.upcomingTables > 0) 'explore.tablesCount'.plural(r.upcomingTables)].join(' • '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GmText.micro.copyWith(color: c.contentSecondary),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: c.contentSecondary),
        ],
      ),
    );
  }
}
