/// The games offered in the "Juegos" section.
///
/// Each mode is its own screen with its own rules, but they all share the
/// same contract: a round produces a score and a list of [AnswerReview]s, so
/// the summary, the stats and the Bible links work the same everywhere.
enum GameMode {
  trivia(
    title: 'Duelo Bíblico',
    tagline: 'Trivia por categorías y niveles',
    description: 'Diez preguntas contrarreloj, con comodines y racha de aciertos.',
    route: '/games/duelo',
  ),
  rosco(
    title: 'Rosco Bíblico',
    tagline: 'Una respuesta por cada letra',
    description: 'Recorre el abecedario en tres minutos. Puedes pasar y volver.',
    route: '/games/rosco',
  ),
  verseGap(
    title: 'Versículo Perdido',
    tagline: 'Completa la palabra que falta',
    description: 'Versículos reales de la Biblia con una palabra en blanco.',
    route: '/games/versiculo',
  ),
  trueFalse(
    title: 'Verdadero o Falso',
    tagline: 'Sesenta segundos, sin pausa',
    description: 'Responde todas las afirmaciones que puedas antes de que acabe el tiempo.',
    route: '/games/verdadero-falso',
  ),
  bookOrder(
    title: 'Orden Bíblico',
    tagline: 'Ordena los libros de la Biblia',
    description: 'Coloca en su orden canónico grupos de libros del Antiguo y el Nuevo Testamento.',
    route: '/games/orden',
  );

  const GameMode({
    required this.title,
    required this.tagline,
    required this.description,
    required this.route,
  });

  /// Shown as the card title in the hub and as the screen's app bar title.
  final String title;

  /// One line under the title in the hub.
  final String tagline;

  /// The longer explanation shown on the game's start screen.
  final String description;

  final String route;

  /// The key this mode's stats are stored under. Uses [name] rather than a
  /// hand-written string so a renamed mode can't silently orphan its record.
  String get id => name;

  static GameMode? byId(String id) {
    for (final mode in GameMode.values) {
      if (mode.name == id) return mode;
    }
    return null;
  }
}
