// The trailing comma is optional: every bundled book file closes its last
// verse with `')` and no comma, so requiring it dropped the final verse of
// all 66 books.
final RegExp _verseLinePattern = RegExp(r"\((\d+), (\d+), (\d+), '(.*)'\),?");

/// A single parsed line from the bundled `assets/libros/*.txt` format.
typedef ParsedVerseLine = ({int chapter, int number, String text});

/// Parses the pseudo-tuple format `(book, chapter, verse, 'text'),` used by
/// the bundled Bible text assets, optionally restricted to a single
/// [chapter]. Lives in `core` (rather than the `bible` feature) because it
/// only depends on plain records, keeping it reusable and dependency-free.
List<ParsedVerseLine> parseBibleVerseLines(String rawContent, {int? chapter}) {
  final matches = _verseLinePattern.allMatches(rawContent);
  final lines = <ParsedVerseLine>[];

  for (final match in matches) {
    final verseChapter = int.parse(match.group(2)!);
    if (chapter != null && verseChapter != chapter) {
      continue;
    }

    lines.add((
      chapter: verseChapter,
      number: int.parse(match.group(3)!),
      text: match.group(4)!.replaceAll('/n', '\n').trim(),
    ));
  }

  return lines;
}
