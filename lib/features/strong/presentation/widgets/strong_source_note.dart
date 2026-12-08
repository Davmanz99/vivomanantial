import 'package:flutter/material.dart';

/// Where the dictionary and the tagged text come from.
///
/// Shown on every screen of the feature rather than tucked into Settings: two
/// of the three sources ask for attribution, and a reader deciding how much
/// weight to give a definition is entitled to know it is Strong's 1890 rather
/// than a modern lexicon.
class StrongSourceNote extends StatelessWidget {
  const StrongSourceNote({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Text(
      'Diccionario Strong (1890) en español, de dominio público. Los números '
      'proceden del etiquetado de la Reina-Valera 1909 (eBible.org, numeración '
      'de Open Scriptures, CC BY-SA), trasladados palabra por palabra al texto '
      'de 1960: donde las dos revisiones difieren, la palabra queda sin número '
      'en lugar de arriesgar uno equivocado.',
      style: TextStyle(
        fontSize: 11.5,
        height: 1.5,
        fontStyle: FontStyle.italic,
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }
}
