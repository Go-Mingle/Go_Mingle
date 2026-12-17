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

/// Side margin of every Home row.
const double _edge = GmSpace.xl;

/// Space between Home sections.
const double _sectionGap = GmSpace.xxl;

/// Home (Figma: Home): location, search, interest chips, then Happening Now,
/// Curated for you and Near Me. With no interest table open anywhere it shows
/// one calm empty state instead of three empty sections (GM-370).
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
                    padding: const EdgeInsets.fromLTRB(_edge, GmSpace.m, _edge, 0),
                    child: _Header(location: state.location, placeLabel: state.placeLabel, isLocationOff: state.isLocationOff, onRetryLocation: _load),
                  ),
                  const SizedBox(height: GmSpace.l),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _edge),
                    child: _SearchBarButton(onTap: () => context.push(AppRoutes.search)),
                  ),
                  const SizedBox(height: GmSpace.l),
                  _InterestChips(selected: state.interestId, mine: mingler?.interests ?? const []),
                  const SizedBox(height: GmSpace.xl),
                  if (state.status == SectionStatus.loading && state.happening.isEmpty && state.curated.isEmpty)
                    const Padding(padding: EdgeInsets.all(GmSpace.xxxl), child: GmLoadingView())
                  else if (state.status == SectionStatus.failure)
                    GmErrorView(message: state.errorMessage ?? '', onRetry: _load)
                  else if (!state.anyOpen)
                    _NothingOpenYet(
                      forInterest: state.interestId != null,
                      onShowAll: () => context.read<HomeCubit>().setInterest(null),
                      onBrowse: () => context.push(AppRoutes.restaurants),
                    )
                  else ...[
                    _Section(
                      title: 'home.happeningNow'.tr(),
                      onSeeAll: state.happening.isEmpty ? null : () => context.push('${AppRoutes.tables}?when=${state.window.name}'),
                      filter: GmSegmented<TableWindow>(
                        segments: [
                          for (final w in const [TableWindow.today, TableWindow.week, TableWindow.month])
                            GmSegment(value: w, label: 'home.window.${w.name}'.tr()),
                        ],
                        selected: state.window,
                        onChanged: context.read<HomeCubit>().setWindow,
                      ),
                      child: _Rail(tables: state.happening, empty: 'home.emptyHappening'.tr(), onTap: _openTable),
                    ),
                    // Curated only shows when it has something: an empty box here adds nothing.
                    if (state.curated.isNotEmpty) ...[
                      const SizedBox(height: _sectionGap),
                      _Section(
                        title: mingler == null ? 'home.curatedGuest'.tr() : 'home.curated'.tr(args: [mingler.firstName]),
                        onSeeAll: () => context.push('${AppRoutes.tables}?interests=${(mingler?.interestIds ?? const []).join(',')}'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: _edge),
                          child: Column(
                            children: [
                              for (final (i, t) in state.curated.take(3).indexed) ...[
                                if (i > 0) const SizedBox(height: GmSpace.l),
                                TableListCard(table: t, onTap: () => _openTable(t)),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: _sectionGap),
                    _Section(
                      title: 'home.nearMe'.tr(),
                      onSeeAll: state.location == null || state.nearby.isEmpty ? null : () => context.push('${AppRoutes.tables}?radiusKm=${state.radiusKm.round()}'),
                      filter: state.location == null
                          ? null
                          : GmSegmented<double>(
                              segments: [
                                for (final km in const [1.0, 10.0, 50.0]) GmSegment(value: km, label: 'home.km'.tr(args: ['${km.round()}'])),
                              ],
                              selected: state.radiusKm,
                              onChanged: context.read<HomeCubit>().setRadius,
                            ),
                      child: state.location == null
                          ? Padding(
                              padding: const EdgeInsets.symmetric(horizontal: _edge),
                              child: _EmptyLine(icon: Icons.location_off_outlined, text: 'home.locationNeeded'.tr(), actionLabel: 'home.locationOff'.tr(), onAction: _load),
                            )
                          : _Rail(tables: state.nearby, empty: 'home.emptyNearby'.tr(), onTap: _openTable),
                    ),
                    const SizedBox(height: GmSpace.xl),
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
  const _Header({required this.location, required this.isLocationOff, required this.onRetryLocation, this.placeLabel});

  final GeoPoint? location;

  /// "Phase 8, Karachi" once the area is known; "Near you" until then.
  final String? placeLabel;
  final bool isLocationOff;
  final VoidCallback onRetryLocation;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final label = location != null ? (placeLabel ?? 'home.nearYou'.tr()) : (isLocationOff ? 'home.locationOff'.tr() : 'home.locating'.tr());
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
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: GmSpace.l),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: c.contentSecondary, size: 20),
              const SizedBox(width: GmSpace.m),
              Text('home.searchHint'.tr(), style: GmText.bodyS.copyWith(color: c.contentTertiary)),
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
        padding: const EdgeInsets.symmetric(horizontal: _edge),
        children: [
          GmChip(label: 'common.all'.tr(), isSelected: selected == null, onTap: () => cubit.setInterest(null)),
          for (final (id, name) in options) ...[
            const SizedBox(width: GmSpace.m),
            GmChip(label: name, isSelected: selected == id, onTap: () => cubit.setInterest(id)),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.onSeeAll, this.filter});

  final String title;
  final VoidCallback? onSeeAll;
  /// One single-choice switch under the title (period or distance).
  final Widget? filter;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _edge),
          child: GmSectionHeader(title: title, onSeeAll: onSeeAll),
        ),
        if (filter != null) ...[
          const SizedBox(height: GmSpace.s),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: _edge),
            child: Align(alignment: Alignment.centerLeft, child: filter),
          ),
        ],
        const SizedBox(height: GmSpace.ml),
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
      return Padding(padding: const EdgeInsets.symmetric(horizontal: _edge), child: _EmptyLine(icon: Icons.event_busy_outlined, text: empty));
    }
    return SizedBox(
      height: 270,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: _edge),
        itemCount: tables.length,
        separatorBuilder: (_, __) => const SizedBox(width: GmSpace.l),
        itemBuilder: (_, i) => TableRailCard(table: tables[i], onTap: () => onTap(tables[i])),
      ),
    );
  }
}

