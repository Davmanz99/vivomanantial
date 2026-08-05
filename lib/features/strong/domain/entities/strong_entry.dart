/// One numbered word of the Strong's dictionary — the Hebrew/Aramaic or
/// Greek term behind a Spanish phrase, and what it means.
class StrongEntry {
  const StrongEntry({
    required this.code,
    required this.lemma,
    required this.transliteration,
    required this.pronunciation,
    this.definition,
    this.renderings,
  });

  /// The Strong's number, letter included: "H430", "G26".
  final String code;

  /// The word in its own alphabet, e.g. "אֱלֹהִים" or "ἀγάπη".
  final String lemma;

  /// How the lemma sounds spelled with Spanish letters ("elojím").
  final String transliteration;

  /// The dictionary's own phonetic notation ("el-o-heem'"), kept because it
  /// disambiguates stress where the plain transliteration cannot.
  final String pronunciation;

  /// The definition proper. Cross-references to other numbers are marked
  /// `[[H433]]`, and any scripture it cites is spelled out in full so the
  /// reader's citation parser can link it.
  final String? definition;

  /// The words the Reina-Valera actually used to translate this one, comma
  /// separated. Usually the first thing a reader looks for: it connects the
  /// original term back to the Spanish they know.
  final String? renderings;

  bool get isHebrew => code.startsWith('H');

  /// Aramaic entries carry Hebrew numbers in Strong's own scheme, so the
  /// label names both rather than claiming every H number is Hebrew.
  String get languageLabel => isHebrew ? 'Hebreo / arameo' : 'Griego';

  /// [renderings] split into the individual words, for chip-style display.
  List<String> get renderingList {
    final value = renderings;
    if (value == null || value.isEmpty) return const [];
    return value
        .split(',')
        .map((word) => word.trim())
        .where((word) => word.isNotEmpty)
        .toList();
  }
}
