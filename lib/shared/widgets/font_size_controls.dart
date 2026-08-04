import 'package:flutter/material.dart';

/// Zoom in/out `AppBar` actions shared by every reader screen (Bible chapter
/// reader, hymn detail) that lets the user resize body text.
class FontSizeControls extends StatelessWidget {
  const FontSizeControls({
    required this.onIncrease,
    required this.onDecrease,
    super.key,
  });

  final VoidCallback onIncrease;
  final VoidCallback onDecrease;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.zoom_in),
          tooltip: 'Aumentar tamaño de texto',
          onPressed: onIncrease,
        ),
        IconButton(
          icon: const Icon(Icons.zoom_out),
          tooltip: 'Disminuir tamaño de texto',
          onPressed: onDecrease,
        ),
      ],
    );
  }
}
