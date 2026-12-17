import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_current_location_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_place_address_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_tables_use_case.dart';

part 'home_cubit.freezed.dart';
part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit({required GetTablesUseCase getTables, required GetCurrentLocationUseCase getLocation, required GetPlaceAddressUseCase getPlace})
      : _getTables = getTables,
        _getLocation = getLocation,
        _getPlace = getPlace,
        super(const HomeState());

  final GetTablesUseCase _getTables;
  final GetCurrentLocationUseCase _getLocation;
  final GetPlaceAddressUseCase _getPlace;

  /// Loads every section. [myInterestIds]: the signed-in Mingler's interests (none for a guest).
  Future<void> load({List<String> myInterestIds = const []}) async {
    emit(state.copyWith(status: SectionStatus.loading, myInterestIds: myInterestIds, errorMessage: null));
    final location = await _getLocation();
    final point = location.toNullable();
    emit(state.copyWith(location: point, isLocationOff: location.isLeft()));
    await Future.wait([_refresh(), if (point != null) _name(point)]);
  }

  /// Names the area for the location line (GM-375); "Near you" stays if it can't.
  Future<void> _name(GeoPoint point) async {
    final place = await _getPlace(point);
    if (isClosed) return;
    place.fold((_) {}, (p) {
      if (p.label.isNotEmpty) emit(state.copyWith(placeLabel: p.label));
    });
  }

  Future<void> setWindow(TableWindow window) async {
    emit(state.copyWith(window: window));
    final r = await _getTables(_query(window: window));
    r.fold((f) => _fail(f), (p) => emit(state.copyWith(happening: p.items)));
  }

  Future<void> setRadius(double km) async {
    emit(state.copyWith(radiusKm: km));
    if (state.location == null) return;
    final r = await _getTables(_query(radiusKm: km, byDistance: true));
    r.fold((f) => _fail(f), (p) => emit(state.copyWith(nearby: p.items)));
  }

  Future<void> setInterest(String? interestId) async {
    emit(state.copyWith(interestId: interestId));
    await _refresh();
  }

  Future<void> _refresh() async {
    final results = await Future.wait([
      _getTables(_query(window: state.window)),
      _getTables(_query(interestIds: state.interestId != null ? [state.interestId!] : state.myInterestIds)),
      // Whether any table is open at all, whatever the period or distance:
      // when none is, Home shows one calm empty state instead of three.
      _getTables(_query(limit: 1)),
      if (state.location != null) _getTables(_query(radiusKm: state.radiusKm, byDistance: true)),
    ]);
    final failure = results.map((r) => r.getLeft().toNullable()).whereType<Failure>().firstOrNull;
    List<InterestTableCard> items(Either<Failure, PageOf<InterestTableCard>> r) => r.fold((_) => const [], (p) => p.items);
    if (failure != null && results.every((r) => r.isLeft())) return _fail(failure);
    emit(
      state.copyWith(
        status: SectionStatus.success,
        happening: items(results[0]),
        curated: items(results[1]),
        anyOpen: results[2].fold((_) => true, (p) => p.items.isNotEmpty),
        nearby: results.length > 3 ? items(results[3]) : const [],
      ),
    );
  }

  TableQuery _query({TableWindow window = TableWindow.all, List<String>? interestIds, double? radiusKm, bool byDistance = false, int limit = 10}) {
    final filter = state.interestId;
    return TableQuery(
      window: window,
      interestIds: interestIds ?? (filter != null ? [filter] : const []),
      near: state.location,
      radiusKm: radiusKm,
      byDistance: byDistance,
      limit: limit,
    );
  }

  void _fail(Failure f) => emit(state.copyWith(status: SectionStatus.failure, errorMessage: f.message));
}
