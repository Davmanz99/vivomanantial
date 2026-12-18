import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/study_resources.dart';
import 'study_text_view.dart';

class NoteCard extends StatelessWidget {
  const NoteCard({required this.note, this.highlighted = false, super.key});

  final StudyNote note;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      decoration: BoxDecoration(
        color: AppTheme.panelBackground(colors),
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(
          color: highlighted ? colors.primary : colors.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  note.title,
                  style: TextStyle(fontWeight: FontWeight.w800, color: colors.primary),
                ),
              ),
              Tooltip(
                message: note.source.name,
                child: Text(
                  note.source.shortName,
                  style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StudyTextView.source(note.text),
        ],
      ),
    );
  }
}
