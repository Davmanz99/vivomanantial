import 'date_utils.dart';
import 'text_normalizer.dart';

final RegExp _idUnsafe = RegExp(r'[^a-z0-9]+');

/// Builds a stable identifier for a dated piece of editorial content
/// (a lesson, an Expositor class).
///
/// Prefers the ISO form of [date] because the curriculum publishes exactly
/// one item per date, which makes it the natural key: it survives the list
/// being reordered, extended or partially rewritten. Falls back to a slug of
/// [title], and finally to [index], so a malformed date degrades into a
/// still-usable id instead of leaving the item unreachable.
String contentId({required String date, required String title, required int index}) {
  final parsed = parseSpanishDate(date);
  if (parsed != null) {
    final month = parsed.month.toString().padLeft(2, '0');
    final day = parsed.day.toString().padLeft(2, '0');
    return '${parsed.year}-$month-$day';
  }

  final slug = removeDiacritics(title).toLowerCase().replaceAll(_idUnsafe, '-');
  final trimmed = slug.replaceAll(RegExp(r'^-+|-+$'), '');
  return trimmed.isEmpty ? 'item-$index' : trimmed;
}
