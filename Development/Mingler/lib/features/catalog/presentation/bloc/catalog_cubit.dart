import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/entities/catalog.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/usecases/get_catalog_use_case.dart';

part 'catalog_cubit.freezed.dart';
part 'catalog_state.dart';

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(this._getCatalog) : super(const CatalogState.initial());

  final GetCatalogUseCase _getCatalog;

  Future<void> load() async {
    if (state is CatalogSuccess || state is CatalogLoading) return;
    emit(const CatalogState.loading());
    final result = await _getCatalog();
    result.fold(
      (f) => emit(CatalogState.failure(message: f.message)),
      (c) => emit(CatalogState.success(catalog: c)),
    );
  }

  Future<void> retry() async {
    emit(const CatalogState.initial());
    await load();
  }
}
