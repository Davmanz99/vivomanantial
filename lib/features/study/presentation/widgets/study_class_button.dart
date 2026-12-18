import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/study_class.dart';
import '../providers/study_providers.dart';
import 'classes_tool.dart';

/// Takes a class from its own page to the study desk. Nothing at all where
/// the build has no desk, such as the phone app.
class StudyClassButton extends ConsumerWidget {
  const StudyClassButton({required this.studyClass, super.key});

  final StudyClass studyClass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(studyAvailableProvider)) return const SizedBox.shrink();
    return IconButton(
      icon: const Icon(Icons.history_edu_outlined),
      tooltip: 'Estudiar junto a la Biblia',
      onPressed: () {
        studyOnDesk(ref, studyClass);
        context.go('/bible');
      },
    );
  }
}
