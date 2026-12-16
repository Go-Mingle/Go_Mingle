import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/exceptions.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/core/network/guard.dart';
import 'package:gomingle_customer_mobile/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/auth/data/datasources/google_native_data_source.dart';
import 'package:gomingle_customer_mobile/features/auth/data/datasources/token_local_data_source.dart';
import 'package:gomingle_customer_mobile/features/auth/data/models/auth_models.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/auth_identity.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/code_delivery.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/sign_up_profile.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/verification_result.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remote,
    required TokenLocalDataSource tokens,
    required Stream<void> sessionExpired,
    required GoogleNativeDataSource google,
  })  : _remote = remote,
        _tokens = tokens,
        _sessionExpired = sessionExpired,
        _google = google;

  final AuthRemoteDataSource _remote;
  final GoogleNativeDataSource _google;
  final TokenLocalDataSource _tokens;
  final Stream<void> _sessionExpired;

  static Map<String, dynamic> _identity(AuthIdentity id) =>
      id.isPhone ? {'phone': id.phone, if (id.alsoEmail != null) 'email': id.alsoEmail} : {'email': id.email};

  Future<Mingler> _keep(AuthSessionModel session) async {
    await _tokens.saveTokens(accessToken: session.accessToken, refreshToken: session.refreshToken);
    return session.mingler.toEntity();
  }

  @override
  Future<Either<Failure, CodeDelivery>> requestCode(AuthIdentity identity, AuthIntent intent) =>
      guard(() async => (await _remote.requestCode(_identity(identity), intent.name)).toEntity());

  @override
  Future<Either<Failure, VerificationResult>> verifyCode(AuthIdentity identity, AuthIntent intent, String code) =>
      guard(() async => _result(await _remote.verify(_identity(identity), intent.name, code)));

  Future<VerificationResult> _result(VerifyResponse res) async {
    if (res.session != null) return SignedIn(await _keep(res.session!));
    return NeedsProfile(res.signupToken!, suggestedName: res.suggestedName);
  }

  @override
  Future<Either<Failure, VerificationResult>> signInWithGoogle() async {
    final String idToken;
    try {
      idToken = await _google.idToken();
    } on GoogleCancelledException {
      return const Left(AuthFailure(message: 'Google sign-in was cancelled.', code: 'GOOGLE_CANCELLED'));
    } on GoogleUnavailableException {
      return const Left(AuthFailure(message: 'Google sign-in is not available on this phone.', code: 'GOOGLE_NATIVE_UNAVAILABLE'));
    }
    return guard(() async => _result(await _remote.google(idToken)));
  }

  @override
  Uri googleSignInPage(String state) => _remote.googlePage(state);

  @override
  Future<Either<Failure, VerificationResult?>> collectGoogleSignIn(String state) async {
    final result = await guard(() async => _result(await _remote.claimGoogle(state)));
    return result.fold<Either<Failure, VerificationResult?>>(
      (f) => f is ServerFailure && f.code == 'GOOGLE_PENDING' ? const Right(null) : Left(f),
      Right.new,
    );
  }

  @override
  Future<Either<Failure, Mingler>> register(String signupToken, SignUpProfile profile) => guard(() async {
        final session = await _remote.register({
          'signupToken': signupToken,
          'fullName': profile.fullName,
          'dateOfBirth': profile.dateOfBirth,
          'gender': profile.gender,
          'interestIds': profile.interestIds,
          'restrictions': profile.restrictions,
          'favouriteCuisines': profile.favouriteCuisines,
          if (profile.email != null && profile.email!.isNotEmpty) 'email': profile.email,
        });
        return _keep(session);
      });

  @override
  Future<Either<Failure, Mingler>> restoreSession() async {
    final refresh = await _tokens.readRefreshToken();
    if (refresh == null) return const Left(AuthFailure(message: 'Not signed in.'));
    final result = await guard(() async => (await _remote.me()).toEntity());
    // A session the server no longer accepts is dropped; a network problem keeps it.
    if (result.isLeft() && result.getLeft().toNullable() is AuthFailure) await _tokens.clear();
    return result;
  }

  @override
  Future<Either<Failure, Unit>> signOut() async {
    await guard(_remote.logout);
    await _tokens.clear();
    return const Right(unit);
  }

  @override
  Stream<void> get sessionExpired => _sessionExpired;
}
