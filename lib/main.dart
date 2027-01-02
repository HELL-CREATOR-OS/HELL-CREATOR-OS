import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:url_launcher/url_launcher.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';

import 'account_security.dart';
import 'actions_studio.dart';
import 'app_data.dart';
import 'chat_tts_live_engine.dart';
import 'deck_and_community.dart';
import 'live_connectors.dart';
import 'live_overlays_studio.dart';
import 'music_and_social.dart';
import 'platform_logos.dart';
import 'studio_screens.dart';
import 'user_profile_screen.dart';
class HellImmersiveController {
  static final ValueNotifier<bool> isFullScreen = ValueNotifier<bool>(false);
}

bool get isDesktopPlatform =>
    !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  WakelockPlus.enable();
  LocalObsServer.start();

  if (isDesktopPlatform) {
    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      size: Size(1340, 840),
      minimumSize: Size(960, 660),
      center: true,
      backgroundColor: Color(0xFF04091A),
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.hidden,
      windowButtonVisibility: false,
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  runApp(const HellCreatorOsApp());
}

class HellCreatorOsApp extends StatefulWidget {
  const HellCreatorOsApp({super.key});
  @override
  State<HellCreatorOsApp> createState() => _HellCreatorOsAppState();
}

class _HellCreatorOsAppState extends State<HellCreatorOsApp> {
  String _themeMode = 'azul_oficial';
  void _changeTheme(String mode) => setState(() => _themeMode = mode);

  ThemeData _buildTheme() {
    final elevatedBtnStyle = ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF1E78FF),
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.white12,
        disabledForegroundColor: Colors.white54,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
    final outlinedBtnStyle = OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: BorderSide(color: const Color(0xFF38BDF8).withOpacity(0.45)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    if (_themeMode == 'claro') {
      return ThemeData.light().copyWith(
        primaryColor: const Color(0xFF1E78FF),
        elevatedButtonTheme: elevatedBtnStyle,
        outlinedButtonTheme: outlinedBtnStyle,
      );
    }

    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF04091A),
      cardColor: const Color(0xFF0A1535),
      primaryColor: const Color(0xFF38BDF8),
      dividerColor: const Color(0xFF182A5A),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF04091A),
        elevation: 0,
      ),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF38BDF8),
        secondary: Color(0xFF1E78FF),
        surface: Color(0xFF0A1535),
      ),
      elevatedButtonTheme: elevatedBtnStyle,
      outlinedButtonTheme: outlinedBtnStyle,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HELL CREATOR',
      locale: const Locale('pt', 'PT'),
      supportedLocales: const [
        Locale('pt', 'PT'),
        Locale('en', 'US'),
        Locale('es', 'ES'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home:
          SplashScreen(currentTheme: _themeMode, onThemeChanged: _changeTheme),
    );
  }
}

class SplashScreen extends StatefulWidget {
  final String currentTheme;
  final Function(String) onThemeChanged;
  const SplashScreen(
      {super.key, required this.currentTheme, required this.onThemeChanged});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700))
      ..forward();
    Timer(const Duration(milliseconds: 1200), _goNext);
  }

  Future<void> _goNext() async {
    if (!mounted) return;
    final savedUser = await UserAccountManager.getSavedUser();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => AuthGateScreen(
          initialUser: savedUser,
          currentTheme: widget.currentTheme,
          onThemeChanged: widget.onThemeChanged,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _logoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.15),
            radius: 1.15,
            colors: [
              Color(0xFF0E2154),
              Color(0xFF050B1F),
              Color(0xFF020510),
            ],
          ),
        ),
        child: Center(
          child: ScaleTransition(
            scale: CurvedAnimation(
                parent: _logoController, curve: Curves.easeOutCubic),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: const Color(0xFF38BDF8).withOpacity(0.65),
                        width: 2.2),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1E78FF).withOpacity(0.45),
                        blurRadius: 28,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'icon.png',
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                          Icons.bolt_rounded,
                          size: 74,
                          color: Color(0xFF38BDF8)),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'HELL',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 6,
                    color: Colors.white,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'C R E A T O R',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4.5,
                    color: Color(0xFF38BDF8),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthGateScreen extends StatefulWidget {
  final Map<String, dynamic>? initialUser;
  final String currentTheme;
  final Function(String) onThemeChanged;

  const AuthGateScreen(
      {super.key,
      required this.initialUser,
      required this.currentTheme,
      required this.onThemeChanged});

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  Map<String, dynamic>? _user;
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    _user = widget.initialUser;
    final methods = _user?['securityMethods'];
    if (_user != null &&
        (methods == null || (methods is List && methods.isEmpty))) {
      _unlocked = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return AuthScreen(
        onAuthenticated: (u) => setState(() {
          _user = u;
          _unlocked = true;
        }),
      );
    }

    if (!_unlocked) {
      return AppLockScreen(
        user: _user!,
        onUnlocked: () => setState(() => _unlocked = true),
        onLogout: () async {
          await UserAccountManager.logout();
          setState(() {
            _user = null;
            _unlocked = false;
          });
        },
      );
    }

    return MainShell(
      user: _user!,
      onUserUpdated: (updated) => setState(() => _user = updated),
      onLogout: () async {
        await UserAccountManager.logout();
        setState(() {
          _user = null;
          _unlocked = false;
        });
      },
      currentTheme: widget.currentTheme,
      onThemeChanged: widget.onThemeChanged,
    );
  }
}
class MainShell extends StatefulWidget {
  final Map<String, dynamic> user;
  final Function(Map<String, dynamic>) onUserUpdated;
  final VoidCallback onLogout;
  final String currentTheme;
  final Function(String) onThemeChanged;

