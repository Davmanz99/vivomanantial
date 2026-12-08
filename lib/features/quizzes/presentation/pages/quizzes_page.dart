import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/content_row.dart';
import '../../../../shared/widgets/icon_tile.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/quiz.dart';
import '../providers/quiz_providers.dart';
import '../widgets/quiz_widgets.dart';
import 'host_session_page.dart';
import 'quiz_editor_page.dart';
import 'quiz_moderation_page.dart';

/// "Quiz en vivo": the reader's own quizzes, a way to make a new one and a
/// way into someone else's game.
class QuizzesPage extends ConsumerWidget {
  const QuizzesPage({super.key});

  static const route = '/quizzes';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider);
    final isAdmin = ref.watch(isQuizAdminProvider).valueOrNull ?? false;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/games'),
        title: const Text('Quiz en vivo'),
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined),
              tooltip: 'Moderar quizzes',
              onPressed: () => context.push(QuizModerationPage.route),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const PageHeader(
            eyebrow: 'En grupo',
            title: 'Quiz en vivo',
            subtitle: 'Crea tus preguntas y juega con todos escaneando un QR.',
          ),
          const SizedBox(height: 20),
          if (user == null)
            const QuizSignInRequired()
          else ...[
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Crear quiz'),
                    onPressed: () => context.push(QuizEditorPage.route),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Unirme'),
                    onPressed: () => context.push('/unirse'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionHeading(title: 'Mis quizzes'),
            const SizedBox(height: 10),
            const _MyQuizzes(),
          ],
        ],
      ),
    );
  }
}

class _MyQuizzes extends ConsumerWidget {
  const _MyQuizzes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;

    return AsyncValueView(
      value: ref.watch(myQuizzesProvider),
      data: (context, quizzes) {
        if (quizzes.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'Todavía no tienes quizzes. Crea el primero con el botón de arriba.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          );
        }
        return Column(
          children: [
            for (final quiz in quizzes) ...[
              ContentRow(
                leading: IconTile(
                  icon: quiz.status == QuizStatus.ready ? Icons.quiz : Icons.edit_note,
                  color: quiz.status == QuizStatus.ready ? scheme.primary : scheme.secondary,
                ),
                tag: quiz.hidden ? 'Oculto' : quiz.status.label,
                tagColor: quiz.hidden
                    ? scheme.error
                    : quiz.status == QuizStatus.ready
                        ? scheme.primary
                        : scheme.secondary,
                title: quiz.title.isEmpty ? 'Sin título' : quiz.title,
                subtitle: '${quiz.size} ${quiz.size == 1 ? 'pregunta' : 'preguntas'}'
                    ' · ${quiz.secondsPerQuestion} s por pregunta',
                onTap: () => _showActions(context, ref, quiz),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }

  Future<void> _showActions(BuildContext context, WidgetRef ref, Quiz quiz) async {
    final canPlay = quiz.status == QuizStatus.ready && !quiz.hidden && quiz.size > 0;
    final action = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.play_circle_outline),
              title: const Text('Lanzar partida'),
              subtitle: canPlay
                  ? const Text('Muestra el QR para que todos entren.')
                  : Text(quiz.hidden
                      ? 'Un administrador lo ocultó.'
                      : 'Márcalo como listo para poder jugarlo.'),
              enabled: canPlay,
              onTap: () => Navigator.pop(context, 'play'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Editar'),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Eliminar'),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || action == null) return;

    switch (action) {
      case 'play':
        await _launch(context, ref, quiz);
      case 'edit':
        await context.push(QuizEditorPage.routeFor(quiz.id!));
        ref.invalidate(myQuizzesProvider);
      case 'delete':
        final sure = await confirmAction(
          context,
          title: '¿Eliminar "${quiz.title}"?',
          message: 'Se borra con todas sus preguntas. No se puede deshacer.',
          confirm: 'Eliminar',
        );
        if (!sure || !context.mounted) return;
        try {
          await ref.read(quizRepositoryProvider)!.delete(quiz.id!);
          ref.invalidate(myQuizzesProvider);
        } catch (error) {
          if (context.mounted) showQuizError(context, error);
        }
    }
  }

  Future<void> _launch(BuildContext context, WidgetRef ref, Quiz quiz) async {
    try {
      final session = await ref.read(liveSessionRepositoryProvider)!.start(quiz.id!);
      if (context.mounted) context.push(HostSessionPage.routeFor(session.id));
    } catch (error) {
      if (context.mounted) showQuizError(context, error);
    }
  }
}
