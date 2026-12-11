import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/core/network/guard.dart';
import 'package:gomingle_customer_mobile/features/catalog/data/datasources/catalog_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/entities/catalog.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/repositories/catalog_repository.dart';

/// Loads the catalogue once per app run; it changes only when admins edit it.
class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl(this._remote);

  final CatalogRemoteDataSource _remote;
  Catalog? _cached;

  @override
  Future<Either<Failure, Catalog>> getCatalog() async {
    if (_cached != null) return Right(_cached!);
    final result = await guard(() async => (await _remote.getCatalog()).toEntity());
    result.fold((_) {}, (c) => _cached = c);
    return result;
  }
}
