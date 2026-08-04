/// Whether the answer starts with the round's letter or merely contains it —
/// the same distinction the TV game makes for letters no word begins with.
enum RoscoClueMode {
  starts('Empieza por'),
  contains('Contiene la');

  const RoscoClueMode(this.prefix);

  final String prefix;

  static RoscoClueMode? byId(String id) {
    for (final mode in RoscoClueMode.values) {
      if (mode.name == id) return mode;
    }
    return null;
  }
}

/// One letter of the ring: its clue, its answer and the verse behind it.
class RoscoItem {
  const RoscoItem({
    required this.letter,
    required this.mode,
    required this.clue,
    required this.answer,
    this.reference,
  });

  final String letter;
  final RoscoClueMode mode;
  final String clue;
  final String answer;
  final String? reference;

  /// The clue as the player reads it, e.g. "EMPIEZA POR A: Primer hombre…".
  String get prompt => '${mode.prefix} $letter: $clue';

  static RoscoItem? tryFromJson(Map<String, dynamic> json) {
    final letter = json['letter'];
    final clue = json['clue'];
    final answer = json['answer'];
    if (letter is! String || letter.isEmpty || clue is! String || answer is! String) {
      return null;
    }

    final mode = RoscoClueMode.byId(json['mode'] as String? ?? 'starts');
    if (mode == null) return null;

    return RoscoItem(
      letter: letter,
      mode: mode,
      clue: clue,
      answer: answer,
      reference: json['reference'] as String?,
    );
  }
}

/// A full ring — one clue per letter, played in order with the option to
/// pass and come back.
class RoscoRound {
  const RoscoRound({required this.id, required this.name, required this.items});

  final String id;
  final String name;
  final List<RoscoItem> items;

  static RoscoRound? tryFromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final rawItems = json['items'];
    if (id is! String || name is! String || rawItems is! List) return null;

    final items = <RoscoItem>[];
    for (final entry in rawItems) {
      if (entry is! Map<String, dynamic>) continue;
      final item = RoscoItem.tryFromJson(entry);
      if (item != null) items.add(item);
    }
    if (items.isEmpty) return null;

    return RoscoRound(id: id, name: name, items: List.unmodifiable(items));
  }
}
