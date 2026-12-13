import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/entities/legal_document.dart';

abstract class LegalRepository {
  /// The document bundled with the app: no network needed.
  Future<Either<Failure, LegalDocument>> load(LegalKind kind);
}
