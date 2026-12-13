import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/entities/legal_document.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/repositories/legal_repository.dart';

class GetLegalDocumentUseCase {
  const GetLegalDocumentUseCase(this._repository);

  final LegalRepository _repository;

  Future<Either<Failure, LegalDocument>> call(LegalKind kind) => _repository.load(kind);
}
