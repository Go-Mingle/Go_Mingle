import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/entities/legal_document.dart';

/// Reads `assets/legal/*.json`, copied from the Admin Panel's public pages by
/// `tool/sync_legal.ts`.
class LegalLocalDataSource {
  const LegalLocalDataSource([AssetBundle? bundle]) : _bundle = bundle;

  final AssetBundle? _bundle;

  static String assetFor(LegalKind kind) => 'assets/legal/${kind.name}.json';

  Future<LegalDocument> load(LegalKind kind) async {
    final raw = await (_bundle ?? rootBundle).loadString(assetFor(kind));
    return parse(jsonDecode(raw) as Map<String, dynamic>);
  }

  static LegalDocument parse(Map<String, dynamic> json) => LegalDocument(
        title: json['title'] as String,
        summary: json['summary'] as String? ?? '',
        updated: json['updated'] as String? ?? '',
        sections: [
          for (final s in (json['sections'] as List).cast<Map<String, dynamic>>())
            LegalSection(
              id: s['id'] as String,
              title: s['title'] as String,
              blocks: [
                for (final b in (s['blocks'] as List).cast<Map<String, dynamic>>())
                  switch (b['kind']) {
                    'list' => LegalList((b['items'] as List).cast<String>()),
                    'callout' => LegalCallout(title: b['title'] as String, text: b['text'] as String),
                    _ => LegalParagraph(b['text'] as String),
                  },
              ],
            ),
        ],
      );
}
