import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/verification_result.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/collect_google_sign_in_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/google_sign_in_page_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/sign_in_with_google_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/google_sign_in_cubit.dart';
import 'package:mocktail/mocktail.dart' hide VerificationResult;

import '../../../../helpers/fixtures.dart';

class MockPage extends Mock implements GoogleSignInPageUseCase {}

class MockCollect extends Mock implements CollectGoogleSignInUseCase {}

class MockSignIn extends Mock implements SignInWithGoogleUseCase {}

const _unavailable = Left<Failure, VerificationResult>(AuthFailure(message: 'Not here', code: 'GOOGLE_NATIVE_UNAVAILABLE'));

void main() {
  late MockPage page;
  late MockCollect collect;
  late MockSignIn signIn;
  late List<Uri> opened;
  var browserOpens = true;

  setUp(() {
    page = MockPage();
    collect = MockCollect();
    signIn = MockSignIn();
    // The tab tests below run on a phone without Google's account sheet.
    when(() => signIn()).thenAnswer((_) async => _unavailable);
    opened = [];
    browserOpens = true;
    when(() => page(any())).thenAnswer((i) => Uri.parse('https://api.example.com/auth/google?state=${i.positionalArguments.first}'));
  });

  // A long poll interval: the tests call check() themselves.
  GoogleSignInCubit build() => GoogleSignInCubit(
        signIn: signIn,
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
    'start — success: without the account sheet, opens an in-app tab with a fresh random state, then waits',
    build: build,
    act: (c) async {
      await c.start();
      await c.start();
    },
    expect: () => [const GoogleSignInState.working(), const GoogleSignInState.waiting(), const GoogleSignInState.working(), const GoogleSignInState.waiting()],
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
    expect: () => [const GoogleSignInState.working(), const GoogleSignInState.waiting(), const GoogleSignInState.signedIn(mingler: sara)],
  );

  blocTest<GoogleSignInCubit, GoogleSignInState>(
    'check — success: a new email goes to onboarding with the name from Google',
    build: build,
    setUp: () => when(() => collect(any())).thenAnswer((_) async => const Right(NeedsProfile('tok', suggestedName: 'Ayesha Malik'))),
    act: (c) async {
      await c.start();
      await c.check();
    },
    expect: () => [
      const GoogleSignInState.working(),
      const GoogleSignInState.waiting(),
      const GoogleSignInState.needsProfile(signupToken: 'tok', suggestedName: 'Ayesha Malik'),
    ],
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
    expect: () => [const GoogleSignInState.working(), const GoogleSignInState.waiting(), const GoogleSignInState.suspended(reason: 'Spam')],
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
      const GoogleSignInState.working(),
      isA<GoogleFailure>(),
      const GoogleSignInState.working(),
      const GoogleSignInState.waiting(),
      const GoogleSignInState.idle(),
    ],
    verify: (_) => verifyNever(() => collect(any())),
  );

  group('start — success (account sheet)', () {
    blocTest<GoogleSignInCubit, GoogleSignInState>(
      "signs in from Google's account sheet without opening anything",
      build: build,
      setUp: () => when(() => signIn()).thenAnswer((_) async => const Right(SignedIn(sara))),
      act: (c) => c.start(),
      expect: () => [const GoogleSignInState.working(), const GoogleSignInState.signedIn(mingler: sara)],
      verify: (_) => expect(opened, isEmpty),
    );

    blocTest<GoogleSignInCubit, GoogleSignInState>(
      'a new email goes to onboarding with the name from Google',
      build: build,
      setUp: () => when(() => signIn()).thenAnswer((_) async => const Right(NeedsProfile('tok', suggestedName: 'Ayesha Malik'))),
      act: (c) => c.start(),
      expect: () => [const GoogleSignInState.working(), const GoogleSignInState.needsProfile(signupToken: 'tok', suggestedName: 'Ayesha Malik')],
    );
  });

  group('start — failure (account sheet)', () {
    blocTest<GoogleSignInCubit, GoogleSignInState>(
      'closing the sheet just goes back to idle',
      build: build,
      setUp: () => when(() => signIn()).thenAnswer((_) async => const Left(AuthFailure(message: 'Cancelled', code: 'GOOGLE_CANCELLED'))),
      act: (c) => c.start(),
      expect: () => [const GoogleSignInState.working(), const GoogleSignInState.idle()],
      verify: (_) => expect(opened, isEmpty),
    );

    blocTest<GoogleSignInCubit, GoogleSignInState>(
      'a suspended account shows why; other errors show their message',
      build: build,
      setUp: () {
        var calls = 0;
        when(() => signIn()).thenAnswer(
          (_) async => ++calls == 1
              ? const Left(AuthFailure(message: 'Suspended', code: 'ERR_ACCOUNT_SUSPENDED', reason: 'Spam'))
              : const Left(ServerFailure(message: 'Google sign-in could not be verified. Try again.')),
        );
      },
      act: (c) async {
        await c.start();
        await c.start();
      },
      expect: () => [
        const GoogleSignInState.working(),
        const GoogleSignInState.suspended(reason: 'Spam'),
        const GoogleSignInState.working(),
        const GoogleSignInState.failure(message: 'Google sign-in could not be verified. Try again.'),
      ],
    );
  });
}
