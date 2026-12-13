import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/sign_up_profile.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/register_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/onboarding_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures.dart';

class MockRegister extends Mock implements RegisterUseCase {}

class _FakeProfile extends Fake implements SignUpProfile {}

void main() {
  late MockRegister register;

  setUpAll(() => registerFallbackValue(_FakeProfile()));
  setUp(() => register = MockRegister());

  OnboardingCubit build() => OnboardingCubit(signupToken: 'tok', register: register);

  final answered = OnboardingState(
    signupToken: 'tok',
    fullName: 'Sara Ahmed',
    dateOfBirth: DateTime(1998, 4, 2),
    gender: 'FEMALE',
    interestIds: const ['a', 'b', 'c'],
    restrictions: const ['Halal'],
    favouriteCuisines: const ['Thai'],
  );

  test('initial state', () {
    final cubit = build();
    expect(cubit.state, const OnboardingState(signupToken: 'tok'));
    cubit.close();
  });

  blocTest<OnboardingCubit, OnboardingState>(
    'lets a Mingler choose as many interests as they like when there is no maximum',
    build: build,
    act: (c) {
      for (var i = 0; i < 25; i++) {
        c.toggleInterest('i$i');
      }
    },
    verify: (c) => expect(c.state.interestIds, hasLength(25)),
  );

  blocTest<OnboardingCubit, OnboardingState>(
    'collects the answers, keeping within the limits',
    build: build,
    act: (c) => c
      ..setName('  Sara   Ahmed ')
      ..setGender('FEMALE')
      ..toggleInterest('a', max: 2)
      ..toggleInterest('b', max: 2)
      ..toggleInterest('c', max: 2)
      ..toggleInterest('a', max: 2)
      ..toggleRestriction('Halal')
      ..toggleCuisine('Thai', max: 1)
      ..toggleCuisine('Korean', max: 1),
    verify: (c) {
      expect(c.state.fullName, 'Sara Ahmed');
      expect(c.state.firstName, 'Sara');
      expect(c.state.gender, 'FEMALE');
      expect(c.state.interestIds, ['b']);
      expect(c.state.restrictions, ['Halal']);
      expect(c.state.favouriteCuisines, ['Thai']);
    },
  );

  group('submit', () {
    blocTest<OnboardingCubit, OnboardingState>(
      'submit — success: sends the answers and the date as YYYY-MM-DD',
      setUp: () => when(() => register(any(), any())).thenAnswer((_) async => const Right(sara)),
      build: build,
      seed: () => answered,
      act: (c) => c.submit(),
      expect: () => [
        answered.copyWith(status: OnboardingStatus.submitting),
        answered.copyWith(status: OnboardingStatus.success, mingler: sara),
      ],
      verify: (_) {
        final profile = verify(() => register('tok', captureAny())).captured.single as SignUpProfile;
        expect(profile.dateOfBirth, '1998-04-02');
        expect(profile.interestIds, ['a', 'b', 'c']);
      },
    );

    blocTest<OnboardingCubit, OnboardingState>(
      'submit — failure: keeps the field errors for the screens',
      setUp: () => when(() => register(any(), any())).thenAnswer(
        (_) async => const Left(ServerFailure(message: 'Please correct the highlighted fields.', fields: {'dateOfBirth': 'Minglers must be at least 18 years old.'})),
      ),
      build: build,
      seed: () => answered,
      act: (c) => c.submit(),
      skip: 1,
      expect: () => [
        answered.copyWith(
          status: OnboardingStatus.failure,
          errorMessage: 'Please correct the highlighted fields.',
          fieldErrors: const {'dateOfBirth': 'Minglers must be at least 18 years old.'},
        ),
      ],
    );
  });
}
