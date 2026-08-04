/// A verse with one word taken out.
///
/// Deliberately stores only the [reference] and the missing word rather than
/// the verse text: the text is read from the bundled Bible at play time, so
/// the game can never quote a wording the reader wouldn't find in the app's
/// own Bible.
class VerseGap {
  const VerseGap({
    required this.id,
    required this.reference,
    required this.blank,
    required this.distractors,
  });

  final String id;

  /// The citation the verse is loaded from, e.g. "Juan 3:16".
  final String reference;

  /// The word removed from the verse, spelled exactly as it appears there.
  final String blank;

  /// Three plausible wrong words. Shown shuffled together with [blank].
  final List<String> distractors;

  static VerseGap? tryFromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final reference = json['reference'];
    final blank = json['blank'];
    final rawDistractors = json['distractors'];
    if (id is! String || reference is! String || blank is! String || rawDistractors is! List) {
      return null;
    }

    final distractors = rawDistractors.whereType<String>().toList();
    if (distractors.isEmpty) return null;

    return VerseGap(
      id: id,
      reference: reference,
      blank: blank,
      distractors: List.unmodifiable(distractors),
    );
  }
}

/// Matches [word] inside a verse as a whole word. Written without a
/// lookbehind so the preceding character lands in a capture group and the
/// caller can measure past it.
RegExp verseWordPattern(String word) {
  return RegExp(
    '(^|[^A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9])(${RegExp.escape(word)})',
    caseSensitive: false,
  );
}

/// Replaces the first whole-word occurrence of [blank] in [verseText] with
/// [placeholder]. Returns `null` when the word isn't there, so a content
/// mistake shows up as a skipped item rather than an unsolvable question.
String? maskVerse(String verseText, String blank, {String placeholder = '______'}) {
  final match = verseWordPattern(blank).firstMatch(verseText);
  if (match == null) return null;

  final start = match.start + match.group(1)!.length;
  return verseText.replaceRange(start, start + blank.length, placeholder);
}
