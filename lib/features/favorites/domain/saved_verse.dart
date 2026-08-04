import '../../bible/domain/bible_reader_route.dart';
import 'entities/saved_item.dart';

/// How many characters of a verse are kept as the saved list's preview.
/// Long enough to recognise the verse, short enough that a saved Psalm
/// doesn't turn its row into a paragraph.
const _previewLength = 110;

/// Builds the saved entry for a Bible verse.
///
/// Lives here rather than in each page because three screens save verses —
/// the reader, the daily verse card, and anything that quotes one — and they
/// must all produce the same id, or the same verse would be savable twice.
SavedItem savedVerse({
  required String book,
  required int chapter,
  required int number,
  required String text,
}) {
  final preview = text.length <= _previewLength
      ? text
      : '${text.substring(0, _previewLength).trimRight()}…';

  return SavedItem(
    type: SavedItemType.verse,
    id: '$book|$chapter|$number',
    title: '$book $chapter:$number',
    subtitle: preview,
    body: text,
    route: bibleReaderRoute(book: book, chapter: chapter, verse: number),
    savedAt: DateTime.now(),
  );
}

/// Puts the verse anchor back into an entry saved before the reader could
/// open on a verse.
///
/// Those routes stop at the chapter, and the route is what the saved list
/// navigates with — without this, verses saved by an earlier build would go
/// on landing at the top of the chapter forever. The coordinates are already
/// in the id, so nothing has to be looked up or saved again.
///
/// Anything that isn't a verse entry, or already carries an anchor, is
/// returned untouched.
SavedItem restoreVerseAnchor(SavedItem item) {
  if (item.type != SavedItemType.verse || item.route.contains('verse=')) return item;

  final parts = item.id.split('|');
  if (parts.length != 3) return item;

  final chapter = int.tryParse(parts[1]);
  final number = int.tryParse(parts[2]);
  if (chapter == null || number == null) return item;

  return SavedItem(
    type: item.type,
    id: item.id,
    title: item.title,
    subtitle: item.subtitle,
    body: item.body,
    route: bibleReaderRoute(book: parts[0], chapter: chapter, verse: number),
    savedAt: item.savedAt,
  );
}
