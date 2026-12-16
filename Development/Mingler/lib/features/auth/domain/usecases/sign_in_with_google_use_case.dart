import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/verification_result.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/repositories/auth_repository.dart';

/// "Continue with Google" inside the app: signs in, or starts a sign-up.
class SignInWithGoogleUseCase {
  const SignInWithGoogleUseCase(this._repository);

  final AuthRepository _repository;

  Future<Either<Failure, VerificationResult>> call() => _repository.signInWithGoogle();
}
