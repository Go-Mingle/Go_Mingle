import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/entities/catalog.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/usecases/get_catalog_use_case.dart';
import 'package:gomingle_customer_mobile/features/catalog/presentation/bloc/catalog_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockGetCatalog extends Mock implements GetCatalogUseCase {}

const _catalog = Catalog(
  interests: [
    CatalogInterest(id: 'a', name: 'Football', groupName: 'Sports'),
    CatalogInterest(id: 'b', name: 'Investing', groupName: 'Business & Finances'),
    CatalogInterest(id: 'c', name: 'Tennis', groupName: 'Sports'),
  ],
  interestMin: 3,
  interestMax: 10,
  restrictions: ['Halal'],
  cuisines: ['Thai'],
  cuisineLimit: 3,
  genders: ['MALE'],
  amenities: [],
);

void main() {
  late MockGetCatalog getCatalog;

  setUp(() => getCatalog = MockGetCatalog());

  test('initial state', () {
    final cubit = CatalogCubit(getCatalog);
    expect(cubit.state, const CatalogState.initial());
    cubit.close();
  });

  test('groups interests in catalogue order', () {
    expect(_catalog.interestsByGroup.keys, ['Sports', 'Business & Finances']);
    expect(_catalog.interestsByGroup['Sports']!.map((i) => i.name), ['Football', 'Tennis']);
  });

  group('load', () {
    blocTest<CatalogCubit, CatalogState>(
      'load — success: loads once',
      setUp: () => when(() => getCatalog()).thenAnswer((_) async => const Right(_catalog)),
      build: () => CatalogCubit(getCatalog),
      act: (c) async {
        await c.load();
        await c.load();
      },
      expect: () => [const CatalogState.loading(), const CatalogState.success(catalog: _catalog)],
      verify: (_) => verify(() => getCatalog()).called(1),
    );

    blocTest<CatalogCubit, CatalogState>(
      'load — failure: shows the message',
      setUp: () => when(() => getCatalog()).thenAnswer((_) async => const Left(NetworkFailure(message: 'Offline'))),
      build: () => CatalogCubit(getCatalog),
      act: (c) => c.load(),
      expect: () => [const CatalogState.loading(), const CatalogState.failure(message: 'Offline')],
    );
  });
}
