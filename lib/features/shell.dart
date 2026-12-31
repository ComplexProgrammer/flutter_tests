import 'package:material_ui/material_ui.dart';
import 'package:flutter_tests/core/l10n.dart';
import 'package:flutter_tests/features/home_screen.dart';
import 'package:flutter_tests/features/settings_screen.dart';
import 'package:flutter_tests/features/stats_screen.dart';

/// Pastki uch boʻlim: fanlar, natijalar, sozlamalar.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _tab == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) setState(() => _tab = 0);
    },
    child: Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [HomeScreen(), StatsScreen(), SettingsScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.subway_outlined),
            selectedIcon: const Icon(Icons.subway_rounded),
            label: context.tr('subjects'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.insights_rounded),
            label: context.tr('stats'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: context.tr('settings'),
          ),
        ],
      ),
    ),
  );
}
