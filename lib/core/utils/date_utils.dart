/// Returns the index into a list of length [itemCount] that corresponds to
/// [date]'s ordinal day of the year, wrapping around if [itemCount] is
/// smaller than 366.
int dayOfYearIndex(DateTime date, int itemCount) {
  if (itemCount <= 0) {
    throw ArgumentError.value(itemCount, 'itemCount', 'must be greater than 0');
  }
  final startOfYear = DateTime(date.year, 1, 1);
  final dayOfYear = date.difference(startOfYear).inDays + 1;
  return (dayOfYear - 1) % itemCount;
}

const spanishMonths = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// Parses a "día mes_en_español año" date string (e.g. "03 marzo 2025"), the
/// format used throughout the lesson and expositor content. Returns `null`
/// if [input] doesn't match that shape.
DateTime? parseSpanishDate(String input) {
  final parts = input.trim().split(RegExp(r'\s+'));
  if (parts.length != 3) return null;
  final day = int.tryParse(parts[0]);
  final monthIndex = spanishMonths.indexOf(parts[1].toLowerCase());
  final year = int.tryParse(parts[2]);
  if (day == null || monthIndex == -1 || year == null) return null;
  return DateTime(year, monthIndex + 1, day);
}

/// A specific (month, year) pair to filter a dated list by.
class MonthYear {
  const MonthYear(this.month, this.year);

  final int month;
  final int year;

  String get label {
    final name = spanishMonths[month - 1];
    return '${name[0].toUpperCase()}${name.substring(1)} $year';
  }

  @override
  bool operator ==(Object other) =>
      other is MonthYear && other.month == month && other.year == year;

  @override
  int get hashCode => Object.hash(month, year);
}

/// Whether [dateString] (in the "día mes año" format) falls in [filter].
/// A `null` filter always matches, so callers can use this unconditionally.
bool matchesMonthYear(String dateString, MonthYear? filter) {
  if (filter == null) return true;
  final parsed = parseSpanishDate(dateString);
  return parsed != null && parsed.month == filter.month && parsed.year == filter.year;
}

/// Whether [dateString] falls in a month that is already over.
///
/// The month is the unit rather than the day, so the classes of the month in
/// course all stay listed together — including the ones already given, which
/// are still the ones being talked about — and the whole set rolls over at
/// once when the month changes.
///
/// An unparseable date counts as current: a typo should leave an item in
/// plain sight rather than quietly file it away where nobody looks.
bool isPastMonth(String dateString, {DateTime? now}) {
  final parsed = parseSpanishDate(dateString);
  if (parsed == null) return false;
  final today = now ?? DateTime.now();
  return parsed.isBefore(DateTime(today.year, today.month));
}

/// A dated list divided into what is still ahead and what has already been
/// given and moved to the archive.
class ArchiveSplit<T> {
  const ArchiveSplit({required this.current, required this.archived});

  final List<T> current;
  final List<T> archived;
}

/// Splits [items] on [isPastMonth], reading each item's date through [dateOf].
///
/// A month that is over is finished material; left in place it sits at the top
/// of a chronological list and buries what is being taught now. This only
/// affects listing — ids, saved items and links resolve against the full
/// content, so nothing archived becomes unreachable.
///
/// The two sides run in opposite directions, because they are read for
/// opposite reasons: [current] keeps the source order so the month reads
/// forward, while [archived] is reversed so the most recent month leads
/// instead of the oldest one in the file.
///
/// When every item is in the past the split collapses and all of it is treated
/// as current: the curriculum has simply not been extended yet, and an empty
/// list would read as a broken app rather than as an archive worth opening.
/// That stand-in keeps the source order — it is filling in for the current
/// list, not presenting itself as the archive.
ArchiveSplit<T> splitPastMonths<T>(
  List<T> items,
  String Function(T item) dateOf, {
  DateTime? now,
}) {
  final current = <T>[];
  final archived = <T>[];
  for (final item in items) {
    (isPastMonth(dateOf(item), now: now) ? archived : current).add(item);
  }
  if (current.isEmpty) return ArchiveSplit(current: archived, archived: <T>[]);
  return ArchiveSplit(current: current, archived: archived.reversed.toList());
}
