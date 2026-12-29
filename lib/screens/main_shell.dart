import 'package:flutter/material.dart';

import '../services/settings_service.dart';
import 'habits/my_habits_screen.dart';
import 'profile/profile_screen.dart';
import 'progress/progress_screen.dart';
import 'today/today_screen.dart';

// The app after logging in: four tabs with a bottom bar.
// The last opened tab is remembered.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _settings = SettingsService();
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadLastTab();
  }

  Future<void> _loadLastTab() async {
    final index = await _settings.loadLastTab();
    if (!mounted) return;
    setState(() => _selectedIndex = index);
  }

  Widget _buildTab() {
    switch (_selectedIndex) {
      case 0:
        return const TodayScreen();
      case 1:
        return const MyHabitsScreen();
      case 2:
        return const ProgressScreen();
      default:
        return const ProfileScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildTab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
          _settings.saveLastTab(index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Habits',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Progress',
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
