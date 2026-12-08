import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// One labelled fact about a lesson or an Expositor class — its date, its
/// reading, its central truth.
///
/// [value] is a widget rather than a string so the caller can keep a Bible
/// reference tappable inside it; this file stays free of feature imports.
class StudyFact {
  const StudyFact({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final Widget value;
}

/// The panel of facts that opens a lesson or an Expositor class.
///
/// The data used to be four bare `titleLarge` lines stacked in the body, all
/// the same weight, so "Fecha", "Texto áureo" and "Verdad central" competed
/// with each other and with the points below. Grouping them into one panel
/// with small labels puts the answer to "what class is this?" in one glance
/// and leaves the points as the only body text on the screen.
class StudyFactsPanel extends StatelessWidget {
  const StudyFactsPanel({required this.facts, super.key});

  final List<StudyFact> facts;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppTheme.panelBackground(colorScheme),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < facts.length; index++) ...[
            if (index > 0) ...[
              const SizedBox(height: 12),
              Divider(
                height: 1,
                color: colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 12),
            ],
            _FactRow(fact: facts[index]),
          ],
        ],
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({required this.fact});

  final StudyFact fact;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(fact.icon, size: 18, color: colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fact.label.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 3),
              fact.value,
            ],
          ),
        ),
      ],
    );
  }
}

/// One numbered point of a lesson or a class.
///
/// The number sits in its own badge instead of in a `ListTile` leading slot,
/// so a point that wraps to three lines stays aligned under itself rather
/// than under its number.
class StudyPointRow extends StatelessWidget {
  const StudyPointRow({required this.number, required this.child, super.key});

  final int number;

  /// The point's text, built by the caller so its Bible references stay
  /// tappable.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Padding(padding: const EdgeInsets.only(top: 1), child: child)),
        ],
      ),
    );
  }
}
