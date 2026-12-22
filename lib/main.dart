import 'chat_tts_live_engine.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'live_overlays_studio.dart';
import 'app_data.dart';
import 'studio_screens.dart';
import 'deck_and_community.dart';
import 'platform_logos.dart';
import 'account_security.dart';
import 'music_and_social.dart';
import 'actions_studio.dart';
import 'live_connectors.dart';
import 'user_profile_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  WakelockPlus.enable();
  LocalObsServer.start();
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
        foregroundColor: _themeMode == 'claro' ? const Color(0xFF0369A1) : const Color(0xFFE0F2FE),
        side: BorderSide(color: _themeMode == 'claro' ? const Color(0xFF0284C7) : const Color(0xFF38BDF8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
    final textBtnStyle = TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: _themeMode == 'claro' ? const Color(0xFF0284C7) : const Color(0xFF7DD3FC),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    if (_themeMode == 'claro') {
      return ThemeData.light().copyWith(
        primaryColor: const Color(0xFF1D6CE0),
        colorScheme: const ColorScheme.light(primary: Color(0xFF1D6CE0), secondary: Color(0xFF38BDF8)),
        elevatedButtonTheme: elevatedBtnStyle,
        outlinedButtonTheme: outlinedBtnStyle,
        textButtonTheme: textBtnStyle,
      );
    } else if (_themeMode == 'escuro') {
      return ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF07090E),
        cardColor: const Color(0xFF10131C),
        primaryColor: const Color(0xFF3563E9),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF07090E), elevation: 0),
        elevatedButtonTheme: elevatedBtnStyle,
        outlinedButtonTheme: outlinedBtnStyle,
        textButtonTheme: textBtnStyle,
      );
    }
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF050B1E),
      cardColor: const Color(0xFF0B1636),
      primaryColor: const Color(0xFF1E78FF),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF050B1E), elevation: 0),
      colorScheme: const ColorScheme.dark(primary: Color(0xFF1E78FF), secondary: Color(0xFF38BDF8)),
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
      home: SplashScreen(currentTheme: _themeMode, onThemeChanged: _changeTheme),
    );
  }
}


