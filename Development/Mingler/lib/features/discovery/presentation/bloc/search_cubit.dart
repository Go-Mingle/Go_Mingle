import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/core/utils/debouncer.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/clear_recent_searches_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_recent_searches_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_tables_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/save_recent_search_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/search_restaurants_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/home_cubit.dart' show SectionStatus;

part 'search_cubit.freezed.dart';
part 'search_state.dart';

class SearchCubit extends Cubit<SearchState> {
  SearchCubit({
    required GetTablesUseCase getTables,
    required SearchRestaurantsUseCase searchRestaurants,
    required GetRecentSearchesUseCase getRecent,
    required SaveRecentSearchUseCase saveRecent,
    required ClearRecentSearchesUseCase clearRecent,
    required LocationRepository location,
    Debouncer? debouncer,
  })  : _getTables = getTables,
        _searchRestaurants = searchRestaurants,
        _saveRecent = saveRecent,
        _clearRecent = clearRecent,
        _location = location,
        _debouncer = debouncer ?? Debouncer(),
        super(SearchState(recent: getRecent()));

  final GetTablesUseCase _getTables;
  final SearchRestaurantsUseCase _searchRestaurants;
  final SaveRecentSearchUseCase _saveRecent;
  final ClearRecentSearchesUseCase _clearRecent;
  final LocationRepository _location;
  final Debouncer _debouncer;

  /// Results update as the Mingler types, after a short pause.
  void queryChanged(String query) {
    emit(state.copyWith(query: query));
    if (query.trim().length < 2 && state.cuisines.isEmpty) {
      emit(state.copyWith(status: SectionStatus.initial, tables: const [], restaurants: const []));
      return;
    }
    _debouncer.run(() => search(query));
  }

  void toggleCuisine(String cuisine) {
    final list = [...state.cuisines];
    if (!list.remove(cuisine)) list.add(cuisine);
    emit(state.copyWith(cuisines: list));
    search(state.query);
  }

  Future<void> search(String query, {bool remember = false}) async {
    emit(state.copyWith(query: query, status: SectionStatus.loading, errorMessage: null));
    final near = _location.lastKnown;
    final (tableResult, restaurantResult) = await (
      _getTables(TableQuery(text: query, near: near, limit: 20)),
      _searchRestaurants(RestaurantQuery(text: query, near: near, cuisines: state.cuisines, limit: 20)),
    ).wait;
    if (isClosed || state.query != query) return;
    final tables = tableResult.fold((_) => null, (p) => p.items);
    final restaurants = restaurantResult.fold((_) => null, (p) => p.items);
    if (tables == null && restaurants == null) {
      emit(state.copyWith(status: SectionStatus.failure, errorMessage: tableResult.fold((f) => f.message, (_) => null)));
      return;
    }
    // Cuisine filters apply to restaurants; tables are hidden while one is on.
    emit(
      state.copyWith(
        status: SectionStatus.success,
        tables: state.cuisines.isEmpty ? (tables ?? const []) : const [],
        restaurants: restaurants ?? const [],
      ),
    );
    if (remember && query.trim().isNotEmpty) {
      await _saveRecent(query);
      emit(state.copyWith(recent: [query.trim(), ...state.recent.where((r) => r.toLowerCase() != query.trim().toLowerCase())].take(8).toList()));
    }
  }

  Future<void> clearRecent() async {
    await _clearRecent();
    emit(state.copyWith(recent: const []));
  }

  @override
  Future<void> close() {
    _debouncer.dispose();
    return super.close();
  }
}
