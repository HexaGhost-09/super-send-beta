import 'package:flutter/material.dart';
import '../widgets/floating_tab_bar.dart';
import '../widgets/glass.dart';
import 'all_shares_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _i = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: AmbientBackground(
        child: Stack(children: [
          Positioned.fill(child: IndexedStack(index: _i, children: [HomeScreen(onSeeAll: () => setState(() => _i = 1)), const AllSharesScreen(), const ProfileScreen()])),
          Positioned(
            left: 20,
            right: 20,
            bottom: MediaQuery.of(context).padding.bottom + 8,
            child: FloatingTabBar(index: _i, onChanged: (v) => setState(() => _i = v)),
          ),
        ]),
      ),
    );
  }
}
