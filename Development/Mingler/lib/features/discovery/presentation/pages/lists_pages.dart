import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/list_state.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/restaurants_list_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/tables_list_cubit.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/widgets/restaurant_card.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/widgets/table_cards.dart';

class _ListScaffold<T> extends StatelessWidget {
  const _ListScaffold({required this.title, required this.state, required this.onRetry, required this.itemBuilder, required this.empty});

  final String title;
  final ListState<T> state;
  final VoidCallback onRetry;
  final Widget Function(T item) itemBuilder;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(padding: EdgeInsets.fromLTRB(GmSpace.l, GmSpace.m, GmSpace.l, 0), child: GmBackButton()),
            Padding(
              padding: const EdgeInsets.fromLTRB(GmSpace.l, GmSpace.l, GmSpace.l, GmSpace.l),
              child: Text(title, style: GmText.h3.copyWith(color: c.contentPrimary)),
            ),
            Expanded(
              child: switch (state) {
                ListSuccess<T>(:final items) when items.isEmpty =>
                  GmMessageView(icon: Icons.event_seat_outlined, title: 'list.emptyTitle'.tr(), message: empty),
                ListSuccess<T>(:final items) => ListView.separated(
                    padding: const EdgeInsets.fromLTRB(GmSpace.l, 0, GmSpace.l, GmSpace.xxxl),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: GmSpace.xl),
                    itemBuilder: (_, i) => itemBuilder(items[i]),
                  ),
                ListFailure<T>(:final message) => GmErrorView(message: message, onRetry: onRetry),
                ListInitial<T>() || ListLoading<T>() => const GmLoadingView(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// "See all" of a Home section.
class TablesListPage extends StatelessWidget {
  const TablesListPage({required this.title, required this.reload, super.key});

  final String title;
  final VoidCallback reload;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TablesListCubit, ListState<InterestTableCard>>(
      builder: (context, state) => _ListScaffold<InterestTableCard>(
        title: title,
        state: state,
        onRetry: reload,
        empty: 'list.emptyTables'.tr(),
        itemBuilder: (t) => TableRailCard(
          table: t,
          width: double.infinity,
          onTap: () {
            if (t.place != null) context.push(AppRoutes.restaurant(t.place!.id));
          },
        ),
      ),
    );
  }
}

/// Every restaurant on GoMingle, nearest first (GM-9, GM-11).
class RestaurantsListPage extends StatelessWidget {
  const RestaurantsListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RestaurantsListCubit, ListState<RestaurantCard>>(
      builder: (context, state) => _ListScaffold<RestaurantCard>(
        title: 'list.restaurants'.tr(),
        state: state,
        onRetry: () => context.read<RestaurantsListCubit>().load(),
        empty: 'list.emptyRestaurants'.tr(),
        itemBuilder: (r) => RestaurantListCard(restaurant: r, onTap: () => context.push(AppRoutes.restaurant(r.id))),
      ),
    );
  }
}
