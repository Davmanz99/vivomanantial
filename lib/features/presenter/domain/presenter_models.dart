import 'package:flutter/material.dart';

/// One screen of text sent to the projector.
class PresenterSlide {
  const PresenterSlide({required this.text, this.heading, this.label, this.isChorus = false});

  /// The body: a stanza, a verse, a paragraph. May be empty for a title
  /// slide ("Ofrenda"), which then shows [heading] large instead.
  final String text;

  /// What the whole deck is ("Himno 23 · Ven, ¡oh Todopoderoso!"), shown
  /// small above the text.
  final String? heading;

  /// Where in the deck this is ("Estrofa 2", "Coro", "Juan 3:16").
  final String? label;

  final bool isChorus;

  Map<String, dynamic> toJson() => {
        'text': text,
        if (heading != null) 'heading': heading,
        if (label != null) 'label': label,
      };
}

/// What the operator has open: a hymn, a passage, a point of the service,
/// a piece of free text. Its slides are what the centre of the console shows.
class PresenterDeck {
  const PresenterDeck({required this.id, required this.title, required this.slides, this.subtitle});

  final String id;
  final String title;
  final String? subtitle;
  final List<PresenterSlide> slides;

  int? get chorusIndex {
    final index = slides.indexWhere((slide) => slide.isChorus);
    return index < 0 ? null : index;
  }
}

/// What the projector shows besides the live slide.
enum OutputMode {
  /// The live slide.
  live('En vivo'),

  /// Only the background: the text is gone, the room is not plunged into
  /// darkness. For the moment between two stanzas or after the last one.
  clear('Sin texto'),

  /// The waiting screen with the church's name.
  logo('Logo'),

  /// Pure black.
  black('Negro'),

  /// The operator's shared screen or window.
  screen('Pantalla');

  const OutputMode(this.label);

  final String label;
}

/// A look for the projected text. Kept few and sober on purpose: a service
/// is not the place to pick between forty backgrounds.
class StageTheme {
  const StageTheme({
    required this.id,
    required this.name,
    required this.top,
    required this.bottom,
    required this.text,
    required this.accent,
    this.serif = true,
  });

  final String id;
  final String name;
  final Color top;
  final Color bottom;
  final Color text;
  final Color accent;
  final bool serif;

  static const all = [
    StageTheme(
      id: 'noche',
      name: 'Noche',
      top: Color(0xFF101A3A),
      bottom: Color(0xFF04060F),
      text: Color(0xFFFFFFFF),
      accent: Color(0xFFE8C46A),
    ),
    StageTheme(
      id: 'manantial',
      name: 'Manantial',
      top: Color(0xFF0B4F5C),
      bottom: Color(0xFF041C24),
      text: Color(0xFFFFFFFF),
      accent: Color(0xFF8FE3D9),
    ),
    StageTheme(
      id: 'calido',
      name: 'Cálido',
      top: Color(0xFF4A1D2E),
      bottom: Color(0xFF14070C),
      text: Color(0xFFFFF7EC),
      accent: Color(0xFFF3B27A),
    ),
    StageTheme(
      id: 'negro',
      name: 'Negro',
      top: Color(0xFF000000),
      bottom: Color(0xFF000000),
      text: Color(0xFFFFFFFF),
      accent: Color(0xFFBDBDBD),
      serif: false,
    ),
    StageTheme(
      id: 'claro',
      name: 'Claro',
      top: Color(0xFFFFFFFF),
      bottom: Color(0xFFE9ECF3),
      text: Color(0xFF111827),
      accent: Color(0xFF3949AB),
    ),
  ];

  static StageTheme byId(String? id) => all.firstWhere((theme) => theme.id == id, orElse: () => all.first);

  /// The one style the operator makes their own.
  static const customId = 'personal';

  bool get isCustom => id == customId;

  /// Dark letters on a light background: no glow behind the text, which
  /// would only look dirty.
  bool get isLight => text.computeLuminance() < 0.4;

  StageTheme copyWith({
    String? id,
    String? name,
    Color? top,
    Color? bottom,
    Color? text,
    Color? accent,
    bool? serif,
  }) {
    return StageTheme(
      id: id ?? this.id,
      name: name ?? this.name,
      top: top ?? this.top,
      bottom: bottom ?? this.bottom,
      text: text ?? this.text,
      accent: accent ?? this.accent,
      serif: serif ?? this.serif,
    );
  }

  /// What is kept on the device for the custom style.
  Map<String, dynamic> toPrefs() => {
        'top': top.toARGB32(),
        'bottom': bottom.toARGB32(),
        'text': text.toARGB32(),
        'accent': accent.toARGB32(),
        'serif': serif,
      };

  static StageTheme? fromPrefs(Map<String, dynamic>? json) {
    if (json == null) return null;
    try {
      return StageTheme(
        id: customId,
        name: 'Mi estilo',
        top: Color(json['top'] as int),
        bottom: Color(json['bottom'] as int),
        text: Color(json['text'] as int),
        accent: Color(json['accent'] as int),
        serif: json['serif'] as bool? ?? true,
      );
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
        'top': _hex(top),
        'bottom': _hex(bottom),
        'text': _hex(text),
        'accent': _hex(accent),
        'serif': serif,
        'light': isLight,
      };

  static String _hex(Color color) => '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
}

/// Something someone in the room sent from their phone.
class AudienceComment {
  const AudienceComment({required this.id, required this.name, required this.text, required this.at});

  final String id;
  final String name;
  final String text;
  final DateTime at;
}
