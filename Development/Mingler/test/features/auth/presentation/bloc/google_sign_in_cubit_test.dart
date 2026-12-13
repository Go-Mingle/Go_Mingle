import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/verification_result.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/collect_google_sign_in_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/google_sign_in_page_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/google_sign_in_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures.dart';

class MockPage extends Mock implements GoogleSignInPageUseCase {}

class MockCollect extends Mock implements CollectGoogleSignInUseCase {}

void main() {
  late MockPage page;
  late MockCollect collect;
  late List<Uri> opened;
  var browserOpens = true;

  setUp(() {
    page = MockPage();
    collect = MockCollect();
    opened = [];
    browserOpens = true;
    when(() => page(any())).thenAnswer((i) => Uri.parse('https://api.example.com/auth/google?state=${i.positionalArguments.first}'));
  });

  // A long poll interval: the tests call check() themselves.
  GoogleSignInCubit build() => GoogleSignInCubit(
        page: page,
        collect: collect,
        open: (url) async {
          opened.add(url);
          return browserOpens;
        },
        pollEvery: const Duration(hours: 1),
      );

  String stateOf(Uri url) => url.queryParameters['state']!;

  test('initial state', () async {
    final cubit = build();
    expect(cubit.state, const GoogleSignInState.idle());
    await cubit.close();
  });

  blocTest<GoogleSignInCubit, GoogleSignInState>(
    'start — success: opens the browser with a fresh random state, then waits',
    build: build,
    act: (c) async {
      await c.start();
      await c.start();
    },
    expect: () => [const GoogleSignInState.waiting()],
    verify: (_) {
      expect(opened, hasLength(2));
      expect(stateOf(opened[0]), hasLength(greaterThanOrEqualTo(32)));
      expect(stateOf(opened[0]), isNot(stateOf(opened[1])));
    },
  );

  blocTest<GoogleSignInCubit, GoogleSignInState>(
    'check — success: keeps waiting while the browser has not finished, then signs in',
    build: build,
    setUp: () {
      var calls = 0;
      when(() => collect(any())).thenAnswer((_) async => ++calls < 3 ? const Right(null) : const Right(SignedIn(sara)));
    },
    act: (c) async {
      await c.start();
      await c.check();
      await c.check();
      await c.check();
    },
    expect: () => [const GoogleSignInState.waiting(), const GoogleSignInState.signedIn(mingler: sara)],
  );

  blocTest<GoogleSignInCubit, GoogleSignInState>(
    'check — success: a new email goes to onboarding with the name from Google',
    build: build,
    setUp: () => when(() => collect(any())).thenAnswer((_) async => const Right(NeedsProfile('tok', suggestedName: 'Ayesha Malik'))),
    act: (c) async {
      await c.start();
      await c.check();
    },
    expect: () => [const GoogleSignInState.waiting(), const GoogleSignInState.needsProfile(signupToken: 'tok', suggestedName: 'Ayesha Malik')],
  );

  blocTest<GoogleSignInCubit, GoogleSignInState>(
    'check — failure: a suspended account shows why; a network blip keeps waiting',
    build: build,
    setUp: () {
      var calls = 0;
      when(() => collect(any())).thenAnswer(
        (_) async => ++calls == 1
            ? const Left(NetworkFailure(message: 'Offline'))
            : const Left(AuthFailure(message: 'Suspended', code: 'ERR_ACCOUNT_SUSPENDED', reason: 'Spam')),
      );
    },
    act: (c) async {
      await c.start();
      await c.check();
      await c.check();
    },
    expect: () => [const GoogleSignInState.waiting(), const GoogleSignInState.suspended(reason: 'Spam')],
  );

  blocTest<GoogleSignInCubit, GoogleSignInState>(
    'start — failure: says so when the browser cannot be opened; cancelling stops collecting',
    build: build,
    act: (c) async {
      browserOpens = false;
      await c.start();
      browserOpens = true;
      await c.start();
      c.cancel();
      await c.check();
    },
    expect: () => [
      isA<GoogleFailure>(),
      const GoogleSignInState.waiting(),
      const GoogleSignInState.idle(),
    ],
    verify: (_) => verifyNever(() => collect(any())),
  );
}
