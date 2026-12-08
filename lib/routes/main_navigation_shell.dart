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

    final body = wide
        ? Row(
            children: [
              SafeArea(
                right: false,
                child: NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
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
      // The system back button on another tab goes home first rather than
      // closing the app from the middle of the hymnal.
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        body: body,
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: index,
                onDestinationSelected: _select,
                height: 66,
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
    );
  }
}
