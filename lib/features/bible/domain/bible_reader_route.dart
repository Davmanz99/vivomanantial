/// The one place that builds a link into the Bible reader.
///
/// Five screens link to scripture — the reference links inside lessons and
/// expositor classes, the saved list, the games' verse panel, the book
/// selector — and every one of them used to spell the query string out by
/// hand. That is how the `verse` anchor went missing from most of them.
///
/// [toVerse] makes the link a passage — [verse] to [toVerse] — which the
/// reader marks and offers to read aloud.
///
/// [play] opens the reader already reading the passage aloud — a spoken
/// request ("Salmos 3 del 1 al 8") should end in hearing it, not in one
/// more button to find.
String bibleReaderRoute({
  required String book,
  required int chapter,
  int? verse,
  int? toVerse,
  bool play = false,
}) {
  var path = '/bible/${Uri.encodeComponent(book)}?chapter=$chapter';
  if (verse != null) {
    path = toVerse == null || toVerse == verse
        ? '$path&verse=$verse'
        : '$path&verse=$verse&to=$toVerse';
  }
  return play ? '$path&leer=1' : path;
}
