import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _accent = Color(0xFFFF784F);
const _background = Color(0xFF101114);
const _surface = Color(0xFF1B1D22);
const _muted = Color(0xFF9A9CA5);
const _appsChannel = MethodChannel('com.supersend.app/apps');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const SuperSendApp());
}

class SuperSendApp extends StatelessWidget {
  const SuperSendApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Super Send',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _accent,
          brightness: Brightness.dark,
          surface: _surface,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _background,
          surfaceTintColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const MainShell(),
    );
  }
}

enum _Page { home, apps, settings }

class _InstalledApp {
  const _InstalledApp({
    required this.name,
    required this.packageName,
    required this.icon,
  });

  final String name;
  final String packageName;
  final Uint8List? icon;

  factory _InstalledApp.fromMap(Map<dynamic, dynamic> map) {
    return _InstalledApp(
      name: map['name'] as String? ?? 'Unknown app',
      packageName: map['packageName'] as String? ?? '',
      icon: map['icon'] as Uint8List?,
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  _Page _page = _Page.home;
  List<_InstalledApp> _apps = [];
  bool _loadingApps = false;
  String _search = '';
  final Set<String> _selectedApps = {};

  @override
  void initState() {
    super.initState();
    _loadApps();
  }

  Future<void> _loadApps() async {
    setState(() => _loadingApps = true);
    try {
      final result = await _appsChannel.invokeMethod<List<dynamic>>('getInstalledApps');
      final apps = (result ?? [])
          .whereType<Map<dynamic, dynamic>>()
          .map(_InstalledApp.fromMap)
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      if (mounted) setState(() => _apps = apps);
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load apps: ${error.message ?? 'Unknown error'}')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingApps = false);
    }
  }

  List<_InstalledApp> get _filteredApps {
    final query = _search.trim().toLowerCase();
    if (query.isEmpty) return _apps;
    return _apps.where((app) =>
      app.name.toLowerCase().contains(query) ||
      app.packageName.toLowerCase().contains(query)
    ).toList();
  }

  void _openPage(_Page page) {
    Navigator.pop(context);
    setState(() => _page = page);
    if (page == _Page.apps && _apps.isEmpty) _loadApps();
  }

  void _toggleApp(String packageName) {
    setState(() {
      if (!_selectedApps.add(packageName)) _selectedApps.remove(packageName);
    });
  }

  void _showShareNotice() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('App sharing will be available in a future update.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (_page) {
      _Page.home => 'Super Send',
      _Page.apps => 'Apps',
      _Page.settings => 'Settings',
    };

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        titleSpacing: 0,
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: 'Open menu',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (_page == _Page.apps)
            IconButton(
              tooltip: 'Refresh apps',
              onPressed: _loadingApps ? null : _loadApps,
              icon: const Icon(Icons.refresh_rounded),
            ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: _buildDrawer(),
      body: SafeArea(
        top: false,
        child: switch (_page) {
          _Page.home => _buildHome(),
          _Page.apps => _buildApps(),
          _Page.settings => _buildSettings(),
        },
      ),
    );
  }

  Widget _buildDrawer() {
    return NavigationDrawer(
      backgroundColor: _surface,
      indicatorColor: _accent.withValues(alpha: 0.16),
      selectedIndex: _page.index,
      onDestinationSelected: (index) => _openPage(_Page.values[index]),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.person_rounded, color: _accent, size: 28),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your device', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    SizedBox(height: 3),
                    Text('Super Send', style: TextStyle(color: _muted, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(28, 0, 16, 8),
          child: Text('MENU', style: TextStyle(color: _muted, fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded, color: _accent),
          label: Text('Home'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.apps_rounded),
          selectedIcon: Icon(Icons.apps_rounded, color: _accent),
          label: Text('Apps'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings_rounded, color: _accent),
          label: Text('Settings'),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(28, 24, 16, 8),
          child: Text('ABOUT', style: TextStyle(color: _muted, fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(28, 8, 16, 20),
          child: Text('Version 0.0.6', style: TextStyle(color: _muted, fontSize: 12)),
        ),
      ],
    );
  }

  Widget _buildHome() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: const Color(0xFF292B31),
              borderRadius: BorderRadius.circular(28),
            ),
            child: const Icon(Icons.swap_horiz_rounded, size: 46, color: _accent),
          ),
          const SizedBox(height: 24),
          const Text('Ready to share?', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text(
            'Choose files or apps and send them to another device.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, height: 1.5),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => setState(() => _page = _Page.apps),
            icon: const Icon(Icons.apps_rounded),
            label: const Text('Browse installed apps'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _accent,
              side: BorderSide(color: _accent.withValues(alpha: 0.5)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            ),
          ),
          const Spacer(),
          SizedBox(
            width: 68,
            height: 68,
            child: FloatingActionButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                backgroundColor: _surface,
                showDragHandle: true,
                builder: (context) => Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Start a transfer', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 18),
                      _TransferOption(
                        icon: Icons.arrow_upward_rounded,
                        title: 'Share',
                        subtitle: 'Send files to another device',
                        onTap: () {
                          Navigator.pop(context);
                          _showShareNotice();
                        },
                      ),
                      const SizedBox(height: 12),
                      _TransferOption(
                        icon: Icons.arrow_downward_rounded,
                        title: 'Receive',
                        subtitle: 'Receive files from another device',
                        onTap: () {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Receiving will be available in a future update.')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              backgroundColor: _accent,
              foregroundColor: const Color(0xFF171311),
              shape: const CircleBorder(),
              child: const Icon(Icons.add_rounded, size: 32),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApps() {
    final apps = _filteredApps;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: TextField(
            onChanged: (value) => setState(() => _search = value),
            decoration: InputDecoration(
              hintText: 'Search installed apps',
              hintStyle: const TextStyle(color: _muted),
              prefixIcon: const Icon(Icons.search_rounded, color: _muted),
              filled: true,
              fillColor: _surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
          child: Row(
            children: [
              Text('${_apps.length} installed apps', style: const TextStyle(color: _muted, fontSize: 13)),
              const Spacer(),
              if (_selectedApps.isNotEmpty)
                Text('${_selectedApps.length} selected', style: const TextStyle(color: _accent, fontWeight: FontWeight.w600, fontSize: 13)),
            ],
          ),
        ),
        Expanded(
          child: _loadingApps && _apps.isEmpty
              ? const Center(child: CircularProgressIndicator(color: _accent))
              : apps.isEmpty
                  ? Center(
                      child: Text(
                        _apps.isEmpty ? 'No launchable apps found' : 'No apps match your search',
                        style: const TextStyle(color: _muted),
                      ),
                    )
                  : RefreshIndicator(
                      color: _accent,
                      onRefresh: _loadApps,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: apps.length,
                        separatorBuilder: (_, __) => const Divider(height: 1, indent: 72, color: Color(0xFF292B30)),
                        itemBuilder: (context, index) {
                          final app = apps[index];
                          final selected = _selectedApps.contains(app.packageName);
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            leading: _AppIcon(icon: app.icon),
                            title: Text(app.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(app.packageName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 11)),
                            trailing: Checkbox(
                              value: selected,
                              activeColor: _accent,
                              onChanged: (_) => _toggleApp(app.packageName),
                            ),
                            onTap: () => _toggleApp(app.packageName),
                          );
                        },
                      ),
                    ),
        ),
        if (_selectedApps.isNotEmpty)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _showShareNotice,
                  icon: const Icon(Icons.send_rounded),
                  label: Text('Share ${_selectedApps.length} selected'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: const Color(0xFF171311),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSettings() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Preferences', style: TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1)),
        const SizedBox(height: 10),
        const _SettingsTile(
          icon: Icons.palette_outlined,
          title: 'Appearance',
          subtitle: 'Dark theme',
        ),
        const _SettingsTile(
          icon: Icons.info_outline_rounded,
          title: 'App version',
          subtitle: '0.0.6',
        ),
        const _SettingsTile(
          icon: Icons.phone_android_rounded,
          title: 'Device apps',
          subtitle: 'Only apps with a launcher icon are listed',
        ),
      ],
    );
  }
}

class _AppIcon extends StatelessWidget {
  const _AppIcon({required this.icon});
  final Uint8List? icon;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: SizedBox(
        width: 46,
        height: 46,
        child: icon == null
            ? const ColoredBox(color: _surface, child: Icon(Icons.android_rounded, color: _muted))
            : Image.memory(icon!, fit: BoxFit.cover, errorBuilder: (_, __, ___) =>
                const ColoredBox(color: _surface, child: Icon(Icons.android_rounded, color: _muted))),
      ),
    );
  }
}

class _TransferOption extends StatelessWidget {
  const _TransferOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF292B31),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: _accent.withValues(alpha: 0.16),
                child: Icon(icon, color: _accent),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
      leading: Icon(icon, color: _accent),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12)),
    );
  }
}
