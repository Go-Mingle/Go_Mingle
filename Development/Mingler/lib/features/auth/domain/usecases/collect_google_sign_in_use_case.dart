import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/verification_result.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/repositories/auth_repository.dart';

/// Collects what the Google page left for this app; `null` while still pending.
class CollectGoogleSignInUseCase {
  const CollectGoogleSignInUseCase(this._repository);

  final AuthRepository _repository;

  Future<Either<Failure, VerificationResult?>> call(String state) => _repository.collectGoogleSignIn(state);
}
