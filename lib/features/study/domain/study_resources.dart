/// Who wrote a note. Always shown next to it: the reader is entitled to know
/// whose commentary they are weighing.
enum NoteSource {
  tyndale('Tyndale', 'Aquifer Open Study Notes (Tyndale)'),
  biblica('Biblica', 'Notas de estudio de Biblica');

  const NoteSource(this.shortName, this.name);

  final String shortName;
  final String name;
}

class StudyNote {
  const StudyNote({
    required this.source,
    required this.fromChapter,
    required this.fromVerse,
    required this.toChapter,
    required this.toVerse,
    required this.title,
    required this.text,
  });

  factory StudyNote.fromJson(NoteSource source, List<dynamic> json) => StudyNote(
        source: source,
        fromChapter: json[0] as int,
        fromVerse: json[1] as int,
        toChapter: json[2] as int,
        toVerse: json[3] as int,
        title: json[4] as String,
        text: json[5] as String,
      );

  final NoteSource source;
  final int fromChapter;
  final int fromVerse;
  final int toChapter;
  final int toVerse;
  final String title;
  final String text;

  bool touchesChapter(int chapter) => fromChapter <= chapter && chapter <= toChapter;

  bool covers(int chapter, int verse) {
    final at = chapter * 1000 + verse;
    return fromChapter * 1000 + fromVerse <= at && at <= toChapter * 1000 + toVerse;
  }
}

/// Every note on one book.
class BookNotes {
  const BookNotes({required this.tyndale, required this.biblica});

  final List<StudyNote> tyndale;
  final List<StudyNote> biblica;

  /// The verse-by-verse commentary: Tyndale's, which is the detailed one, and
  /// Biblica's for the books whose Tyndale notes are not out in Spanish yet.
  List<StudyNote> get commentary => tyndale.isEmpty ? biblica : tyndale;

  /// What the passage holding [chapter] is about, as a whole.
  ///
  /// Biblica summarises every passage of every book but most of the Psalms;
  /// there, the Tyndale notes do that job: the ones on the group a psalm
  /// belongs to, and the widest on the psalm itself.
  List<StudyNote> passagesOf(int chapter) {
    final summaries = [
      for (final note in biblica)
        if (note.touchesChapter(chapter)) note,
    ];
    if (summaries.isNotEmpty) return summaries;

    final groups = <StudyNote>[];
    StudyNote? own;
    for (final note in tyndale) {
      if (!note.touchesChapter(chapter)) continue;
      if (note.fromChapter != note.toChapter) {
        groups.add(note);
      } else if (own == null || note.toVerse - note.fromVerse > own.toVerse - own.fromVerse) {
        own = note;
      }
    }
    return [...groups, if (own != null) own];
  }
}

typedef BookIntro = ({String tyndale, String biblica});

typedef DictionaryEntry = ({String id, String title});

/// How settled scholarship is on where a place was, from the agreement score
/// OpenBible.info computes over seventy-odd atlases and dictionaries.
enum PlaceCertainty {
  established('Ubicación bien establecida'),
  probable('Ubicación probable'),
  disputed('Ubicación discutida');

  const PlaceCertainty(this.label);

  final String label;

  static PlaceCertainty ofScore(int score) => switch (score) {
        >= 700 => established,
        >= 300 => probable,
        _ => disputed,
      };
}

class BiblePlace {
  const BiblePlace({
    required this.name,
    required this.englishName,
    required this.type,
    required this.latitude,
    required this.longitude,
    required this.score,
    required this.proposals,
    required this.verses,
    required this.path,
  });

  factory BiblePlace.fromJson(Map<String, dynamic> json) => BiblePlace(
        name: json['n'] as String,
        englishName: json['en'] as String,
        type: json['t'] as String,
        latitude: (json['lat'] as num).toDouble(),
        longitude: (json['lon'] as num).toDouble(),
        score: json['c'] as int,
        proposals: json['o'] as int,
        verses: (json['v'] as List).cast<int>(),
        path: json['u'] as String,
      );

  final String name;
  final String englishName;
  final String type;
  final double latitude;
  final double longitude;

  /// Agreement among the sources, out of 1000.
  final int score;

  /// How many different locations have been proposed.
  final int proposals;

  /// Where it is mentioned, as `BBCCCVVV` codes in reading order.
  final List<int> verses;
  final String path;

  PlaceCertainty get certainty => PlaceCertainty.ofScore(score);

  Uri get sourceUrl => Uri.parse('https://www.openbible.info/geo/ancient/$path');

  List<int> versesIn(int book, int chapter) {
    final prefix = book * 1000 + chapter;
    return [
      for (final code in verses)
        if (code ~/ 1000 == prefix) code % 1000,
    ];
  }
}

/// One stop of a journey and the verse that names it.
typedef RouteStop = ({BiblePlace place, int verse});

class BibleRoute {
  const BibleRoute({
    required this.id,
    required this.title,
    required this.citation,
    required this.book,
    required this.fromChapter,
    required this.toChapter,
    required this.stops,
  });

  final String id;
  final String title;
  final String citation;
  final int book;
  final int fromChapter;
  final int toChapter;
  final List<RouteStop> stops;

  bool passesThrough(int bookNumber, int chapter) =>
      bookNumber == book && fromChapter <= chapter && chapter <= toChapter;
}

class BibleAtlas {
  const BibleAtlas({required this.places, required this.routes});

  factory BibleAtlas.fromJson(Map<String, dynamic> json) {
    final places = [
      for (final place in json['lugares'] as List)
        BiblePlace.fromJson(place as Map<String, dynamic>),
    ];
    return BibleAtlas(
      places: places,
      routes: [
        for (final route in (json['rutas'] as List).cast<Map<String, dynamic>>())
          BibleRoute(
            id: route['id'] as String,
            title: route['titulo'] as String,
            citation: route['cita'] as String,
            book: route['libro'] as int,
            fromChapter: route['de'] as int,
            toChapter: route['a'] as int,
            stops: [
              for (final stop in (route['paradas'] as List).cast<List<dynamic>>())
                (place: places[stop[0] as int], verse: stop[1] as int),
            ],
          ),
      ],
    );
  }

  final List<BiblePlace> places;
  final List<BibleRoute> routes;

  /// The places one chapter names, in the order it names them.
  List<BiblePlace> placesIn(int book, int chapter) {
    final found = [
      for (final place in places)
        if (place.versesIn(book, chapter) case [final first, ...]) (first, place),
    ]..sort((a, b) => a.$1 - b.$1);
    return [for (final (_, place) in found) place];
  }
}

/// A cross-reference, as `BBCCCVVV` codes; a single verse starts and ends on
/// itself.
typedef CrossReference = ({int start, int end});
