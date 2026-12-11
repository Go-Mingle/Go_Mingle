import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_current_location_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_restaurants_in_bounds_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/home_cubit.dart' show SectionStatus;

part 'explore_cubit.freezed.dart';
part 'explore_state.dart';

/// Karachi, where every GoMingle restaurant is, when the location is unknown.
const karachi = GeoPoint(24.8607, 67.0011);

class ExploreCubit extends Cubit<ExploreState> {
  ExploreCubit({required GetRestaurantsInBoundsUseCase inBounds, required GetCurrentLocationUseCase getLocation})
      : _inBounds = inBounds,
        _getLocation = getLocation,
        super(const ExploreState());

  final GetRestaurantsInBoundsUseCase _inBounds;
  final GetCurrentLocationUseCase _getLocation;

  /// Finds the Mingler's location to centre the map on.
  Future<void> locate() async {
    final result = await _getLocation();
    emit(state.copyWith(location: result.toNullable(), isLocationOff: result.isLeft()));
  }

  /// Loads the restaurants in the area now on screen (after a pan or zoom).
  Future<void> boundsChanged(GeoBounds bounds) async {
    emit(state.copyWith(status: SectionStatus.loading));
    final result = await _inBounds(bounds, near: state.location);
    result.fold(
      (f) => emit(state.copyWith(status: SectionStatus.failure, errorMessage: f.message)),
      (list) => emit(state.copyWith(status: SectionStatus.success, restaurants: list)),
    );
  }

  void select(String? id) => emit(state.copyWith(selectedId: id));
}
