import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_current_location_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_tables_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/home_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures.dart';

class MockGetTables extends Mock implements GetTablesUseCase {}

class MockGetLocation extends Mock implements GetCurrentLocationUseCase {}

void main() {
  late MockGetTables getTables;
  late MockGetLocation getLocation;
  const here = GeoPoint(24.81, 67.03);

  setUpAll(() => registerFallbackValue(const TableQuery()));

  setUp(() {
    getTables = MockGetTables();
    getLocation = MockGetLocation();
  });

  HomeCubit build() => HomeCubit(getTables: getTables, getLocation: getLocation);

  test('initial state', () {
    final cubit = build();
    expect(cubit.state, const HomeState());
    cubit.close();
  });

  group('load', () {
    blocTest<HomeCubit, HomeState>(
      'load — success: fills every section, using the location and the Mingler interests',
      setUp: () {
        when(() => getLocation()).thenAnswer((_) async => const Right(here));
        when(() => getTables(any())).thenAnswer((_) async => const Right(PageOf(items: [startupMixer], total: 1)));
      },
      build: build,
      act: (c) => c.load(myInterestIds: ['int-1']),
      verify: (c) {
        expect(c.state.status, SectionStatus.success);
        expect(c.state.location, here);
        expect(c.state.happening, [startupMixer]);
        expect(c.state.curated, [startupMixer]);
        expect(c.state.nearby, [startupMixer]);
        expect(c.state.anyOpen, isTrue);
        final queries = verify(() => getTables(captureAny())).captured.cast<TableQuery>();
        expect(queries.map((q) => q.window), contains(TableWindow.today));
        expect(queries.any((q) => q.interestIds.contains('int-1')), isTrue);
        expect(queries.any((q) => q.byDistance && q.radiusKm == 10 && q.near == here), isTrue);
      },
    );

    blocTest<HomeCubit, HomeState>(
      'load — success: without a location there is no Near Me request',
      setUp: () {
        when(() => getLocation()).thenAnswer((_) async => const Left(LocationFailure(message: 'off')));
        when(() => getTables(any())).thenAnswer((_) async => const Right(PageOf(items: [], total: 0)));
      },
      build: build,
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.isLocationOff, isTrue);
        expect(c.state.status, SectionStatus.success);
        // Happening Now, Curated, and the one-row "is anything open" check.
        verify(() => getTables(any())).called(3);
        expect(c.state.anyOpen, isFalse);
      },
    );

    blocTest<HomeCubit, HomeState>(
      'load — failure: every request failing shows the error',
      setUp: () {
        when(() => getLocation()).thenAnswer((_) async => const Right(here));
        when(() => getTables(any())).thenAnswer((_) async => const Left(NetworkFailure(message: 'Offline')));
      },
      build: build,
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.status, SectionStatus.failure);
        expect(c.state.errorMessage, 'Offline');
      },
    );
  });

  blocTest<HomeCubit, HomeState>(
    'the date chips reload Happening Now only',
    setUp: () => when(() => getTables(any())).thenAnswer((_) async => const Right(PageOf(items: [startupMixer], total: 1))),
    build: build,
    act: (c) => c.setWindow(TableWindow.month),
    expect: () => [
      const HomeState(window: TableWindow.month),
      const HomeState(window: TableWindow.month, happening: [startupMixer]),
    ],
  );
}
