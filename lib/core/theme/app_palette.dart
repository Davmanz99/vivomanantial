import 'package:flutter/material.dart';

/// The color palettes a user can pick from in Settings. Each is just a seed
/// color — `ColorScheme.fromSeed` derives the full light/dark scheme, so
/// adding a palette never requires hand-picking dozens of shades.
enum AppPalette {
  indigo(label: 'Índigo', seedColor: Color(0xFF4F46E5)),
  blue(label: 'Azul', seedColor: Color(0xFF0C1565)),
  green(label: 'Verde', seedColor: Color(0xFF2E7D32)),
  purple(label: 'Morado', seedColor: Color(0xFF6A1B9A)),
  burgundy(label: 'Burdeos', seedColor: Color(0xFF8E0038)),
  gold(label: 'Dorado', seedColor: Color(0xFFB8860B)),
  teal(label: 'Teal', seedColor: Color(0xFF00695C));

  const AppPalette({required this.label, required this.seedColor});

  final String label;
  final Color seedColor;
}
