import 'package:flutter/material.dart';

import '../models/models.dart';
import 'alerts_screen.dart';
import 'dashboard_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

/// Holds the four main clinic tabs after login.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.staff,
    required this.onLogout,
  });

  final Staff staff;
  final VoidCallback onLogout;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        staff: widget.staff,
        onOpenAnimals: () => setState(() => _index = 1),
        onOpenAlerts: () => setState(() => _index = 2),
      ),
      HomeScreen(
        staff: widget.staff,
        onLogout: widget.onLogout,
        active: _index == 1,
      ),
      AlertsScreen(active: _index == 2),
      ProfileScreen(
        staff: widget.staff,
        onLogout: widget.onLogout,
        active: _index == 3,
      ),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: KeyedSubtree(
          key: ValueKey(_index),
          child: pages[_index],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets),
            label: 'Animals',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Alerts',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
