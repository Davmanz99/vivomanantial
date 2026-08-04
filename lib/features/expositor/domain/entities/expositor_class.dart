/// A weekly "Expositor" class, taught in Sunday school.
class ExpositorClass {
  const ExpositorClass({
    required this.id,
    required this.title,
    required this.date,
    required this.classReading,
    required this.goldenText,
    required this.centralTruth,
    required this.points,
  });

  /// Stable identifier derived from [date] when the content is loaded — see
  /// `contentId`. It is what routes, saved items and deep links point at, so
  /// they keep resolving after the curriculum is extended or reordered.
  final String id;

  final String title;
  final String date;
  final String classReading;
  final String goldenText;
  final String centralTruth;
  final List<String> points;
}
