import 'package:flutter/material.dart';

import '../models/app_models.dart';
import 'diagnose_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    required this.profile,
    required this.onSaveProfile,
    super.key,
  });

  final FarmerProfile profile;
  final Future<void> Function(FarmerProfile) onSaveProfile;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  int _historyVersion = 0;

  void _onScanSaved() {
    setState(() => _historyVersion++);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DiagnoseScreen(
        profile: widget.profile,
        onScanSaved: _onScanSaved,
      ),
      HistoryScreen(key: ValueKey(_historyVersion)),
      ProfileScreen(
        profile: widget.profile,
        onSave: widget.onSaveProfile,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AgriSight',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.document_scanner_outlined),
            selectedIcon: Icon(Icons.document_scanner),
            label: 'Diagnose',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.agriculture_outlined),
            selectedIcon: Icon(Icons.agriculture),
            label: 'Farm',
          ),
        ],
      ),
    );
  }
}
