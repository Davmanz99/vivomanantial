/// The verses chosen to be read aloud, both ends included.
typedef VerseRange = ({int from, int to});

/// What the narrator says before the first verse of [range], so the listener
/// hears what is about to be read: "Salmos, capítulo 3, versículos 1 al 8."
///
/// [first] and [last] are the chapter's own first and last verse numbers —
/// a range that covers them all is announced as the plain chapter.
String announceRange(String book, int chapter, VerseRange range,
    {required int first, required int last}) {
  final where = '$book, capítulo $chapter';
  if (range.from <= first && range.to >= last) return '$where.';
  if (range.from == range.to) return '$where, versículo ${range.from}.';
  if (range.to >= last) return '$where, desde el versículo ${range.from}.';
  return '$where, versículos ${range.from} al ${range.to}.';
}

/// Said after the last verse of a chosen passage.
const endOfReadingAnnouncement = 'Fin de la lectura.';
