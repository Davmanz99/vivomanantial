import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../domain/entities/quiz.dart';
import '../providers/quiz_providers.dart';
import '../widgets/quiz_widgets.dart';

/// Every quiz, for an administrator to hide or delete one with content that
/// shouldn't be played. The database refuses all of this to anyone else, so
/// the page only has to keep itself out of their way.
class QuizModerationPage extends ConsumerWidget {
  const QuizModerationPage({super.key});

  static const route = '/quizzes/moderar';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isQuizAdminProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/quizzes'),
        title: const Text('Moderar quizzes'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const PageHeader(
            eyebrow: 'Administración',
            title: 'Todos los quizzes',
            subtitle: 'Oculta o elimina los que no deban jugarse.',
          ),
          const SizedBox(height: 20),
          if (isAdmin.valueOrNull == false)
            const Text('Solo un administrador puede ver esta pantalla.')
          else
            AsyncValueView(
              value: ref.watch(allQuizzesProvider),
              onRetry: () => ref.invalidate(allQuizzesProvider),
              data: (context, quizzes) => Column(
                children: [
                  if (quizzes.isEmpty) const Text('Nadie ha creado quizzes todavía.'),
                  for (final quiz in quizzes) _ModerationRow(quiz: quiz),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ModerationRow extends ConsumerWidget {
  const _ModerationRow({required this.quiz});

  final Quiz quiz;

  Future<void> _run(BuildContext context, WidgetRef ref, Future<void> Function() action) async {
    try {
      await action();
      ref.invalidate(allQuizzesProvider);
      ref.invalidate(myQuizzesProvider);
    } catch (error) {
      if (context.mounted) showQuizError(context, error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final repository = ref.read(quizRepositoryProvider)!;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: AppTheme.panelBackground(scheme),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quiz.title.isEmpty ? 'Sin título' : quiz.title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: quiz.hidden ? scheme.onSurfaceVariant : scheme.onSurface,
                    decoration: quiz.hidden ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    if (quiz.church.isNotEmpty) quiz.church,
                    quiz.hidden ? 'Oculto' : quiz.status.label,
                    '${quiz.size} ${quiz.size == 1 ? 'pregunta' : 'preguntas'}',
                  ].join(' · '),
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(quiz.hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            tooltip: quiz.hidden ? 'Volver a mostrar' : 'Ocultar',
            onPressed: () => _run(context, ref, () => repository.setHidden(quiz.id!, !quiz.hidden)),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: scheme.error),
            tooltip: 'Eliminar',
            onPressed: () async {
              final sure = await confirmAction(
                context,
                title: '¿Eliminar "${quiz.title}"?',
                message: 'Se borra para su creador también, con todas sus preguntas. '
                    'No se puede deshacer.',
                confirm: 'Eliminar',
              );
              if (sure && context.mounted) {
                await _run(context, ref, () => repository.delete(quiz.id!));
              }
            },
          ),
        ],
      ),
    );
  }
}
