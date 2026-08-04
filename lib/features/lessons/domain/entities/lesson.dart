/// A lesson from the "Temario" curriculum, studied by the Dorcas group.
class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.reference,
    required this.date,
    required this.points,
    this.centralTruth,
  });

  /// Stable identifier derived from [date] when the content is loaded — see
  /// `contentId`. It is what routes, saved items and deep links point at, so
  /// they keep resolving after the curriculum is extended or reordered.
  final String id;

  final String title;
  final String reference;
  final String date;
  final List<String> points;

  /// The lesson's central truth. Only the newer curriculum publishes one, so
  /// older entries leave it null and the UI simply omits the line.
  final String? centralTruth;
}
