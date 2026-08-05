/// A run of Spanish text from the tagged Reina-Valera 1909, and the Strong's
/// number behind it when it has one.
///
/// Segments are phrases rather than single words because that is how the
/// languages line up: "y la tierra" is one Hebrew word (H776), and splitting
/// it would attach the number to an article that never had one.
class StrongWord {
  const StrongWord(this.text, [this.code]);

  final String text;

  /// `null` for the punctuation and spacing between tagged phrases.
  final String? code;

  bool get isTagged => code != null;
}

/// One verse of the tagged text, in reading order.
class TaggedVerse {
  const TaggedVerse({
    required this.book,
    required this.chapter,
    required this.number,
    required this.words,
  });

  final String book;
  final int chapter;
  final int number;
  final List<StrongWord> words;

  String get reference => '$book $chapter:$number';

  /// The verse rebuilt as plain text, used for the copy action.
  String get text => words.map((word) => word.text).join();

  /// Every tagged phrase, in order and without the spacing between them —
  /// the study list under the verse.
  List<StrongWord> get taggedWords => words.where((word) => word.isTagged).toList();
}
