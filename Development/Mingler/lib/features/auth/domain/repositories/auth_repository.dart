import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/auth_identity.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/code_delivery.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/sign_up_profile.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/verification_result.dart';

abstract class AuthRepository {
  /// Sends a 6-digit code to the number or email (and, for an existing
  /// account, to every way it can be reached).
  Future<Either<Failure, CodeDelivery>> requestCode(AuthIdentity identity, AuthIntent intent);

  Future<Either<Failure, VerificationResult>> verifyCode(AuthIdentity identity, AuthIntent intent, String code);

  Future<Either<Failure, Mingler>> register(String signupToken, SignUpProfile profile);

  /// The Mingler of the saved session, or a failure when there is none.
  Future<Either<Failure, Mingler>> restoreSession();

  Future<Either<Failure, Unit>> signOut();

  /// Fires when the saved session can no longer be refreshed.
  Stream<void> get sessionExpired;
}
