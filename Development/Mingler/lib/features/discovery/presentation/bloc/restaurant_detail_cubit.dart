import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_restaurant_use_case.dart';

part 'restaurant_detail_cubit.freezed.dart';
part 'restaurant_detail_state.dart';

class RestaurantDetailCubit extends Cubit<RestaurantDetailState> {
  RestaurantDetailCubit({required GetRestaurantUseCase getRestaurant, required LocationRepository location})
      : _getRestaurant = getRestaurant,
        _location = location,
        super(const RestaurantDetailState.initial());

  final GetRestaurantUseCase _getRestaurant;
  final LocationRepository _location;

  Future<void> load(String id) async {
    emit(const RestaurantDetailState.loading());
    final result = await _getRestaurant(id, near: _location.lastKnown);
    result.fold(
      (f) => emit(
        RestaurantDetailState.failure(
          message: f.message,
          isNotFound: f is ServerFailure && f.statusCode == 404,
        ),
      ),
      (r) => emit(RestaurantDetailState.success(restaurant: r)),
    );
  }
}
