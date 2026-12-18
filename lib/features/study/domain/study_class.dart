import '../../../core/utils/text_normalizer.dart';
import '../../bible/domain/bible_books.dart';
import '../../bible/domain/bible_reference_parser.dart';
import '../../expositor/domain/entities/expositor_class.dart';
import '../../favorites/domain/entities/saved_item.dart';
import '../../lessons/domain/entities/lesson.dart';

enum StudyClassKind {
  lesson('Temario', SavedItemType.lesson),
  expositor('Expositor', SavedItemType.expositor);

  const StudyClassKind(this.label, this.savedAs);

  final String label;
  final SavedItemType savedAs;
}

/// A lesson of the temario or a class of the Expositor, as the desk studies
/// both: what it reads, what it says, and the chapters it goes through.
class StudyClass {
  StudyClass._({
    required this.kind,
    required this.id,
    required this.title,
    required this.date,
    required this.reading,
    required this.points,
    this.goldenText,
    this.centralTruth,
  }) : chapters = {
          for (final text in [reading, if (goldenText != null) goldenText, ...points])
            for (final match in findBibleReferences(text))
              if (chapterExists(match.reference))
                (book: match.reference.book, chapter: match.reference.chapter),
        };

  factory StudyClass.lesson(Lesson lesson) => StudyClass._(
        kind: StudyClassKind.lesson,
        id: lesson.id,
        title: lesson.title,
        date: lesson.date,
        reading: lesson.reference,
        centralTruth: lesson.centralTruth,
        points: lesson.points,
      );

  factory StudyClass.expositor(ExpositorClass expositor) => StudyClass._(
        kind: StudyClassKind.expositor,
        id: expositor.id,
        title: expositor.title,
        date: expositor.date,
        reading: expositor.classReading,
        goldenText: expositor.goldenText,
        centralTruth: expositor.centralTruth,
        points: expositor.points,
      );

  final StudyClassKind kind;
  final String id;
  final String title;
  final String date;
  final String reading;
  final String? goldenText;
  final String? centralTruth;
  final List<String> points;

  /// Every chapter the class cites.
  final Set<({String book, int chapter})> chapters;

  /// The key its notes and its bookmark share with the rest of the app, so
  /// what is written here is what its own page shows.
  String get key => '${kind.savedAs.name}#$id';

  bool matches(String query) => [title, date, reading, goldenText, centralTruth, ...points]
      .nonNulls
      .any((text) => matchesQuery(text, query));

  static bool chapterExists(BibleReference reference) =>
      reference.chapter >= 1 && reference.chapter <= chapterCountOf(reference.book);
}
