import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/place_address.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/entities/profile_changes.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/usecases/find_my_area_use_case.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/usecases/remove_photo_use_case.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/usecases/update_profile_use_case.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/usecases/upload_photo_use_case.dart';
import 'package:gomingle_customer_mobile/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures.dart';

class MockUpdate extends Mock implements UpdateProfileUseCase {}

class MockUpload extends Mock implements UploadPhotoUseCase {}

class MockRemove extends Mock implements RemovePhotoUseCase {}

class MockFindMyArea extends Mock implements FindMyAreaUseCase {}

void main() {
  late MockUpdate update;
  late MockFindMyArea findMyArea;
  const phase8 = PlaceAddress(label: 'Phase 8, Karachi', fullAddress: 'Do Darya, Phase 8, DHA, Karachi', areaDistrict: 'Phase 8', city: 'Karachi');

  setUpAll(() => registerFallbackValue(const ProfileChanges()));

  setUp(() {
    update = MockUpdate();
    findMyArea = MockFindMyArea();
  });

  ProfileCubit build() => ProfileCubit(update: update, uploadPhoto: MockUpload(), removePhoto: MockRemove(), findMyArea: findMyArea);

  test('initial state', () async {
    final cubit = build();
    expect(cubit.state, const ProfileState());
    await cubit.close();
  });

  group('useMyLocation', () {
    blocTest<ProfileCubit, ProfileState>(
      'useMyLocation — success: hands the city and area to the page',
      setUp: () => when(() => findMyArea()).thenAnswer((_) async => const Right(phase8)),
      build: build,
      act: (c) => c.useMyLocation(),
      expect: () => [const ProfileState(isLocating: true), const ProfileState(foundPlace: phase8)],
    );

    blocTest<ProfileCubit, ProfileState>(
      'useMyLocation — failure: says why, e.g. location is off',
      setUp: () => when(() => findMyArea()).thenAnswer((_) async => const Left(LocationFailure(message: 'Turn on location to use this.'))),
      build: build,
      act: (c) => c.useMyLocation(),
      expect: () => [const ProfileState(isLocating: true), const ProfileState(locateError: 'Turn on location to use this.')],
    );
  });

  group('save', () {
    blocTest<ProfileCubit, ProfileState>(
      'save — success',
      setUp: () => when(() => update(any())).thenAnswer((_) async => const Right(sara)),
      build: build,
      act: (c) => c.save(const ProfileChanges(city: 'Karachi', area: 'Phase 8')),
      expect: () => [const ProfileState(status: ProfileStatus.loading), const ProfileState(status: ProfileStatus.success, mingler: sara)],
    );

    blocTest<ProfileCubit, ProfileState>(
      'save — failure',
      setUp: () => when(() => update(any())).thenAnswer((_) async => const Left(ServerFailure(message: 'Try again'))),
      build: build,
      act: (c) => c.save(const ProfileChanges()),
      expect: () => [const ProfileState(status: ProfileStatus.loading), const ProfileState(status: ProfileStatus.failure, errorMessage: 'Try again')],
    );
  });
}
