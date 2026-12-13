import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/features/legal/data/datasources/legal_local_data_source.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/entities/legal_document.dart';
import 'package:mocktail/mocktail.dart';

class MockBundle extends Mock implements AssetBundle {}

void main() {
  group('parses response correctly', () {
    for (final kind in LegalKind.values) {
      test('the bundled ${kind.name}.json has titled sections with text', () async {
        final bundle = MockBundle();
        when(() => bundle.loadString(LegalLocalDataSource.assetFor(kind))).thenAnswer((_) async => File(LegalLocalDataSource.assetFor(kind)).readAsStringSync());
        final doc = await LegalLocalDataSource(bundle).load(kind);
        expect(doc.title, isNotEmpty);
        expect(doc.updated, isNotEmpty);
        expect(doc.sections, isNotEmpty);
        for (final s in doc.sections) {
          expect(s.title, isNotEmpty);
          expect(s.blocks, isNotEmpty);
        }
      });
    }

    test('reads paragraphs, lists and callouts', () {
      final doc = LegalLocalDataSource.parse(
        jsonDecode('''{"title":"T","summary":"S","updated":"1 Jan","sections":[{"id":"a","title":"A","blocks":[
          {"kind":"p","text":"x"},{"kind":"list","items":["1","2"]},{"kind":"callout","title":"C","text":"y"}]}]}''') as Map<String, dynamic>,
      );
      final blocks = doc.sections.single.blocks;
      expect(blocks[0], isA<LegalParagraph>());
      expect((blocks[1] as LegalList).items, ['1', '2']);
      expect((blocks[2] as LegalCallout).title, 'C');
    });
  });

  test('throws exception on error status: a missing asset fails the load', () async {
    final bundle = MockBundle();
    when(() => bundle.loadString(any())).thenThrow(FlutterError('Unable to load asset'));
    expect(() => LegalLocalDataSource(bundle).load(LegalKind.terms), throwsA(isA<FlutterError>()));
  });
}
