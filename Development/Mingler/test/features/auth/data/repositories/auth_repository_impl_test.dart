import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/core/error/exceptions.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/auth/data/datasources/google_native_data_source.dart';
import 'package:gomingle_customer_mobile/features/auth/data/datasources/token_local_data_source.dart';
import 'package:gomingle_customer_mobile/features/auth/data/models/auth_models.dart';
import 'package:gomingle_customer_mobile/features/auth/data/models/mingler_model.dart';
import 'package:gomingle_customer_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/auth_identity.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/verification_result.dart';
import 'package:mocktail/mocktail.dart';

class MockRemote extends Mock implements AuthRemoteDataSource {}

class MockTokens extends Mock implements TokenLocalDataSource {}

class MockGoogle extends Mock implements GoogleNativeDataSource {}

const _model = MinglerModel(id: 'mg-1', fullName: 'Sara Ahmed', initials: 'SA', phone: '+923001112233');

void main() {
  late MockRemote remote;
  late MockTokens tokens;
  late MockGoogle google;
  late AuthRepositoryImpl repo;

  setUpAll(() => registerFallbackValue(<String, dynamic>{}));

  setUp(() {
    remote = MockRemote();
    tokens = MockTokens();
    google = MockGoogle();
    repo = AuthRepositoryImpl(remote: remote, tokens: tokens, sessionExpired: const Stream.empty(), google: google);
    when(() => tokens.saveTokens(accessToken: any(named: 'accessToken'), refreshToken: any(named: 'refreshToken'))).thenAnswer((_) async {});
    when(() => tokens.clear()).thenAnswer((_) async {});
  });

  group('returns Right on success', () {
    test("signs in with the ID token from Google's account sheet", () async {
      when(() => google.idToken()).thenAnswer((_) async => 'google-id-token');
      when(() => remote.google('google-id-token')).thenAnswer(
        (_) async => const VerifyResponse(session: AuthSessionModel(accessToken: 'a', refreshToken: 'r', mingler: _model)),
      );
      final r = await repo.signInWithGoogle();
      expect(r.getRight().toNullable(), isA<SignedIn>());
      verify(() => tokens.saveTokens(accessToken: 'a', refreshToken: 'r')).called(1);
    });

    test('a new Google email starts a sign-up with the suggested name', () async {
      when(() => google.idToken()).thenAnswer((_) async => 'tok');
      when(() => remote.google('tok')).thenAnswer((_) async => const VerifyResponse(signupToken: 'su', suggestedName: 'Ayesha Malik'));
      final r = (await repo.signInWithGoogle()).getRight().toNullable();
      expect(r, isA<NeedsProfile>());
      expect((r! as NeedsProfile).suggestedName, 'Ayesha Malik');
    });

    test('sends a phone sign-up with its optional email', () async {
      when(() => remote.requestCode(any(), any())).thenAnswer((_) async => const CodeDeliveryModel(sentTo: SentToModel(phone: '+92 300 •••• 233')));
      final r = await repo.requestCode(const AuthIdentity.phone('+923001112233', alsoEmail: 'sara@example.com'), AuthIntent.signup);
      expect(r.getRight().toNullable()?.maskedPhone, '+92 300 •••• 233');
      verify(() => remote.requestCode({'phone': '+923001112233', 'email': 'sara@example.com'}, 'signup')).called(1);
    });

    test('keeps the tokens when the code signs in', () async {
      when(() => remote.verify(any(), any(), any())).thenAnswer(
        (_) async => const VerifyResponse(session: AuthSessionModel(accessToken: 'a', refreshToken: 'r', mingler: _model)),
      );
      final r = await repo.verifyCode(const AuthIdentity.email('sara@example.com'), AuthIntent.signin, '123456');
      expect(r.getRight().toNullable(), isA<SignedIn>());
      verify(() => tokens.saveTokens(accessToken: 'a', refreshToken: 'r')).called(1);
    });

    test('hands back the sign-up token for a new account', () async {
      when(() => remote.verify(any(), any(), any())).thenAnswer((_) async => const VerifyResponse(signupToken: 'tok'));
      final r = await repo.verifyCode(const AuthIdentity.phone('+923001112233'), AuthIntent.signup, '123456');
      expect((r.getRight().toNullable()! as NeedsProfile).signupToken, 'tok');
      verifyNever(() => tokens.saveTokens(accessToken: any(named: 'accessToken'), refreshToken: any(named: 'refreshToken')));
    });
  });

  group('returns Left<Failure> on exception', () {
    test('Google sheet closed, or not available on the phone', () async {
      when(() => google.idToken()).thenThrow(const GoogleCancelledException());
      expect(((await repo.signInWithGoogle()).getLeft().toNullable()! as AuthFailure).code, 'GOOGLE_CANCELLED');
      when(() => google.idToken()).thenThrow(const GoogleUnavailableException('clientConfigurationError'));
      expect(((await repo.signInWithGoogle()).getLeft().toNullable()! as AuthFailure).code, 'GOOGLE_NATIVE_UNAVAILABLE');
      verifyNever(() => remote.google(any()));
    });

    test('no saved session', () async {
      when(() => tokens.readRefreshToken()).thenAnswer((_) async => null);
      final r = await repo.restoreSession();
      expect(r.getLeft().toNullable(), isA<AuthFailure>());
    });

    test('a session the API refuses is cleared', () async {
      when(() => tokens.readRefreshToken()).thenAnswer((_) async => 'r');
      final options = RequestOptions(path: 'me');
      when(() => remote.me()).thenThrow(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(requestOptions: options, statusCode: 401, data: {'error': {'code': 'ERR_TOKEN_INVALID', 'message': 'Unknown account'}}),
        ),
      );
      final r = await repo.restoreSession();
      expect(r.getLeft().toNullable(), isA<AuthFailure>());
      verify(() => tokens.clear()).called(1);
    });

    test('a network problem keeps the session for next time', () async {
      when(() => tokens.readRefreshToken()).thenAnswer((_) async => 'r');
      when(() => remote.me()).thenThrow(DioException(requestOptions: RequestOptions(path: 'me'), type: DioExceptionType.connectionError));
      final r = await repo.restoreSession();
      expect(r.getLeft().toNullable(), isA<NetworkFailure>());
      verifyNever(() => tokens.clear());
    });
  });
}
