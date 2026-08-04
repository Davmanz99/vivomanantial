import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// A back button that always works, unlike the default `AppBar` leading
/// button (which only appears when the in-app navigation stack has
/// something to pop). Deep links, a cold app start on a nested route, or a
/// browser refresh on the web build all land with an empty stack — without
/// this, those screens would have no way back at all.
class AppBackButton extends StatelessWidget {
  const AppBackButton({required this.fallbackLocation, super.key});

  /// Where to go if there's nothing left to pop.
  final String fallbackLocation;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      tooltip: 'Atrás',
      onPressed: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(fallbackLocation);
        }
      },
    );
  }
}
