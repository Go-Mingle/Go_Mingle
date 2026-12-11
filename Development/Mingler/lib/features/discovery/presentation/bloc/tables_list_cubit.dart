import 'package:bloc/bloc.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_tables_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/list_state.dart';

class TablesListCubit extends Cubit<ListState<InterestTableCard>> {
  TablesListCubit({required GetTablesUseCase getTables, required LocationRepository location})
      : _getTables = getTables,
        _location = location,
        super(const ListState.initial());

  final GetTablesUseCase _getTables;
  final LocationRepository _location;

  Future<void> load({TableWindow window = TableWindow.all, List<String> interestIds = const [], double? radiusKm}) async {
    emit(const ListState.loading());
    final near = _location.lastKnown;
    final result = await _getTables(
      TableQuery(window: window, interestIds: interestIds, near: near, radiusKm: radiusKm, byDistance: radiusKm != null, limit: 50),
    );
    result.fold((f) => emit(ListState.failure(message: f.message)), (p) => emit(ListState.success(items: p.items)));
  }
}
