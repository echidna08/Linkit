import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../l10n/app_localizations.dart';
import 'home/home_screen.dart';
import 'all/all_screen.dart';
import 'save_link/save_link_sheet.dart';
import '../widgets/custom_nav_bar.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  int _currentIndex = 0;

  void _showAddLinkSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const SaveLinkSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = S.of(context);
    final navItems = [
      NavBarItem(icon: CupertinoIcons.square_grid_2x2, label: s.folders),
      NavBarItem(icon: CupertinoIcons.plus, label: s.saveLink, isCenter: true),
      NavBarItem(icon: CupertinoIcons.list_bullet, label: s.allTab),
    ];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor, // iOS 시스템 배경색
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          HomeScreen(),
          AllScreen(),
        ],
      ),
      extendBody: true,
      bottomNavigationBar: CustomNavBar(
        currentIndex: _currentIndex,
        items: navItems,
        onTap: (index) {
          setState(() => _currentIndex = index);
        },
        onCenterTap: () => _showAddLinkSheet(context),
      ),
    );
  }
}
