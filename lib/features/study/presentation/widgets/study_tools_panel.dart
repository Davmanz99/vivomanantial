import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/study_providers.dart';
import 'classes_tool.dart';
import 'context_tool.dart';
import 'dictionary_tool.dart';
import 'journal_tool.dart';
import 'map_tool.dart';
import 'notes_tool.dart';
import 'original_tool.dart';
import 'references_tool.dart';

/// The row that switches tools. On a narrow screen the text is one of them.
class StudyToolBar extends ConsumerWidget {
  const StudyToolBar({this.withText = false, super.key});

  final bool withText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tool = ref.watch(studyToolProvider);
    final onText = withText && ref.watch(studyTextVisibleProvider);

    Widget chip(String label, IconData icon, bool selected, VoidCallback onTap) => ChoiceChip(
          avatar: Icon(icon, size: 18),
          label: Text(label),
          showCheckmark: false,
          selected: selected,
          onSelected: (_) => onTap(),
        );

    final chips = [
      if (withText)
        chip('Texto', Icons.auto_stories_outlined, onText,
            () => ref.read(studyTextVisibleProvider.notifier).state = true),
      for (final option in StudyTool.values)
        chip(option.label, option.icon, !onText && tool == option, () {
          ref.read(studyToolProvider.notifier).state = option;
          ref.read(studyTextVisibleProvider.notifier).state = false;
        }),
    ];

    const padding = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
    // Beside the text every tool stays in sight, on two rows if it takes
    // them; where height is scarce they scroll on one.
    if (!withText) {
      return Padding(padding: padding, child: Wrap(spacing: 6, runSpacing: 6, children: chips));
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(spacing: 6, children: chips),
    );
  }
}

class StudyToolView extends ConsumerWidget {
  const StudyToolView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(studyToolProvider)) {
      StudyTool.context => const SelectionArea(child: ContextTool()),
      StudyTool.notes => const SelectionArea(child: NotesTool()),
      StudyTool.map => const MapTool(),
      StudyTool.dictionary => const DictionaryTool(),
      StudyTool.references => const ReferencesTool(),
      StudyTool.original => const OriginalTool(),
      StudyTool.journal => const JournalTool(),
      StudyTool.classes => const ClassesTool(),
    };
  }
}
