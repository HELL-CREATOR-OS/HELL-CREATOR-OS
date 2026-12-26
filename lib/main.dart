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
      size: Size(1320, 820),
      minimumSize: Size(960, 660),
      center: true,
      backgroundColor: Color(0xFF090B10),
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
  String _themeMode = 'carbono';
  void _changeTheme(String mode) => setState(() => _themeMode = mode);

  ThemeData _buildTheme() {
    final elevatedBtnStyle = ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0284C7),
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.white12,
        disabledForegroundColor: Colors.white54,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
    final outlinedBtnStyle = OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFFE2E8F0),
        side: const BorderSide(color: Color(0xFF283248)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    if (_themeMode == 'claro') {
      return ThemeData.light().copyWith(
        primaryColor: const Color(0xFF0284C7),
        elevatedButtonTheme: elevatedBtnStyle,
        outlinedButtonTheme: outlinedBtnStyle,
      );
    }

    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF090B10),
      cardColor: const Color(0xFF11151F),
      primaryColor: const Color(0xFF38BDF8),
      dividerColor: const Color(0xFF1E2536),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF090B10),
        elevation: 0,
      ),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF38BDF8),
        secondary: Color(0xFF10B981),
        surface: Color(0xFF11151F),
      ),
      elevatedButtonTheme: elevatedBtnStyle,
      outlinedButtonTheme: outlinedBtnStyle,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HELL CREATOR OS',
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
      backgroundColor: const Color(0xFF090B10),
      body: Center(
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
                      color: const Color(0xFF38BDF8).withOpacity(0.5),
                      width: 2),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'icon.png',
                    width: 96,
                    height: 96,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                        Icons.bolt_rounded,
                        size: 72,
                        color: Color(0xFF38BDF8)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'HELL',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 6,
                  color: Colors.white,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'CREATOR STUDIO',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4,
                  color: Color(0xFF38BDF8),
                ),
              ),
            ],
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
          backgroundColor: const Color(0xFF11151F),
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
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF11151F),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFF283248), width: 1.5)),
          title: Row(
            children: [
              PlatformBrandLogo(platform: platformId, size: 24),
              const SizedBox(width: 10),
              Expanded(
                  child: Text('Ligação $platformName',
                      style: const TextStyle(fontWeight: FontWeight.w900))),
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
                    ? 'Estado: AO VIVO DETETADO'
                    : _radarMonitoredPlatforms.contains(platformId)
                        ? 'Estado: Radar Ativo (Aguardar live...)'
                        : 'Estado: Desligado',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _activePlatforms[platformId] == true
                        ? const Color(0xFF10B981)
                        : Colors.amberAccent),
              ),
              if (!isTiktok) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _selectedEncoder,
                  dropdownColor: const Color(0xFF11151F),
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
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        color: Color(0xFF07090E),
        border: Border(
          bottom: BorderSide(color: Color(0xFF1E2536)),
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
                  'HELL CREATOR STUDIO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.6,
                    color: Colors.white60,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Minimizar',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: const Icon(Icons.remove_rounded, size: 16, color: Colors.white60),
            onPressed: () => windowManager.minimize(),
          ),
          IconButton(
            tooltip: 'Maximizar / Restaurar',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: const Icon(Icons.crop_square_rounded, size: 14, color: Colors.white60),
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
        horizontal: compact ? 10 : 18,
        vertical: compact ? 8 : 10,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF0B0E16),
        border: Border(
          bottom: BorderSide(color: Color(0xFF1E2536)),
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
                    ? const Color(0xFF10B981).withOpacity(0.14)
                    : const Color(0xFF11151F),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: broadcasterOnline
                      ? const Color(0xFF10B981)
                      : const Color(0xFF283248),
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
                      color: broadcasterOnline
                          ? const Color(0xFF10B981)
                          : Colors.white38,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    LocalObsServer.detectedBroadcaster,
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
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isOn
                          ? const Color(0xFF162033)
                          : const Color(0xFF11151F),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isOn
                            ? const Color(0xFF10B981)
                            : (isRadar
                                ? Colors.amberAccent
                                : const Color(0xFF283248)),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PlatformBrandLogo(platform: id, size: 15),
                        const SizedBox(width: 6),
                        Text(
                          handle.isNotEmpty ? '$name (@$handle)' : name,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isOn
                                ? const Color(0xFF10B981)
                                : (isRadar
                                    ? Colors.amberAccent
                                    : Colors.white24),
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

  Widget _buildDesktopHubHome() {
    final baseUrl = 'http://${LocalObsServer.localIp}:${LocalObsServer.port}';
    final totalViewers = LocalObsServer.platformViewers.values
        .fold<int>(0, (acc, v) => acc + v);

    final sources = [
      {
        'title': 'Chat Unificado',
        'path': '/overlay/chat',
        'icon': Icons.chat_bubble_outline_rounded,
        'accent': const Color(0xFF38BDF8),
      },
      {
        'title': 'Alertas & Presentes',
        'path': '/overlay/alerts',
        'icon': Icons.notifications_none_rounded,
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

    final quickActions = [
      {
        'icon': Icons.chat_bubble_rounded,
        'title': 'Chat ao Vivo',
        'sub': 'Feed unificado em tempo real',
        'idx': 1,
      },
      {
        'icon': Icons.dashboard_rounded,
        'title': 'Cockpit de Comando',
        'sub': 'Votações, alertas e pulso',
        'idx': 2,
      },
      {
        'icon': Icons.grid_view_rounded,
        'title': 'Stream Deck',
        'sub': 'Teclas táteis e sons instantâneos',
        'idx': 3,
      },
      {
        'icon': Icons.layers_rounded,
        'title': 'Overlays Studio 3D',
        'sub': 'Palco 9:16 & 16:9 com arraste',
        'idx': 4,
      },
      {
        'icon': Icons.bolt_rounded,
        'title': 'Automações & Presentes',
        'sub': 'Regras de presentes e sons',
        'idx': 5,
      },
      {
        'icon': Icons.record_voice_over_rounded,
        'title': 'Vozes Neurais & TTS',
        'sub': 'Vozes IA, clonagem e regras',
        'idx': 6,
      },
      {
        'icon': Icons.music_note_rounded,
        'title': 'Música DMCA-Free',
        'sub': 'Estações Stream Safe',
        'idx': 7,
      },
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF11151F),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF1E2536)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ESTÚDIO LOCAL ATIVO',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                        color: Color(0xFF38BDF8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Servidor OBS: $baseUrl  ·  $totalViewers espetadores ao vivo',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.forum_rounded,
                    size: 16, color: Color(0xFF818CF8)),
                label: const Text('Discord Oficial'),
                onPressed: _openOfficialDiscordDirect,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'FONTES DE NAVEGADOR (BROWSER SOURCES)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.3,
            color: Colors.white54,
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
            mainAxisExtent: 108,
          ),
          itemBuilder: (_, idx) {
            final item = sources[idx];
            final path = item['path'] as String;
            final accent = item['accent'] as Color;
            final title = item['title'] as String;

            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF11151F),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF1E2536)),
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
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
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
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 28,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        side: BorderSide(color: accent.withOpacity(0.45)),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 13),
                      label: const Text(
                        'Copiar URL',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                      onPressed: () => _copyObsUrl(title, path),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 20),
        const Text(
          'ACESSO RÁPIDO AOS MÓDULOS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.3,
            color: Colors.white54,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: quickActions.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 74,
          ),
          itemBuilder: (_, i) {
            final m = quickActions[i];
            return InkWell(
              onTap: () => setState(() => _selectedIndex = m['idx'] as int),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF11151F),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF1E2536)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF182032),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        m['icon'] as IconData,
                        color: const Color(0xFF38BDF8),
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 10),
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
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            m['sub'] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Colors.white54,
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
                  icon: const Icon(Icons.copy_rounded, size: 16),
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
              OutlinedButton.icon(
                icon: const Icon(Icons.forum_rounded,
                    size: 16, color: Color(0xFF818CF8)),
                label: const Text(
                  'Discord',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
                onPressed: _openOfficialDiscordDirect,
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: _isMuted ? 'Ativar Som/TTS' : 'Silenciar Som/TTS',
                style: IconButton.styleFrom(
                  backgroundColor: _isMuted
                      ? Colors.redAccent.withOpacity(0.22)
                      : const Color(0xFF10B981).withOpacity(0.18),
                ),
                icon: Icon(
                  _isMuted
                      ? Icons.volume_off_rounded
                      : Icons.record_voice_over_rounded,
                  color: _isMuted ? Colors.redAccent : const Color(0xFF10B981),
                  size: 20,
                ),
                onPressed: _toggleMuteState,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.dashboard_rounded, size: 15),
                  label: const Text('Cockpit', style: TextStyle(fontSize: 11)),
                  onPressed: () => setState(() => _selectedIndex = 2),
                ),
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  icon: const Icon(Icons.bolt_rounded, size: 15),
                  label:
                      const Text('Automações', style: TextStyle(fontSize: 11)),
                  onPressed: () => setState(() => _selectedIndex = 5),
                ),
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  icon: const Icon(Icons.record_voice_over_rounded, size: 15),
                  label:
                      const Text('Vozes IA', style: TextStyle(fontSize: 11)),
                  onPressed: () => setState(() => _selectedIndex = 6),
                ),
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  icon: const Icon(Icons.music_note_rounded, size: 15),
                  label: const Text('Música', style: TextStyle(fontSize: 11)),
                  onPressed: () => setState(() => _selectedIndex = 7),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 6, 12, 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF11151F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF1E2536)),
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
                        fontSize: 11,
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
                const Divider(height: 12, color: Color(0xFF1E2536)),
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
                                      color: const Color(0xFF182032),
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
                                              fontWeight: FontWeight.w800,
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
      {'idx': 0, 'icon': Icons.hub_rounded, 'label': 'Hub Estúdio'},
      {'idx': 1, 'icon': Icons.chat_bubble_rounded, 'label': 'Chat ao Vivo'},
      {'idx': 2, 'icon': Icons.dashboard_rounded, 'label': 'Cockpit Comando'},
      {'idx': 3, 'icon': Icons.grid_view_rounded, 'label': 'Stream Deck'},
      {'idx': 4, 'icon': Icons.layers_rounded, 'label': 'Overlays Studio 3D'},
      {'idx': 5, 'icon': Icons.bolt_rounded, 'label': 'Automações & Presentes'},
      {'idx': 6, 'icon': Icons.record_voice_over_rounded, 'label': 'Vozes Neurais & TTS'},
      {'idx': 7, 'icon': Icons.music_note_rounded, 'label': 'Música DMCA-Free'},
    ];

    return Container(
      width: 236,
      decoration: const BoxDecoration(
        color: Color(0xFF0B0E16),
        border: Border(
          right: BorderSide(color: Color(0xFF1E2536)),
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
                          fontSize: 17,
                          letterSpacing: 3,
                          color: Colors.white,
                          height: 1.0,
                        ),
                      ),
                      Text(
                        'CREATOR STUDIO',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 9,
                          letterSpacing: 1.8,
                          color: Color(0xFF38BDF8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFF1E2536)),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: navItems.map((item) {
                final idx = item['idx'] as int;
                final selected = _selectedIndex == idx;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    tileColor: selected
                        ? const Color(0xFF182236)
                        : Colors.transparent,
                    leading: Icon(
                      item['icon'] as IconData,
                      size: 19,
                      color: selected
                          ? const Color(0xFF38BDF8)
                          : Colors.white54,
                    ),
                    title: Text(
                      item['label'] as String,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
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
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.forum_rounded,
                        size: 16, color: Color(0xFF818CF8)),
                    label: const Text(
                      'Discord Oficial',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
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
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isWideDesktop = screenWidth >= 850;
    final activeRoom = _channelCtrl.text.trim().isEmpty
        ? 'default'
        : _channelCtrl.text.trim();

    final List<Widget> screens = <Widget>[
      isWideDesktop ? _buildDesktopHubHome() : _buildMobileCompanionHub(),
      LiveChatFeedScreen(
        chatFeed: _chatFeed,
        activePlatforms: _activePlatforms,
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
        onOpenPlatformSetup: () {
          _openPlatformSetupDialog('tiktok', 'TikTok LIVE');
        },
      ),
      ControlCenterScreen(
        user: widget.user,
        onUserUpdated: widget.onUserUpdated,
        onLogout: widget.onLogout,
        socket: socket,
        platformHandles: _platformHandles,
        activePlatforms: _activePlatforms,
        chatFeed: _chatFeed,
        syncCode: _syncCode,
        isSecondScreenPaired: _isSecondScreenPaired,
        engineHost: _engineHost,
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
            fontSize: 15,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Vozes Neurais & TTS',
            icon: const Icon(Icons.record_voice_over_rounded,
                color: Color(0xFF38BDF8), size: 20),
            onPressed: () => setState(() => _selectedIndex = 6),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex.clamp(0, screens.length - 1),
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        height: 62,
        backgroundColor: const Color(0xFF0B0E16),
        indicatorColor: const Color(0xFF38BDF8).withOpacity(0.22),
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
            icon: Icon(Icons.dashboard_outlined, size: 20),
            selectedIcon: Icon(Icons.dashboard_rounded,
                color: Color(0xFF38BDF8), size: 22),
            label: 'Cockpit',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined, size: 20),
            selectedIcon: Icon(Icons.grid_view_rounded,
                color: Color(0xFF38BDF8), size: 22),
            label: 'Deck',
          ),
        ],
      ),
    );
  }
}
