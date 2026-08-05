/// The reader's own apuntes for one piece of content — a lesson in the
/// temario, a class in the Expositor.
///
/// Stored separately from "Mis guardados" because the two answer different
/// questions: saving marks something to come back to, while a note is the
/// reader's own text and must never be lost by toggling a bookmark.
class Note {
  const Note({
    required this.contentKey,
    required this.text,
    required this.updatedAt,
  });

  /// What the apuntes belong to, in the same `type#id` shape the saved list
  /// uses — so a lesson and an Expositor class published on the same date
  /// can never end up sharing one note.
  final String contentKey;

  final String text;

  /// When the note was last written, shown under the editor so the reader can
  /// tell at a glance whether what they see is what they typed.
  final DateTime updatedAt;

  Note copyWith({String? text, DateTime? updatedAt}) => Note(
        contentKey: contentKey,
        text: text ?? this.text,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'contentKey': contentKey,
        'text': text,
        'updatedAt': updatedAt.toIso8601String(),
      };

  /// Returns `null` for a record that cannot be read back. A single unreadable
  /// entry should drop out quietly rather than take every other note with it.
  static Note? tryFromJson(Map<String, dynamic> json) {
    final contentKey = json['contentKey'];
    final text = json['text'];
    if (contentKey is! String || contentKey.isEmpty || text is! String) return null;

    return Note(
      contentKey: contentKey,
      text: text,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
