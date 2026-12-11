import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/clear_recent_searches_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_recent_searches_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/get_tables_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/save_recent_search_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/usecases/search_restaurants_use_case.dart';
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/home_cubit.dart' show SectionStatus;
import 'package:gomingle_customer_mobile/features/discovery/presentation/bloc/search_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures.dart';

class MockGetTables extends Mock implements GetTablesUseCase {}

class MockSearch extends Mock implements SearchRestaurantsUseCase {}

class MockGetRecent extends Mock implements GetRecentSearchesUseCase {}

class MockSaveRecent extends Mock implements SaveRecentSearchUseCase {}

class MockClearRecent extends Mock implements ClearRecentSearchesUseCase {}

class MockLocation extends Mock implements LocationRepository {}

void main() {
  late MockGetTables getTables;
  late MockSearch search;
  late MockGetRecent getRecent;
  late MockSaveRecent saveRecent;
  late MockClearRecent clearRecent;
  late MockLocation location;

  setUpAll(() {
    registerFallbackValue(const TableQuery());
    registerFallbackValue(const RestaurantQuery());
  });

  setUp(() {
    getTables = MockGetTables();
    search = MockSearch();
    getRecent = MockGetRecent();
    saveRecent = MockSaveRecent();
    clearRecent = MockClearRecent();
    location = MockLocation();
    when(() => getRecent()).thenReturn(['kolachi']);
    when(() => location.lastKnown).thenReturn(null);
    when(() => saveRecent(any())).thenAnswer((_) async {});
    when(() => clearRecent()).thenAnswer((_) async {});
  });

  SearchCubit build() => SearchCubit(
        getTables: getTables,
        searchRestaurants: search,
        getRecent: getRecent,
        saveRecent: saveRecent,
        clearRecent: clearRecent,
        location: location,
      );

  test('initial state shows the recent searches', () {
    final cubit = build();
    expect(cubit.state, const SearchState(recent: ['kolachi']));
    cubit.close();
  });

  group('search', () {
    blocTest<SearchCubit, SearchState>(
      'search — success: tables and restaurants, and the search is remembered',
      setUp: () {
        when(() => getTables(any())).thenAnswer((_) async => const Right(PageOf(items: [startupMixer], total: 1)));
        when(() => search(any())).thenAnswer((_) async => const Right(PageOf(items: [kolachi], total: 1)));
      },
      build: build,
      act: (c) => c.search('startup', remember: true),
      expect: () => [
        const SearchState(query: 'startup', recent: ['kolachi'], status: SectionStatus.loading),
        const SearchState(query: 'startup', recent: ['kolachi'], status: SectionStatus.success, tables: [startupMixer], restaurants: [kolachi]),
        const SearchState(query: 'startup', recent: ['startup', 'kolachi'], status: SectionStatus.success, tables: [startupMixer], restaurants: [kolachi]),
      ],
      verify: (_) => verify(() => saveRecent('startup')).called(1),
    );

    blocTest<SearchCubit, SearchState>(
      'search — failure: both requests failing shows the error',
      setUp: () {
        when(() => getTables(any())).thenAnswer((_) async => const Left(NetworkFailure(message: 'Offline')));
        when(() => search(any())).thenAnswer((_) async => const Left(NetworkFailure(message: 'Offline')));
      },
      build: build,
      act: (c) => c.search('x'),
      skip: 1,
      expect: () => [const SearchState(query: 'x', recent: ['kolachi'], status: SectionStatus.failure, errorMessage: 'Offline')],
    );
  });

  blocTest<SearchCubit, SearchState>(
    'a short query clears the results without searching',
    build: build,
    act: (c) => c.queryChanged('k'),
    expect: () => [const SearchState(query: 'k', recent: ['kolachi'])],
    verify: (_) => verifyNever(() => getTables(any())),
  );

  blocTest<SearchCubit, SearchState>(
    'clears the recent searches',
    build: build,
    act: (c) => c.clearRecent(),
    expect: () => [const SearchState()],
  );
}
