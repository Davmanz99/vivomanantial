import 'package:flutter/material.dart';

import '../../core/services/share_service.dart';

/// The share action shown in a detail screen's app bar. Takes a builder
/// rather than a plain string so screens whose text depends on async content
/// don't have to compose it on every rebuild.
class ShareButton extends StatelessWidget {
  const ShareButton({required this.textBuilder, this.subject, super.key});

  final String Function() textBuilder;
  final String? subject;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.share_outlined),
      tooltip: 'Compartir',
      onPressed: () => ShareService.share(textBuilder(), subject: subject),
    );
  }
}