/// A short, quiet note inside a section that has nothing to show.
class _EmptyLine extends StatelessWidget {
  const _EmptyLine({required this.icon, required this.text, this.actionLabel, this.onAction});

  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: GmSpace.l, vertical: GmSpace.ml),
      decoration: BoxDecoration(
        color: c.bgSecondary,
        borderRadius: BorderRadius.circular(GmRadius.m),
        border: Border.all(color: c.borderSecondary),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: c.contentTertiary),
          const SizedBox(width: GmSpace.ml),
          Expanded(child: Text(text, style: GmText.micro.copyWith(color: c.contentSecondary))),
          if (actionLabel != null && onAction != null) TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

/// No interest table is open anywhere yet (or none for the chosen interest).
class _NothingOpenYet extends StatelessWidget {
  const _NothingOpenYet({required this.forInterest, required this.onShowAll, required this.onBrowse});

  final bool forInterest;
  final VoidCallback onShowAll;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Padding(
      padding: const EdgeInsets.fromLTRB(_edge, GmSpace.l, _edge, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(GmSpace.xl, GmSpace.xxl, GmSpace.xl, GmSpace.xl),
        decoration: BoxDecoration(
          color: c.bgSecondary,
          borderRadius: BorderRadius.circular(GmRadius.l),
          border: Border.all(color: c.borderSecondary),
        ),
        child: Column(
          children: [
            const GmMark(size: 72),
            const SizedBox(height: GmSpace.l),
            Text(
              (forInterest ? 'home.noneForInterestTitle' : 'home.noneOpenTitle').tr(),
              textAlign: TextAlign.center,
              style: GmText.h5.copyWith(color: c.contentPrimary),
            ),
            const SizedBox(height: GmSpace.s),
            Text(
              (forInterest ? 'home.noneForInterestBody' : 'home.noneOpenBody').tr(),
              textAlign: TextAlign.center,
              style: GmText.bodyS.copyWith(color: c.contentSecondary),
            ),
            const SizedBox(height: GmSpace.xl),
            if (forInterest) ...[
              GmPrimaryButton(label: 'home.showAllInterests'.tr(), onPressed: onShowAll),
              const SizedBox(height: GmSpace.s),
              TextButton(onPressed: onBrowse, child: Text('home.allRestaurants'.tr())),
            ] else
              GmPrimaryButton(label: 'home.allRestaurants'.tr(), onPressed: onBrowse),
          ],
        ),
      ),
    );
  }
}
