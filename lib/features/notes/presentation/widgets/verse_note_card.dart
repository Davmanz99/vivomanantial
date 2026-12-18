import 'package:flutter/material.dart';

import '../../domain/verse_note.dart';

/// The small mark at the end of a verse the reader has written a note on.
InlineSpan verseNoteMark(Color color, double fontSize) => WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Icon(
          Icons.sticky_note_2_outlined,
          size: fontSize * 0.9,
          color: color,
          semanticLabel: 'Tiene una nota tuya',
        ),
      ),
    );

/// One note in a list: the verse and what was written on it.
class VerseNoteCard extends StatelessWidget {
  const VerseNoteCard({required this.note, this.verseText, this.onTap, this.onShare, super.key});

  final VerseNote note;

  /// The verse itself, where the reader may not have it in front.
  final String? verseText;

  final VoidCallback? onTap;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.label,
                      style: TextStyle(fontWeight: FontWeight.w800, color: colors.primary),
                    ),
                    if (verseText case final text?)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(text, style: TextStyle(color: colors.onSurfaceVariant)),
                      ),
                    const SizedBox(height: 6),
                    Text(note.text, style: const TextStyle(fontSize: 15, height: 1.45)),
                  ],
                ),
              ),
              if (onShare != null)
                IconButton(
                  icon: const Icon(Icons.share_outlined, size: 20),
                  tooltip: 'Compartir la nota de ${note.label}',
                  onPressed: onShare,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
