part of 'catalog_cubit.dart';

@freezed
sealed class CatalogState with _$CatalogState {
  const factory CatalogState.initial() = CatalogInitial;
  const factory CatalogState.loading() = CatalogLoading;
  const factory CatalogState.success({required Catalog catalog}) = CatalogSuccess;
  const factory CatalogState.failure({required String message}) = CatalogFailure;
}
