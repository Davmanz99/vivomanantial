import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/date_utils.dart';
import '../../../expositor/domain/entities/expositor_class.dart';
import '../../../expositor/presentation/providers/expositor_providers.dart';
import '../../../lessons/domain/entities/lesson.dart';
import '../../../lessons/presentation/providers/lesson_providers.dart';

/// Picks the class the reader is heading into: the earliest one still dated
/// today or later.
///
/// Falls back to the last dated entry when the whole curriculum is behind us,
/// because a curriculum that hasn't been extended yet should still show the
/// most recent class rather than an empty slot. Undated entries never win the
/// pick — they have nothing to compare — but one of them is used as a last
/// resort so the section is never blank when there is content to show.
T? pickUpcoming<T>(List<T> items, String Function(T item) dateOf, {DateTime? now}) {
  if (items.isEmpty) return null;

  final today = now ?? DateTime.now();
  final midnight = DateTime(today.year, today.month, today.day);

  T? next;
  DateTime? nextDate;
  T? latest;
  DateTime? latestDate;

  for (final item in items) {
    final date = parseSpanishDate(dateOf(item));
    if (date == null) continue;

    if (!date.isBefore(midnight) && (nextDate == null || date.isBefore(nextDate))) {
      next = item;
      nextDate = date;
    }
    if (latestDate == null || date.isAfter(latestDate)) {
      latest = item;
      latestDate = date;
    }
  }

  return next ?? latest ?? items.first;
}

/// The Temario lesson to surface on the home screen, or `null` while the
/// content is still loading or failed to load — the home shows nothing rather
/// than a spinner or an error for a section that is only a shortcut.
final upcomingLessonProvider = Provider<Lesson?>((ref) {
  final lessons = ref.watch(lessonListProvider).valueOrNull;
  return lessons == null ? null : pickUpcoming(lessons, (lesson) => lesson.date);
});

/// The Expositor class counterpart of [upcomingLessonProvider].
final upcomingExpositorClassProvider = Provider<ExpositorClass?>((ref) {
  final classes = ref.watch(expositorListProvider).valueOrNull;
  return classes == null ? null : pickUpcoming(classes, (item) => item.date);
});