  const MainShell({
    super.key,
    required this.user,
    required this.onUserUpdated,
    required this.onLogout,
    required this.currentTheme,
    required this.onThemeChanged,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final GlobalKey<ScaffoldState> _mobileScaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;
  late IO.Socket socket;
  final Map<String, LivePlatformConnector> _platformConnectors =
      <String, LivePlatformConnector>{};
  static const String _currentAppVersion = '1.0.2';

  final FlutterTts flutterTts = FlutterTts();
  final AudioPlayer sfxAudioPlayer = AudioPlayer();
  final AudioPlayer bgMusicPlayer = AudioPlayer();
  final AudioRecorder _voiceRecorder = AudioRecorder();
  final HellChatTtsController _globalChatTts = HellChatTtsController();
  String _engineHost = '127.0.0.1';
  final int _enginePort = 3000;

  final TextEditingController _channelCtrl = TextEditingController();
  final Map<String, bool> _activePlatforms = <String, bool>{
    'tiktok': false,
    'twitch': false,
    'youtube': false,
    'kick': false,
  };
    String _selectedEncoder = '';

  bool _isMuted = false;
  bool _isSidebarCollapsed = false;
  String _activeProfileName = 'Gaming Noturno';
  Map<String, dynamic> _savedLiveProfiles = <String, dynamic>{};
  bool _isLiveAssistActive = false;
  bool _isAssistCardExpanded = false;
    String? _expandedPlatformCapsules;
  final Map<String, Map<String, bool>> _perPlatformModules = {
    'tiktok': {'chat': true, 'tts': true, 'gifts': true, 'alerts': true},
    'twitch': {'chat': true, 'tts': true, 'gifts': true, 'alerts': true},
    'youtube': {'chat': true, 'tts': true, 'gifts': true, 'alerts': true},
    'kick': {'chat': true, 'tts': true, 'gifts': true, 'alerts': true},
  };

  DateTime? _lastBackPressAt;

  final Map<String, bool> _assistModules = <String, bool>{
    'chat': true,
    'gifts': true,
    'tts': true,
    'donations': true,
    'goals': true,
    'overlays': true,
  };

  Future<void> _loadLiveProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('hell_live_profiles_v1');
    if (raw != null && raw.isNotEmpty) {
      try {
        _savedLiveProfiles = Map<String, dynamic>.from(jsonDecode(raw));
      } catch (_) {}
    }
    _activeProfileName =
        prefs.getString('hell_active_profile_name') ?? 'Gaming Noturno';
    if (mounted) setState(() {});
  }

  Future<void> _saveCurrentAsProfile(String profileName) async {
    final clean = profileName.trim();
    if (clean.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    _savedLiveProfiles[clean] = <String, dynamic>{
      'encoder': _selectedEncoder,
      'handles': Map<String, String>.from(_platformHandles),
      'radar': _radarMonitoredPlatforms.toList(),
      'muted': _isMuted,
      'allGifts': _allGiftsEnabled,
      'savedAt': DateTime.now().toIso8601String(),
    };
    _activeProfileName = clean;
    await prefs.setString(
        'hell_live_profiles_v1', jsonEncode(_savedLiveProfiles));
    await prefs.setString('hell_active_profile_name', clean);
    if (mounted) setState(() {});
    _showSnack('Perfil "$clean" guardado com todas as configurações!');
  }

  Future<void> _applySavedProfile(String profileName) async {
    final prefs = await SharedPreferences.getInstance();
    _activeProfileName = profileName;
    await prefs.setString('hell_active_profile_name', profileName);
    final data = _savedLiveProfiles[profileName];
    if (data is Map) {
      setState(() {
        _selectedEncoder = (data['encoder'] ?? _selectedEncoder).toString();
        final h = data['handles'];
        if (h is Map) {
          _platformHandles
            ..clear()
            ..addAll(h.map((k, v) => MapEntry(k.toString(), v.toString())));
        }
        final r = data['radar'];
        if (r is List) {
          _radarMonitoredPlatforms
            ..clear()
            ..addAll(r.map((e) => e.toString()));
        }
        if (data['muted'] is bool) _isMuted = data['muted'] as bool;
        if (data['allGifts'] is bool) {
          _allGiftsEnabled = data['allGifts'] as bool;
        }
      });
    } else {
      if (mounted) setState(() {});
    }
    _showSnack('Perfil "$profileName" carregado!');
  }

  Future<void> _promptNewProfileDialog() async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A1535),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: const Color(0xFF38BDF8).withOpacity(0.55)),
        ),
        title: const Text('Guardar Novo Perfil de Live',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nome do Perfil (ex: Torneio FPS, Just Chatting)',
            isDense: true,
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              final name = ctrl.text.trim();
              Navigator.pop(ctx);
              if (name.isNotEmpty) _saveCurrentAsProfile(name);
            },
            child: const Text('Guardar Perfil'),
          ),
        ],
      ),
    );
  }

  bool _allGiftsEnabled = true;
  late String _syncCode;
  bool _isSecondScreenPaired = false;

  final List<Map<String, dynamic>> _alertsList = <Map<String, dynamic>>[
    {
      'id': 'a1',
      'trigger': 'follow',
      'name': 'Novo Seguidor',
      'enabled': true,
      'ttsThank': true,
      'customVoicePath': null,
      'media': DefaultMediaLibrary.builtInGifsAndPngs[0]['url']!,
      'sound': ''
    },
    {
      'id': 'a2',
      'trigger': 'like500',
      'name': 'Meta de Gostos da Live',
      'enabled': true,
      'ttsThank': true,
      'customVoicePath': null,
      'media': DefaultMediaLibrary.builtInGifsAndPngs[1]['url']!,
      'sound': ''
    },
    {
      'id': 'a3',
      'trigger': 'sub',
      'name': 'Novo Subscritor',
      'enabled': true,
      'ttsThank': true,
      'customVoicePath': null,
      'media': DefaultMediaLibrary.builtInGifsAndPngs[2]['url']!,
      'sound': ''
    },
    {
      'id': 'a4',
      'trigger': 'share',
      'name': 'Partilha da Live',
      'enabled': true,
      'ttsThank': true,
      'customVoicePath': null,
      'media': DefaultMediaLibrary.builtInGifsAndPngs[3]['url']!,
      'sound': ''
    },
  ];

  final List<Map<String, dynamic>> _goalsList = <Map<String, dynamic>>[
    {
      'id': 'm1',
      'title': 'Meta de Gostos da Live',
      'target': 5000,
      'current': 0,
      'overlayType': 'tiktok_heart'
    },
    {
      'id': 'm2',
      'title': 'Novos Seguidores Hoje',
      'target': 100,
      'current': 0,
      'overlayType': 'tikfinity_neon'
    },
  ];

  final List<Map<String, String>> _chatFeed = <Map<String, String>>[];
  final List<Map<String, dynamic>> _liveAlertsFeed = <Map<String, dynamic>>[];
  List<Map<String, String>> _sounds = <Map<String, String>>[];
  final Map<String, String> _platformHandles = <String, String>{};
  final Set<String> _radarMonitoredPlatforms = <String>{};
  Timer? _liveRadarTimer;

  @override
  void initState() {
    super.initState();
    _syncCode = 'HELL-${100000 + Random().nextInt(900000)}';
    _sounds = List<Map<String, String>>.from(DefaultMediaLibrary.builtInSounds);
    MusicDeckController.sharedPlayer = bgMusicPlayer;
    _loadSettings();
    _globalChatTts.init();
    SharedPreferences.getInstance().then((p) {
      final savedHost = p.getString('hell_engine_host');
      if (savedHost != null && savedHost.isNotEmpty && mounted) {
        setState(() => _engineHost = savedHost);
      }
    });
    _initConnectors();
    _checkRemoteAppUpdates();
  }

  @override
  void dispose() {
    _liveRadarTimer?.cancel();
    _channelCtrl.dispose();
    super.dispose();
  }

  bool _isRemoteVersionNewer(String remote, String local) {
    final rParts = remote.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final lParts = local.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final maxLen = max(rParts.length, lParts.length);
    for (int i = 0; i < maxLen; i++) {
      final r = i < rParts.length ? rParts[i] : 0;
      final l = i < lParts.length ? lParts[i] : 0;
      if (r > l) return true;
      if (r < l) return false;
    }
    return false;
  }

  Future<void> _openOfficialDiscordDirect() async {
    final rawCfg = (LivePlatformConnector.remoteConfig['discordInviteUrl'] ??
            LivePlatformConnector.remoteConfig['discord'] ??
            '')
        .toString()
        .trim();
    String inviteCode = '6CWwtf98EF';
    if (rawCfg.isNotEmpty) {
      final parts = rawCfg.split('/').where((s) => s.trim().isNotEmpty).toList();
      if (parts.isNotEmpty) {
        inviteCode = parts.last.trim();
      }
    }

    final discordHost = ['discord.', 'com'].join();
    final nativeUri = Uri.parse('discord://$discordHost/invite/$inviteCode');
    final webUri = Uri.https('discord.gg', '/$inviteCode');

    try {
      final launchedNative = await launchUrl(
        nativeUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launchedNative) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _checkRemoteAppUpdates() async {
    final cfg = await LivePlatformConnector.fetchRemoteConfig();
    if (!mounted || cfg.isEmpty) return;
    final latest = (cfg['latestVersion'] ?? '').toString().trim();
    final notes = (cfg['releaseNotes'] ?? '').toString();
    final url = (cfg['downloadUrl'] ?? '').toString().trim();
    if (latest.isNotEmpty &&
        _isRemoteVersionNewer(latest, _currentAppVersion) &&
        url.isNotEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF0A1535),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF38BDF8)),
          ),
          title: Text('Atualização Disponível (v$latest)',
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
          content: Text(
              'Uma nova versão oficial do HELL CREATOR está pronta.\n\n$notes',
              style: const TextStyle(fontSize: 12.5, color: Colors.white70)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Depois')),
            ElevatedButton.icon(
              icon: const Icon(Icons.download_rounded, size: 16),
              onPressed: () {
                Navigator.pop(ctx);
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
              },
              label: const Text('Descarregar e Instalar'),
            ),
          ],
        ),
      );
    }
  }
  LivePlatformConnector _getConnector(String platId) {
    return _platformConnectors.putIfAbsent(
      platId,
      () => LivePlatformConnector(
        onStatusChanged: (connected, statusMsg) {
          if (!mounted) return;
          setState(() => _activePlatforms[platId] = connected);
          _showSnack(statusMsg);
        },
        onLiveEvent: (event) {
          if (!mounted) return;
          final plat = (event['platform'] ?? platId).toString();
          final type = (event['type'] ?? 'chat').toString();
          final user = (event['user'] ?? 'Espectador').toString();
          final msg = (event['message'] ?? '').toString();
          final giftName = (event['giftName'] ?? '').toString();
          final isGift = type == 'gift';

          final chatMsg = HellLiveChatMessage(
            id: 'dir_${DateTime.now().microsecondsSinceEpoch}',
            platform: plat,
            sender: user,
            text: msg,
            badge: isGift ? 'GIFT' : (type == 'follow' ? 'FOLLOW' : ''),
            isGiftOrDonation: isGift,
            giftInfo: giftName,
            timestamp: DateTime.now(),
          );
          if (!_isMuted) {
            _globalChatTts.ingestIncomingMessage(chatMsg);
          }
          setState(() {
            _chatFeed.insert(
                0, {'platform': plat, 'user': user, 'msg': msg, 'type': type});
            if (_chatFeed.length > 100) _chatFeed.removeLast();
            if (isGift || type == 'follow' || type == 'sub') {
              _liveAlertsFeed.insert(0, {
                'platform': plat,
                'user': user,
                'type': type,
                'detail': isGift
                    ? 'enviou $giftName $msg'.trim()
                    : (type == 'sub'
                        ? 'inscreveu-se no canal'
                        : 'seguiu o canal'),
                'tts': !_isMuted,
              });
              if (_liveAlertsFeed.length > 40) _liveAlertsFeed.removeLast();
            }
            LocalObsServer.liveChatFeed.add({
              'platform': plat,
              'user': user,
              'message': msg,
              'type': type,
            });
            if (LocalObsServer.liveChatFeed.length > 60) {
              LocalObsServer.liveChatFeed.removeAt(0);
            }
          });
          if (isGift) {
            LocalObsServer.pushAlert(user, '$giftName $msg'.trim(), '');
          }
        },
      ),
    );
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
        setState(() {
      _channelCtrl.text = prefs.getString('channel_user') ?? '';
      _selectedEncoder = prefs.getString('hell_selected_encoder') ?? '';
    });
  }

  Future<void> _speakRealVoice(String text) async {
    if (_isMuted || text.trim().isEmpty) return;
    await HellChatTtsController.speakGlobal(text);
  }

  void _initConnectors() {
    final serverUri =
        Uri(scheme: 'http', host: _engineHost, port: _enginePort).toString();
    socket = IO.io(
      serverUri,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );

    socket.onConnect((_) {
      final room = _channelCtrl.text.trim().isEmpty
          ? 'default'
          : _channelCtrl.text.trim();
      socket.emit('join_room', room);
      _platformHandles.forEach((plat, handle) {
        if (handle.trim().isNotEmpty) {
          socket.emit(
              'connect_platform', {'platform': plat, 'username': handle.trim()});
        }
      });
    });

    socket.on('live_event', (data) {
      if (!mounted || data is! Map) return;
      final plat = (data['platform'] ?? 'tiktok').toString();
      final type = (data['type'] ?? 'chat').toString();
      final user = (data['user'] ?? 'Espectador').toString();
      final msg = (data['message'] ?? '').toString();
      final giftName = (data['giftName'] ?? '').toString();
      final isGift = type == 'gift' || plat == 'donation';

      final chatMsg = HellLiveChatMessage(
        id: 'srv_${DateTime.now().microsecondsSinceEpoch}',
        platform: plat,
        sender: user,
        text: msg,
        badge: isGift
            ? 'GIFT'
            : (type == 'sub' ? 'SUB' : (type == 'follow' ? 'FOLLOW' : '')),
        isGiftOrDonation: isGift,
        giftInfo: giftName.isNotEmpty
            ? giftName
            : (plat == 'donation' ? 'Doação' : ''),
        timestamp: DateTime.now(),
      );

      if (!_isMuted) _globalChatTts.ingestIncomingMessage(chatMsg);
      setState(() {
        _chatFeed.insert(
            0, {'platform': plat, 'user': user, 'msg': msg, 'type': type});
        if (_chatFeed.length > 100) _chatFeed.removeLast();
        if (isGift || type == 'follow' || type == 'sub') {
          _liveAlertsFeed.insert(0, {
            'platform': plat,
            'user': user,
            'type': type,
            'detail': isGift
                ? 'enviou $giftName $msg'.trim()
                : (type == 'sub'
                    ? 'inscreveu-se no canal'
                    : 'seguiu o canal'),
            'tts': !_isMuted,
          });
          if (_liveAlertsFeed.length > 40) _liveAlertsFeed.removeLast();
        }
        LocalObsServer.liveChatFeed.add({
          'platform': plat,
          'user': user,
          'message': msg,
          'type': type,
        });
        if (LocalObsServer.liveChatFeed.length > 60) {
          LocalObsServer.liveChatFeed.removeAt(0);
        }
      });
      if (isGift) LocalObsServer.pushAlert(user, '$giftName $msg'.trim(), '');
    });

    LocalObsServer.onRemoteDeckCommand = (cmd, val) async {
      if (cmd == 'toggle_mute') await _toggleMuteState();
      if (cmd == 'music_toggle') await MusicDeckController.togglePlayPause();
      if (cmd == 'music_next') await MusicDeckController.nextTrack();
      if (cmd == 'music_prev') await MusicDeckController.previousTrack();
      if (cmd == 'tts_skip') await _globalChatTts.skipCurrentSpeech();
      if (cmd == 'tts_stop') await _globalChatTts.stopAndClearQueue();
    };
  }

  Future<void> _toggleMuteState() async {
    setState(() => _isMuted = !_isMuted);
    if (_isMuted) {
      await sfxAudioPlayer.stop();
      await bgMusicPlayer.pause();
      await flutterTts.stop();
      _showSnack('Sons e alertas silenciados.');
    } else {
      _showSnack('Sons e alertas ativos.');
    }
  }

  void _showSnack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _ensureLiveRadarRunning() {
    _liveRadarTimer ??= Timer.periodic(const Duration(seconds: 18), (_) async {
      for (final pid in _radarMonitoredPlatforms.toList()) {
        final handle = (_platformHandles[pid] ?? '').trim();
        if (handle.isNotEmpty) {
          await _verifyPlatformRealLiveStatus(pid, handle, silent: true);
        }
      }
    });
  }

  Future<bool> _checkRealLiveEndpoint(
      String platformId, String rawHandle) async {
    final clean = rawHandle.replaceAll('@', '').trim();
    if (clean.isEmpty) return false;
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 6);
      Uri uri;
      if (platformId == 'tiktok') {
        final h = ['www.', 'tiktok.', 'com'].join();
        uri = Uri.https(h, '/@$clean/live');
      } else if (platformId == 'twitch') {
        final h = ['decapi.', 'me'].join();
        uri = Uri.https(h, '/twitch/uptime/$clean');
      } else if (platformId == 'kick') {
        final h = ['kick.', 'com'].join();
        uri = Uri.https(h, '/api/v2/channels/$clean');
      } else {
        final h = ['www.', 'youtube.', 'com'].join();
        uri = Uri.https(h, '/@$clean/live');
      }
      final req = await client.getUrl(uri);
      req.headers.set('User-Agent',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36');
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      client.close();

      if (platformId == 'twitch') {
        final low = body.toLowerCase();
        return res.statusCode == 200 &&
            !low.contains('offline') &&
            !low.contains('error') &&
            low.trim().isNotEmpty;
      } else if (platformId == 'kick') {
        return res.statusCode == 200 && body.contains('"livestream":{');
      } else if (platformId == 'tiktok') {
        return res.statusCode == 200 &&
            (body.contains('"status":2') || body.contains('"roomId":"'));
      } else {
        return res.statusCode == 200 && body.contains('"isLiveNow":true');
      }
    } catch (_) {
      return false;
    }
  }

  Future<void> _verifyPlatformRealLiveStatus(String platformId, String handle,
      {bool silent = false}) async {
    final isActuallyLive = await _checkRealLiveEndpoint(platformId, handle);
    if (!mounted) return;
    final wasLive = _activePlatforms[platformId] == true;
    setState(() => _activePlatforms[platformId] = isActuallyLive);
    if (isActuallyLive && !wasLive) {
      await _getConnector(platformId).connect(platformId, handle);
      _showSnack('$platformId (@$handle) entrou AO VIVO!');
    } else if (!isActuallyLive && wasLive) {
      await _getConnector(platformId).disconnect();
      _showSnack('$platformId (@$handle) terminou a live.');
    } else if (!silent && !isActuallyLive) {
      _showSnack(
          'Radar ativo para $platformId (@$handle) — ficará ONLINE ao iniciar live.');
    }
  }

    void _openPlatformSetupDialog(
      String platformId, String platformName) async {
    final isTiktok = platformId == 'tiktok';
    final prefs = await SharedPreferences.getInstance();
    final savedHandle = _platformHandles[platformId] ??
        prefs.getString('hell_platform_handle_$platformId') ??
        '';
    _platformHandles[platformId] = savedHandle;
    final individualCtrl = TextEditingController(text: savedHandle);

    final platformFeatures = <Map<String, dynamic>>[
      {'key': 'chat', 'label': 'Chat ao Vivo', 'icon': Icons.chat_bubble_outline_rounded},
      {'key': 'tts', 'label': 'Voz TTS (Ler Chat & Alertas)', 'icon': Icons.record_voice_over_rounded},
      if (platformId == 'tiktok') ...[
        {'key': 'gifts', 'label': 'Presentes (Gifts TikTok)', 'icon': Icons.redeem_rounded},
        {'key': 'follows', 'label': 'Novos Seguidores', 'icon': Icons.person_add_alt_1_rounded},
        {'key': 'likes', 'label': 'Likes / Gostos & Partilhas', 'icon': Icons.favorite_rounded},
      ] else if (platformId == 'twitch') ...[
        {'key': 'gifts', 'label': 'Bits & Cheering', 'icon': Icons.diamond_rounded},
        {'key': 'subs', 'label': 'Subscrições & Gift Subs', 'icon': Icons.star_rounded},
        {'key': 'follows', 'label': 'Seguidores & Raids', 'icon': Icons.person_add_alt_1_rounded},
      ] else if (platformId == 'youtube') ...[
        {'key': 'gifts', 'label': 'Super Chats & Super Stickers', 'icon': Icons.attach_money_rounded},
        {'key': 'subs', 'label': 'Membros & Subscritores', 'icon': Icons.star_rounded},
      ] else ...[
        {'key': 'gifts', 'label': 'Kicks & Tips', 'icon': Icons.bolt_rounded},
        {'key': 'subs', 'label': 'Subscrições & Gifted Subs', 'icon': Icons.star_rounded},
        {'key': 'follows', 'label': 'Novos Seguidores', 'icon': Icons.person_add_alt_1_rounded},
      ],
      {'key': 'alerts', 'label': 'Alertas & Donations na Live', 'icon': Icons.volunteer_activism_rounded},
    ];

    _perPlatformModules.putIfAbsent(
        platformId, () => {'chat': true, 'tts': true, 'gifts': true, 'alerts': true});
    for (final f in platformFeatures) {
      final k = f['key'] as String;
      _perPlatformModules[platformId]!.putIfAbsent(k, () => true);
    }

        if (!mounted) return;
    bool showPlatformAlerts = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF0A1535),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                  color: const Color(0xFF38BDF8).withOpacity(0.55),
                  width: 1.5)),
          title: Row(
            children: [
              PlatformBrandLogo(platform: platformId, size: 24),
              const SizedBox(width: 10),
              Expanded(
                  child: Text('Ligação $platformName',
                      style: const TextStyle(fontWeight: FontWeight.w900))),
            ],
          ),
          content: SizedBox(
            width: 390,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: individualCtrl,
                    decoration: InputDecoration(
                      labelText: 'Utilizador / Canal ($platformName)',
                      prefixIcon: const Icon(Icons.alternate_email),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _activePlatforms[platformId] == true
                        ? 'Estado: AO VIVO DETETADO'
                        : _radarMonitoredPlatforms.contains(platformId)
                            ? 'Estado: Radar Ativo (Aguardar live...)'
                            : 'Estado: Desligado',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _activePlatforms[platformId] == true
                            ? const Color(0xFF10B981)
                            : Colors.amberAccent),
                  ),
                  if (!isTiktok) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: _selectedEncoder.isEmpty ? null : _selectedEncoder,
                      hint: const Text('Escolher software...'),
                      dropdownColor: const Color(0xFF0A1535),
                      decoration: const InputDecoration(
                          labelText: 'Software de Transmissão',
                          isDense: true,
                          border: OutlineInputBorder()),
                      items: const <DropdownMenuItem<String>>[
                        DropdownMenuItem(
                            value: 'OBS Studio', child: Text('OBS Studio')),
                        DropdownMenuItem(
                            value: 'Streamlabs Desktop',
                            child: Text('Streamlabs Desktop')),
                        DropdownMenuItem(
                            value: 'TikTok LIVE Studio',
                            child: Text('TikTok LIVE Studio')),
                        DropdownMenuItem(
                            value: 'PRISM Live Studio',
                            child: Text('PRISM Live Studio')),
                        DropdownMenuItem(
                            value: 'XSplit / vMix',
                            child: Text('XSplit / vMix')),
                        DropdownMenuItem(
                            value: 'Facebook Live / Gaming',
                            child: Text('Facebook Live / Gaming')),
                        DropdownMenuItem(
                            value: 'App Mobile (Live Direta sem PC)',
                            child: Text('App Mobile (Live Direta sem PC)')),
                      ],
                      onChanged: (v) =>
                          setDialogState(() => _selectedEncoder = v ?? ''),
                    ),
                  ],
                  const Divider(height: 18, color: Colors.white12),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setDialogState(
                        () => showPlatformAlerts = !showPlatformAlerts),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'ALERTAS & VOZ TTS (${platformName.toUpperCase()})',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.9,
                                color: Color(0xFF38BDF8),
                              ),
                            ),
                          ),
                          Icon(
                            showPlatformAlerts
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            color: const Color(0xFF38BDF8),
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (showPlatformAlerts) ...[
                    const SizedBox(height: 6),
                    ...platformFeatures.map((feat) {
                      final k = feat['key'] as String;
                      final label = feat['label'] as String;
                      final val = _perPlatformModules[platformId]?[k] ?? true;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Icon(feat['icon'] as IconData,
                                size: 17,
                                color: val
                                    ? const Color(0xFF10B981)
                                    : Colors.white38),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                label,
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                            IconButton(
                              tooltip:
                                  'Personalizar $label ($platformName)',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                  minWidth: 32, minHeight: 32),
                              icon: const Icon(Icons.tune_rounded,
                                  size: 17, color: Color(0xFF38BDF8)),
                              onPressed: () async {
                                final prefKey =
                                    'hell_custom_msg_${platformId}_$k';
                                final currentMsg = prefs.getString(prefKey) ??
                                    'Obrigado {user} ($platformName)!';
                                final msgCtrl =
                                    TextEditingController(text: currentMsg);
                                await showDialog(
                                  context: ctx,
                                  builder: (editCtx) => AlertDialog(
                                    backgroundColor: const Color(0xFF071029),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      side: const BorderSide(
                                          color: Color(0xFF38BDF8)),
                                    ),
                                    title: Text(
                                      'Personalizar · $platformName\n$label',
                                      style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w900),
                                    ),
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        TextField(
                                          controller: msgCtrl,
                                          maxLines: 2,
                                          style: const TextStyle(fontSize: 12),
                                          decoration: const InputDecoration(
                                            labelText:
                                                'Frase Exclusiva ({user}, {valor}, {presente})',
                                            border: OutlineInputBorder(),
                                            isDense: true,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        SizedBox(
                                          width: double.infinity,
                                          child: OutlinedButton.icon(
                                            icon: const Icon(
                                                Icons.volume_up_rounded,
                                                size: 16),
                                            label: const Text(
                                                'Testar Voz Agora',
                                            style: const TextStyle(
                                                fontSize: 11.5)),
                                        onPressed: () {
                                          _speakRealVoice(msgCtrl.text
                                              .replaceAll('{user}', 'Sofia')
                                              .replaceAll('{valor}', '5€')
                                              .replaceAll(
                                                  '{presente}', 'Rosa'));
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                actions: [
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.pop(editCtx),
                                      child: const Text('Cancelar')),
                                  ElevatedButton(
                                    onPressed: () async {
                                      await prefs.setString(
                                          prefKey, msgCtrl.text.trim());
                                      if (editCtx.mounted) {
                                        Navigator.pop(editCtx);
                                      }
                                      _showSnack(
                                          'Alerta exclusivo de $platformName guardado!');
                                    },
                                    child: const Text('Guardar'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        Switch(
                          value: val,
                          activeColor: const Color(0xFF10B981),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          onChanged: (nv) {
                            setDialogState(() {
                              _perPlatformModules[platformId]![k] = nv;
                            });
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),

          actions: [
            if (_radarMonitoredPlatforms.contains(platformId) ||
                _activePlatforms[platformId] == true)
              TextButton(
                onPressed: () {
                  setState(() {
                    _radarMonitoredPlatforms.remove(platformId);
                    _activePlatforms[platformId] = false;
                  });
                  _getConnector(platformId).disconnect();
                  Navigator.pop(ctx);
                },
                child: const Text('Desligar',
                    style: TextStyle(color: Colors.redAccent)),
              ),
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Fechar')),
            ElevatedButton(
              onPressed: () async {
                final user = individualCtrl.text.trim();
                _platformHandles[platformId] = user;
                await prefs.setString('hell_platform_handle_$platformId', user);
                if (user.isNotEmpty) {
                  _radarMonitoredPlatforms.add(platformId);
                  _ensureLiveRadarRunning();
                  if (ctx.mounted) Navigator.pop(ctx);
                  await _verifyPlatformRealLiveStatus(platformId, user);
                } else {
                  setState(() {
                    _radarMonitoredPlatforms.remove(platformId);
                    _activePlatforms[platformId] = false;
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              child: const Text('Guardar & Ativar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopTitleBar() {
    if (!isDesktopPlatform) return const SizedBox.shrink();
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        color: Color(0xFF030714),
        border: Border(
          bottom: BorderSide(color: Color(0xFF182A5A)),
        ),
      ),
      child: Row(
        children: [
          ClipOval(
            child: Image.asset(
              'icon.png',
              width: 17,
              height: 17,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.bolt_rounded,
                size: 16,
                color: Color(0xFF38BDF8),
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: DragToMoveArea(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'HELL CREATOR · ESTÚDIO DE TRANSMISSÃO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    color: Colors.white60,
                  ),
                ),
              ),
            ),
          ),
                      IconButton(
            tooltip: _isSidebarCollapsed
                ? 'Mostrar Barra Lateral'
                : 'Ocultar Barra Lateral (Modo Amplo)',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: Icon(
              _isSidebarCollapsed
                  ? Icons.menu_open_rounded
                  : Icons.view_sidebar_rounded,
              size: 16,
              color: const Color(0xFF38BDF8),
            ),
            onPressed: () =>
                setState(() => _isSidebarCollapsed = !_isSidebarCollapsed),
          ),

          IconButton(
            tooltip: 'Minimizar',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon:
                const Icon(Icons.remove_rounded, size: 16, color: Colors.white60),
            onPressed: () => windowManager.minimize(),
          ),
          IconButton(
            tooltip: 'Maximizar / Restaurar',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: const Icon(Icons.crop_square_rounded,
                size: 14, color: Colors.white60),
            onPressed: () async {
              if (await windowManager.isMaximized()) {
                await windowManager.unmaximize();
              } else {
                await windowManager.maximize();
              }
            },
          ),
          IconButton(
            tooltip: 'Fechar',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: const Icon(Icons.close_rounded,
                size: 16, color: Colors.redAccent),
            onPressed: () => windowManager.close(),
          ),
        ],
      ),
    );
  }

  Widget _buildFourPlatformsGrid({required bool isDesktop}) {
    final platforms = [
      {'id': 'tiktok', 'name': 'TikTok', 'glow': const Color(0xFF38BDF8)},
      {'id': 'twitch', 'name': 'Twitch', 'glow': const Color(0xFFA855F7)},
      {'id': 'youtube', 'name': 'YouTube', 'glow': const Color(0xFFEF4444)},
      {'id': 'kick', 'name': 'Kick', 'glow': const Color(0xFF22C55E)},
    ];

    if (isDesktop) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: platforms.map((p) {
          final id = p['id'] as String;
          final name = p['name'] as String;
          final glow = p['glow'] as Color;
          final isOn = _activePlatforms[id] == true;
          final isRadar = _radarMonitoredPlatforms.contains(id);

          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: InkWell(
              onTap: () => _openPlatformSetupDialog(id, name),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A1535),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isOn
                        ? const Color(0xFF10B981)
                        : (isRadar
                            ? Colors.amberAccent
                            : glow.withOpacity(0.45)),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PlatformBrandLogo(platform: id, size: 15),
                    const SizedBox(width: 6),
                    Text(
                      name,
                      style: const TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isOn
                            ? const Color(0xFF10B981)
                            : (isRadar ? Colors.amberAccent : Colors.white24),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      );
    }

        return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF071029),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF182D63), width: 1.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: platforms.map((p) {
              final id = p['id'] as String;
              final name = p['name'] as String;
              final glow = p['glow'] as Color;
              final isOn = _activePlatforms[id] == true;
              final isRadar = _radarMonitoredPlatforms.contains(id);

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    onTap: () => _openPlatformSetupDialog(id, name),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF112252), Color(0xFF070F26)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isOn
                              ? const Color(0xFF10B981)
                              : (isRadar ? Colors.amberAccent : glow),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (isOn ? const Color(0xFF10B981) : glow)
                                .withOpacity(0.28),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              PlatformBrandLogo(platform: id, size: 30),
                              Positioned(
                                right: -3,
                                top: -3,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isOn
                                        ? const Color(0xFF10B981)
                                        : (isRadar
                                            ? Colors.amberAccent
                                            : Colors.white24),
                                    border: Border.all(
                                        color: const Color(0xFF070F26),
                                        width: 1.2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          if (!_isLiveAssistActive && (isOn || isRadar)) ...[
                            const SizedBox(height: 3),
                            InkWell(
                              onTap: () => setState(() {
                                _expandedPlatformCapsules =
                                    _expandedPlatformCapsules == id ? null : id;
                              }),
                              child: Icon(
                                _expandedPlatformCapsules == id
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                size: 16,
                                color: const Color(0xFF38BDF8),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (!_isLiveAssistActive && _expandedPlatformCapsules != null) ...[
            const Divider(height: 14, color: Colors.white12),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'CÁPSULAS INDIVIDUAIS · ${_expandedPlatformCapsules!.toUpperCase()}',
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                  color: Color(0xFF38BDF8),
                ),
              ),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                {
                  'k': 'chat',
                  'l': 'Chat',
                  'i': Icons.chat_bubble_outline_rounded
                },
                {
                  'k': 'tts',
                  'l': 'Voz TTS',
                  'i': Icons.record_voice_over_rounded
                },
                {'k': 'gifts', 'l': 'Presentes', 'i': Icons.redeem_rounded},
                {
                  'k': 'alerts',
                  'l': 'Alertas',
                  'i': Icons.notifications_active_rounded
                },
              ].map((cap) {
                final k = cap['k'] as String;
                final active =
                    _perPlatformModules[_expandedPlatformCapsules!]?[k] ??
                        true;
                return FilterChip(
                  selected: active,
                  selectedColor: const Color(0xFF10B981).withOpacity(0.25),
                  checkmarkColor: const Color(0xFF10B981),
                  avatar: Icon(cap['i'] as IconData,
                      size: 14,
                      color:
                          active ? const Color(0xFF10B981) : Colors.white54),
                  label: Text(cap['l'] as String,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w800)),
                  onSelected: (v) {
                    setState(() {
                      _perPlatformModules[_expandedPlatformCapsules!]![k] = v;
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }


    Widget _buildMobileOfficialHome() {
    final profileNames = <String>{
      'Gaming Noturno',
      'Just Chatting & Podcast',
      'Torneio Competitivo',
      ..._savedLiveProfiles.keys,
    }.toList();

    final activeCount =
        _activePlatforms.values.where((v) => v == true).length;

    final moduleLabels = <Map<String, dynamic>>[
      {'key': 'chat', 'label': 'Chat Multiplataforma', 'icon': Icons.chat_bubble_outline_rounded},
      {'key': 'gifts', 'label': 'Presentes & Gifts', 'icon': Icons.redeem_rounded},
      {'key': 'tts', 'label': 'Voz TTS nos Fones', 'icon': Icons.record_voice_over_rounded},
      {'key': 'donations', 'label': 'Donations & Ko-fi', 'icon': Icons.volunteer_activism_rounded},
      {'key': 'goals', 'label': 'Metas da Live', 'icon': Icons.track_changes_rounded},
      {'key': 'overlays', 'label': 'Overlays & Alertas', 'icon': Icons.layers_rounded},
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
      children: [
        _buildFourPlatformsGrid(isDesktop: false),
        const SizedBox(height: 10),
        Center(child: _buildBroadcasterBridgeChip()),
        const SizedBox(height: 12),
        // CARTÃO MESTRE: PERFIL + CÁPSULA ATIVAR AUXÍLIO DA LIVE + EXPANSÃO DE MÓDULOS
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF112459), Color(0xFF07102B)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _isLiveAssistActive
                  ? const Color(0xFF10B981).withOpacity(0.75)
                  : const Color(0xFF38BDF8).withOpacity(0.45),
              width: 1.4,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.sports_esports_rounded,
                      color: Color(0xFF38BDF8), size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: profileNames.contains(_activeProfileName)
                            ? _activeProfileName
                            : profileNames.first,
                        dropdownColor: const Color(0xFF0A1535),
                        isDense: true,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded,
                            color: Color(0xFF38BDF8)),
                        style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white),
                        items: profileNames
                            .map((p) => DropdownMenuItem(
                                value: p, child: Text('Perfil: $p')))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) _applySavedProfile(v);
                        },
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Guardar Configuração no Perfil',
                    icon: const Icon(Icons.save_rounded,
                        size: 18, color: Color(0xFF10B981)),
                    onPressed: () =>
                        _saveCurrentAsProfile(_activeProfileName),
                  ),
                  IconButton(
                    tooltip: 'Novo Perfil',
                    icon: const Icon(Icons.add_circle_outline_rounded,
                        size: 18, color: Color(0xFF38BDF8)),
                    onPressed: _promptNewProfileDialog,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (_isLiveAssistActive
                              ? const Color(0xFF10B981)
                              : Colors.white54)
                          .withOpacity(0.16),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      _isLiveAssistActive
                          ? '● AUXÍLIO DA LIVE ATIVO'
                          : '○ AUXÍLIO EM ESPERA',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: _isLiveAssistActive
                            ? const Color(0xFF10B981)
                            : Colors.white70,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'PC: ${LocalObsServer.localIp}:${LocalObsServer.port}',
                    style: const TextStyle(
                        fontSize: 10.5,
                        fontFamily: 'monospace',
                        color: Colors.white60),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // BOTÃO CÁPSULA MESTRE (VERDE ATIVO / ARDÓSIA DESATIVO)
              InkWell(
                borderRadius: BorderRadius.circular(99),
                onTap: () {
                  setState(() {
                    _isLiveAssistActive = !_isLiveAssistActive;
                  });
                  _showSnack(_isLiveAssistActive
                      ? 'Auxílio da Live ATIVADO (Alertas, Overlays & Voz prontos)!'
                      : 'Auxílio da Live pausado.');
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: double.infinity,
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: _isLiveAssistActive
                        ? const Color(0xFF10B981)
                        : const Color(0xFF1E293B),
                    border: Border.all(
                      color: _isLiveAssistActive
                          ? const Color(0xFF34D399)
                          : const Color(0xFF334155),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _isLiveAssistActive
                                ? Icons.power_settings_new_rounded
                                : Icons.power_off_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _isLiveAssistActive
                                ? 'AUXÍLIO DA LIVE ATIVO'
                                : 'ATIVAR AUXÍLIO DA LIVE',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        width: 44,
                        height: 24,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: Colors.black26,
                        ),
                        child: AnimatedAlign(
                          duration: const Duration(milliseconds: 200),
                          alignment: _isLiveAssistActive
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // BOTÃO EXPANDIR PARA CONFIGURAR MÓDULOS DO AUXÍLIO
              InkWell(
                onTap: () => setState(
                    () => _isAssistCardExpanded = !_isAssistCardExpanded),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                                     mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isAssistCardExpanded
                            ? 'Ocultar Módulos de Auxílio'
                            : 'Personalizar Módulos Ativos (${_assistModules.values.where((v) => v).length}/6)',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF38BDF8),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _isAssistCardExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: const Color(0xFF38BDF8),
                      ),
                    ],
                  ),
                ),
              ),

                                    if (_isAssistCardExpanded) ...[
                        const Divider(height: 12, color: Colors.white12),
                        ...moduleLabels.map((m) {
                          final modKey = m['key'] as String;
                          final modOn = _assistModules[modKey] ?? true;
                          const modTargetIdx = <String, int>{
                            'chat': 1,
                            'gifts': 4,
                            'tts': 5,
                            'donations': 4,
                            'goals': 4,
                            'overlays': 3,
                          };
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () => setState(() =>
                                        _selectedIndex =
                                            modTargetIdx[modKey] ?? 1),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 5),
                                      child: Row(
                                        children: [
                                          Icon(
                                            m['icon'] as IconData,
                                            size: 16,
                                            color: modOn
                                                ? const Color(0xFF38BDF8)
                                                : Colors.white38,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              m['label'] as String,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: modOn
                                                    ? Colors.white
                                                    : Colors.white54,
                                              ),
                                            ),
                                          ),
                                          const Icon(
                                            Icons.chevron_right_rounded,
                                            size: 18,
                                            color: Color(0xFF38BDF8),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Switch(
                                  value: modOn,
                                  activeColor: const Color(0xFF10B981),
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  onChanged: (v) {
                                    setState(() {
                                      _assistModules[modKey] = v;
                                      if (modKey == 'gifts') {
                                        _allGiftsEnabled = v;
                                      }
                                    });
                                  },
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),

        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF0A1535),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF182A5A)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.sensors_rounded,
                      color: Color(0xFF38BDF8), size: 18),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Atividade em Tempo Real',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: Colors.white),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _selectedIndex = 1),
                    child: const Text('Abrir Cockpit >',
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF38BDF8))),
                  ),
                ],
              ),
              if (_liveAlertsFeed.isEmpty && _chatFeed.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    activeCount > 0
                        ? 'A escutar eventos em tempo real...'
                        : 'Sem eventos recentes. Ativa uma plataforma acima.',
                    style:
                        const TextStyle(fontSize: 11.5, color: Colors.white54),
                  ),
                )
              else
                ..._liveAlertsFeed.take(3).map((a) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.bolt_rounded,
                              size: 14, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '@${a['user']} · ${a['detail']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    )),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5865F2),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.discord_rounded, size: 22),
            label: const Text(
              'Discord Oficial · Entrar',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
            ),
            onPressed: _openOfficialDiscordDirect,
          ),
        ),
      ],
    );
  }


  Widget _buildBroadcasterBridgeChip() {
    final online = LocalObsServer.isBroadcasterConnected;
    final suites = <String>[
      'OBS Studio',
      'Streamlabs Desktop',
      'TikTok LIVE Studio',
      'PRISM Live Studio',
      'XSplit / vMix',
      'Facebook Live / Gaming',
      'App Mobile (Live Direta sem PC)',
    ];

    final String currentLabel = online
        ? LocalObsServer.detectedBroadcaster
        : (_selectedEncoder.isNotEmpty
            ? _selectedEncoder
            : 'Software de Transmissão');

    final bool hasSelection = online || _selectedEncoder.isNotEmpty;

    return PopupMenuButton<String>(
      tooltip: 'Escolher Software de Transmissão',
      color: const Color(0xFF0A1535),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: const Color(0xFF38BDF8).withOpacity(0.55)),
      ),
      onSelected: (val) async {
        setState(() => _selectedEncoder = val);
        final p = await SharedPreferences.getInstance();
        await p.setString('hell_selected_encoder', val);
        _showSnack('Software selecionado: $val');
      },
      itemBuilder: (ctx) => <PopupMenuEntry<String>>[
        const PopupMenuItem<String>(
          enabled: false,
          height: 28,
          child: Text(
            'SOFTWARE DE TRANSMISSÃO',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
              color: Color(0xFF38BDF8),
            ),
          ),
        ),
        const PopupMenuDivider(height: 6),
        ...suites.map((s) {
          final selected = _selectedEncoder == s;
          return PopupMenuItem<String>(
            value: s,
            height: 36,
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  size: 16,
                  color: selected ? const Color(0xFF38BDF8) : Colors.white38,
                ),
                const SizedBox(width: 10),
                Text(
                  s,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                    color: selected ? Colors.white : Colors.white70,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF0A1535),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: online
                ? const Color(0xFF10B981)
                : (hasSelection
                    ? const Color(0xFF38BDF8)
                    : const Color(0xFF38BDF8).withOpacity(0.45)),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: online
                    ? const Color(0xFF10B981)
                    : (hasSelection
                        ? const Color(0xFF38BDF8)
                        : Colors.white38),
              ),
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 175),
              child: Text(
                currentLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: hasSelection ? Colors.white : Colors.white70,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: Color(0xFF38BDF8),
            ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> get _allNavigationSections => [
        {'idx': 0, 'icon': Icons.home_rounded, 'label': 'Início / Hub'},
        {
          'idx': 1,
          'icon': Icons.dashboard_customize_rounded,
          'label': 'Centro de Comando'
        },
        {'idx': 2, 'icon': Icons.grid_view_rounded, 'label': 'Stream Deck'},
        {
          'idx': 3,
          'icon': Icons.auto_awesome_rounded,
          'label': 'Overlays Studio'
        },
        {'idx': 4, 'icon': Icons.bolt_rounded, 'label': 'Automações & Apoios'},
        {
          'idx': 5,
          'icon': Icons.record_voice_over_rounded,
          'label': 'Vozes Neurais & TTS'
        },
        {'idx': 6, 'icon': Icons.music_note_rounded, 'label': 'Música DMCA-Free'},
      ];

  Widget _buildUnifiedNavigationMenu({required bool isDrawer}) {
    return Container(
      width: 242,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF08122E), Color(0xFF04091A)],
        ),
        border: Border(
          right: BorderSide(color: Color(0xFF182A5A)),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
            child: Row(
              children: [
                SizedBox(
                  width: 38,
                  height: 38,
                  child: TopLeftProfileAvatarButton(
                    user: widget.user,
                    onUserUpdated: (updated) {
                      setState(() {
                        widget.user.clear();
                        widget.user.addAll(updated);
                      });
                    },
                    onAccountDeletedOrSuspended: () {
                      if (mounted) {
                        Navigator.of(context)
                            .pushNamedAndRemoveUntil('/', (route) => false);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HELL',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          letterSpacing: 3,
                          color: Colors.white,
                          height: 1.0,
                        ),
                      ),
                      Text(
                        'CREATOR',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 9.5,
                          letterSpacing: 2.2,
                          color: Color(0xFF38BDF8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFF182A5A)),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: _allNavigationSections.map((item) {
                final idx = item['idx'] as int;
                final selected = _selectedIndex == idx;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: selected
                          ? BorderSide(
                              color: const Color(0xFF38BDF8).withOpacity(0.55))
                          : BorderSide.none,
                    ),
                    tileColor: selected
                        ? const Color(0xFF102559)
                        : Colors.transparent,
                    leading: Icon(
                      item['icon'] as IconData,
                      size: 19,
                      color: selected
                          ? const Color(0xFF38BDF8)
                          : Colors.white60,
                    ),
                    title: Text(
                      item['label'] as String,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            selected ? FontWeight.w900 : FontWeight.w700,
                        color: selected ? Colors.white : Colors.white70,
                      ),
                    ),
                    onTap: () {
                      setState(() => _selectedIndex = idx);
                      if (isDrawer) Navigator.of(context).pop();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5865F2),
                    ),
                    icon: const Icon(Icons.forum_rounded, size: 16),
                    label: const Text(
                      'Discord Oficial',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                    ),
 
                    onPressed: _openOfficialDiscordDirect,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${LocalObsServer.localIp}:${LocalObsServer.port}',
                  style: const TextStyle(
                      fontSize: 10,
                      fontFamily: 'monospace',
                      color: Colors.white38),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopOfficialHome() {
    final baseUrl = 'http://${LocalObsServer.localIp}:${LocalObsServer.port}';
    final sources = [
      {
        'title': 'Chat Unificado',
        'path': '/overlay/chat',
        'icon': Icons.chat_bubble_rounded,
        'accent': const Color(0xFF38BDF8),
      },
      {
        'title': 'Alertas & Presentes',
        'path': '/overlay/alerts',
        'icon': Icons.notifications_active_rounded,
        'accent': const Color(0xFFF59E0B),
      },
      {
        'title': 'Metas da Live',
        'path': '/overlay/goals',
        'icon': Icons.track_changes_rounded,
        'accent': const Color(0xFFA855F7),
      },
      {
        'title': 'Votação (!1 - !4)',
        'path': '/overlay/polls',
        'icon': Icons.bar_chart_rounded,
        'accent': const Color(0xFF10B981),
      },
    ];

    final supportedSuites = [
      'OBS Studio',
      'Streamlabs Desktop',
      'TikTok LIVE Studio',
      'PRISM Live Studio',
      'XSplit / vMix',
      'Facebook Live',
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
           Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF0A1535),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: const Color(0xFF38BDF8).withOpacity(0.45), width: 1.2),
          ),
          child: Row(
            children: [
              const Icon(Icons.tune_rounded,
                  color: Color(0xFF38BDF8), size: 19),
              const SizedBox(width: 10),
              const Text(
                'PERFIL DE LIVE ATIVO:',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    color: Color(0xFF38BDF8)),
              ),
              const SizedBox(width: 10),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: <String>{
                    'Gaming Noturno',
                    'Just Chatting & Podcast',
                    'Torneio Competitivo',
                    ..._savedLiveProfiles.keys,
                  }.contains(_activeProfileName)
                      ? _activeProfileName
                      : 'Gaming Noturno',
                  dropdownColor: const Color(0xFF0A1535),
                  isDense: true,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Colors.white),
                  items: <String>{
                    'Gaming Noturno',
                    'Just Chatting & Podcast',
                    'Torneio Competitivo',
                    ..._savedLiveProfiles.keys,
                  }
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) _applySavedProfile(v);
                  },
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.save_rounded,
                    size: 15, color: Color(0xFF10B981)),
                label: const Text('Guardar Configuração Atual',
                    style: TextStyle(fontSize: 11.5)),
                onPressed: () => _saveCurrentAsProfile(_activeProfileName),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.add_rounded, size: 15),
                label: const Text('Novo Perfil',
                    style: TextStyle(fontSize: 11.5)),
                onPressed: _promptNewProfileDialog,
              ),
              const Spacer(),
              Text(
                '${_alertsList.length} Alertas · ${_goalsList.length} Metas prontas',
                style: const TextStyle(fontSize: 11, color: Colors.white60),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF112459), Color(0xFF07102B)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: const Color(0xFF38BDF8).withOpacity(0.45), width: 1.3),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E78FF).withOpacity(0.22),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: const Color(0xFF38BDF8)),
                          ),
                          child: const Text(
                            'HELL CREATOR STUDIO · v$_currentAppVersion',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: Color(0xFF38BDF8),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Servidor Local: $baseUrl',
                          style: const TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Todas as Lives · Um Só Cérebro · O Controlo Está nas Tuas Mãos.',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Desenvolvido para transmissões no TikTok, Twitch, YouTube, Kick e Facebook Live com processamento 100% local, privacidade total (RGPD) e compatibilidade nativa com os principais softwares de estúdio.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.white70,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: supportedSuites.map((suite) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0A1535),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF182A5A)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.check_circle_rounded,
                                  size: 13, color: Color(0xFF10B981)),
                              const SizedBox(width: 5),
                              Text(
                                suite,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.dashboard_customize_rounded,
                              size: 17),
                          label: const Text('Abrir Centro de Comando'),
                          onPressed: () => setState(() => _selectedIndex = 1),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Copiar Link Geral (Browser Source)'),
                          onPressed: () {
                            final url = '$baseUrl/overlay';
                            Clipboard.setData(ClipboardData(text: url));
                            _showSnack('Link Universal copiado: $url');
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1F2459), Color(0xFF12163B)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: const Color(0xFF6366F1).withOpacity(0.6),
                        width: 1.3),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.forum_rounded,
                              color: Color(0xFF818CF8), size: 24),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Comunidade Oficial Discord',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Junta-te à nossa sede oficial para partilhar setups, descarregar packs gratuitos e falar diretamente com a equipa:',
                        style: TextStyle(
                            fontSize: 11.5, color: Colors.white70, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      ...[
                        '#anúncios-oficiais · Atualizações e novidades',
                        '#packs-stream-deck · Ícones e sons da comunidade',
                        '#suporte-estúdio · Ajuda OBS, Streamlabs, TikTok e FB',
                        '#ideias-e-roadmap · Vota nas próximas funções',
                      ].map((ch) => Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Row(
                              children: [
                                const Icon(Icons.tag_rounded,
                                    size: 13, color: Color(0xFF818CF8)),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    ch,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          )),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5865F2),
                          ),
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: const Text('Entrar no Discord Oficial'),
                          onPressed: _openOfficialDiscordDirect,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'FONTES WEB UNIVERSAIS (OBS · STREAMLABS · TIKTOK LIVE STUDIO · PRISM · FACEBOOK)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.1,
            color: Color(0xFF38BDF8),
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: sources.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 112,
          ),
          itemBuilder: (_, idx) {
            final item = sources[idx];
            final path = item['path'] as String;
            final accent = item['accent'] as Color;
            final title = item['title'] as String;

            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0E1D47), Color(0xFF07102B)],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent.withOpacity(0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(item['icon'] as IconData, color: accent, size: 17),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    path,
                    style: TextStyle(
                      fontSize: 11,
                      fontFamily: 'monospace',
                      color: accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 28,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        side: BorderSide(color: accent.withOpacity(0.55)),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 13),
                      label: const Text('Copiar URL',
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w800)),
                      onPressed: () {
                        final fullUrl = '$baseUrl$path';
                        Clipboard.setData(ClipboardData(text: fullUrl));
                        _showSnack('URL "$title" copiado: $fullUrl');
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF07102B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF182A5A)),
          ),
          child: const Row(
            children: [
              Icon(Icons.verified_user_rounded,
                  size: 16, color: Color(0xFF10B981)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Conformidade Legal & Privacidade: Processamento 100% local no dispositivo. Utiliza apenas conteúdos e áudios licenciados para transmissão pública conforme os termos de cada plataforma.',
                  style: TextStyle(fontSize: 11, color: Colors.white60),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isWideDesktop = screenWidth >= 850;
    final activeRoom = _channelCtrl.text.trim().isEmpty
        ? 'default'
        : _channelCtrl.text.trim();

    final List<Widget> screens = <Widget>[
      isWideDesktop ? _buildDesktopOfficialHome() : _buildMobileOfficialHome(),
      ControlCenterScreen(
        user: widget.user,
        onUserUpdated: widget.onUserUpdated,
        onLogout: widget.onLogout,
        socket: socket,
        platformHandles: _platformHandles,
        activePlatforms: _activePlatforms,
        chatFeed: _chatFeed,
        alertsFeed: _liveAlertsFeed,
        syncCode: _syncCode,
        isSecondScreenPaired: _isSecondScreenPaired,
        engineHost: _engineHost,
        onSendMessage: (txt) {
          setState(() {
            _chatFeed.insert(0, {
              'platform': 'creator',
              'user': 'TU (Criador)',
              'msg': txt,
              'type': 'chat',
            });
            LocalObsServer.liveChatFeed.add({
              'platform': 'creator',
              'user': 'TU (Criador)',
              'message': txt,
              'type': 'chat',
            });
          });
        },
        onClearChat: () => setState(() => _chatFeed.clear()),
        onToggleMute: _toggleMuteState,
        isMuted: _isMuted,
        onEngineHostChanged: (newHost) async {
          final p = await SharedPreferences.getInstance();
          await p.setString('hell_engine_host', newHost);
          if (mounted) setState(() => _engineHost = newHost);
        },
        onTogglePlatformLive: (platId, newState) {
          final names = {
            'tiktok': 'TikTok LIVE',
            'twitch': 'Twitch',
            'youtube': 'YouTube Live',
            'kick': 'Kick',
          };
          if (!newState) {
            setState(() {
              _radarMonitoredPlatforms.remove(platId);
              _activePlatforms[platId] = false;
            });
            _getConnector(platId).disconnect();
          } else {
            _openPlatformSetupDialog(platId, names[platId] ?? platId);
          }
        },
        onValidateSyncCode: (code) {
          if (code.trim().toUpperCase() == _syncCode) {
            setState(() => _isSecondScreenPaired = true);
            _showSnack('Segundo ecrã emparelhado com sucesso!');
          }
        },
        buildOfficialAutomationsScreen: () => ActionsStudioTab(
          alertsList: _alertsList,
          goalsList: _goalsList,
          sounds: _sounds,
          sfxPlayer: sfxAudioPlayer,
          voiceRecorder: _voiceRecorder,
          allGiftsEnabled: _allGiftsEnabled,
          onToggleAllGifts: (v) => setState(() => _allGiftsEnabled = v),
          onSpeakVoice: _speakRealVoice,
          onStateChanged: () {
            if (mounted) setState(() {});
          },
        ),
        buildOfficialVoiceScreen: () => HellChatAndTtsLiveScreen(
          currentUser: widget.user,
        ),
        buildOfficialMusicScreen: () => MusicBackgroundScreen(
          bgPlayer: bgMusicPlayer,
        ),
      ),
      StreamDeckScreen(
        socket: socket,
        activeRoom: activeRoom,
        generatedCode: _syncCode,
        pairedRoom: _isSecondScreenPaired ? _syncCode : null,
        isMuted: _isMuted,
        onToggleMute: _toggleMuteState,
        onGenerateCode: () {},
        onJoinWithCode: (code) {
          setState(() => _isSecondScreenPaired = true);
          socket.emit('join_room', code);
        },
        onSendCommand: (cmd, val) {
          if (cmd == 'toggle_mute') _toggleMuteState();
          if (cmd == 'music_toggle') MusicDeckController.togglePlayPause();
          if (cmd == 'test_alert') {
            LocalObsServer.pushAlert('Stream Deck', val.toString(), '');
          }
        },
        onMinimizeDeck: () => setState(() => _selectedIndex = 0),
      ),
      LiveOverlaysStudioScreen(
        onSendDeckCommand: (cmd, val) {
          if (cmd == 'test_alert') {
            LocalObsServer.pushAlert('Overlay Studio', val.toString(), '');
          }
        },
      ),
      ActionsStudioTab(
        alertsList: _alertsList,
        goalsList: _goalsList,
        sounds: _sounds,
        sfxPlayer: sfxAudioPlayer,
        voiceRecorder: _voiceRecorder,
        allGiftsEnabled: _allGiftsEnabled,
        onToggleAllGifts: (v) => setState(() => _allGiftsEnabled = v),
        onSpeakVoice: _speakRealVoice,
        onStateChanged: () {
          if (mounted) setState(() {});
        },
      ),
      HellChatAndTtsLiveScreen(
        currentUser: widget.user,
      ),
      MusicBackgroundScreen(
        bgPlayer: bgMusicPlayer,
      ),
    ];

    if (isWideDesktop) {
      return Scaffold(
        body: Column(
          children: [
            _buildDesktopTitleBar(),
            Expanded(
              child: Row(
                children: [
                  if (!_isSidebarCollapsed)
                    _buildUnifiedNavigationMenu(isDrawer: false),
                  Expanded(
                    child: Column(
                      children: [
                        if (_selectedIndex == 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 9),
                            decoration: const BoxDecoration(
                              color: Color(0xFF060C1F),
                              border: Border(
                                bottom: BorderSide(color: Color(0xFF182A5A)),
                              ),
                            ),
                            child: Row(
                              children: [
                                _buildFourPlatformsGrid(isDesktop: true),
                                const Spacer(),
                                _buildBroadcasterBridgeChip(),
                                const SizedBox(width: 8),
                                IconButton(
                                  tooltip: _isMuted
                                      ? 'Ativar Som & TTS'
                                      : 'Silenciar Som & TTS',
                                  style: IconButton.styleFrom(
                                    backgroundColor: const Color(0xFF0A1535),
                                    side: BorderSide(
                                        color: const Color(0xFF38BDF8)
                                            .withOpacity(0.4)),
                                  ),
                                  icon: Icon(
                                    _isMuted
                                        ? Icons.volume_off_rounded
                                        : Icons.volume_up_rounded,
                                    color: _isMuted
                                        ? Colors.redAccent
                                        : const Color(0xFF38BDF8),
                                    size: 18,
                                  ),
                                  onPressed: _toggleMuteState,
                                ),
                              ],
                            ),
                          ),
                        Expanded(
                          child: IndexedStack(
                            index: _selectedIndex.clamp(0, screens.length - 1),
                            children: screens,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return ValueListenableBuilder<bool>(
      valueListenable: HellImmersiveController.isFullScreen,
      builder: (context, isFullScreen, _) {
        final hideTopBar = isFullScreen || _selectedIndex == 2;
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (HellImmersiveController.isFullScreen.value) {
              HellImmersiveController.isFullScreen.value = false;
              return;
            }
            if (_mobileScaffoldKey.currentState?.isDrawerOpen ?? false) {
              Navigator.of(context).pop();
              if (_selectedIndex != 0) {
                setState(() => _selectedIndex = 0);
              }
              return;
            }
            if (_selectedIndex != 0) {
              _mobileScaffoldKey.currentState?.openDrawer();
              return;
            }

            final now = DateTime.now();
            if (_lastBackPressAt == null ||
                now.difference(_lastBackPressAt!) >
                    const Duration(seconds: 2)) {
              _lastBackPressAt = now;
              _showSnack('Desliza novamente para minimizar/sair da app.');
            } else {
              SystemNavigator.pop();
            }
          },
          child: Scaffold(
            key: _mobileScaffoldKey,
                        drawer: Drawer(
              backgroundColor: const Color(0xFF070C1B),
              child: SafeArea(
                top: true,
                bottom: true,
                child: _buildUnifiedNavigationMenu(isDrawer: true),
              ),
            ),

            appBar: hideTopBar
                ? null
                : (_selectedIndex == 0
                    ? AppBar(
                        toolbarHeight: 60,
                                                leading: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () =>
                              _mobileScaffoldKey.currentState?.openDrawer(),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'MENU',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.1,
                                  color: Color(0xFF38BDF8),
                                ),
                              ),
                              Icon(Icons.menu_rounded,
                                  color: Color(0xFF38BDF8), size: 24),
                            ],
                          ),
                        ),

                        centerTitle: true,
                        title: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'HELL CREATOR',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                                letterSpacing: 3.0,
                                color: Colors.white,
                                height: 1.05,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'O CONTROLO ESTÁ NAS TUAS MÃOS',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 8.5,
                                letterSpacing: 1.2,
                                color: Color(0xFF38BDF8),
                              ),
                            ),
                          ],
                        ),
                        actions: [
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Center(
                              child: SizedBox(
                                width: 38,
                                height: 38,
                                child: TopLeftProfileAvatarButton(
                                  user: widget.user,
                                  onUserUpdated: (updated) {
                                    setState(() {
                                      widget.user.clear();
                                      widget.user.addAll(updated);
                                    });
                                  },
                                  onAccountDeletedOrSuspended: () {
                                    if (mounted) {
                                      Navigator.of(context)
                                          .pushNamedAndRemoveUntil(
                                              '/', (route) => false);
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : AppBar(
                        toolbarHeight: 50,
                        leading: IconButton(
                          tooltip: 'Abrir Menu Lateral',
                          icon: const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 18, color: Color(0xFF38BDF8)),
                          onPressed: () =>
                              _mobileScaffoldKey.currentState?.openDrawer(),
                        ),
                        title: Text(
                          (_allNavigationSections.firstWhere(
                            (e) => e['idx'] == _selectedIndex,
                            orElse: () => {'label': 'HELL CREATOR'},
                          )['label'])
                              .toString(),
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w900),
                        ),
                        actions: [
                          IconButton(
                            tooltip: 'Fechar e Voltar ao Início',
                            icon: const Icon(Icons.close_rounded,
                                size: 22, color: Colors.white70),
                            onPressed: () =>
                                setState(() => _selectedIndex = 0),
                          ),
                        ],
                      )),
                        body: SafeArea(
              top: !hideTopBar,
              bottom: true,
              child: IndexedStack(
                index: _selectedIndex.clamp(0, screens.length - 1),
                children: screens,
              ),
            ),
          ),
        );
      },
    );
  }
}
