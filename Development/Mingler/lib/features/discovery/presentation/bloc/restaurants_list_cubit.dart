import 'package:bloc/bloc.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/search_restaurants_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/list_state.dart';

class RestaurantsListCubit extends Cubit<ListState<RestaurantCard>> {
  RestaurantsListCubit({required SearchRestaurantsUseCase search, required LocationRepository location})
      : _search = search,
        _location = location,
        super(const ListState.initial());

  final SearchRestaurantsUseCase _search;
  final LocationRepository _location;

  Future<void> load() async {
    emit(const ListState.loading());
    final result = await _search(RestaurantQuery(near: _location.lastKnown, limit: 50));
    result.fold((f) => emit(ListState.failure(message: f.message)), (p) => emit(ListState.success(items: p.items)));
  }
}
