import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'transfer_sheet.dart';

const _accent = Color(0xFFFF784F);
const _background = Color(0xFF101114);
const _surface = Color(0xFF1B1D22);
const _muted = Color(0xFF9A9CA5);
const _channel = MethodChannel('com.supersend.app/platform');
const _appVersion = '0.1.5';
const _repositoryUrl = 'https://github.com/HexaGhost-09/super-send-beta';
const _latestReleaseApi = 'https://api.github.com/repos/HexaGhost-09/super-send-beta/releases/latest';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const SuperSendApp());
}

class SuperSendApp extends StatefulWidget {
  const SuperSendApp({super.key});
  @override
  State<SuperSendApp> createState() => _SuperSendAppState();
}

class _SuperSendAppState extends State<SuperSendApp> {
  ThemeMode _themeMode = ThemeMode.dark;
  Locale _locale = const Locale('en');

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _themeMode = prefs.getString('theme_mode') == 'light' ? ThemeMode.light : ThemeMode.dark;
      final code = prefs.getString('language_code') ?? 'en';
      _locale = Locale(['en', 'zh', 'hi', 'es', 'ar'].contains(code) ? code : 'en');
    });
  }

  Future<void> _setTheme(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', mode == ThemeMode.light ? 'light' : 'dark');
  }

  Future<void> _setLocale(Locale locale) async {
    setState(() => _locale = locale);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', locale.languageCode);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Super Send',
    debugShowCheckedModeBanner: false,
    themeMode: _themeMode,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF5F5F7),
      colorScheme: ColorScheme.fromSeed(seedColor: _accent, brightness: Brightness.light),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF5F5F7), surfaceTintColor: Colors.transparent, foregroundColor: Color(0xFF17181B), elevation: 0),
    ),
    darkTheme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _background,
      colorScheme: ColorScheme.fromSeed(seedColor: _accent, brightness: Brightness.dark, surface: _surface),
      appBarTheme: const AppBarTheme(backgroundColor: _background, surfaceTintColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0),
    ),
    home: MainShell(
      themeMode: _themeMode,
      locale: _locale,
      onThemeChanged: _setTheme,
      onLocaleChanged: _setLocale,
    ),
  );
}

final Map<String, Map<String, String>> _translations = {
  'en': {'Home':'Home','More':'More','Apps':'Apps','Files':'Files','Profile':'Profile','Settings':'Settings','Preferences':'Preferences','Appearance':'Appearance','Language':'Language','Dark':'Dark','Light':'Light','Choose appearance':'Choose appearance','Choose language':'Choose language','About':'About','Version':'Version','Search apps':'Search apps','Browse your files':'Browse your files','Choose folder':'Choose folder','Pick individual files':'Pick individual files','No files added yet':'No files added yet','Local profile':'Local profile'},
  'zh': {'Home':'首页','More':'更多','Apps':'应用','Files':'文件','Profile':'个人资料','Settings':'设置','Preferences':'偏好设置','Appearance':'外观','Language':'语言','Dark':'深色','Light':'浅色','Choose appearance':'选择外观','Choose language':'选择语言','About':'关于','Version':'版本','Search apps':'搜索应用','Browse your files':'浏览文件','Choose folder':'选择文件夹','Pick individual files':'选择文件','No files added yet':'尚未添加文件','Local profile':'本机资料'},
  'hi': {'Home':'होम','More':'और','Apps':'ऐप्स','Files':'फ़ाइलें','Profile':'प्रोफ़ाइल','Settings':'सेटिंग्स','Preferences':'प्राथमिकताएँ','Appearance':'दिखावट','Language':'भाषा','Dark':'डार्क','Light':'लाइट','Choose appearance':'थीम चुनें','Choose language':'भाषा चुनें','About':'जानकारी','Version':'संस्करण','Search apps':'ऐप्स खोजें','Browse your files':'फ़ाइलें ब्राउज़ करें','Choose folder':'फ़ोल्डर चुनें','Pick individual files':'फ़ाइलें चुनें','No files added yet':'अभी कोई फ़ाइल नहीं','Local profile':'स्थानीय प्रोफ़ाइल'},
  'es': {'Home':'Inicio','More':'Más','Apps':'Apps','Files':'Archivos','Profile':'Perfil','Settings':'Ajustes','Preferences':'Preferencias','Appearance':'Apariencia','Language':'Idioma','Dark':'Oscuro','Light':'Claro','Choose appearance':'Elegir apariencia','Choose language':'Elegir idioma','About':'Acerca de','Version':'Versión','Search apps':'Buscar apps','Browse your files':'Explorar archivos','Choose folder':'Elegir carpeta','Pick individual files':'Elegir archivos','No files added yet':'Aún no hay archivos','Local profile':'Perfil local'},
  'ar': {'Home':'الرئيسية','More':'المزيد','Apps':'التطبيقات','Files':'الملفات','Profile':'الملف الشخصي','Settings':'الإعدادات','Preferences':'التفضيلات','Appearance':'المظهر','Language':'اللغة','Dark':'داكن','Light':'فاتح','Choose appearance':'اختر المظهر','Choose language':'اختر اللغة','About':'حول','Version':'الإصدار','Search apps':'البحث عن التطبيقات','Browse your files':'تصفح ملفاتك','Choose folder':'اختر مجلدًا','Pick individual files':'اختر ملفات','No files added yet':'لم تتم إضافة ملفات','Local profile':'الملف المحلي'},
};

