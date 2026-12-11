import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/catalog/presentation/bloc/catalog_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/home_cubit.dart' show SectionStatus;
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/search_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/widgets/restaurant_card.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/widgets/table_cards.dart';

/// Search (GM-10; Figma: Search & Filters).
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _use(String text) {
    _controller
      ..text = text
      ..selection = TextSelection.collapsed(offset: text.length);
    context.read<SearchCubit>().search(text, remember: true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<SearchCubit, SearchState>(
          builder: (context, state) {
            final cubit = context.read<SearchCubit>();
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(GmSpace.l, GmSpace.m, GmSpace.l, 0),
                  sliver: SliverList.list(
                    children: [
                      const Align(alignment: Alignment.centerLeft, child: GmBackButton()),
                      const SizedBox(height: GmSpace.xl),
                      TextField(
                        controller: _controller,
                        autofocus: true,
                        textInputAction: TextInputAction.search,
                        onChanged: cubit.queryChanged,
                        onSubmitted: (q) => cubit.search(q, remember: true),
                        style: GmText.bodyL.copyWith(color: c.contentPrimary),
                        decoration: InputDecoration(
                          hintText: 'search.hint'.tr(),
                          fillColor: c.bgSecondary,
                          prefixIcon: Icon(Icons.search_rounded, color: c.contentPrimary),
                          suffixIcon: state.query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'common.clear'.tr(),
                                  icon: Icon(Icons.close_rounded, color: c.contentTertiary),
                                  onPressed: () {
                                    _controller.clear();
                                    cubit.queryChanged('');
                                  },
                                ),
                        ),
                      ),
                      const SizedBox(height: GmSpace.l),
                      _CuisineFilters(selected: state.cuisines, onToggle: cubit.toggleCuisine),
                      const SizedBox(height: GmSpace.xl),
                    ],
                  ),
                ),
                ..._results(context, state),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _results(BuildContext context, SearchState state) {
    final c = context.gm;
    Widget pad(Widget child) => SliverPadding(padding: const EdgeInsets.symmetric(horizontal: GmSpace.l), sliver: child);
    switch (state.status) {
      case SectionStatus.initial:
        if (state.recent.isEmpty) return const [];
        return [
          pad(
            SliverList.list(
              children: [
                Row(
                  children: [
                    Expanded(child: Text('search.recent'.tr(), style: GmText.h5.copyWith(color: c.contentPrimary))),
                    TextButton(onPressed: context.read<SearchCubit>().clearRecent, child: Text('common.clear'.tr())),
                  ],
                ),
                for (final r in state.recent)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.history_rounded, color: c.contentTertiary),
                    title: Text(r, style: GmText.bodyS.copyWith(color: c.contentPrimary)),
                    onTap: () => _use(r),
                  ),
              ],
            ),
          ),
        ];
      case SectionStatus.loading:
        return const [SliverFillRemaining(hasScrollBody: false, child: GmLoadingView())];
      case SectionStatus.failure:
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: GmErrorView(message: state.errorMessage ?? '', onRetry: () => context.read<SearchCubit>().search(state.query)),
          ),
        ];
      case SectionStatus.success:
        if (state.hasNoResults) {
          return [
            SliverFillRemaining(
              hasScrollBody: false,
              child: GmMessageView(
                icon: Icons.search_off_rounded,
                title: 'search.noResultsTitle'.tr(),
                message: 'search.noResultsMessage'.tr(),
                actionLabel: 'search.clear'.tr(),
                onAction: () {
                  _controller.clear();
                  context.read<SearchCubit>().queryChanged('');
                },
              ),
            ),
          ];
        }
        return [
          pad(
            SliverList.list(
              children: [
                Text(
                  'search.resultsFor'.tr(args: [state.query]),
                  style: GmText.h4.copyWith(color: c.contentPrimary),
                ),
                Text(
                  'search.count'.tr(args: ['${state.tables.length}', '${state.restaurants.length}']),
                  style: GmText.bodyS.copyWith(color: c.contentSecondary),
                ),
                const SizedBox(height: GmSpace.xl),
                for (final t in state.tables) ...[
                  TableRailCard(
                    table: t,
                    width: double.infinity,
                    onTap: () {
                      if (t.place != null) context.push(AppRoutes.restaurant(t.place!.id));
                    },
                  ),
                  const SizedBox(height: GmSpace.xl),
                ],
                if (state.restaurants.isNotEmpty) ...[
                  Text('search.restaurants'.tr(), style: GmText.h5.copyWith(color: c.contentPrimary)),
                  const SizedBox(height: GmSpace.l),
                ],
                for (final r in state.restaurants) ...[
                  RestaurantListCard(restaurant: r, onTap: () => context.push(AppRoutes.restaurant(r.id))),
                  const SizedBox(height: GmSpace.xl),
                ],
              ],
            ),
          ),
        ];
    }
  }
}

class _CuisineFilters extends StatelessWidget {
  const _CuisineFilters({required this.selected, required this.onToggle});

  final List<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogCubit>().state;
    final cuisines = switch (catalog) {
      CatalogSuccess(:final catalog) => catalog.cuisines,
      _ => const <String>[],
    };
    if (cuisines.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cuisines.length,
        separatorBuilder: (_, __) => const SizedBox(width: GmSpace.xs),
        itemBuilder: (_, i) => GmChip(label: cuisines[i], isSelected: selected.contains(cuisines[i]), onTap: () => onToggle(cuisines[i])),
      ),
    );
  }
}
