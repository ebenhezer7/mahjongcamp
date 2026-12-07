import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/scanner/presentation/scanner_screen.dart';
import 'features/cheat_sheet/presentation/cheat_sheet_screen.dart';

void main() {
  runApp(
    const ProviderScope(
      child: MahjongCampApp(),
    ),
  );
}

class MahjongCampApp extends StatelessWidget {
  const MahjongCampApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MahjongCamp AR Scan-to-Score',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    ScannerScreen(),
    CheatSheetScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.center_focus_strong),
            activeIcon: Icon(Icons.center_focus_strong, color: AppColors.cyan),
            label: 'AR Scan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book),
            activeIcon: Icon(Icons.menu_book, color: AppColors.cyan),
            label: 'Panduan Ubin',
          ),
        ],
      ),
    );
  }
}