class _InstalledApp {
  const _InstalledApp({required this.name, required this.packageName, required this.icon});
  final String name;
  final String packageName;
  final Uint8List? icon;

  factory _InstalledApp.fromMap(Map<dynamic, dynamic> map) => _InstalledApp(
    name: map['name'] as String? ?? 'Unknown app',
    packageName: map['packageName'] as String? ?? '',
    icon: map['icon'] as Uint8List?,
  );
}

class _PickedFile {
  const _PickedFile({required this.name, required this.uri, required this.size, required this.mimeType});
  final String name;
  final String uri;
  final int size;
  final String mimeType;

  factory _PickedFile.fromMap(Map<dynamic, dynamic> map) => _PickedFile(
    name: map['name'] as String? ?? 'File',
    uri: map['uri'] as String? ?? '',
    size: map['size'] as int? ?? 0,
    mimeType: map['mimeType'] as String? ?? 'application/octet-stream',
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.themeMode, required this.locale, required this.onThemeChanged, required this.onLocaleChanged});
  final ThemeMode themeMode;
  final Locale locale;
  final ValueChanged<ThemeMode> onThemeChanged;
  final ValueChanged<Locale> onLocaleChanged;
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  List<_InstalledApp> _apps = [];
  List<_PickedFile> _files = [];
  bool _loadingApps = false;
  bool _pickingFiles = false;
  bool _checkingUpdates = false;
  String _updateStatus = 'Not checked yet';
  String? _latestVersion;
  String? _releaseUrl;
  bool _updateAvailable = false;
  String _deviceName = 'Loading device name…';
  String _search = '';
  final Set<String> _selectedApps = {};
  final Set<String> _selectedFiles = {};

  @override
  void initState() {
    super.initState();
    _loadApps();
    _loadDeviceName();
  }

  Future<void> _loadDeviceName() async {
    try {
      final name = await _channel.invokeMethod<String>('getDeviceName');
      if (mounted && name != null && name.isNotEmpty) setState(() => _deviceName = name);
    } on PlatformException {
      if (mounted) setState(() => _deviceName = 'Super Send device');
    }
  }

  Future<void> _loadApps() async {
    setState(() => _loadingApps = true);
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('getInstalledApps');
      final apps = (result ?? []).whereType<Map<dynamic, dynamic>>().map(_InstalledApp.fromMap).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      if (mounted) setState(() => _apps = apps);
    } on PlatformException catch (error) {
      if (mounted) _notice('Could not load apps: ${error.message ?? 'Unknown error'}');
    } finally {
      if (mounted) setState(() => _loadingApps = false);
    }
  }

  Future<void> _checkForUpdates({bool silent = false}) async {
    if (_checkingUpdates) return;
    setState(() {
      _checkingUpdates = true;
      if (!silent) _updateStatus = 'Checking GitHub…';
    });
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.getUrl(Uri.parse(_latestReleaseApi));
      request.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      request.headers.set(HttpHeaders.userAgentHeader, 'Super-Send/$_appVersion');
      final response = await request.close().timeout(const Duration(seconds: 12));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('GitHub returned HTTP ${response.statusCode}');
      }
      final body = await response.transform(utf8.decoder).join();
      final release = jsonDecode(body) as Map<String, dynamic>;
      final tag = (release['tag_name'] as String? ?? '').replaceFirst(RegExp(r'^v'), '');
      final url = release['html_url'] as String? ?? _repositoryUrl + '/releases/latest';
      final newer = _isNewerVersion(tag, _appVersion);
      if (!mounted) return;
      setState(() {
        _latestVersion = tag.isEmpty ? null : tag;
        _releaseUrl = url;
        _updateAvailable = newer;
        _updateStatus = newer ? 'Version $tag is available' : 'You’re up to date';
      });
      if (newer && !silent) _notice('Super Send $tag is available.');
      if (!newer && !silent) _notice('You’re using the latest version.');
    } catch (_) {
      if (mounted) {
        setState(() => _updateStatus = 'Could not check for updates');
        if (!silent) _notice('Could not reach GitHub. Try again later.');
      }
    } finally {
      client.close(force: true);
      if (mounted) setState(() => _checkingUpdates = false);
    }
  }

  bool _isNewerVersion(String latest, String current) {
    List<int> parts(String value) => value.split('.').map((part) => int.tryParse(part) ?? 0).toList();
    final a = parts(latest), b = parts(current);
    for (var i = 0; i < 3; i++) {
      final left = i < a.length ? a[i] : 0;
      final right = i < b.length ? b[i] : 0;
      if (left != right) return left > right;
    }
    return false;
  }

  Future<void> _openExternal(String url) async {
    try {
      await _channel.invokeMethod<void>('openUrl', {'url': url});
    } on PlatformException {
      _notice('Could not open the link on this device.');
    }
  }

  Future<void> _browseFolder() async {
    setState(() => _pickingFiles = true);
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('browseFolder');
      final files = (result ?? []).whereType<Map<dynamic, dynamic>>().map(_PickedFile.fromMap).toList();
      if (mounted) {
        setState(() {
          _files = files;
          _selectedFiles.clear();
        });
      }
    } on PlatformException catch (error) {
      if (mounted) _notice('Could not access folder: ${error.message ?? 'Unknown error'}');
    } finally {
      if (mounted) setState(() => _pickingFiles = false);
    }
  }

  Future<void> _pickFiles() async {
    setState(() => _pickingFiles = true);
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('pickFiles');
      final picked = (result ?? []).whereType<Map<dynamic, dynamic>>().map(_PickedFile.fromMap).toList();
      if (mounted && picked.isNotEmpty) {
        setState(() {
          for (final file in picked) {
            if (!_files.any((item) => item.uri == file.uri)) _files.add(file);
          }
        });
      }
    } on PlatformException catch (error) {
      if (mounted) _notice('Could not open files: ${error.message ?? 'Unknown error'}');
    } finally {
      if (mounted) setState(() => _pickingFiles = false);
    }
  }

  List<_InstalledApp> get _filteredApps {
    final query = _search.trim().toLowerCase();
    if (query.isEmpty) return _apps;
    return _apps.where((app) => app.name.toLowerCase().contains(query) || app.packageName.toLowerCase().contains(query)).toList();
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggleApp(String packageName) => setState(() {
    if (!_selectedApps.add(packageName)) _selectedApps.remove(packageName);
  });

  void _toggleFile(String uri) => setState(() {
    if (!_selectedFiles.add(uri)) _selectedFiles.remove(uri);
  });

  void _startFileTransfer() {
    final files = _files.where((file) => _selectedFiles.contains(file.uri))
      .map((file) => <String, String>{'name': file.name, 'uri': file.uri}).toList();
    _openTransfer(files);
  }

  Future<void> _startAppTransfer() async {
    final selected = _apps.where((app) => _selectedApps.contains(app.packageName)).toList();
    if (selected.isEmpty) return;
    final files = <Map<String, String>>[];
    for (final app in selected) {
      try {
        final result = await _channel.invokeMethod<List<dynamic>>('getAppApk', {'packageName': app.packageName});
        for (final item in result ?? const []) {
          if (item is Map && item['uri'] is String && item['name'] is String) {
            files.add({'name': item['name'] as String, 'uri': item['uri'] as String});
          }
        }
      } on PlatformException catch (error) {
        if (mounted) _notice('Could not prepare ${app.name}: ${error.message ?? 'Unknown error'}');
      }
    }
    if (!mounted) return;
    if (files.isNotEmpty) {
      setState(() => _selectedApps.clear());
      _openTransfer(files);
    } else {
      _notice('No APK files could be prepared.');
    }
  }

  void _openTransfer(List<Map<String, String>> files) {
    if (files.isEmpty) return;
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor, builder: (_) => TransferSheet(files: files));
  }

  @override
  Widget build(BuildContext context) {
    final titles = [_tr('Home'), _tr('Apps'), _tr('Files'), _tr('More')];
    final Widget page = switch (_tab) {
      0 => _buildHome(),
      1 => _buildApps(),
      2 => _buildFiles(),
      _ => _buildMore(),
    };
    return Scaffold(
      extendBody: true,
      appBar: _tab == 0 ? null : AppBar(
        titleSpacing: 20,
        title: Text(titles[_tab], style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(child: page),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.12)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 24, offset: const Offset(0, 8))],
          ),
          child: Row(children: [
            _navItem(0, Icons.home_outlined, Icons.home_rounded, _tr('Home')),
            _navItem(1, Icons.apps_outlined, Icons.apps_rounded, _tr('Apps')),
            _navItem(2, Icons.folder_outlined, Icons.folder_rounded, _tr('Files')),
            _navItem(3, Icons.more_horiz_rounded, Icons.more_horiz_rounded, _tr('More')),
          ]),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, IconData selectedIcon, String label) {
    final selected = _tab == index;
    return Expanded(child: InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: () => setState(() => _tab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _accent.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(selected ? selectedIcon : icon, size: 23, color: selected ? _accent : Theme.of(context).colorScheme.onSurface),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: Theme.of(context).colorScheme.onSurface)),
        ]),
      ),
    ));
  }

  Widget _buildHome() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = Theme.of(context).colorScheme.surface;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
      children: [
        Row(children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(color: _accent.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.bolt_rounded, color: _accent, size: 26),
          ),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Super Send', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: onSurface, letterSpacing: -0.6)),
            Text('Share nearby. Stay private.', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(color: isDark ? const Color(0xFF202A27) : const Color(0xFFEAF6EF), borderRadius: BorderRadius.circular(20)),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.wifi_tethering_rounded, size: 13, color: Color(0xFF198754)),
              SizedBox(width: 5),
              Text('Ready to share', style: TextStyle(fontSize: 10, color: Color(0xFF198754), fontWeight: FontWeight.w700)),
            ]),
          ),
        ]),
        const SizedBox(height: 22),
        TextField(
          onTap: () => setState(() => _tab = 1),
          readOnly: true,
          decoration: InputDecoration(
            hintText: 'Search apps, files and more',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: const Icon(Icons.tune_rounded, size: 19),
            filled: true,
            fillColor: surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF4DDE8), Color(0xFFE5E4F5), Color(0xFFDCEAF1)]),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Your files, moving freely.', style: TextStyle(color: Color(0xFF21172C), fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
            const SizedBox(height: 5),
            const Text('Fast local sharing. No internet required.', style: TextStyle(color: Color(0xFF51475B), fontSize: 12)),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: _homeActionCard(
                icon: Icons.arrow_upward_rounded, title: 'Send', subtitle: 'Share files',
                background: Colors.white.withValues(alpha: 0.82), foreground: const Color(0xFF21172C),
                onTap: _quickShare,
              )),
              const SizedBox(width: 12),
              Expanded(child: _homeActionCard(
                icon: Icons.arrow_downward_rounded, title: 'Receive', subtitle: 'Get files',
                background: const Color(0xFF21172C), foreground: Colors.white,
                onTap: _openReceive,
              )),
            ]),
          ]),
        ),
        const SizedBox(height: 25),
        Row(children: [
          Text('Quick access', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: onSurface, letterSpacing: -0.5)),
          const Spacer(),
          TextButton(onPressed: () => setState(() => _tab = 1), child: const Text('View apps')),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _quickTile(Icons.apps_rounded, 'Installed apps', '${_apps.length} available', () => setState(() => _tab = 1))),
          const SizedBox(width: 12),
          Expanded(child: _quickTile(Icons.folder_copy_outlined, 'Your files', '${_files.length} selected', () => setState(() => _tab = 2))),
        ]),
        const SizedBox(height: 24),
        Row(children: [
          Text('Your device', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: onSurface, letterSpacing: -0.5)),
          const Spacer(),
          Text('LOCAL ONLY', style: TextStyle(fontSize: 9, letterSpacing: 1.1, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            Container(width: 44, height: 44, decoration: BoxDecoration(color: _accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.phone_android_rounded, color: _accent)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_deviceName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: onSurface, fontSize: 13)),
              Text('This device • Ready for a transfer', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11)),
            ])),
            Icon(Icons.check_circle_rounded, color: const Color(0xFF269B67), size: 20),
          ]),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: isDark ? const Color(0xFF1C2025) : const Color(0xFFF1F0F5), borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            const Icon(Icons.lock_outline_rounded, color: _accent, size: 22),
            const SizedBox(width: 10),
            Expanded(child: Text('Private by design. Your transfers stay on your local network.', style: TextStyle(color: onSurface, fontSize: 11, height: 1.4, fontWeight: FontWeight.w500))),
          ]),
        ),
      ],
    );
  }

  Widget _homeActionCard({required IconData icon, required String title, required String subtitle, required Color background, required Color foreground, required VoidCallback onTap}) =>
    Material(
      color: background,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: foreground, size: 23),
            const SizedBox(height: 15),
            Text(title, style: TextStyle(color: foreground, fontSize: 18, fontWeight: FontWeight.w800)),
            Text(subtitle, style: TextStyle(color: foreground.withValues(alpha: 0.72), fontSize: 11)),
          ]),
        ),
      ),
    );

  Widget _quickTile(IconData icon, String title, String subtitle, VoidCallback onTap) =>
    Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: _accent, size: 25),
            const SizedBox(height: 14),
            Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(color: _muted, fontSize: 10)),
          ]),
        ),
      ),
    );

  Widget _buildMore() => ListView(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
    children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(22)),
        child: Column(children: [
          const CircleAvatar(radius: 30, backgroundColor: Color(0x33FF784F), child: Icon(Icons.phone_android_rounded, color: _accent, size: 30)),
          const SizedBox(height: 12),
          const Text('Local profile', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(_deviceName, style: const TextStyle(color: _muted, fontSize: 12), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          const Text('No account required', style: TextStyle(color: _muted, fontSize: 11)),
        ]),
      ),
      const SizedBox(height: 22),
      Text('Preferences', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1)),
      const SizedBox(height: 10),
      _settingsChoice(Icons.palette_outlined, _tr('Appearance'), widget.themeMode == ThemeMode.dark ? _tr('Dark') : _tr('Light'), () => _chooseTheme(context)),
      _settingsChoice(Icons.language_rounded, _tr('Language'), _languageName(widget.locale.languageCode), () => _chooseLanguage(context)),
      const SizedBox(height: 16),
      Text('About', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1)),
      const SizedBox(height: 10),
      _settingsChoice(Icons.info_outline_rounded, 'Version', _appVersion, () => _checkForUpdates()),
      _settingsChoice(Icons.code_rounded, 'Source code', 'Open GitHub repository', () => _openExternal(_repositoryUrl)),
      _settingsChoice(Icons.bug_report_outlined, 'Report an issue', 'Help improve Super Send', () => _openExternal(_repositoryUrl + '/issues')),
    ],
  );

  Widget _buildTransferActions() => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
      FloatingActionButton.extended(heroTag: 'super-send-receive', onPressed: _openReceive, backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest, foregroundColor: Colors.white, icon: const Icon(Icons.download_rounded), label: const Text('Receive')),
      const SizedBox(height: 12),
      FloatingActionButton.extended(heroTag: 'super-send-share', onPressed: _quickShare, backgroundColor: _accent, foregroundColor: const Color(0xFF171311), icon: const Icon(Icons.send_rounded), label: const Text('Share')),
    ]),
  );

  Future<void> _quickShare() async {
    if (_pickingFiles) return;
    setState(() => _pickingFiles = true);
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('pickFiles');
      final picked = (result ?? []).whereType<Map<dynamic, dynamic>>().map(_PickedFile.fromMap).where((file) => file.uri.isNotEmpty).toList();
      if (!mounted || picked.isEmpty) return;
      _openTransfer(picked.map((file) => <String, String>{'name': file.name, 'uri': file.uri}).toList());
    } on PlatformException catch (error) {
      if (mounted) _notice('Could not open files: ${error.message ?? 'Unknown error'}');
    } finally {
      if (mounted) setState(() => _pickingFiles = false);
    }
  }

  void _openReceive() {
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: Theme.of(context).scaffoldBackgroundColor, builder: (_) => const TransferSheet(files: []));
  }
  Widget _buildProfile() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(22)),
          child: const Column(children: [
            CircleAvatar(radius: 34, backgroundColor: Color(0x33FF784F), child: Icon(Icons.person_rounded, color: _accent, size: 34)),
            SizedBox(height: 14),
            Text('Local profile', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            SizedBox(height: 5),
            Text('Your device profile', style: TextStyle(color: _muted, fontSize: 13)),
          ]),
        ),
        const SizedBox(height: 18),
        _infoTile(Icons.phone_android_rounded, 'Device', _deviceName),
        _infoTile(Icons.cloud_off_rounded, 'Account', 'No account connected'),
      ],
    );
  }

  Widget _buildSettings() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Text(_tr('Preferences'), style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1)),
        const SizedBox(height: 10),
        _settingsChoice(Icons.palette_outlined, _tr('Appearance'), widget.themeMode == ThemeMode.dark ? _tr('Dark') : _tr('Light'), () => _chooseTheme(context)),
        _settingsChoice(Icons.language_rounded, _tr('Language'), _languageName(widget.locale.languageCode), () => _chooseLanguage(context)),
        const SizedBox(height: 22),
        Text(_tr('About'), style: TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1)),
        const SizedBox(height: 10),
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset('assets/branding/app_icon.png', width: 48, height: 48)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Super Send', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text('${_tr('Version')} $_appVersion', style: const TextStyle(color: _muted, fontSize: 12)),
              ])),
              const Icon(Icons.verified_rounded, color: _accent),
            ]),
            const SizedBox(height: 14),
            const Text('A free and open-source app for sharing files between nearby devices.', style: TextStyle(color: _muted, fontSize: 12, height: 1.4)),
            const SizedBox(height: 14),
            _aboutAction(Icons.code_rounded, 'Source code', 'View project on GitHub', () => _openExternal(_repositoryUrl)),
            _aboutAction(Icons.bug_report_outlined, 'Report an issue', 'Help improve Super Send', () => _openExternal('$_repositoryUrl/issues')),
            _aboutAction(Icons.system_update_alt_rounded, 'Check for updates', _updateStatus,
              _checkingUpdates ? null : () => _checkForUpdates(),
              trailing: _checkingUpdates
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: _accent))
                : _updateAvailable ? const Icon(Icons.arrow_circle_up_rounded, color: _accent) : const Icon(Icons.refresh_rounded, color: _muted)),
            if (_updateAvailable && _releaseUrl != null) ...[
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: () => _openExternal(_releaseUrl!),
                icon: const Icon(Icons.download_rounded),
                label: Text('View update ${_latestVersion ?? ''}'),
                style: FilledButton.styleFrom(backgroundColor: _accent, foregroundColor: const Color(0xFF171311)),
              )),
            ],
            const SizedBox(height: 8),
            const Text('Made for simple, private, device-to-device sharing.', style: TextStyle(color: _muted, fontSize: 11)),
          ]),
        ),
      ],
    );
  }

  String _tr(String key) => _translations[widget.locale.languageCode]?[key] ?? _translations['en']![key] ?? key;

  String _languageName(String code) {
    switch (code) {
      case 'zh': return '中文';
      case 'hi': return 'हिन्दी';
      case 'es': return 'Español';
      case 'ar': return 'العربية';
      default: return 'English';
    }
  }

  Widget _settingsChoice(IconData icon, String title, String value, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: _accent),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(value, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    ),
  );

  void _chooseTheme(BuildContext context) {
    showModalBottomSheet<void>(context: context, builder: (sheetContext) => SafeArea(child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(title: Text(_tr('Choose appearance'), style: const TextStyle(fontWeight: FontWeight.w700))),
        RadioListTile<ThemeMode>(value: ThemeMode.dark, groupValue: widget.themeMode, title: Text(_tr('Dark')), onChanged: (v) { if (v != null) { widget.onThemeChanged(v); Navigator.pop(sheetContext); } }),
        RadioListTile<ThemeMode>(value: ThemeMode.light, groupValue: widget.themeMode, title: Text(_tr('Light')), onChanged: (v) { if (v != null) { widget.onThemeChanged(v); Navigator.pop(sheetContext); } }),
      ],
    )));
  }

  void _chooseLanguage(BuildContext context) {
    final languages = [Locale('en'), Locale('zh'), Locale('hi'), Locale('es'), Locale('ar')];
    showModalBottomSheet<void>(context: context, builder: (sheetContext) => SafeArea(child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(title: Text(_tr('Choose language'), style: const TextStyle(fontWeight: FontWeight.w700))),
        ...languages.map((locale) => RadioListTile<String>(
          value: locale.languageCode, groupValue: widget.locale.languageCode,
          title: Text(_languageName(locale.languageCode)),
          onChanged: (value) { if (value != null) { widget.onLocaleChanged(Locale(value)); Navigator.pop(sheetContext); } },
        )),
      ],
    )));
  }

  Widget _aboutAction(IconData icon, String title, String subtitle, VoidCallback? onTap, {Widget? trailing}) => Material(
    color: Colors.transparent,
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      onTap: onTap,
      leading: Icon(icon, color: _accent, size: 21),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      subtitle: Text(subtitle, style: const TextStyle(color: _muted, fontSize: 11)),
      trailing: trailing ?? const Icon(Icons.open_in_new_rounded, color: _muted, size: 17),
    ),
  );

  Widget _infoTile(IconData icon, String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: _surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(icon, color: _accent),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12)),
      ),
    ),
  );

  Widget _buildApps() {
    final apps = _filteredApps;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: TextField(
          onChanged: (value) => setState(() => _search = value),
          decoration: InputDecoration(
            hintText: 'Search apps',
            hintStyle: const TextStyle(color: _muted),
            prefixIcon: const Icon(Icons.search_rounded, color: _muted),
            filled: true, fillColor: Theme.of(context).colorScheme.surfaceContainerHighest, contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
        child: Row(children: [
          Text('${_apps.length} installed apps', style: const TextStyle(color: _muted, fontSize: 13)),
          const Spacer(),
          if (_selectedApps.isNotEmpty) Text('${_selectedApps.length} selected', style: const TextStyle(color: _accent, fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      ),
      Expanded(
        child: _loadingApps && _apps.isEmpty
          ? const Center(child: CircularProgressIndicator(color: _accent))
          : apps.isEmpty
            ? Center(child: Text(_apps.isEmpty ? 'No launchable apps found' : 'No apps match your search', style: const TextStyle(color: _muted)))
            : RefreshIndicator(
                color: _accent,
                onRefresh: _loadApps,
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 16, crossAxisSpacing: 8, childAspectRatio: 0.76),
                  itemCount: apps.length,
                  itemBuilder: (context, index) {
                    final app = apps[index];
                    final selected = _selectedApps.contains(app.packageName);
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _toggleApp(app.packageName),
                      child: Column(children: [
                        Stack(clipBehavior: Clip.none, children: [
                          _AppIcon(icon: app.icon, size: 54),
                          if (selected) Positioned(right: -5, top: -5, child: Container(
                            decoration: const BoxDecoration(color: _accent, shape: BoxShape.circle),
                            padding: const EdgeInsets.all(3),
                            child: const Icon(Icons.check_rounded, color: Color(0xFF171311), size: 13),
                          )),
                        ]),
                        const SizedBox(height: 8),
                        Text(app.name, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, height: 1.2, color: selected ? _accent : Colors.white, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
                      ]),
                    );
                  },
                ),
              ),
      ),
      if (_selectedApps.isNotEmpty) _bottomAction('Share ${_selectedApps.length} apps', _startAppTransfer),
    ]);
  }

  Widget _buildFiles() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(20)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.folder_open_rounded, color: _accent, size: 25),
              SizedBox(width: 10),
              Text('Browse your files', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ]),
            const SizedBox(height: 7),
            const Text('Choose a folder to browse its files inside Super Send. You can also pick individual files.', style: TextStyle(color: _muted, fontSize: 12, height: 1.4)),
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: _pickingFiles ? null : _browseFolder,
              icon: _pickingFiles ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.folder_open_rounded),
              label: Text(_pickingFiles ? 'Opening…' : 'Choose folder'),
              style: FilledButton.styleFrom(backgroundColor: _accent, foregroundColor: const Color(0xFF171311), padding: const EdgeInsets.symmetric(vertical: 13)),
            )),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(
              onPressed: _pickingFiles ? null : _pickFiles,
              icon: const Icon(Icons.file_open_rounded),
              label: const Text('Pick individual files'),
            )),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
        child: Row(children: [
          const Text('Files in folder / selected', style: TextStyle(fontWeight: FontWeight.w700)),
          const Spacer(),
          Text('${_files.length} items', style: const TextStyle(color: _muted, fontSize: 12)),
        ]),
      ),
      Expanded(child: _files.isEmpty
        ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.insert_drive_file_outlined, color: _muted, size: 42),
            SizedBox(height: 12),
            Text('No files added yet', style: TextStyle(color: _muted)),
          ]))
        : ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: _files.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFF292B30), indent: 58),
            itemBuilder: (context, index) {
              final file = _files[index];
              final selected = _selectedFiles.contains(file.uri);
              return ListTile(
                onTap: () => _toggleFile(file.uri),
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(12)),
                  child: Icon(_fileIcon(file.mimeType, file.name), color: _accent)),
                title: Text(file.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                subtitle: Text(_formatSize(file.size), style: const TextStyle(color: _muted, fontSize: 11)),
                trailing: Checkbox(value: selected, activeColor: _accent, onChanged: (_) => _toggleFile(file.uri)),
              );
            },
          )),
      if (_selectedFiles.isNotEmpty) _bottomAction('Send ${_selectedFiles.length} files', _startFileTransfer),
    ]);
  }

  Widget _bottomAction(String label, VoidCallback onPressed) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: SizedBox(width: double.infinity, child: FilledButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.send_rounded),
        label: Text(label),
        style: FilledButton.styleFrom(backgroundColor: _accent, foregroundColor: const Color(0xFF171311), padding: const EdgeInsets.symmetric(vertical: 15)),
      )),
    ),
  );

  IconData _fileIcon(String mime, String name) {
    if (mime.startsWith('image/')) return Icons.image_rounded;
    if (mime.startsWith('video/')) return Icons.video_file_rounded;
    if (mime.startsWith('audio/')) return Icons.audio_file_rounded;
    if (name.toLowerCase().endsWith('.pdf')) return Icons.picture_as_pdf_rounded;
    return Icons.insert_drive_file_rounded;
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return 'Size unavailable';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

class _AppIcon extends StatelessWidget {
  const _AppIcon({required this.icon, this.size = 54});
  final Uint8List? icon;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(15),
    child: SizedBox(width: size, height: size, child: icon == null
      ? ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHighest, child: const Icon(Icons.android_rounded, color: _muted))
      : Image.memory(icon!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHighest, child: const Icon(Icons.android_rounded, color: _muted)))),
  );
}
