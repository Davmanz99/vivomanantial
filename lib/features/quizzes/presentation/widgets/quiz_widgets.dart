import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/pages/account_page.dart';
import '../../domain/entities/quiz.dart';

/// Shown instead of a quiz screen to someone who hasn't signed in: quizzes
/// are only for readers with an account.
class QuizSignInRequired extends StatelessWidget {
  const QuizSignInRequired({this.message, this.onSignIn, super.key});

  final String? message;

  /// Runs before going to the account page, e.g. to remember a game code.
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.lock_person_outlined, size: 48, color: colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              'Entra con tu cuenta',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message ?? 'Los quizzes en vivo son para quienes entraron con su correo.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.4, color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.login),
              label: const Text('Entrar o crear cuenta'),
              onPressed: () {
                onSignIn?.call();
                context.push(AccountPage.route);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// The four colours the answers are told apart by, so a player can follow
/// the big screen ("¡la azul!") as well as the text.
List<Color> answerColors(ColorScheme scheme) => const [
      Color(0xFFD64545),
      Color(0xFF2F6FDB),
      Color(0xFFE0A21B),
      Color(0xFF2E9E5B),
    ];

const answerShapes = [
  Icons.change_history,
  Icons.diamond_outlined,
  Icons.circle_outlined,
  Icons.crop_square,
];

/// One answer as a big coloured button, for both the organizer's screen and
/// the player's phone.
class AnswerTile extends StatelessWidget {
  const AnswerTile({
    required this.index,
    required this.text,
    this.onTap,
    this.state = AnswerTileState.normal,
    super.key,
  });

  final int index;
  final String text;
  final VoidCallback? onTap;
  final AnswerTileState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = answerColors(scheme)[index % 4];
    final dimmed = state == AnswerTileState.dimmed || state == AnswerTileState.wrong;
    final color = dimmed ? base.withValues(alpha: 0.35) : base;

    return Material(
      color: color,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: state == AnswerTileState.chosen || state == AnswerTileState.correct
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                  border: Border.all(color: Colors.white, width: 3),
                )
              : null,
          child: Row(
            children: [
              Icon(answerShapes[index % 4], color: Colors.white, size: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              if (state == AnswerTileState.correct)
                const Icon(Icons.check_circle, color: Colors.white, size: 28),
              if (state == AnswerTileState.wrong)
                const Icon(Icons.cancel, color: Colors.white, size: 28),
            ],
          ),
        ),
      ),
    );
  }
}

enum AnswerTileState { normal, chosen, dimmed, correct, wrong }

/// Seconds left, as a ring that empties.
class CountdownRing extends StatelessWidget {
  const CountdownRing({required this.secondsLeft, required this.total, super.key});

  final int secondsLeft;
  final int total;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final urgent = secondsLeft <= 5;

    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: total == 0 ? 0 : secondsLeft / total,
              strokeWidth: 6,
              color: urgent ? scheme.error : scheme.primary,
              backgroundColor: scheme.surfaceContainerHighest,
            ),
          ),
          Text(
            '$secondsLeft',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: urgent ? scheme.error : scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// The players by score, with medals for the top three.
class Leaderboard extends StatelessWidget {
  const Leaderboard({required this.ranked, this.highlightUserId, this.limit, super.key});

  final List<({String nickname, int score, String userId})> ranked;
  final String? highlightUserId;
  final int? limit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shown = limit == null ? ranked : ranked.take(limit!).toList();

    return Column(
      children: [
        for (var i = 0; i < shown.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: shown[i].userId == highlightUserId
                  ? scheme.primary.withValues(alpha: 0.18)
                  : AppTheme.panelBackground(scheme),
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    i < 3 ? const ['🥇', '🥈', '🥉'][i] : '${i + 1}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                Expanded(
                  child: Text(
                    shown[i].nickname,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                Text(
                  '${shown[i].score}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(confirm)),
      ],
    ),
  );
  return answer ?? false;
}

void showQuizError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
}

/// The answers under the question's picture, or next to it where there is
/// room, so a projector shows everything without scrolling.
class PictureAndAnswers extends StatelessWidget {
  const PictureAndAnswers({required this.image, required this.answers, super.key});

  final String? image;
  final List<Widget> answers;

  @override
  Widget build(BuildContext context) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final answer in answers) ...[answer, const SizedBox(height: 10)],
      ],
    );
    if (!isImageLink(image)) return column;

    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= 720
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: QuizImage(image, height: 300)),
                const SizedBox(width: 18),
                Expanded(child: column),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [QuizImage(image, height: 150), column],
            ),
    );
  }
}

/// Says whose turn it is when a question is for one player only.
class TurnBanner extends StatelessWidget {
  const TurnBanner({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w900,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

/// A question's picture, or nothing when it has none or it can't be loaded.
class QuizImage extends StatelessWidget {
  const QuizImage(this.url, {this.height = 240, super.key});

  final String? url;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (!isImageLink(url)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: height),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              url!.trim(),
              fit: BoxFit.contain,
              excludeFromSemantics: true,
              // Pictures from sites that don't allow being read by other
              // pages still show on the web this way.
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              errorBuilder: (context, error, stack) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
