/// One screen's worth of text inside a point of the service: a hymn stanza,
/// or a passage that was looked up and written out.
class ServiceBlock {
  const ServiceBlock({required this.text, this.label});

  final String text;

  /// The reference the text came from ("Juan 3:16-18"), shown above it in
  /// the pulpit. `null` for a hymn stanza, which needs no heading.
  final String? label;

  Map<String, dynamic> toJson() => {'text': text, if (label != null) 'label': label};

  static ServiceBlock? tryFromJson(Object? json) {
    if (json is String) return ServiceBlock(text: json);
    if (json is! Map) return null;
    final text = json['text'];
    if (text is! String) return null;
    return ServiceBlock(text: text, label: json['label'] as String?);
  }
}

/// What a [ServiceItem] stands for in the order of service. Kept as an enum
/// so the list can label and icon each row without inspecting its contents.
enum ServiceItemKind {
  hymn('Himno'),
  verse('Pasaje'),
  lesson('Temario'),

  /// Everything a service is made of that isn't content in the app —
  /// oración, ofrenda, anuncios, predicación. Without it the order would
  /// only ever be half the service, and half an order is not usable from the
  /// platform.
  moment('Momento');

  const ServiceItemKind(this.label);

  final String label;
}

/// One point of "Orden del culto".
///
/// Denormalized on purpose, like [SavedItem]: it carries the text it will
/// show ([slides] and [noteCitations]) instead of a reference to resolve
/// later.
/// The order is used standing at the front of a service, sometimes on a
/// phone that has been in a pocket all morning — it must open and advance
/// with no file loads, no awaits and no chance of a spinner.
///
/// It doubles as the sermon sheet. A "Predicación" point carries the
/// preacher's [notes] and every passage they will read, already written out,
/// so preparing during the week and leading on Sunday are the same object.
class ServiceItem {
  const ServiceItem({
    required this.kind,
    required this.id,
    required this.title,
    this.subtitle,
    this.route,
    this.slides = const [],
    this.noteCitations = const [],
    this.notes,
  });

  final ServiceItemKind kind;

  /// Identifies the content within its [kind]: the hymn number, the verse
  /// coordinates, the lesson id. Moments get a timestamp, so two "Oración"
  /// points in the same service are distinct rows.
  final String id;

  final String title;
  final String? subtitle;

  /// Where the row opens the source, when there is one.
  final String? route;

  /// The text that came with the content itself — a hymn's stanzas, the
  /// verse a sheet was opened on. Fixed: it is not the leader's to edit.
  final List<ServiceBlock> slides;

  /// The text of every citation written inside [notes], resolved as it was
  /// typed and kept in the order the outline names them.
  ///
  /// Not editable on its own, and deliberately so: the outline is the single
  /// place a reference is written. An editor with a second list of passages
  /// beside the notes asked the same question twice and lost the one thing
  /// that matters about a sermon — where in it each verse falls.
  final List<ServiceBlock> noteCitations;

  /// Free text for whoever is running this point: who leads it, the theme,
  /// the outline of the sermon, an announcement to read out.
  final String? notes;

  /// Uniquely identifies the point across kinds, so hymn 23 and a verse
  /// whose id happens to read `23` can never collide.
  String get key => '${kind.name}#$id';

  /// Everything this point will project, in order: what it came with, then
  /// every verse its outline cites.
  List<ServiceBlock> get blocks => [...slides, ...noteCitations];

