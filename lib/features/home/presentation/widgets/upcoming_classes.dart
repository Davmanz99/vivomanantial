import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/content_row.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../providers/home_providers.dart';

/// The next Temario lesson and the next Expositor class, on the home screen.
///
/// The two of them are the only content in the app tied to a calendar, and
/// before this the reader had to open two separate lists to find out what is
/// being taught. Showing the actual title and date — not just a link to the
/// section — is what turns the home into something worth opening midweek.
///
/// Owns the spacing above it so it can disappear whole: with no dated content
/// loaded there is no heading, no rows and no gap left behind.
class UpcomingClasses extends ConsumerWidget {
  const UpcomingClasses({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final lesson = ref.watch(upcomingLessonProvider);
    final expositorClass = ref.watch(upcomingExpositorClassProvider);

    if (lesson == null && expositorClass == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 26),
        const SectionHeading(title: 'Próximas clases'),
        const SizedBox(height: 10),
        if (lesson != null) ...[
          ContentRow(
            tag: 'Temario',
            tagColor: colorScheme.tertiary,
            title: lesson.title,
            subtitle: '${lesson.date} · ${lesson.reference}',
            onTap: () => context.push(
              '/lessons/${Uri.encodeComponent(lesson.id)}',
              extra: lesson,
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (expositorClass != null)
          ContentRow(
            tag: 'Expositor',
            tagColor: colorScheme.primary,
            title: expositorClass.title,
            subtitle: '${expositorClass.date} · ${expositorClass.classReading}',
            onTap: () => context.push(
              '/expositor/${Uri.encodeComponent(expositorClass.id)}',
              extra: expositorClass,
            ),
          ),
      ],
    );
  }
}
