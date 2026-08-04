/// The one place that builds a link into the Bible reader.
///
/// Five screens link to scripture — the reference links inside lessons and
/// expositor classes, the saved list, the games' verse panel, the book
/// selector — and every one of them used to spell the query string out by
/// hand. That is how the `verse` anchor went missing from most of them.
String bibleReaderRoute({required String book, required int chapter, int? verse}) {
  final path = '/bible/${Uri.encodeComponent(book)}?chapter=$chapter';
  return verse == null ? path : '$path&verse=$verse';
}
