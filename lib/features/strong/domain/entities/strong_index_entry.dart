/// One searchable line of the dictionary index.
///
/// The full entries are split across thirty shard files so a lookup only
/// reads the one it needs; searching, though, has to see all 14,197 at once,
/// which is what this much smaller index is for.
class StrongIndexEntry {
  const StrongIndexEntry({
    required this.code,
    required this.lemma,
    required this.transliteration,
    required this.gloss,
  });

  final String code;
  final String lemma;
  final String transliteration;

  /// A one-line summary — the Reina-Valera renderings where the entry has
  /// them, otherwise the start of the definition.
  final String gloss;

  bool get isHebrew => code.startsWith('H');
}
