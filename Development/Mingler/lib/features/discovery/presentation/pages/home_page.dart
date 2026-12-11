import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:gomingle_customer_mobile/features/catalog/presentation/bloc/catalog_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/home_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/widgets/table_cards.dart';

/// Home (Figma: Home): location, search, interest chips, then Happening Now,
/// Curated for you and Near Me.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    context.read<CatalogCubit>().load();
    _load();
  }

  Mingler? get _mingler => switch (context.read<SessionCubit>().state) {
        SessionAuthenticated(:final mingler) => mingler,
        _ => null,
      };

  Future<void> _load() => context.read<HomeCubit>().load(myInterestIds: _mingler?.interestIds ?? const []);

  void _openTable(InterestTableCard t) {
    final place = t.place;
    if (place != null) context.push(AppRoutes.restaurant(place.id));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final mingler = context.select<SessionCubit, Mingler?>(
      (s) => switch (s.state) {
        SessionAuthenticated(:final mingler) => mingler,
        _ => null,
      },
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) {
            return RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: GmSpace.xxxl),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(GmSpace.l, GmSpace.m, GmSpace.l, 0),
                    child: _Header(location: state.location, isLocationOff: state.isLocationOff, onRetryLocation: _load),
                  ),
                  const SizedBox(height: GmSpace.xl),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: GmSpace.l),
                    child: _SearchBarButton(onTap: () => context.push(AppRoutes.search)),
                  ),
                  const SizedBox(height: GmSpace.xl),
                  _InterestChips(selected: state.interestId, mine: mingler?.interests ?? const []),
                  const SizedBox(height: GmSpace.xxl),
                  if (state.status == SectionStatus.loading && state.happening.isEmpty && state.curated.isEmpty)
                    const Padding(padding: EdgeInsets.all(GmSpace.xxxl), child: GmLoadingView())
                  else if (state.status == SectionStatus.failure)
                    GmErrorView(message: state.errorMessage ?? '', onRetry: _load)
                  else ...[
                    _Section(
                      title: 'home.happeningNow'.tr(),
                      onSeeAll: () => context.push('${AppRoutes.tables}?when=${state.window.name}'),
                      filters: [
                        for (final w in [TableWindow.today, TableWindow.week, TableWindow.month])
                          GmChip(
                            label: 'home.window.${w.name}'.tr(),
                            isSelected: state.window == w,
                            height: 40,
                            onTap: () => context.read<HomeCubit>().setWindow(w),
                          ),
                      ],
                      child: _Rail(tables: state.happening, empty: 'home.emptyHappening'.tr(), onTap: _openTable),
                    ),
                    const SizedBox(height: GmSpace.xxxl),
                    _Section(
                      title: mingler == null ? 'home.curatedGuest'.tr() : 'home.curated'.tr(args: [mingler.firstName]),
                      onSeeAll: () => context.push('${AppRoutes.tables}?interests=${(mingler?.interestIds ?? const []).join(',')}'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: GmSpace.l),
                        child: state.curated.isEmpty
                            ? _EmptyLine(text: 'home.emptyCurated'.tr())
                            : Column(
                                children: [
                                  for (final t in state.curated.take(3)) ...[
                                    TableListCard(table: t, onTap: () => _openTable(t)),
                                    const SizedBox(height: GmSpace.xxl),
                                  ],
                                ],
                              ),
                      ),
                    ),
                    _Section(
                      title: 'home.nearMe'.tr(),
                      onSeeAll: state.location == null ? null : () => context.push('${AppRoutes.tables}?radiusKm=${state.radiusKm.round()}'),
                      filters: [
                        for (final km in const [1.0, 10.0, 50.0])
                          GmChip(
                            label: 'home.km'.tr(args: ['${km.round()}']),
                            isSelected: state.radiusKm == km,
                            height: 40,
                            onTap: state.location == null ? null : () => context.read<HomeCubit>().setRadius(km),
                          ),
                      ],
                      child: state.location == null
                          ? Padding(
                              padding: const EdgeInsets.symmetric(horizontal: GmSpace.l),
                              child: _EmptyLine(text: 'home.locationNeeded'.tr()),
                            )
                          : _Rail(tables: state.nearby, empty: 'home.emptyNearby'.tr(), onTap: _openTable),
                    ),
                    const SizedBox(height: GmSpace.xxl),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => context.push(AppRoutes.restaurants),
                        icon: Icon(Icons.storefront_outlined, color: c.brand, size: 18),
                        label: Text('home.allRestaurants'.tr()),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.location, required this.isLocationOff, required this.onRetryLocation});

  final GeoPoint? location;
  final bool isLocationOff;
  final VoidCallback onRetryLocation;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final label = location != null ? 'home.nearYou'.tr() : (isLocationOff ? 'home.locationOff'.tr() : 'home.locating'.tr());
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: location == null ? onRetryLocation : null,
            borderRadius: BorderRadius.circular(GmRadius.m),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: GmSpace.m),
              child: Row(
                children: [
                  Icon(Icons.location_on_outlined, color: c.contentPrimary, size: 20),
                  const SizedBox(width: GmSpace.m),
                  Flexible(
                    child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GmText.h6.copyWith(color: c.contentPrimary)),
                  ),
                ],
              ),
            ),
          ),
        ),
        const GmLogo(height: 28),
      ],
    );
  }
}

