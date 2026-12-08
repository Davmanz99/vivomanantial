import 'package:flutter/material.dart';

import '../theme/accessible_style.dart';

/// A single centred sentence filling the content area — loading, an error,
/// an empty result. Never a spinner on its own: a small spinning circle is
/// easy to miss, "Cargando…" in giant letters is not.
class BigMessage extends StatelessWidget {
  const BigMessage({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);

    return Center(
      child: Padding(
        padding: EdgeInsets.all(style.gutter * 2),
        child: Text(text, textAlign: TextAlign.center, style: style.titleStyle()),
      ),
    );
  }
}
