import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/entities/catalog.dart';

abstract class CatalogRepository {
  Future<Either<Failure, Catalog>> getCatalog();
}