class SplashScreen extends StatefulWidget {
  final String currentTheme;
  final Function(String) onThemeChanged;
  const SplashScreen({super.key, required this.currentTheme, required this.onThemeChanged});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
    Timer(const Duration(milliseconds: 2200), _goNext);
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
            scale: CurvedAnimation(parent: _logoController, curve: Curves.easeOutBack),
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
                          color: const Color(0xFF38BDF8).withOpacity(0.35 + (_pulseController.value * 0.3)),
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
                      width: 116,
                      height: 116,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.local_fire_department, size: 88, color: Color(0xFF38BDF8)),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('HELL', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: 6, color: Colors.white, height: 1.0)),
                const SizedBox(height: 4),
                const Text('CREATOR OS', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 4, color: Color(0xFF38BDF8))),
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

  const AuthGateScreen({super.key, required this.initialUser, required this.currentTheme, required this.onThemeChanged});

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
    if (_user != null && (methods == null || (methods is List && methods.isEmpty))) {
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
  String _appLang = 'pt';
  late IO.Socket socket;
   final Map<String, LivePlatformConnector> _platformConnectors = <String, LivePlatformConnector>{};
  static const String _currentAppVersion = '1.0.1';


  final FlutterTts flutterTts = FlutterTts();
  final AudioPlayer sfxAudioPlayer = AudioPlayer();
  final AudioPlayer bgMusicPlayer = AudioPlayer();
  final AudioRecorder _voiceRecorder = AudioRecorder();
  final HellChatTtsController _globalChatTts = HellChatTtsController();
  String _engineHost = '127.0.0.1';
  int _enginePort = 3000;

  final TextEditingController _channelCtrl = TextEditingController();
  final TextEditingController _streamKeyCtrl = TextEditingController();
  final Map<String, bool> _activePlatforms = {
    'tiktok': false,
    'twitch': false,
    'youtube': false,
    'kick': false,
  };
  String _selectedPlatform = 'tiktok';
  String _selectedEncoder = 'Direto no Telemóvel / Tablet';
  bool _isMuted = false;

  bool _ttsEnabled = true;
  double _speechRate = 0.50;
  double _voicePitch = 0.85;
  double _voiceVolume = 1.0;

  bool _allGiftsEnabled = true;
  late String _syncCode;
  bool _isSecondScreenPaired = false;
  int _sponsorIndex = 0;
  Timer? _sponsorTimer;

  final List<Map<String, dynamic>> _alertsList = [
    {'id': 'a1', 'trigger': 'follow', 'name': 'Novo Seguidor', 'enabled': true, 'ttsThank': true, 'customVoicePath': null, 'media': DefaultMediaLibrary.builtInGifsAndPngs[0]['url']!, 'sound': ''},
    {'id': 'a2', 'trigger': 'like500', 'name': 'Meta de Gostos da Live', 'enabled': true, 'ttsThank': true, 'customVoicePath': null, 'media': DefaultMediaLibrary.builtInGifsAndPngs[1]['url']!, 'sound': ''},
    {'id': 'a3', 'trigger': 'sub', 'name': 'Novo Subscritor', 'enabled': true, 'ttsThank': true, 'customVoicePath': null, 'media': DefaultMediaLibrary.builtInGifsAndPngs[2]['url']!, 'sound': ''},
    {'id': 'a4', 'trigger': 'share', 'name': 'Partilha da Live', 'enabled': true, 'ttsThank': true, 'customVoicePath': null, 'media': DefaultMediaLibrary.builtInGifsAndPngs[3]['url']!, 'sound': ''},
  ];

  final List<Map<String, dynamic>> _goalsList = [
    {'id': 'm1', 'title': 'Meta de Gostos da Live', 'target': 5000, 'current': 1250, 'overlayType': 'tiktok_heart'},
    {'id': 'm2', 'title': 'Novos Seguidores Hoje', 'target': 100, 'current': 42, 'overlayType': 'tikfinity_neon'},
  ];

  final List<Map<String, String>> _chatFeed = [];
  List<Map<String, String>> _sounds = [];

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
    _sponsorTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (mounted && SponsorBannerManager.activeSponsors.isNotEmpty) {
        setState(() => _sponsorIndex = (_sponsorIndex + 1) % SponsorBannerManager.activeSponsors.length);
      }
    });
  }

  @override
  void dispose() {
    _sponsorTimer?.cancel();
    super.dispose();
  }
  Future<void> _checkRemoteAppUpdates() async {
    final cfg = await LivePlatformConnector.fetchRemoteConfig();
    if (!mounted || cfg.isEmpty) return;
    final latest = (cfg['latestVersion'] ?? _currentAppVersion).toString().trim();
    final notes = (cfg['releaseNotes'] ?? '').toString();
    final url = (cfg['downloadUrl'] ?? 'https://github.com').toString();
    if (latest.isNotEmpty && latest != _currentAppVersion) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF0A1433),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFF38BDF8))),
          title: Text('🚀 Nova Atualização (v$latest)', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
          content: Text('Está disponível uma nova versão do HELL CREATOR OS.\n\n$notes', style: const TextStyle(fontSize: 12.5, color: Colors.white70)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Mais Tarde')),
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
            _chatFeed.insert(0, {'platform': plat, 'user': user, 'msg': msg, 'type': type});
            if (_chatFeed.length > 80) _chatFeed.removeLast();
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
      _appLang = prefs.getString('app_lang') ?? 'pt';
      _ttsEnabled = prefs.getBool('tts_enabled') ?? true;
      _speechRate = prefs.getDouble('tts_rate') ?? 0.50;
      _voicePitch = prefs.getDouble('tts_pitch') ?? 0.85;
      _voiceVolume = prefs.getDouble('tts_volume') ?? 1.0;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('channel_user', _channelCtrl.text.trim());
    await prefs.setString('app_lang', _appLang);
    await prefs.setBool('tts_enabled', _ttsEnabled);
    await prefs.setDouble('tts_rate', _speechRate);
    await prefs.setDouble('tts_pitch', _voicePitch);
    await prefs.setDouble('tts_volume', _voiceVolume);
  }

   Future<void> _speakRealVoice(String text) async {
    if (_isMuted || text.trim().isEmpty) return;
    await HellChatTtsController.speakGlobal(text);
  }



    void _initConnectors() {
    final serverUri = Uri(scheme: 'http', host: _engineHost, port: _enginePort).toString();
    socket = IO.io(
      serverUri,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );

    socket.onConnect((_) {
      final room = _channelCtrl.text.trim().isEmpty ? 'default' : _channelCtrl.text.trim();
      socket.emit('join_room', room);
      _platformHandles.forEach((plat, handle) {
        if (handle.trim().isNotEmpty) {
          socket.emit('connect_platform', {'platform': plat, 'username': handle.trim()});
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
      final badge = isGift ? 'GIFT' : (type == 'sub' ? 'SUB' : (type == 'follow' ? 'FOLLOW' : ''));

      final chatMsg = HellLiveChatMessage(
        id: 'srv_${DateTime.now().microsecondsSinceEpoch}',
        platform: plat,
        sender: user,
        text: msg,
        badge: badge,
        isGiftOrDonation: isGift,
        giftInfo: giftName.isNotEmpty ? giftName : (plat == 'donation' ? 'Doação' : ''),
        timestamp: DateTime.now(),
      );

      if (!_isMuted) {
        _globalChatTts.ingestIncomingMessage(chatMsg);
      }

      setState(() {
        _chatFeed.insert(0, {'platform': plat, 'user': user, 'msg': msg, 'type': type});
        if (_chatFeed.length > 80) _chatFeed.removeLast();
      });

      if (isGift) {
        LocalObsServer.pushAlert(user, '$giftName $msg'.trim(), '');
      }
    });

    socket.on('likes_total', (total) {
      if (total is num) {
        LocalObsServer.platformViewers['TikTok'] = total.toInt();
        if (mounted) setState(() {});
      }
    });

    socket.on('status', (st) {
      if (!mounted || st is! Map) return;
      final plat = (st['platform'] ?? '').toString();
      final connected = st['connected'] == true;
      if (plat.isNotEmpty) {
        setState(() => _activePlatforms[plat] = connected);
      }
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
      _showSnack('Todos os sons e alertas foram silenciados.');
    } else {
      _showSnack('Sons e alertas ativos.');
    }
  }

  void _showSnack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
  }
  final Map<String, String> _platformHandles = <String, String>{};
  final Set<String> _radarMonitoredPlatforms = <String>{};
  Timer? _liveRadarTimer;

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

  Future<bool> _checkRealLiveEndpoint(String platformId, String rawHandle) async {
    final clean = rawHandle.replaceAll('@', '').trim();
    if (clean.isEmpty) return false;
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      Uri uri;
      if (platformId == 'tiktok') {
        uri = Uri.parse('https://tiktok.com');
      } else if (platformId == 'twitch') {
        uri = Uri.parse('https://decapi.me');
      } else if (platformId == 'kick') {
        uri = Uri.parse('https://kick.com');
      } else {
        uri = Uri.parse('https://youtube.com');
      }
      final req = await client.getUrl(uri);
      req.headers.set('User-Agent', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36');
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      client.close();

      if (platformId == 'twitch') {
        final low = body.toLowerCase();
        return res.statusCode == 200 && !low.contains('offline') && !low.contains('error') && low.trim().isNotEmpty;
      } else if (platformId == 'kick') {
        return res.statusCode == 200 && body.contains('"livestream":{');
      } else if (platformId == 'tiktok') {
        return res.statusCode == 200 && (body.contains('"status":2') || body.contains('"roomId":"'));
      } else {
        return res.statusCode == 200 && body.contains('"isLiveNow":true');
      }
    } catch (_) {
      return false;
    }
  }

  Future<void> _verifyPlatformRealLiveStatus(String platformId, String handle, {bool silent = false}) async {
    final isActuallyLive = await _checkRealLiveEndpoint(platformId, handle);
    if (!mounted) return;
    final wasLive = _activePlatforms[platformId] == true;
    setState(() {
      _activePlatforms[platformId] = isActuallyLive;
    });
    if (isActuallyLive && !wasLive) {
    await _getConnector(platformId).connect(platformId, handle);
      _showSnack('🟢 $platformId (@$handle) entrou AO VIVO! App ativada automaticamente.');
    } else if (!isActuallyLive && wasLive) {
    await _getConnector(platformId).disconnect();
      _showSnack('⚫ $platformId (@$handle) terminou a live.');
    } else if (!silent && !isActuallyLive) {
      _showSnack('Radar ativo para $platformId (@$handle) — ficará ONLINE assim que iniciares live.');
    }
  }

  void _handlePlatformTap(String platformId, String platformName) {
    setState(() => _selectedPlatform = platformId);
    _openPlatformSetupDialog(platformId, platformName);
  }

  void _openPlatformSetupDialog(String platformId, String platformName) async {
    final isTiktok = platformId == 'tiktok';
    final prefs = await SharedPreferences.getInstance();
    final savedHandle = _platformHandles[platformId] ?? prefs.getString('hell_platform_handle_$platformId') ?? '';
    _platformHandles[platformId] = savedHandle;
    final individualCtrl = TextEditingController(text: savedHandle);
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFF38BDF8), width: 1.5)),
          title: Row(
            children: <Widget>[
              PlatformBrandLogo(platform: platformId, size: 28),
              const SizedBox(width: 12),
              Expanded(child: Text('Conta $platformName', style: const TextStyle(fontWeight: FontWeight.bold))),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(
                  controller: individualCtrl,
                  decoration: InputDecoration(
                    labelText: 'Utilizador / Canal Exclusivo ($platformName)',
                    prefixIcon: const Icon(Icons.alternate_email),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _activePlatforms[platformId] == true
                      ? 'Estado atual: 🟢 AO VIVO DETETADO'
                      : _radarMonitoredPlatforms.contains(platformId)
                          ? 'Estado atual: 🟡 Radar Ativo (Aguardando início da live...)'
                          : 'Estado atual: ⚫ Offline (Guarda a conta para ativar o Radar Automático)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _activePlatforms[platformId] == true ? Colors.greenAccent : Colors.amberAccent,
                  ),
                ),
                if (!isTiktok) ...<Widget>[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _selectedEncoder,
                    dropdownColor: const Color(0xFF0B1636),
                    decoration: const InputDecoration(labelText: 'Software de Transmissão', isDense: true, border: OutlineInputBorder()),
                    items: const <DropdownMenuItem<String>>[
                      DropdownMenuItem(value: 'Direto no Telemóvel / Tablet', child: Text('App Oficial / Telemóvel / Tablet')),
                      DropdownMenuItem(value: 'OBS Studio / PC', child: Text('OBS Studio / Streamlabs / PC')),
                    ],
                    onChanged: (v) => setDialogState(() => _selectedEncoder = v ?? 'Direto no Telemóvel / Tablet'),
                  ),
                ],
              ],
            ),
          ),
          actions: <Widget>[
            if (_radarMonitoredPlatforms.contains(platformId) || _activePlatforms[platformId] == true)
              TextButton(
                onPressed: () {
                  setState(() {
                    _radarMonitoredPlatforms.remove(platformId);
                    _activePlatforms[platformId] = false;
                  });
                 _getConnector(platformId).disconnect();
                  Navigator.pop(ctx);
                  _showSnack('Radar de $platformName desligado.');
                },
                child: const Text('Desligar Radar', style: TextStyle(color: Colors.redAccent)),
              ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E78FF)),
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
              child: const Text('Guardar & Ativar Radar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }


   BoxDecoration _neonCard() => BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF13275E), Color(0xFF0A1433), Color(0xFF050B1E)],
          stops: [0.0, 0.55, 1.0],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.45), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.65),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: const Color(0xFF1E78FF).withOpacity(0.18),
            blurRadius: 16,
            spreadRadius: 0.5,
          ),
        ],
      );

  Widget _menuTile(IconData icon, String title, VoidCallback onTap, {String? badge}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 11),
        decoration: _neonCard(),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 14,
                right: 14,
                child: Container(
                  height: 1.5,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.transparent, Colors.white.withOpacity(0.55), Colors.transparent],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF38BDF8).withOpacity(0.12),
                        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.4)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF38BDF8).withOpacity(0.35),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Icon(icon, color: const Color(0xFF38BDF8), size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, letterSpacing: 0.3),
                      ),
                    ),
                    if (badge != null)
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF1E78FF), Color(0xFF0284C7)]),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white24, width: 0.8),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF38BDF8).withOpacity(0.4),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Text(badge, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                      ),
                    const Icon(Icons.chevron_right_rounded, color: Colors.white70),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  
         Widget _buildHomeTab() {
    final platforms = [
      {'id': 'tiktok', 'name': 'TikTok'},
      {'id': 'twitch', 'name': 'Twitch'},
      {'id': 'youtube', 'name': 'YouTube'},
      {'id': 'kick', 'name': 'Kick'},
    ];

       final menuItems = [
      _menuTile(Icons.dashboard_customize_outlined, 'Centro de Comando', () => setState(() => _selectedIndex = 1), badge: 'LIVE & PAINEL'),
      _menuTile(Icons.grid_view_rounded, 'Stream Deck HELL', () => setState(() => _selectedIndex = 2), badge: 'CONTROLADOR 3D'),
      _menuTile(Icons.auto_awesome_rounded, 'Overlays Studio', () => setState(() => _selectedIndex = 3), badge: 'OBS & TIKTOK'),
      _menuTile(Icons.bolt_outlined, 'Automações', () => setState(() => _selectedIndex = 4), badge: 'PRESENTES & REGRAS'),
      _menuTile(Icons.record_voice_over_outlined, 'Chat & Voz TTS', () => setState(() => _selectedIndex = 5), badge: 'VOZES & CHAT'),
      _menuTile(Icons.music_note_outlined, 'Música', () => setState(() => _selectedIndex = 6), badge: 'PLAYER'),
      _menuTile(Icons.movie_filter_outlined, 'Fábrica de Conteúdos', () => setState(() => _selectedIndex = 7), badge: 'CLIPES 9:16'),
      _menuTile(Icons.hub_rounded, 'Integrações & Estúdio', () => setState(() => _selectedIndex = 8), badge: 'OBS & CONTAS'),
      _menuTile(Icons.info_outline, 'Informações', () => setState(() => _selectedIndex = 9), badge: 'GUIA & FAQ'),
    ];


    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 650;
        final cols = constraints.maxWidth >= 1050 ? 3 : (isWide ? 2 : 1);

      final deckCard = Container(
      padding: EdgeInsets.fromLTRB(isWide ? 18 : 12, 12, isWide ? 18 : 12, isWide ? 14 : 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF132B68), Color(0xFF0B193D), Color(0xFF04091A)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.55), width: 1.5),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.65), blurRadius: 18, offset: const Offset(0, 8)),
          BoxShadow(color: const Color(0xFF1E78FF).withOpacity(0.22), blurRadius: 22, spreadRadius: 1),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF050D24),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black, width: 2),
          boxShadow: [BoxShadow(color: const Color(0xFF38BDF8).withOpacity(0.14), blurRadius: 8)],
        ),
               child: LayoutBuilder(
          builder: (ctx, box) {
            final double tileW = (box.maxWidth - 30) / 4;
            final double targetH = (tileW * 1.12).clamp(96.0, 148.0);
            final double ratio = (tileW / targetH).clamp(0.78, 1.25);
            return GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: ratio,
              children: platforms.map((p) {
                final id = p['id']!;
                final name = p['name']!;
                final isOnline = _activePlatforms[id] == true;
                return PlatformGlassTile(
                  platform: id,
                  label: name,
                  isActive: isOnline,
                  onTap: () => _handlePlatformTap(id, name),
                  onLongPress: () => _openPlatformSetupDialog(id, name),
                );
              }).toList(),
            );
          },
        ),
      ),
    );

    final deckPanel = isWide
        ? SizedBox(width: double.infinity, child: deckCard)
        : Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: deckCard));

    return ListView(
      padding: EdgeInsets.fromLTRB(isWide ? 24 : 14, 12, isWide ? 24 : 14, 24),
      children: [
      
        deckPanel,
        const SizedBox(height: 12),
                    Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(colors: [Color(0xFF312E81), Color(0xFF1E1B4B)]),
                border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.55)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.headset_mic_rounded, color: Colors.white, size: 22),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Comunidade Oficial Discord', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Colors.white)),
                        Text('Partilha packs de teclas, overlays e tira dúvidas ao vivo', style: TextStyle(fontSize: 10.5, color: Colors.white70)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5865F2),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onPressed: () => launchUrl(Uri.parse('https://discord.gg'), mode: LaunchMode.externalApplication),
                    child: const Text('Entrar', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            ),

        if (cols == 1)
          ...menuItems
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: menuItems.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 14,
              mainAxisSpacing: 4,
              mainAxisExtent: 74,
            ),
            itemBuilder: (_, i) => menuItems[i],
          ),
      ],
    );
    } 
    );  
  }
    
  Widget _buildGameModeScreen() {
    final isSingleDevice = !_isSecondScreenPaired;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _neonCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('🎮 HELL Modo de Jogo (Deteção Automática)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5, color: Color(0xFF38BDF8))),
              const SizedBox(height: 8),
              Text(
                isSingleDevice
                    ? '• Equipamento detetado: Aparelho Único.\n• Ao minimizar a app para jogar, o Modo Invisível entra automaticamente sem janelas no ecrã — apenas voz HELL VOICE e alertas nos auriculares.'
                    : '• Equipamento detetado: 2 Aparelhos Sincronizados.\n• Este ecrã permanece limpo para o jogo enquanto o 2.º aparelho controla o Stream Deck Pro.',
                style: const TextStyle(fontSize: 12.5, color: Colors.white70, height: 1.5),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Volume Independente da Voz:', style: TextStyle(fontSize: 12.5)),
                  Expanded(
                    child: Slider(
                                            value: _voiceVolume,
                      min: 0.0,
                      max: 1.0,
                      onChanged: (v) {
                        setState(() => _voiceVolume = v);
                        _saveSettings();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

   Widget _buildSettingsTab() {
    final obsUrl = 'http://${LocalObsServer.localIp}:${LocalObsServer.port}/overlay';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _neonCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.sensors_rounded, color: Color(0xFF38BDF8), size: 22),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('PONTE OBS STUDIO · TIKTOK STUDIO · STREAMLABS', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Cola este endereço como Fonte de Navegador (Browser Source) transparente no teu PC para receberes todos os overlays, alertas e roleta em tempo real:',
                style: TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.35),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF04091A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SelectableText(obsUrl, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Colors.greenAccent)),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: obsUrl));
                        _showSnack('✅ Link Browser Source copiado!');
                      },
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text('Copiar', style: TextStyle(fontSize: 11.5)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _neonCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.cast_connected_rounded, color: Color(0xFFA855F7), size: 22),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('SINCRONIZAR 2.º EQUIPAMENTO (TELEMÓVEL / TABLET)', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: Color(0xFFA855F7))),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Usa este código no segundo telemóvel ou tablet para controlar o Stream Deck HELL e os clipes à distância em tempo real:',
                style: TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.35),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SelectableText(_syncCode, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2, color: Colors.white)),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFA855F7)),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _syncCode));
                      _showSnack('✅ Código de sincronização copiado!');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 15),
                    label: const Text('Copiar Código', style: TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _neonCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Idioma da Aplicação', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _appLang,
                dropdownColor: const Color(0xFF0B1636),
                items: const [
                  DropdownMenuItem(value: 'pt', child: Text('Português (Portugal)')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'es', child: Text('Español')),
                ],
                onChanged: (v) async {
                  if (v != null) {
                    setState(() => _appLang = v);
                    await _saveSettings();
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: _neonCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(padding: EdgeInsets.only(left: 12, top: 4, bottom: 4), child: Text('Tema Visual', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold))),
              RadioListTile<String>(activeColor: const Color(0xFF38BDF8), title: const Text('Azul Néon (Padrão)'), value: 'azul', groupValue: widget.currentTheme, onChanged: (v) => widget.onThemeChanged(v!)),
              RadioListTile<String>(activeColor: const Color(0xFF38BDF8), title: const Text('Escuro Profundo'), value: 'escuro', groupValue: widget.currentTheme, onChanged: (v) => widget.onThemeChanged(v!)),
              RadioListTile<String>(activeColor: const Color(0xFF38BDF8), title: const Text('Claro'), value: 'claro', groupValue: widget.currentTheme, onChanged: (v) => widget.onThemeChanged(v!)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = UserAccountManager.isOwnerEmail(widget.user['email']);
          final titles = [
      'HELL CREATOR OS',
      'Centro de Comando',
      'Stream Deck HELL',
      'Overlays Studio',
      'Automações',
      'Chat & Voz TTS',
      'Música',
      'Fábrica de Conteúdos',
      'Integrações & Estúdio',
      'Informações',
    ];

        final screens = [
      _buildHomeTab(),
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
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('hell_engine_host', newHost);
          setState(() => _engineHost = newHost);
          socket.dispose();
          _initConnectors();
          _showSnack('Motor ligado ao IP: $newHost');
        },
        onTogglePlatformLive: (platId, isNowOn) async {
          setState(() => _activePlatforms[platId] = isNowOn);
          final handle = (_platformHandles[platId] ?? '').trim();
          if (isNowOn && handle.isNotEmpty) {
  await _getConnector(platId).connect(platId, handle);
} else if (!isNowOn) {
  await _getConnector(platId).disconnect();
}

        },
        onValidateSyncCode: (code) {
          if (code.isNotEmpty) {
            setState(() => _isSecondScreenPaired = true);
            _showSnack('Aparelho Sincronizado! Streamdeck HELL ativo.');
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
          onSpeakVoice: (txt) => _speakRealVoice(txt),
          onStateChanged: () => setState(() {}),
        ),
        buildOfficialVoiceScreen: () => HellChatAndTtsLiveScreen(currentUser: widget.user),
        buildOfficialMusicScreen: () => MusicBackgroundScreen(bgPlayer: bgMusicPlayer),
      ),

            const SizedBox.shrink(),
      const LiveOverlaysStudioScreen(),
      ActionsStudioTab(
        alertsList: _alertsList,
        goalsList: _goalsList,
        sounds: _sounds,
        sfxPlayer: sfxAudioPlayer,
        voiceRecorder: _voiceRecorder,
        allGiftsEnabled: _allGiftsEnabled,
        onToggleAllGifts: (v) => setState(() => _allGiftsEnabled = v),
        onSpeakVoice: (txt) => _speakRealVoice(txt),
        onStateChanged: () => setState(() {}),
      ),
            Column(children: <Widget>[
        Expanded(child: HellChatAndTtsLiveScreen(currentUser: widget.user)),
      ]),
      Column(children: <Widget>[
        Expanded(child: MusicBackgroundScreen(bgPlayer: bgMusicPlayer)),
      ]),
      const ContentFactoryScreen(),
      _buildSettingsTab(),

      const HellInfoHubScreen(),
    ];

    final sponsor = SponsorBannerManager.activeSponsors.isNotEmpty
        ? SponsorBannerManager.activeSponsors[_sponsorIndex % SponsorBannerManager.activeSponsors.length]
        : null;

    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedIndex != 0) setState(() => _selectedIndex = 0);
      },
      child: _selectedIndex == 2
          ? StreamDeckScreen(
              socket: socket,
              activeRoom: _channelCtrl.text.trim(),
              generatedCode: _syncCode,
              pairedRoom: _isSecondScreenPaired ? _syncCode : null,
              isMuted: _isMuted,
              onToggleMute: _toggleMuteState,
              onGenerateCode: () {},
              onJoinWithCode: (code) => setState(() => _isSecondScreenPaired = code.isNotEmpty),
              onSendCommand: (cmd, val) async {
                if (cmd == 'music_toggle') await MusicDeckController.togglePlayPause();
                if (cmd == 'music_next') await MusicDeckController.nextTrack();
                if (cmd == 'sound_clap' && !_isMuted) await sfxAudioPlayer.play(UrlSource(DefaultMediaLibrary.onlineSoundsRepository.first['url']!));
                if (cmd == 'sound_horn' && !_isMuted) await sfxAudioPlayer.play(UrlSource(DefaultMediaLibrary.onlineSoundsRepository.last['url']!));
              },
              onMinimizeDeck: () => setState(() => _selectedIndex = 0),
            )
          : Scaffold(
              appBar: AppBar(
                centerTitle: true,
                       leading: _selectedIndex == 0
            ? TopLeftProfileAvatarButton(
                user: widget.user,
                onUserUpdated: (updated) {
                  setState(() {
                    widget.user.clear();
                    widget.user.addAll(updated);
                  });
                },
                onAccountDeletedOrSuspended: () {
                  if (mounted) {
                    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                  }
                },
              )
            : IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => _selectedIndex = 0)),
                            title: _selectedIndex == 0
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('HELL', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 21, letterSpacing: 4.5, color: Colors.white, height: 1.0)),
                            const Text('CREATOR', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 10, letterSpacing: 3.2, color: Color(0xFF38BDF8), height: 1.15)),
                            const SizedBox(height: 3),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A1433),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.35), width: 0.8),
                              ),
                              child: const Text(
                                'UM CRIADOR • VÁRIAS PLATAFORMAS • CONTROLO TOTAL',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 8.0, letterSpacing: 1.0, color: Colors.white70),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Text(
                        titles[_selectedIndex],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5),
                      ),

                      actions: [
          IconButton(
            tooltip: 'Terminar Sessão (Logout)',
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            onPressed: () async {
              await UserAccountManager.logout();
              if (mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
              }
            },
          ),
        ],
              ),
                            body: screens[_selectedIndex],

              bottomNavigationBar: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (sponsor != null)
                    GestureDetector(
                      onTap: () => launchUrl(Uri.parse(sponsor['url']!), mode: LaunchMode.externalApplication),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0B1636),
                          border: Border(top: BorderSide(color: const Color(0xFF38BDF8).withOpacity(0.35))),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.campaign_outlined, size: 14, color: Color(0xFF38BDF8)),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                sponsor['title']!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10.5, color: Colors.white70, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                 
                ],
              ),
            ),
    );
  }
}
