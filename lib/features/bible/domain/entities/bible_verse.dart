/// A single verse of a Bible book, as read from the bundled book text.
class BibleVerse {
  const BibleVerse({
    required this.book,
    required this.chapter,
    required this.number,
    required this.text,
  });

  /// The book this verse belongs to. Carried on the verse itself so anything
  /// that outlives the reader page — a saved verse, a share, a copied quote —
  /// can name the verse without asking the screen that drew it.
  final String book;

  final int chapter;
  final int number;
  final String text;

  /// The canonical human-readable citation, e.g. "Salmos 23:1".
  String get reference => '$book $chapter:$number';
}
