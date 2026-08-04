import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/icon_tile.dart';
import '../../../favorites/presentation/providers/saved_items_providers.dart';

/// Every section of the app as one block of tiles.
///
/// Replaces the column of full-width rows the home used to end with. Six
/// stacked rows pushed the last of them off the first screen and gave each
/// destination the visual weight of an article; as a three-across grid the
/// whole map of the app is visible at a glance and the space above it is left
/// to what actually changes day to day.
class QuickAccessGrid extends ConsumerWidget {
  const QuickAccessGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final savedCount = ref.watch(savedItemsProvider).length;

    final destinations = <_Destination>[
      _Destination(
        icon: Icons.menu_book,
        label: 'Biblia',
        tint: colorScheme.primary,
        route: '/bible',
      ),
      _Destination(
        icon: Icons.music_note,
        label: 'Himnos',
        tint: colorScheme.secondary,
        route: '/hymnal',
      ),
      _Destination(
        icon: Icons.book,
        label: 'Temario',
        tint: colorScheme.tertiary,
        route: '/lessons',
      ),
      _Destination(
        icon: Icons.record_voice_over,
        label: 'Expositor',
        tint: colorScheme.primary,
        route: '/expositor',
      ),
      _Destination(
        icon: Icons.videogame_asset,
        label: 'Juegos',
        tint: colorScheme.secondary,
        route: '/games',
      ),
      _Destination(
        icon: Icons.bookmark,
        label: 'Guardados',
        tint: colorScheme.tertiary,
        route: '/saved',
        // Shown on the tile itself so the reader can see they have something
        // saved without opening the screen to find out.
        badge: savedCount == 0 ? null : '$savedCount',
      ),
    ];

    const gap = 10.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - gap * 2) / 3;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final destination in destinations)
              SizedBox(
                width: width,
                child: _QuickTile(destination: destination),
              ),
          ],
        );
      },
    );
  }
}

class _Destination {
  const _Destination({
    required this.icon,
    required this.label,
    required this.tint,
    required this.route,
    this.badge,
  });

  final IconData icon;
  final String label;
  final Color tint;
  final String route;
  final String? badge;
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({required this.destination});

  final _Destination destination;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: AppTheme.panelBackground(colorScheme),
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: () => context.push(destination.route),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  IconTile(icon: destination.icon, color: destination.tint, size: 42),
                  if (destination.badge != null)
                    Positioned(
                      top: -5,
                      right: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        constraints: const BoxConstraints(minWidth: 20),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: destination.tint,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppTheme.panelBackground(colorScheme),
                            width: 2,
                          ),
                        ),
                        child: Text(
                          destination.badge!,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: colorScheme.surface,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                destination.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
