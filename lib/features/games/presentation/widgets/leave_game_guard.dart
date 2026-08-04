import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Asks before abandoning a round in progress. Returns `true` when the
/// player confirms.
Future<bool> confirmLeaveGame(BuildContext context) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('¿Salir de la partida?'),
      content: const Text('Se perderá el progreso de esta ronda.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Seguir jugando'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Salir'),
        ),
      ],
    ),
  );
  return leave ?? false;
}

/// Intercepts the system back gesture while a round is running, so a stray
/// swipe doesn't throw away a game.
///
/// [enabled] is off on the setup and summary screens: there is nothing to
/// lose there, and a confirmation on the way out of a results page would
/// just be in the way.
class LeaveGameGuard extends StatelessWidget {
  const LeaveGameGuard({required this.enabled, required this.child, super.key});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !enabled,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await confirmLeaveGame(context);
        if (leave && context.mounted) Navigator.of(context).pop();
      },
      child: child,
    );
  }
}

/// The app bar's back button for a game screen. Runs the same confirmation
/// as the system gesture when [guarded], and — like [AppBackButton] — still
/// works when there is nothing on the stack to pop.
class GameBackButton extends StatelessWidget {
  const GameBackButton({
    required this.guarded,
    this.fallbackLocation = '/games',
    super.key,
  });

  final bool guarded;
  final String fallbackLocation;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      tooltip: 'Atrás',
      onPressed: () async {
        if (guarded && !await confirmLeaveGame(context)) return;
        if (!context.mounted) return;
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(fallbackLocation);
        }
      },
    );
  }
}
