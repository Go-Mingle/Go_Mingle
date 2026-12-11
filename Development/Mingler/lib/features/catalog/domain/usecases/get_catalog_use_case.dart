import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/entities/catalog.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/repositories/catalog_repository.dart';

class GetCatalogUseCase {
  const GetCatalogUseCase(this._repository);

  final CatalogRepository _repository;

  Future<Either<Failure, Catalog>> call() => _repository.getCatalog();
}
