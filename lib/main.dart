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

bool get isDesktopPlatform =>
    !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  WakelockPlus.enable();
  LocalObsServer.start();

  if (isDesktopPlatform) {
    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      size: Size(1280, 800),
      minimumSize: Size(920, 640),
      center: true,
      backgroundColor: Color(0xFF040918),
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
  String _themeMode = 'azul';
  void _changeTheme(String mode) => setState(() => _themeMode = mode);

  ThemeData _buildTheme() {
    final elevatedBtnStyle = ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0284C7),
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.white12,
        disabledForegroundColor: Colors.white54,
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
    final outlinedBtnStyle = OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _themeMode == 'claro'
            ? const Color(0xFF0369A1)
            : const Color(0xFFE0F2FE),
        side: BorderSide(
          color: _themeMode == 'claro'
              ? const Color(0xFF0284C7)
              : const Color(0xFF38BDF8),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
    final textBtnStyle = TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: _themeMode == 'claro'
            ? const Color(0xFF0284C7)
            : const Color(0xFF7DD3FC),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    if (_themeMode == 'claro') {
      return ThemeData.light().copyWith(
        primaryColor: const Color(0xFF1D6CE0),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF1D6CE0),
          secondary: Color(0xFF38BDF8),
        ),
        elevatedButtonTheme: elevatedBtnStyle,
        outlinedButtonTheme: outlinedBtnStyle,
        textButtonTheme: textBtnStyle,
      );
    } else if (_themeMode == 'escuro') {
      return ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF05070C),
        cardColor: const Color(0xFF0C101A),
        primaryColor: const Color(0xFF3563E9),
        appBarTheme:
            const AppBarTheme(backgroundColor: Color(0xFF05070C), elevation: 0),
        elevatedButtonTheme: elevatedBtnStyle,
        outlinedButtonTheme: outlinedBtnStyle,
        textButtonTheme: textBtnStyle,
      );
    }
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF040918),
      cardColor: const Color(0xFF0A1430),
      primaryColor: const Color(0xFF1E78FF),
      appBarTheme:
          const AppBarTheme(backgroundColor: Color(0xFF040918), elevation: 0),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF1E78FF),
        secondary: Color(0xFF38BDF8),
      ),
      elevatedButtonTheme: elevatedBtnStyle,
      outlinedButtonTheme: outlinedBtnStyle,
      textButtonTheme: textBtnStyle,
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
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..forward();
    _pulseController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1300))
      ..repeat(reverse: true);
    Timer(const Duration(milliseconds: 1600), _goNext);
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
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.15),
            radius: 1.1,
            colors: [Color(0xFF132E73), Color(0xFF07112E), Color(0xFF02040A)],
          ),
        ),
        child: Center(
          child: ScaleTransition(
            scale: CurvedAnimation(
                parent: _logoController, curve: Curves.easeOutBack),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (_, child) => Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF38BDF8).withOpacity(
                              0.35 + (_pulseController.value * 0.3)),
                          blurRadius: 28 + (_pulseController.value * 16),
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: child,
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'icon.png',
                      width: 112,
                      height: 112,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                          Icons.bolt_rounded,
                          size: 84,
                          color: Color(0xFF38BDF8)),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('HELL',
                    style: TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 6,
                        color: Colors.white,
                        height: 1.0)),
                const SizedBox(height: 4),
                const Text('CREATOR OS',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                        color: Color(0xFF38BDF8))),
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
  final TextEditingController _quickChatCtrl = TextEditingController();
  final Map<String, bool> _activePlatforms = <String, bool>{
    'tiktok': false,
    'twitch': false,
    'youtube': false,
    'kick': false,
  };
  String _selectedEncoder = 'OBS Studio / PC';
  bool _isMuted = false;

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
      'current': 1250,
      'overlayType': 'tiktok_heart'
    },
    {
      'id': 'm2',
      'title': 'Novos Seguidores Hoje',
      'target': 100,
      'current': 42,
      'overlayType': 'tikfinity_neon'
    },
  ];

  final List<Map<String, String>> _chatFeed = <Map<String, String>>[];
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
    _quickChatCtrl.dispose();
    super.dispose();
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
    final latest = (cfg['latestVersion'] ?? _currentAppVersion).toString().trim();
    final notes = (cfg['releaseNotes'] ?? '').toString();
    final url = (cfg['downloadUrl'] ?? '').toString().trim();
    if (latest.isNotEmpty && latest != _currentAppVersion && url.isNotEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF0A1433),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF38BDF8)),
          ),
          title: Text('Nova Atualização (v$latest)',
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
          content: Text(
              'Está disponível uma nova versão do HELL CREATOR OS.\n\n$notes',
              style: const TextStyle(fontSize: 12.5, color: Colors.white70)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Mais Tarde')),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
              },
              child: const Text('Atualizar Agora'),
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
            if (_chatFeed.length > 80) _chatFeed.removeLast();
            LocalObsServer.liveChatFeed.add({
              'platform': plat,
              'user': user,
              'message': msg,
              'type': type,
            });
            if (LocalObsServer.liveChatFeed.length > 50) {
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
        if (_chatFeed.length > 80) _chatFeed.removeLast();
        LocalObsServer.liveChatFeed.add({
          'platform': plat,
          'user': user,
          'message': msg,
          'type': type,
        });
        if (LocalObsServer.liveChatFeed.length > 50) {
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
      _showSnack('🟢 $platformId (@$handle) entrou AO VIVO!');
    } else if (!isActuallyLive && wasLive) {
      await _getConnector(platformId).disconnect();
      _showSnack('⚫ $platformId (@$handle) terminou a live.');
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
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFF38BDF8), width: 1.5)),
          title: Row(
            children: [
              PlatformBrandLogo(platform: platformId, size: 26),
              const SizedBox(width: 10),
              Expanded(
                  child: Text('Conta $platformName',
                      style: const TextStyle(fontWeight: FontWeight.bold))),
            ],
          ),
          content: Column(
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
                    ? 'Estado: 🟢 AO VIVO DETETADO'
                    : _radarMonitoredPlatforms.contains(platformId)
                        ? 'Estado: 🟡 Radar Ativo (Aguardando live...)'
                        : 'Estado: ⚫ Offline',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _activePlatforms[platformId] == true
                        ? Colors.greenAccent
                        : Colors.amberAccent),
              ),
              if (!isTiktok) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _selectedEncoder,
                  dropdownColor: const Color(0xFF0B1636),
                  decoration: const InputDecoration(
                      labelText: 'Software de Transmissão',
                      isDense: true,
                      border: OutlineInputBorder()),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem(
                        value: 'OBS Studio / PC',
                        child: Text('OBS Studio / Streamlabs / PC')),
                    DropdownMenuItem(
                        value: 'Direto no Telemóvel / Tablet',
                        child: Text('App Oficial / Telemóvel / Tablet')),
                  ],
                  onChanged: (v) => setDialogState(
                      () => _selectedEncoder = v ?? 'OBS Studio / PC'),
                ),
              ],
            ],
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
  void _copyObsUrl(String label, String path) {
    final fullUrl = 'http://${LocalObsServer.localIp}:${LocalObsServer.port}$path';
    Clipboard.setData(ClipboardData(text: fullUrl));
    _showSnack('URL "$label" copiado: $fullUrl');
  }

  Widget _buildDesktopTitleBar() {
    if (!isDesktopPlatform) return const SizedBox.shrink();
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF030712),
        border: Border(
          bottom: BorderSide(color: const Color(0xFF38BDF8).withOpacity(0.22)),
        ),
      ),
      child: Row(
        children: [
          ClipOval(
            child: Image.asset(
              'icon.png',
              width: 18,
              height: 18,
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
                  'HELL CREATOR OS · CÉREBRO COMPLEMENTAR DE LIVE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                    color: Colors.white70,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Minimizar',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: const Icon(Icons.remove_rounded, size: 16, color: Colors.white70),
            onPressed: () => windowManager.minimize(),
          ),
          IconButton(
            tooltip: 'Maximizar / Restaurar',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: const Icon(Icons.crop_square_rounded, size: 15, color: Colors.white70),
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
            icon: const Icon(Icons.close_rounded, size: 16, color: Colors.redAccent),
            onPressed: () => windowManager.close(),
          ),
        ],
      ),
    );
  }

  Widget _buildTopConnectionsBar({bool compact = false}) {
    final platforms = [
      {'id': 'tiktok', 'name': 'TikTok'},
      {'id': 'twitch', 'name': 'Twitch'},
      {'id': 'youtube', 'name': 'YouTube'},
      {'id': 'kick', 'name': 'Kick'},
    ];
    final broadcasterOnline = LocalObsServer.isBroadcasterConnected;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF060E24),
        border: Border(
          bottom: BorderSide(color: const Color(0xFF38BDF8).withOpacity(0.28)),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: broadcasterOnline
                    ? Colors.green.withOpacity(0.18)
                    : const Color(0xFF0F1E45),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: broadcasterOnline
                      ? Colors.greenAccent
                      : const Color(0xFF38BDF8).withOpacity(0.45),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.sensors_rounded,
                    size: 15,
                    color: broadcasterOnline
                        ? Colors.greenAccent
                        : const Color(0xFF38BDF8),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Ponte: ${LocalObsServer.detectedBroadcaster}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            ...platforms.map((p) {
              final id = p['id']!;
              final name = p['name']!;
              final isOn = _activePlatforms[id] == true;
              final isRadar = _radarMonitoredPlatforms.contains(id);
              final handle = (_platformHandles[id] ?? '').trim();

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: () => _openPlatformSetupDialog(id, name),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isOn
                          ? const Color(0xFF102A63)
                          : const Color(0xFF0A1430),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isOn
                            ? Colors.greenAccent
                            : (isRadar
                                ? Colors.amberAccent
                                : Colors.white24),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PlatformBrandLogo(platform: id, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          handle.isNotEmpty ? '$name (@$handle)' : name,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isOn
                                ? Colors.greenAccent
                                : (isRadar ? Colors.amberAccent : Colors.white30),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildBrowserSourcesGrid({required int crossAxisCount}) {
    final baseUrl = 'http://${LocalObsServer.localIp}:${LocalObsServer.port}';
    final sources = [
      {
        'title': 'Chat Unificado ao Vivo',
        'subtitle': 'Mensagens TikTok, Twitch, YT e Kick com animação',
        'path': '/overlay/chat',
        'icon': Icons.chat_bubble_rounded,
        'color': const Color(0xFF38BDF8),
      },
      {
        'title': 'Alertas 3D & Presentes',
        'subtitle': 'Seguidores, subscrições, presentes e GIFs',
        'path': '/overlay/alerts',
        'icon': Icons.notifications_active_rounded,
        'color': const Color(0xFFF59E0B),
      },
      {
        'title': 'Barra de Metas da Live',
        'subtitle': 'Progresso em tempo real de gostos e seguidores',
        'path': '/overlay/goals',
        'icon': Icons.flag_rounded,
        'color': const Color(0xFFA855F7),
      },
      {
        'title': 'Votação Interativa (!1 !2)',
        'subtitle': 'Sondagem controlada pelo chat da transmissão',
        'path': '/overlay/polls',
        'icon': Icons.poll_rounded,
        'color': const Color(0xFF22C55E),
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: sources.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 124,
      ),
      itemBuilder: (ctx, idx) {
        final item = sources[idx];
        final path = item['path'] as String;
        final color = item['color'] as Color;
        final title = item['title'] as String;

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF102252), Color(0xFF071029)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.55), width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(item['icon'] as IconData, color: color, size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                '$baseUrl$path',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontFamily: 'monospace',
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(
                width: double.infinity,
                height: 32,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color.withOpacity(0.22),
                    foregroundColor: Colors.white,
                    side: BorderSide(color: color.withOpacity(0.7)),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 14),
                  label: const Text(
                    'Copiar URL OBS',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
                  ),
                  onPressed: () => _copyObsUrl(title, path),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDiscordBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFF312E81), Color(0xFF1E1B4B)],
        ),
        border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.55)),
      ),
      child: Row(
        children: [
          const Icon(Icons.forum_rounded, color: Colors.white, size: 22),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Comunidade Oficial Discord',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Abre diretamente a app nativa do Discord',
                  style: TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5865F2),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            onPressed: _openOfficialDiscordDirect,
            child: const Text(
              'Abrir App',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildDesktopHubHome() {
    final quickModules = [
      {
        'icon': Icons.dashboard_customize_rounded,
        'title': 'Centro de Comando Cockpit',
        'sub': 'Chat Unificado, Alertas, Pulso & Votações',
        'idx': 1,
      },
      {
        'icon': Icons.grid_view_rounded,
        'title': 'Stream Deck HELL',
        'sub': 'Teclas táteis, sons, cenas e controlo remoto',
        'idx': 2,
      },
      {
        'icon': Icons.auto_awesome_rounded,
        'title': 'Overlays Studio 3D',
        'sub': 'Editor visual 16:9 / 9:16 com arraste livre',
        'idx': 3,
      },
      {
        'icon': Icons.bolt_rounded,
        'title': 'Automações, Apoios & TTS',
        'sub': 'Regras de presentes, metas e vozes neurais',
        'idx': 4,
      },
      {
        'icon': Icons.music_note_rounded,
        'title': 'Música DMCA-Free & Rádios',
        'sub': 'Estações Stream Safe com Auto-Ducking',
        'idx': 5,
      },
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Browser Sources Individuais (OBS / Streamlabs / TikTok Studio)',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: Color(0xFF38BDF8),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Adiciona cada fonte separadamente no teu software de transmissão para posicionar livremente no ecrã.',
          style: TextStyle(fontSize: 12, color: Colors.white70),
        ),
        const SizedBox(height: 12),
        _buildBrowserSourcesGrid(crossAxisCount: 2),
        const SizedBox(height: 18),
        _buildDiscordBanner(),
        const SizedBox(height: 18),
        const Text(
          'Módulos do Estúdio',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: quickModules.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 88,
          ),
          itemBuilder: (_, i) {
            final m = quickModules[i];
            return InkWell(
              onTap: () => setState(() => _selectedIndex = m['idx'] as int),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A1430),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF38BDF8).withOpacity(0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      m['icon'] as IconData,
                      color: const Color(0xFF38BDF8),
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            m['title'] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            m['sub'] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildMobileCompanionHub() {
    final obsAllUrl =
        'http://${LocalObsServer.localIp}:${LocalObsServer.port}/overlay';

    return Column(
      children: [
        _buildTopConnectionsBar(compact: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0E2457),
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF38BDF8)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: const Icon(Icons.copy_rounded,
                      size: 16, color: Color(0xFF38BDF8)),
                  label: const Text(
                    'Copiar Link OBS',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                  ),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: obsAllUrl));
                    _showSnack('Link OBS copiado: $obsAllUrl');
                  },
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5865F2),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                icon: const Icon(Icons.forum_rounded, size: 16),
                label: const Text(
                  'Discord',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                ),
                onPressed: _openOfficialDiscordDirect,
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: _isMuted ? 'Ativar Som/TTS' : 'Silenciar Som/TTS',
                style: IconButton.styleFrom(
                  backgroundColor: _isMuted
                      ? Colors.redAccent.withOpacity(0.25)
                      : Colors.greenAccent.withOpacity(0.18),
                ),
                icon: Icon(
                  _isMuted
                      ? Icons.volume_off_rounded
                      : Icons.record_voice_over_rounded,
                  color: _isMuted ? Colors.redAccent : Colors.greenAccent,
                  size: 20,
                ),
                onPressed: _toggleMuteState,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.bolt_rounded, size: 16),
                  label: const Text('Automações & Apoios',
                      style: TextStyle(fontSize: 11.5)),
                  onPressed: () => setState(() => _selectedIndex = 4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.music_note_rounded, size: 16),
                  label: const Text('Música DMCA-Free',
                      style: TextStyle(fontSize: 11.5)),
                  onPressed: () => setState(() => _selectedIndex = 5),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 6, 12, 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF07112B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF38BDF8).withOpacity(0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'CHAT AO VIVO & LEITURA TTS',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF38BDF8),
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      '${_chatFeed.length} msgs',
                      style:
                          const TextStyle(fontSize: 11, color: Colors.white54),
                    ),
                  ],
                ),
                const Divider(height: 12, color: Colors.white12),
                Expanded(
                  child: _chatFeed.isEmpty
                      ? const Center(
                          child: Text(
                            'Liga uma plataforma no topo para ver o chat e ouvir o TTS em direto.',
                            textAlign: TextAlign.center,
                            style:
                                TextStyle(fontSize: 12, color: Colors.white54),
                          ),
                        )
                      : ListView.builder(
                          reverse: true,
                          itemCount: _chatFeed.length,
                          itemBuilder: (_, idx) {
                            final item = _chatFeed[idx];
                            final plat =
                                (item['platform'] ?? 'live').toUpperCase();
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1E78FF)
                                          .withOpacity(0.28),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      plat,
                                      style: const TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF38BDF8),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: RichText(
                                      text: TextSpan(
                                        children: [
                                          TextSpan(
                                            text: '${item['user']}: ',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 12.5,
                                              color: Colors.white,
                                            ),
                                          ),
                                          TextSpan(
                                            text: item['msg'] ?? '',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: Colors.white70,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopSidebar() {
    final navItems = [
      {'idx': 0, 'icon': Icons.hub_rounded, 'label': 'Hub & Browser Sources'},
      {'idx': 1, 'icon': Icons.dashboard_customize_rounded, 'label': 'Chat Live & Cockpit'},
      {'idx': 2, 'icon': Icons.grid_view_rounded, 'label': 'Stream Deck HELL'},
      {'idx': 3, 'icon': Icons.auto_awesome_rounded, 'label': 'Overlays Studio'},
      {'idx': 4, 'icon': Icons.bolt_rounded, 'label': 'Automações & Apoios'},
      {'idx': 5, 'icon': Icons.music_note_rounded, 'label': 'Música DMCA-Free'},
    ];

    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: const Color(0xFF050B1F),
        border: Border(
          right: BorderSide(color: const Color(0xFF38BDF8).withOpacity(0.25)),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                TopLeftProfileAvatarButton(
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
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HELL',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          letterSpacing: 3,
                          color: Colors.white,
                          height: 1.0,
                        ),
                      ),
                      Text(
                        'CREATOR OS',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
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
          const Divider(height: 1, color: Colors.white12),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: navItems.map((item) {
                final idx = item['idx'] as int;
                final selected = _selectedIndex == idx;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    tileColor: selected
                        ? const Color(0xFF1E78FF).withOpacity(0.28)
                        : Colors.transparent,
                    leading: Icon(
                      item['icon'] as IconData,
                      size: 20,
                      color: selected
                          ? const Color(0xFF38BDF8)
                          : Colors.white60,
                    ),
                    title: Text(
                      item['label'] as String,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            selected ? FontWeight.w900 : FontWeight.w600,
                        color: selected ? Colors.white : Colors.white70,
                      ),
                    ),
                    onTap: () => setState(() => _selectedIndex = idx),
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
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.forum_rounded, size: 17),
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
                  'Servidor Local: ${LocalObsServer.localIp}:${LocalObsServer.port}',
                  style: const TextStyle(fontSize: 10, color: Colors.white54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isWideDesktop = screenWidth >= 850;

    final List<Widget> screens = <Widget>[
      isWideDesktop ? _buildDesktopHubHome() : _buildMobileCompanionHub(),
      ControlCenterScreen(
        channelCtrl: _channelCtrl,
        quickChatCtrl: _quickChatCtrl,
        activePlatforms: _activePlatforms,
        selectedEncoder: _selectedEncoder,
        isMuted: _isMuted,
        allGiftsEnabled: _allGiftsEnabled,
        chatFeed: _chatFeed,
        alertsList: _alertsList,
        goalsList: _goalsList,
        sounds: _sounds,
        onToggleMute: _toggleMuteState,
        onToggleAllGifts: (v) => setState(() => _allGiftsEnabled = v),
        onTogglePlatform: (k) {
          final names = {
            'tiktok': 'TikTok LIVE',
            'twitch': 'Twitch',
            'youtube': 'YouTube Live',
            'kick': 'Kick'
          };
          _openPlatformSetupDialog(k, names[k] ?? k);
        },
        onSelectEncoder: (v) => setState(() => _selectedEncoder = v),
        onSaveChannel: () {},
        onSendChat: () {
          final txt = _quickChatCtrl.text.trim();
          if (txt.isEmpty) return;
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
            _quickChatCtrl.clear();
          });
        },
        onTriggerAlert: (a) {
          LocalObsServer.pushAlert(
              'HELL CREATOR', a['name'] ?? 'Alerta', a['media'] ?? '');
          if (a['ttsThank'] == true) {
            _speakRealVoice(a['name'] ?? 'Novo alerta!');
          }
          _showSnack('Alerta disparado: ${a['name']}');
        },
        onUpdateGoalProgress: (g, delta) {
          setState(() {
            g['current'] =
                ((g['current'] as int) + delta).clamp(0, g['target'] as int);
            LocalObsServer.latestGoal = {
              'title': g['title'],
              'current': g['current'],
              'target': g['target'],
            };
          });
        },
      ),
      StreamDeckScreen(
        sounds: _sounds,
        isMuted: _isMuted,
        syncCode: _syncCode,
        isSecondScreenPaired: _isSecondScreenPaired,
        onPlaySound: (url) async {
          if (!_isMuted && url.isNotEmpty) {
            await sfxAudioPlayer.play(UrlSource(url));
          }
        },
        onTriggerAlert: (name, media) {
          LocalObsServer.pushAlert('Deck', name, media);
          _speakRealVoice(name);
        },
        onNavigateTab: (idx) => setState(() => _selectedIndex = idx),
        onToggleMute: _toggleMuteState,
        onTestGoalOverlay: () {
          LocalObsServer.pushAlert(
              'Meta', 'Progresso atualizado pelo Deck!', '');
        },
        onPairSecondScreen: (code) {
          if (code.trim().toUpperCase() == _syncCode) {
            setState(() => _isSecondScreenPaired = true);
            _showSnack('Segundo ecrã emparelhado com sucesso!');
          }
        },
      ),
      LiveOverlaysStudioScreen(
        goalsList: _goalsList,
        alertsList: _alertsList,
        onUpdateGoal: (g, delta) => setState(() {
          g['current'] =
              ((g['current'] as int) + delta).clamp(0, g['target'] as int);
          LocalObsServer.latestGoal = {
            'title': g['title'],
            'current': g['current'],
            'target': g['target'],
          };
        }),
        onTestAlert: (a) {
          LocalObsServer.pushAlert(
              'Overlay Studio', a['name'] ?? 'Teste', a['media'] ?? '');
          _showSnack('Teste enviado para o OBS');
        },
        onSaveCustomAlert: (a) => setState(() => _alertsList.add(a)),
      ),
      ActionsStudioTab(
        alertsList: _alertsList,
        goalsList: _goalsList,
        sounds: _sounds,
        allGiftsEnabled: _allGiftsEnabled,
        voiceRecorder: _voiceRecorder,
        onToggleAllGifts: (v) => setState(() => _allGiftsEnabled = v),
        onTestAlert: (a) {
          LocalObsServer.pushAlert(
              'Automação', a['name'] ?? 'Alerta', a['media'] ?? '');
          if (a['ttsThank'] == true) {
            _speakRealVoice(a['name'] ?? 'Obrigado!');
          }
        },
        onAddNewAlert: (a) => setState(() => _alertsList.add(a)),
        onAddNewGoal: (g) => setState(() => _goalsList.add(g)),
        onAddNewSound: (s) => setState(() => _sounds.add(s)),
        onDeleteGoal: (id) =>
            setState(() => _goalsList.removeWhere((x) => x['id'] == id)),
        onSpeakPreview: _speakRealVoice,
      ),
      MusicBackgroundScreen(
        player: bgMusicPlayer,
        isMuted: _isMuted,
        onToggleMute: _toggleMuteState,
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
                  _buildDesktopSidebar(),
                  Expanded(
                    child: Column(
                      children: [
                        _buildTopConnectionsBar(),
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

    final mobileBottomIndex = _selectedIndex <= 3 ? _selectedIndex : 0;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 50,
        leadingWidth: 50,
        leading: Padding(
          padding: const EdgeInsets.only(left: 10),
          child: Center(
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
        ),
        title: const Text(
          'HELL CREATOR',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Vozes Neurais & TTS',
            icon: const Icon(Icons.record_voice_over_rounded,
                color: Color(0xFF38BDF8), size: 20),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => HellChatAndTtsLiveScreen(
                    controller: _globalChatTts,
                    onBack: () => Navigator.of(context).pop(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex.clamp(0, screens.length - 1),
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        height: 62,
        backgroundColor: const Color(0xFF040A1C),
        indicatorColor: const Color(0xFF1E78FF).withOpacity(0.32),
        selectedIndex: mobileBottomIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.hub_outlined, size: 20),
            selectedIcon:
                Icon(Icons.hub_rounded, color: Color(0xFF38BDF8), size: 22),
            label: 'Hub',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded, size: 20),
            selectedIcon: Icon(Icons.chat_bubble_rounded,
                color: Color(0xFF38BDF8), size: 22),
            label: 'Chat Live',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined, size: 20),
            selectedIcon: Icon(Icons.grid_view_rounded,
                color: Color(0xFF38BDF8), size: 22),
            label: 'Deck',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined, size: 20),
            selectedIcon: Icon(Icons.auto_awesome_rounded,
                color: Color(0xFF38BDF8), size: 22),
            label: 'Overlays',
          ),
        ],
      ),
    );
  }
}


