import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/widgets/football_icon.dart';
import '../theme/app_theme.dart';

/// Organizer app shell: the three-tab bottom nav (Games · Players · Group).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.colors.border)),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (i) => navigationShell.goBranch(
            i,
            initialLocation: i == navigationShell.currentIndex,
          ),
          destinations: const [
            NavigationDestination(icon: FootballIcon(size: 22), label: 'Games'),
            NavigationDestination(
              icon: Icon(LucideIcons.user),
              label: 'Players',
            ),
            NavigationDestination(
              icon: Icon(LucideIcons.users),
              label: 'Group',
            ),
          ],
        ),
      ),
    );
  }
}
