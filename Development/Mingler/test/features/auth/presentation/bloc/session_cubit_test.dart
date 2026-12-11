import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/restore_session_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures.dart';

class MockRestore extends Mock implements RestoreSessionUseCase {}

class MockSignOut extends Mock implements SignOutUseCase {}

class MockRepository extends Mock implements AuthRepository {}

void main() {
  late MockRestore restore;
  late MockSignOut signOut;
  late MockRepository repository;
  late StreamController<void> expired;

  setUp(() {
    restore = MockRestore();
    signOut = MockSignOut();
    repository = MockRepository();
    expired = StreamController<void>.broadcast();
    when(() => repository.sessionExpired).thenAnswer((_) => expired.stream);
  });

  tearDown(() => expired.close());

  SessionCubit build() => SessionCubit(restoreSession: restore, signOut: signOut, repository: repository);

  test('initial state', () {
    final cubit = build();
    expect(cubit.state, const SessionState.initial());
    cubit.close();
  });

  group('restore', () {
    blocTest<SessionCubit, SessionState>(
      'restore — success: the saved session signs in',
      setUp: () => when(() => restore()).thenAnswer((_) async => const Right(sara)),
      build: build,
      act: (c) => c.restore(),
      expect: () => [const SessionState.loading(), const SessionState.authenticated(mingler: sara)],
    );

    blocTest<SessionCubit, SessionState>(
      'restore — failure: no session shows the welcome screen; a suspension shows the notice',
      setUp: () => when(() => restore()).thenAnswer(
        (_) async => const Left(AuthFailure(message: 'Suspended', code: 'ERR_ACCOUNT_SUSPENDED', reason: 'Late cancellations')),
      ),
      build: build,
      act: (c) => c.restore(),
      expect: () => [const SessionState.loading(), const SessionState.suspended(reason: 'Late cancellations')],
    );
  });

  blocTest<SessionCubit, SessionState>(
    'a sign-up goes through onboarding and the welcome screens',
    build: build,
    act: (c) => c
      ..startSignUp('tok')
      ..registered(sara)
      ..welcomed(),
    expect: () => [
      const SessionState.signingUp(signupToken: 'tok'),
      const SessionState.authenticated(mingler: sara, isNewAccount: true),
      const SessionState.authenticated(mingler: sara),
    ],
  );

  blocTest<SessionCubit, SessionState>(
    'an expired session signs out; signing out clears it',
    setUp: () => when(() => signOut()).thenAnswer((_) async => const Right(unit)),
    build: build,
    seed: () => const SessionState.authenticated(mingler: sara),
    act: (c) async {
      expired.add(null);
      await Future<void>.delayed(Duration.zero);
      c.signedIn(sara);
      await c.signOut();
    },
    expect: () => [
      const SessionState.unauthenticated(),
      const SessionState.authenticated(mingler: sara),
      const SessionState.unauthenticated(),
    ],
  );
}