class _SearchBarButton extends StatelessWidget {
  const _SearchBarButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Material(
      color: c.bgSecondary,
      shape: StadiumBorder(side: BorderSide(color: c.borderSecondary)),
      elevation: 0,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: GmSpace.l),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: c.contentPrimary),
              const SizedBox(width: GmSpace.m),
              Text('home.searchHint'.tr(), style: GmText.bodyL.copyWith(color: c.contentTertiary)),
            ],
          ),
        ),
      ),
    );
  }
}

/// "All" plus the Mingler's interests (or the catalogue's first ones for a guest).
class _InterestChips extends StatelessWidget {
  const _InterestChips({required this.selected, required this.mine});

  final String? selected;
  final List<InterestRef> mine;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogCubit>().state;
    final options = mine.isNotEmpty
        ? [for (final i in mine) (i.id, i.name)]
        : switch (catalog) {
            CatalogSuccess(:final catalog) => [for (final i in catalog.interests.take(12)) (i.id, i.name)],
            _ => <(String, String)>[],
          };
    final cubit = context.read<HomeCubit>();
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: GmSpace.l),
        children: [
          GmChip(label: 'common.all'.tr(), isSelected: selected == null, onTap: () => cubit.setInterest(null)),
          for (final (id, name) in options) ...[
            const SizedBox(width: GmSpace.xs),
            GmChip(label: name, isSelected: selected == id, onTap: () => cubit.setInterest(id)),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.onSeeAll, this.filters = const []});

  final String title;
  final VoidCallback? onSeeAll;
  final List<Widget> filters;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: GmSpace.l),
          child: GmSectionHeader(title: title, onSeeAll: onSeeAll),
        ),
        if (filters.isNotEmpty) ...[
          const SizedBox(height: GmSpace.m),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: GmSpace.l),
            child: Wrap(spacing: GmSpace.m, children: filters),
          ),
        ],
        const SizedBox(height: GmSpace.l),
        child,
      ],
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.tables, required this.empty, required this.onTap});

  final List<InterestTableCard> tables;
  final String empty;
  final ValueChanged<InterestTableCard> onTap;

  @override
  Widget build(BuildContext context) {
    if (tables.isEmpty) {
      return Padding(padding: const EdgeInsets.symmetric(horizontal: GmSpace.l), child: _EmptyLine(text: empty));
    }
    return SizedBox(
      height: 270,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: GmSpace.l),
        itemCount: tables.length,
        separatorBuilder: (_, __) => const SizedBox(width: GmSpace.xl),
        itemBuilder: (_, i) => TableRailCard(table: tables[i], onTap: () => onTap(tables[i])),
      ),
    );
  }
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(GmSpace.l),
      decoration: BoxDecoration(
        color: c.bgSecondary,
        borderRadius: BorderRadius.circular(GmRadius.m),
        border: Border.all(color: c.borderSecondary),
      ),
      child: Text(text, style: GmText.bodyS.copyWith(color: c.contentSecondary)),
    );
  }
}
