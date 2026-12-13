import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/legal/data/datasources/legal_local_data_source.dart';
import 'package:gomingle_customer_mobile/features/legal/data/repositories/legal_repository_impl.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/entities/legal_document.dart';
import 'package:mocktail/mocktail.dart';

class MockLocal extends Mock implements LegalLocalDataSource {}

void main() {
  const doc = LegalDocument(title: 'Terms', summary: '', updated: '11 December 2026', sections: []);
  late MockLocal local;

  setUpAll(() => registerFallbackValue(LegalKind.terms));
  setUp(() => local = MockLocal());

  test('returns Right on success, and reads the asset only once', () async {
    when(() => local.load(LegalKind.terms)).thenAnswer((_) async => doc);
    final repo = LegalRepositoryImpl(local);
    expect((await repo.load(LegalKind.terms)).getRight().toNullable(), doc);
    expect((await repo.load(LegalKind.terms)).isRight(), isTrue);
    verify(() => local.load(LegalKind.terms)).called(1);
  });

  test('returns Left<Failure> on exception', () async {
    when(() => local.load(any())).thenThrow(const FormatException('bad'));
    final result = await LegalRepositoryImpl(local).load(LegalKind.privacy);
    expect(result.getLeft().toNullable(), isA<CacheFailure>());
  });
}
