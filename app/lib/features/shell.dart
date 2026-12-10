import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers.dart';
import 'admin/admin_screen.dart';
import 'home_screen.dart';
import 'leaderboard_screen.dart';
import 'practice/practice_screen.dart';
import 'profile_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final waiting = ref.watch(pendingRequestsProvider).value?.length ?? 0;
    final pages = <(NavigationDestination, Widget)>[
      (
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Today',
        ),
        HomeScreen(onOpenTab: (i) => setState(() => _index = i)),
      ),
      (
        const NavigationDestination(
          icon: Icon(Icons.event_outlined),
          selectedIcon: Icon(Icons.event),
          label: 'Practice',
        ),
        const PracticeScreen(),
      ),
      (
        const NavigationDestination(
          icon: Icon(Icons.leaderboard_outlined),
          selectedIcon: Icon(Icons.leaderboard),
          label: 'Leaderboard',
        ),
        const LeaderboardScreen(),
      ),
      (
        const NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
        const ProfileScreen(),
      ),
      if (isAdmin)
        (
          NavigationDestination(
            icon: Badge.count(
              count: waiting,
              isLabelVisible: waiting > 0,
              child: const Icon(Icons.admin_panel_settings_outlined),
            ),
            selectedIcon: Badge.count(
              count: waiting,
              isLabelVisible: waiting > 0,
              child: const Icon(Icons.admin_panel_settings),
            ),
            label: 'Admin',
          ),
          const AdminScreen(),
        ),
    ];
    final index = _index.clamp(0, pages.length - 1);
    return Scaffold(
      body: IndexedStack(index: index, children: [for (final p in pages) p.$2]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [for (final p in pages) p.$1],
      ),
    );
  }
}