  ServiceItem copyWith({
    String? title,
    List<ServiceBlock>? noteCitations,
    String? notes,
  }) {
    // Empty means "no notes": the editor clears them by emptying the field,
    // and an empty string would otherwise draw a blank line everywhere.
    final nextNotes = (notes ?? this.notes)?.trim();

    return ServiceItem(
      kind: kind,
      id: id,
      title: title ?? this.title,
      subtitle: subtitle,
      route: route,
      slides: slides,
      noteCitations: noteCitations ?? this.noteCitations,
      notes: (nextNotes == null || nextNotes.isEmpty) ? null : nextNotes,
    );
  }

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'id': id,
        'title': title,
        if (subtitle != null) 'subtitle': subtitle,
        if (route != null) 'route': route,
        if (slides.isNotEmpty) 'slides': slides.map((block) => block.toJson()).toList(),
        if (noteCitations.isNotEmpty)
          'noteCitations': noteCitations.map((block) => block.toJson()).toList(),
        if (notes != null) 'notes': notes,
      };

  /// Returns `null` for a record that cannot be read back. A single corrupt
  /// entry should drop out quietly rather than take the whole order down
  /// minutes before it is needed.
  static ServiceItem? tryFromJson(Map<String, dynamic> json) {
    final kindName = json['kind'];
    final id = json['id'];
    final title = json['title'];
    if (kindName is! String || id is! String || title is! String) return null;

    ServiceItemKind? kind;
    for (final candidate in ServiceItemKind.values) {
      if (candidate.name == kindName) kind = candidate;
    }
    if (kind == null) return null;

    List<ServiceBlock> blocks(Object? raw) {
      if (raw is! List) return const [];
      return raw.map(ServiceBlock.tryFromJson).whereType<ServiceBlock>().toList();
    }

    return ServiceItem(
      kind: kind,
      id: id,
      title: title,
      subtitle: json['subtitle'] as String?,
      route: json['route'] as String?,
      slides: blocks(json['slides']),
      noteCitations: blocks(json['noteCitations']),
      notes: json['notes'] as String?,
    );
  }
}

/// The verse text behind a citation written in the notes, or `null` when it
/// could not be resolved. Used by the printed sheet, which expands every
/// citation it can and leaves the rest as written.
extension ServiceItemCitations on ServiceItem {
  String? citationText(String label) {
    for (final block in noteCitations) {
      if (block.label == label) return block.text;
    }
    return null;
  }
}

/// One screen in the pulpit: a single block of text, plus where it sits
/// inside the point it came from.
///
/// Flattening lives in the domain rather than in the presenter so the
/// mapping from "twelve points" to "forty screens" can be tested without
/// building a page.
class ServiceSlide {
  const ServiceSlide({
    required this.item,
    required this.block,
    required this.position,
    required this.total,
  });

  final ServiceItem item;

  /// `null` for the title screen: the point's name and, under it, the
  /// outline it is preached from. Also the whole of a point that has neither
  /// — which is exactly what "Ofrenda" or "Anuncios" needs.
  final ServiceBlock? block;

  /// 1-based position within [item], and how many screens it has. Shown as
  /// "Estrofa 2 de 4" so the person leading knows what is still coming.
  final int position;
  final int total;
}

/// Expands the order into the screens the pulpit pages through.
///
/// Every point contributes at least one screen: a point that vanished from
/// the run would leave the leader paging past something that is happening.
List<ServiceSlide> serviceSlides(List<ServiceItem> items) {
  final slides = <ServiceSlide>[];
  for (final item in items) {
    final blocks = item.blocks;

    // The title screen leads whenever the point has something to say for
    // itself: an outline to preach from, or nothing else at all. It is what
    // the person leading looks at before reading the first verse.
    final screens = <ServiceBlock?>[
      if (blocks.isEmpty || item.notes != null) null,
      ...blocks,
    ];

    for (var index = 0; index < screens.length; index++) {
      slides.add(ServiceSlide(
        item: item,
        block: screens[index],
        position: index + 1,
        total: screens.length,
      ));
    }
  }
  return slides;
}

/// The order as plain text, for sending it to whoever is leading the singing
/// or the sound desk.
///
/// Passages and notes are included but the text itself is not: this is the
/// running sheet — someone reading it on WhatsApp needs to know that the
/// sermon is on Juan 3:16-18, not to receive the chapter.
String serviceOrderAsText(List<ServiceItem> items) {
  final buffer = StringBuffer();
  for (var index = 0; index < items.length; index++) {
    final item = items[index];
    buffer.writeln('${index + 1}. ${item.title}');

    final references = item.noteCitations
        .map((block) => block.label)
        .whereType<String>()
        .join(' · ');
    if (references.isNotEmpty) buffer.writeln('   $references');
    if (item.notes != null) buffer.writeln('   ${item.notes}');
  }
  return buffer.toString().trimRight();
}
