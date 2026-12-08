import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../games/presentation/providers/game_providers.dart';

const _spanishWeekdays = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

/// "martes, 4 de agosto" — built from the same Spanish month names the
/// content uses, so no locale data has to be initialised for one line.
String homeDateLabel(DateTime date) {
  final weekday = _spanishWeekdays[date.weekday - 1];
  return '$weekday, ${date.day} de ${spanishMonths[date.month - 1]}';
}

String homeGreeting(DateTime date) {
  if (date.hour < 12) return 'Buenos días';
  if (date.hour < 20) return 'Buenas tardes';
  return 'Buenas noches';
}

/// "Bienvenido, David" for a signed-in reader whose first name is known;
/// otherwise the greeting that follows the clock. The date above it keeps
/// saying that the screen is about today either way.
String homeTitle(DateTime date, {String? firstName}) =>
    firstName == null ? homeGreeting(date) : 'Bienvenido, $firstName';

/// The top of the home screen: today's date, a greeting that follows the
/// clock, and the day streak.
///
/// The greeting is what tells the reader the screen is about *today* — the
/// same job the old fixed "Bienvenido" could not do. The streak sits beside
/// it because a run of days is only motivating while it is visible; buried in
/// the games hub it may as well not exist.
class HomeGreeting extends ConsumerWidget {
  const HomeGreeting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final streak = ref.watch(gameProfileProvider).dayStreak;
    final firstName = ref.watch(authUserProvider.select((user) => user?.firstName));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: PageHeader(
            eyebrow: homeDateLabel(now),
            title: homeTitle(now, firstName: firstName),
          ),
        ),
        if (streak > 0) ...[
          const SizedBox(width: 12),
          _StreakPill(days: streak),
        ],
      ],
    );
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final flame = Colors.orange.shade700;

    return Material(
      color: flame.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        onTap: () => context.push('/games'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.local_fire_department, size: 20, color: flame),
              const SizedBox(width: 5),
              Text(
                '$days',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: flame,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                days == 1 ? 'día' : 'días',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: flame,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
