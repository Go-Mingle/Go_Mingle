import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/auth_identity.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/verification_result.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/repositories/auth_repository.dart';

class VerifyCodeUseCase {
  const VerifyCodeUseCase(this._repository);

  final AuthRepository _repository;

  Future<Either<Failure, VerificationResult>> call(AuthIdentity identity, AuthIntent intent, String code) =>
      _repository.verifyCode(identity, intent, code.trim());
}
