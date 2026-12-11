import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/auth_identity.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/code_delivery.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/verification_result.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/request_code_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/verify_code_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/auth_flow_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures.dart';

class MockRequestCode extends Mock implements RequestCodeUseCase {}

class MockVerifyCode extends Mock implements VerifyCodeUseCase {}

void main() {
  late MockRequestCode requestCode;
  late MockVerifyCode verifyCode;
  final now = DateTime(2027, 1, 30, 10);
  const phone = AuthIdentity.phone('+923001112233', alsoEmail: 'sara@example.com');
  const delivery = CodeDelivery(maskedPhone: '+92 300 •••• 233', maskedEmail: 'sa••••@example.com', expiresInSeconds: 600, resendAfterSeconds: 30);

  setUpAll(() {
    registerFallbackValue(phone);
    registerFallbackValue(AuthIntent.signup);
  });

  setUp(() {
    requestCode = MockRequestCode();
    verifyCode = MockVerifyCode();
  });

  AuthFlowCubit build(AuthIntent intent) => AuthFlowCubit(intent: intent, requestCode: requestCode, verifyCode: verifyCode, now: () => now);

  test('initial state', () {
    final cubit = build(AuthIntent.signup);
    expect(cubit.state, const AuthFlowState(intent: AuthIntent.signup));
    cubit.close();
  });

  group('sendCode', () {
    blocTest<AuthFlowCubit, AuthFlowState>(
      'sendCode — success: remembers where the code went and when it can be resent',
      setUp: () => when(() => requestCode(any(), any())).thenAnswer((_) async => const Right(delivery)),
      build: () => build(AuthIntent.signup),
      act: (c) => c.sendCode(phone),
      expect: () => [
        const AuthFlowState(intent: AuthIntent.signup, identity: phone, status: AuthFlowStatus.loading),
        AuthFlowState(
          intent: AuthIntent.signup,
          identity: phone,
          status: AuthFlowStatus.codeSent,
          delivery: delivery,
          resendAt: now.add(const Duration(seconds: 30)),
        ),
      ],
      verify: (_) => verify(() => requestCode(phone, AuthIntent.signup)).called(1),
    );

    blocTest<AuthFlowCubit, AuthFlowState>(
      'sendCode — failure: shows the API message and code',
      setUp: () => when(() => requestCode(any(), any())).thenAnswer(
        (_) async => const Left(ServerFailure(message: 'No GoMingle account uses this number.', code: 'ERR_NO_ACCOUNT', statusCode: 404)),
      ),
      build: () => build(AuthIntent.signin),
      act: (c) => c.sendCode(const AuthIdentity.phone('+923330000000')),
      skip: 1,
      expect: () => [
        const AuthFlowState(
          intent: AuthIntent.signin,
          identity: AuthIdentity.phone('+923330000000'),
          status: AuthFlowStatus.failure,
          errorMessage: 'No GoMingle account uses this number.',
          errorCode: 'ERR_NO_ACCOUNT',
        ),
      ],
    );
  });

  group('verify', () {
    blocTest<AuthFlowCubit, AuthFlowState>(
      'verify — success: an existing account signs in',
      setUp: () => when(() => verifyCode(any(), any(), any())).thenAnswer((_) async => const Right(SignedIn(sara))),
      build: () => build(AuthIntent.signin),
      seed: () => const AuthFlowState(intent: AuthIntent.signin, identity: phone, status: AuthFlowStatus.codeSent),
      act: (c) => c.verify('123456'),
      expect: () => [
        const AuthFlowState(intent: AuthIntent.signin, identity: phone, status: AuthFlowStatus.loading),
        const AuthFlowState(intent: AuthIntent.signin, identity: phone, status: AuthFlowStatus.signedIn, mingler: sara),
      ],
    );

    blocTest<AuthFlowCubit, AuthFlowState>(
      'verify — success: a new number goes on to the profile steps',
      setUp: () => when(() => verifyCode(any(), any(), any())).thenAnswer((_) async => const Right(NeedsProfile('signup-token'))),
      build: () => build(AuthIntent.signup),
      seed: () => const AuthFlowState(intent: AuthIntent.signup, identity: phone, status: AuthFlowStatus.codeSent),
      act: (c) => c.verify('123456'),
      skip: 1,
      expect: () => [
        const AuthFlowState(intent: AuthIntent.signup, identity: phone, status: AuthFlowStatus.needsProfile, signupToken: 'signup-token'),
      ],
    );

    blocTest<AuthFlowCubit, AuthFlowState>(
      'verify — failure: a wrong code keeps the Mingler on the code screen',
      setUp: () => when(() => verifyCode(any(), any(), any())).thenAnswer(
        (_) async => const Left(ServerFailure(message: 'That code is incorrect.', code: 'CODE_MISMATCH', statusCode: 400)),
      ),
      build: () => build(AuthIntent.signin),
      seed: () => const AuthFlowState(intent: AuthIntent.signin, identity: phone, status: AuthFlowStatus.codeSent),
      act: (c) => c.verify('000000'),
      skip: 1,
      expect: () => [
        const AuthFlowState(
          intent: AuthIntent.signin,
          identity: phone,
          status: AuthFlowStatus.failure,
          errorMessage: 'That code is incorrect.',
          errorCode: 'CODE_MISMATCH',
        ),
      ],
    );
  });
}
