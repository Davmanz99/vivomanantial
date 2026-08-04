import 'package:flutter/material.dart';

import 'app_back_button.dart';

/// The full-screen placeholder a detail route shows while it resolves its
/// content by id. A bare `Center` would render without the app bar and page
/// background, so the spinner gets a scaffold of its own.
class LoadingScaffold extends StatelessWidget {
  const LoadingScaffold({required this.fallbackLocation, super.key});

  final String fallbackLocation;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: AppBackButton(fallbackLocation: fallbackLocation)),
      body: const Center(child: CircularProgressIndicator()),
    );
  }
}

/// Shown when a route resolves to content that no longer exists — a saved
/// item whose lesson was dropped from a later curriculum, or a stale link.
/// Explains what happened and offers the way back, which is what the old
/// `state.extra!` cast used to replace with a crash.
class MissingContent extends StatelessWidget {
  const MissingContent({
    required this.title,
    required this.message,
    required this.fallbackLocation,
    super.key,
  });

  final String title;
  final String message;
  final String fallbackLocation;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(leading: AppBackButton(fallbackLocation: fallbackLocation)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.help_outline, size: 48, color: colorScheme.outline),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
