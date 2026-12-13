import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/entities/legal_document.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/usecases/get_legal_document_use_case.dart';
import 'package:gomingle_customer_mobile/features/legal/presentation/bloc/legal_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockGetDocument extends Mock implements GetLegalDocumentUseCase {}

void main() {
  const doc = LegalDocument(title: 'GoMingle Privacy Policy', summary: 'S', updated: '11 December 2026', sections: []);
  late MockGetDocument getDocument;

  setUp(() => getDocument = MockGetDocument());

  LegalCubit build() => LegalCubit(kind: LegalKind.privacy, getDocument: getDocument);

  test('initial state', () async {
    final cubit = build();
    expect(cubit.state, const LegalState.initial());
    await cubit.close();
  });

  group('load', () {
    blocTest<LegalCubit, LegalState>(
      'load — success',
      setUp: () => when(() => getDocument(LegalKind.privacy)).thenAnswer((_) async => const Right(doc)),
      build: build,
      act: (c) => c.load(),
      expect: () => [const LegalState.loading(), const LegalState.success(document: doc)],
    );

    blocTest<LegalCubit, LegalState>(
      'load — failure',
      setUp: () => when(() => getDocument(LegalKind.privacy)).thenAnswer((_) async => const Left(CacheFailure(message: 'Could not open'))),
      build: build,
      act: (c) => c.load(),
      expect: () => [const LegalState.loading(), const LegalState.failure(message: 'Could not open')],
    );
  });
}
