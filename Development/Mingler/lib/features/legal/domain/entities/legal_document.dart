/// Which legal text.
enum LegalKind { privacy, terms }

/// One part of a section: a paragraph, a bulleted list or a highlighted note.
sealed class LegalBlock {
  const LegalBlock();
}

class LegalParagraph extends LegalBlock {
  const LegalParagraph(this.text);

  /// May contain `[label](url)` links.
  final String text;
}

class LegalList extends LegalBlock {
  const LegalList(this.items);

  final List<String> items;
}

class LegalCallout extends LegalBlock {
  const LegalCallout({required this.title, required this.text});

  final String title;
  final String text;
}

class LegalSection {
  const LegalSection({required this.id, required this.title, required this.blocks});

  final String id;
  final String title;
  final List<LegalBlock> blocks;
}

/// The Privacy Policy or the Terms of Service, the same text as the public pages.
class LegalDocument {
  const LegalDocument({required this.title, required this.summary, required this.updated, required this.sections});

  final String title;
  final String summary;

  /// "11 December 2026"
  final String updated;
  final List<LegalSection> sections;
}
