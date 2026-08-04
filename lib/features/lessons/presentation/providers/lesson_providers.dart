import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/lesson_local_data_source.dart';
import '../../data/repositories/lesson_repository_impl.dart';
import '../../domain/entities/lesson.dart';
import '../../domain/repositories/lesson_repository.dart';

final lessonRepositoryProvider = Provider<LessonRepository>((ref) {
  return LessonRepositoryImpl(LessonLocalDataSource());
});

final lessonListProvider = FutureProvider<List<Lesson>>((ref) {
  return ref.watch(lessonRepositoryProvider).getAll();
});

/// Resolves a lesson from its stable id, so a route, a saved item or a link
/// can reach one without the sender having to hand over the whole object.
/// Returns `null` when nothing matches — a saved lesson that a later
/// curriculum dropped should show "no longer available", not crash.
final lessonByIdProvider = FutureProvider.family<Lesson?, String>((ref, id) async {
  final lessons = await ref.watch(lessonListProvider.future);
  for (final lesson in lessons) {
    if (lesson.id == id) return lesson;
  }
  return null;
});
