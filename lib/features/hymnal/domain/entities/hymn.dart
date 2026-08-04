/// A hymn from the church hymnal, with its verses in singing order.
class Hymn {
  const Hymn({required this.number, required this.title, required this.verses});

  final int number;
  final String title;
  final List<String> verses;
}
