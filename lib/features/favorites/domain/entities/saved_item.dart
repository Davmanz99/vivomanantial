/// What kind of content a [SavedItem] points at. Kept as an enum rather than
/// a free string so the saved list can group and label without guessing.
enum SavedItemType {
  verse('Versículo'),
  hymn('Himno'),
  lesson('Temario'),
  expositor('Expositor');

  const SavedItemType(this.label);

  final String label;
}

/// One entry in "Mis guardados".
///
/// Deliberately denormalized: it carries the title, preview and destination
/// route captured at save time instead of only a reference to resolve later.
/// A saved list of thirty verses spread over twenty books would otherwise
/// have to load twenty book files just to draw itself, and the whole point
/// of the screen is that it opens instantly.
class SavedItem {
  const SavedItem({
    required this.type,
    required this.id,
    required this.title,
    required this.route,
    required this.savedAt,
    this.subtitle,
    this.body,
  });

  final SavedItemType type;

  /// Identifies the content within its [type]: the verse coordinates, the
  /// hymn number, or the lesson/class stable id.
  final String id;

  final String title;

  /// Where tapping the entry navigates. Stored rather than rebuilt so the
  /// saved screen never needs to know how each feature routes.
  final String route;

  final DateTime savedAt;
  final String? subtitle;

  /// The shareable text, for entries whose content is short enough to keep
  /// (verses). Lets the saved list share without reopening the source.
  final String? body;

  /// Uniquely identifies the entry across types, so `hymn` 23 and the verse
  /// coordinates `23` can never collide.
  String get key => '${type.name}#$id';

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'id': id,
        'title': title,
        'route': route,
        'savedAt': savedAt.toIso8601String(),
        if (subtitle != null) 'subtitle': subtitle,
        if (body != null) 'body': body,
      };

  /// Returns `null` for a record that cannot be read back — an unknown type
  /// or a missing field from an older build. A single corrupt entry should
  /// drop out quietly rather than take the whole saved list down with it.
  static SavedItem? tryFromJson(Map<String, dynamic> json) {
    final typeName = json['type'];
    final id = json['id'];
    final title = json['title'];
    final route = json['route'];
    if (typeName is! String || id is! String || title is! String || route is! String) {
      return null;
    }

    SavedItemType? type;
    for (final candidate in SavedItemType.values) {
      if (candidate.name == typeName) type = candidate;
    }
    if (type == null) return null;

    return SavedItem(
      type: type,
      id: id,
      title: title,
      route: route,
      savedAt: DateTime.tryParse(json['savedAt'] as String? ?? '') ?? DateTime.now(),
      subtitle: json['subtitle'] as String?,
      body: json['body'] as String?,
    );
  }
}
