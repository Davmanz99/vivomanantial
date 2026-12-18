import 'package:flutter/material.dart';

import '../../core/services/share_service.dart';

/// The share action every screen shares with, labelled rather than a bare
/// icon: it sits in the [ReaderToolbar] next to the bookmark, where a lone
/// glyph next to another glyph reads as a guess.
///
/// Takes a builder rather than a plain string so screens whose text depends on
/// async content don't have to compose it on every rebuild.
class ShareButton extends StatelessWidget {
  const ShareButton({
    required this.textBuilder,
    this.subject,
    this.enabled = true,
    this.onPressed,
    super.key,
  });

  final String Function() textBuilder;
  final String? subject;

  /// False greys the button out — an empty note has nothing to send.
  final bool enabled;

  /// Takes over from sharing the text right away, to offer other ways first.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: enabled
          ? onPressed ?? () => ShareService.share(textBuilder(), subject: subject)
          : null,
      icon: const Icon(Icons.share_outlined, size: 19),
      label: const Text('Compartir'),
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.compact,
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    );
  }
}
