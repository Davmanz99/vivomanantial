import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// One tab of the main navigation.
class _Section {
  const _Section(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// In the same order as the shell's branches in the router.
const _sections = [
  _Section('Inicio', Icons.home_outlined, Icons.home_rounded),
  _Section('Biblia', Icons.menu_book_outlined, Icons.menu_book),
  _Section('Himnos', Icons.music_note_outlined, Icons.music_note),
  _Section('Temario', Icons.book_outlined, Icons.book),
  _Section('Expositor', Icons.record_voice_over_outlined, Icons.record_voice_over),
];

/// Wider than this, the tabs move from the bottom to a rail on the side,
/// where a laptop or a tablet held sideways has room to spare and little
/// height to give up.
const railBreakpoint = 720.0;

/// The frame around the five main sections: a bar at the bottom on a phone,
/// a rail at the side on a wide screen.
///
/// Before this, every section was reached from a grid at the end of the
/// home, so going from the hymnal to the Bible meant back, scroll, tap.
/// Each tab now keeps its own place, and tapping the tab already open takes
/// it back to its start.
class MainNavigationShell extends StatelessWidget {
  const MainNavigationShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _select(int index) => navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      );

  @override
  Widget build(BuildContext context) {
    final index = navigationShell.currentIndex;
    final wide = MediaQuery.sizeOf(context).width >= railBreakpoint;
    // Spelled out with their colours: a style given here replaces Material's
    // default instead of merging with it, and without a colour the labels
    // came out white on the light theme.
    final colors = Theme.of(context).colorScheme;
    const labelSize = 13.5;
    const iconSize = 28.0;
    final selectedLabel =
        TextStyle(fontSize: labelSize, fontWeight: FontWeight.w800, color: colors.onSurface);
    final unselectedLabel =
        TextStyle(fontSize: labelSize, fontWeight: FontWeight.w600, color: colors.onSurfaceVariant);
    final selectedIcon = IconThemeData(size: iconSize, color: colors.onSecondaryContainer);
    final unselectedIcon = IconThemeData(size: iconSize, color: colors.onSurfaceVariant);

    final body = wide
        ? Row(
            children: [
              SafeArea(
                right: false,
                child: NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
                  minWidth: 88,
                  selectedIconTheme: selectedIcon,
                  unselectedIconTheme: unselectedIcon,
                  selectedLabelTextStyle: selectedLabel,
                  unselectedLabelTextStyle: unselectedLabel,
                  groupAlignment: -0.85,
                  destinations: [
                    for (final section in _sections)
                      NavigationRailDestination(
                        icon: Icon(section.icon),
                        selectedIcon: Icon(section.selectedIcon),
                        label: Text(section.label),
                      ),
                  ],
                ),
              ),
              const VerticalDivider(width: 1, thickness: 1),
              Expanded(child: navigationShell),
            ],
          )
        : navigationShell;

    return PopScope(
      // Android's back on another tab goes home first rather than closing the
      // app from the middle of the hymnal. go_router asks this navigator,
      // the outer one, whenever the tab itself has nothing to pop.
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        body: body,
        bottomNavigationBar: wide
            ? null
            : NavigationBarTheme(
                // Larger than Material's default: the bar is how most of the
                // app is reached now, and many readers are older eyes.
                data: NavigationBarThemeData(
                  iconTheme: WidgetStateProperty.resolveWith(
                    (states) =>
                        states.contains(WidgetState.selected) ? selectedIcon : unselectedIcon,
                  ),
                  labelTextStyle: WidgetStateProperty.resolveWith(
                    (states) =>
                        states.contains(WidgetState.selected) ? selectedLabel : unselectedLabel,
                  ),
                ),
                child: NavigationBar(
                  selectedIndex: index,
                  onDestinationSelected: _select,
                  // Shorter on a short screen (a phone or tablet on its side, or a
                  // big zoom), where every row of content counts.
                  height: MediaQuery.sizeOf(context).height < 500 ? 64 : 78,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  destinations: [
                    for (final section in _sections)
                      NavigationDestination(
                        icon: Icon(section.icon),
                        selectedIcon: Icon(section.selectedIcon),
                        label: section.label,
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Wraps the root page of every tab but Inicio, so Android knows the app
/// wants the back gesture there.
///
/// On recent Android the system closes the app on back unless the app has
/// said beforehand that it will handle it, and that announcement comes from
/// the innermost navigator — the tab's. Without this, the tab reports "nothing
/// to go back to" and the guard in [MainNavigationShell] is never reached.
/// The going home itself happens there.
class BackToHomeTab extends StatelessWidget {
  const BackToHomeTab({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(canPop: false, child: child);
}
