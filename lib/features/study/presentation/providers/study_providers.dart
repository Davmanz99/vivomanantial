import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bible/domain/bible_books.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../expositor/presentation/providers/expositor_providers.dart';
import '../../../lessons/presentation/providers/lesson_providers.dart';
import '../../data/study_repository.dart';
import '../../domain/study_class.dart';
import '../../domain/study_place.dart';
import '../../domain/study_resources.dart';

/// Whether this build carries the study desk. The web and Windows ones
/// do, as `pubspec.yaml` says: its resources are left out of the phone app.
final studyAvailableProvider = Provider<bool>(
  (ref) => kIsWeb || defaultTargetPlatform == TargetPlatform.windows,
);

final studyRepositoryProvider = Provider<StudyRepository>((ref) => StudyRepository());

final bookNotesProvider = FutureProvider.autoDispose
    .family<BookNotes, int>((ref, book) => ref.watch(studyRepositoryProvider).notesOf(book));

final bookIntroProvider = FutureProvider.autoDispose
    .family<BookIntro, int>((ref, book) => ref.watch(studyRepositoryProvider).introOf(book));

final bookReferencesProvider = FutureProvider.autoDispose
    .family<Map<String, List<CrossReference>>, int>(
        (ref, book) => ref.watch(studyRepositoryProvider).referencesOf(book));

final bibleAtlasProvider =
    FutureProvider<BibleAtlas>((ref) => ref.watch(studyRepositoryProvider).atlas());

/// The dictionary's titles, with the way back from an id to its position.
class DictionaryIndex {
  DictionaryIndex(this.entries)
      : positions = {for (final (i, entry) in entries.indexed) entry.id: i};

  final List<DictionaryEntry> entries;
  final Map<String, int> positions;

  DictionaryEntry? operator [](String id) {
    final position = positions[id];
    return position == null ? null : entries[position];
  }
}

final dictionaryIndexProvider = FutureProvider<DictionaryIndex>(
    (ref) async => DictionaryIndex(await ref.watch(studyRepositoryProvider).dictionaryIndex()));

typedef Article = ({String title, String text});

/// `null` when the id is not in the dictionary.
final articleProvider = FutureProvider.autoDispose.family<Article?, String>((ref, id) async {
  final repository = ref.watch(studyRepositoryProvider);
  final index = await ref.watch(dictionaryIndexProvider.future);
  final position = index.positions[id];
  if (position == null) return null;
  return (title: index.entries[position].title, text: await repository.article(position, id));
});

final _bookArticlesProvider = FutureProvider.autoDispose.family<Map<int, List<String>>, int>(
    (ref, book) => ref.watch(studyRepositoryProvider).articlesOf(book));

/// The dictionary articles that deal with a chapter.
final chapterArticlesProvider = FutureProvider.autoDispose
    .family<List<DictionaryEntry>, ({int book, int chapter})>((ref, at) async {
  final articles = ref.watch(_bookArticlesProvider(at.book).future);
  final index = await ref.watch(dictionaryIndexProvider.future);
  final ids = (await articles)[at.chapter] ?? const [];
  return [for (final id in ids) index[id]].nonNulls.toList();
});

/// The tools beside the text.
enum StudyTool {
  context('Contexto', Icons.history_edu_outlined),
  notes('Comentario', Icons.comment_outlined),
  journal('Mis notas', Icons.edit_note),
  classes('Temario y Expositor', Icons.school_outlined),
  map('Mapa', Icons.map_outlined),
  dictionary('Diccionario', Icons.menu_book_outlined),
  references('Referencias', Icons.link),
  original('Original', Icons.translate);

  const StudyTool(this.label, this.icon);

  final String label;
  final IconData icon;
}

final studyToolProvider = StateProvider<StudyTool>((ref) => StudyTool.context);

/// The article open in the dictionary, or `null` for its list.
final openArticleProvider = StateProvider<String?>((ref) => null);

/// The lessons of the temario and the classes of the Expositor, together.
final studyClassesProvider = FutureProvider<List<StudyClass>>((ref) async {
  final lessons = ref.watch(lessonListProvider.future);
  final classes = ref.watch(expositorListProvider.future);
  return [
    ...(await lessons).map(StudyClass.lesson),
    ...(await classes).map(StudyClass.expositor),
  ];
});

/// The key of the class being studied, or `null` for their list.
final openClassProvider = StateProvider<String?>((ref) => null);

/// On a narrow screen, whether the text is showing rather than a tool.
final studyTextVisibleProvider = StateProvider<bool>((ref) => true);

final studyPlaceProvider =
    NotifierProvider<StudyPlaceController, StudyPlace>(StudyPlaceController.new);

/// Where the desk is open, and the way back through the places visited.
class StudyPlaceController extends Notifier<StudyPlace> {
  final _back = <StudyPlace>[];

  bool get canGoBack => _back.isNotEmpty;

  @override
  StudyPlace build() {
    // Read, not watched: the desk writes this position as it moves.
    final last = ref.read(readingPositionProvider);
    if (last == null || !bibleBooks.contains(last.book)) return const StudyPlace('Génesis', 1);
    return StudyPlace(last.book, (last.chapter ?? 1).clamp(1, chapterCountOf(last.book)));
  }

  void open(StudyPlace place) {
    if (place == state) return;
    if (place.book != state.book || place.chapter != state.chapter) _back.add(state);
    _move(place);
  }

  /// Studies [verse] of the open chapter, or leaves it when it already was.
  void toggleVerse(int verse) {
    state = StudyPlace(state.book, state.chapter, state.verse == verse ? null : verse);
  }

  /// Studies [verse] of the open chapter.
  void selectVerse(int verse) => state = StudyPlace(state.book, state.chapter, verse);

  void back() {
    if (_back.isNotEmpty) _move(_back.removeLast());
  }

  void _move(StudyPlace place) {
    state = place;
    ref.read(readingPositionProvider.notifier).record(place.book, place.chapter);
  }
}
