import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'live_connectors.dart';

class LiveSupporter {
  final String name;
  final int coins;
  final int likes;
  final Color accent;

  LiveSupporter({
    required this.name,
    required this.coins,
    required this.likes,
    required this.accent,
  });

  LiveSupporter copyWith({int? coins, int? likes}) => LiveSupporter(
        name: name,
        coins: coins ?? this.coins,
        likes: likes ?? this.likes,
        accent: accent,
      );
}

class JarBallParticle {
  double x;
  double y;
  double vy;
  final double radius;
  final Color color;
  final String initial;

  JarBallParticle({
    required this.x,
    required this.y,
    required this.vy,
    required this.radius,
    required this.color,
    required this.initial,
  });
}

class LiveOverlaysStudioScreen extends StatefulWidget {
  final Function(String, dynamic)? onSendDeckCommand;

  const LiveOverlaysStudioScreen({super.key, this.onSendDeckCommand});

  @override
  State<LiveOverlaysStudioScreen> createState() => _LiveOverlaysStudioScreenState();
}

class _LiveOverlaysStudioScreenState extends State<LiveOverlaysStudioScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  final FlutterTts _tts = FlutterTts();

  bool _isVerticalStage = true;
  final Map<String, Offset> _widgetPositions = <String, Offset>{
    'podium_coins': const Offset(0.06, 0.06),
    'multi_goal': const Offset(0.06, 0.28),
    'gift_jar': const Offset(0.60, 0.45),
    'sponsor_rotator': const Offset(0.06, 0.80),
  };

  final Map<String, bool> _enabledOverlays = <String, bool>{
    'podium_coins': true,
    'gift_jar': true,
    'multi_goal': true,
    'tug_of_war': true,
    'sponsor_rotator': true,
    'tts_chat': true,
  };

  final List<LiveSupporter> _supporters = <LiveSupporter>[
    LiveSupporter(name: 'Maitii', coins: 1850, likes: 9800, accent: const Color(0xFFF59E0B)),
    LiveSupporter(name: 'AnaVIP', coins: 1340, likes: 8700, accent: const Color(0xFF38BDF8)),
    LiveSupporter(name: 'EndGame', coins: 860, likes: 7600, accent: const Color(0xFFEC4899)),
  ];

  List<Map<String, String>> _creatorSponsors = <Map<String, String>>[
    {'brand': 'CÓDIGO CRIADOR', 'text': 'Usa o código HELL na loja oficial!', 'color': '0xFF38BDF8'},
    {'brand': 'DISCORD OFICIAL', 'text': 'Junta-te ao nosso servidor ao vivo!', 'color': '0xFF6366F1'},
  ];
  int _activeSponsorIndex = 0;
  Timer? _sponsorTimer;

  final List<JarBallParticle> _jarBalls = <JarBallParticle>[];
  Timer? _physicsTimer;

  String? _activeBannerType;
  String _activeBannerUser = '';
  String _activeBannerDetail = '';
  Timer? _bannerTimer;

  int _goalLevel = 1;
  int _goalCurrent = 34;
  int _goalTarget = 50;
  final String _goalTitle = 'Meta de Novos Seguidores';

  double _tugRatio = 0.54;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
    _loadSponsors();
    _seedInitialJarBalls();
    _startJarPhysics();
    _startSponsorRotation();
  }

  Future<void> _loadSponsors() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('hell_creator_sponsors_v1');
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List;
        if (mounted) {
          setState(() {
            _creatorSponsors = list.map((e) => Map<String, String>.from(e as Map)).toList();
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _saveSponsors() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('hell_creator_sponsors_v1', jsonEncode(_creatorSponsors));
  }

  void _startSponsorRotation() {
    _sponsorTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!mounted || _creatorSponsors.isEmpty || _enabledOverlays['sponsor_rotator'] != true) return;
      setState(() {
        _activeSponsorIndex = (_activeSponsorIndex + 1) % _creatorSponsors.length;
      });
    });
  }

  void _seedInitialJarBalls() {
    final colors = [const Color(0xFFF59E0B), const Color(0xFF38BDF8), const Color(0xFFEC4899), const Color(0xFF22C55E)];
    final letters = ['M', 'A', 'E', 'B'];
    final rng = Random(7);
    for (int i = 0; i < 12; i++) {
      _jarBalls.add(
        JarBallParticle(
          x: 0.24 + rng.nextDouble() * 0.52,
          y: 0.55 + rng.nextDouble() * 0.34,
          vy: 0,
          radius: 8.5,
          color: colors[i % colors.length],
          initial: letters[i % letters.length],
        ),
      );
    }
  }

  void _startJarPhysics() {
    _physicsTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
      if (!mounted || _jarBalls.isEmpty) return;
      bool changed = false;
      for (int i = 0; i < _jarBalls.length; i++) {
        final b = _jarBalls[i];
        final double floorY = 0.88 - ((i ~/ 5) * 0.11).clamp(0.0, 0.62);
        if (b.y < floorY) {
          b.vy += 0.008;
          b.y = (b.y + b.vy).clamp(0.05, floorY);
          if (b.y >= floorY) {
            b.vy = -b.vy * 0.28;
            if (b.vy.abs() < 0.005) b.vy = 0;
          }
          changed = true;
        }
      }
      if (changed) setState(() {});
    });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _physicsTimer?.cancel();
    _bannerTimer?.cancel();
    _sponsorTimer?.cancel();
    _tts.stop();
    super.dispose();
  }

  void _triggerCelebrationBanner({
    required String type,
    required String user,
    required String detail,
    String? ttsLine,
  }) {
    _bannerTimer?.cancel();
    HapticFeedback.heavyImpact();
    setState(() {
      _activeBannerType = type;
      _activeBannerUser = user;
      _activeBannerDetail = detail;
    });

    if (_enabledOverlays['tts_chat'] == true && ttsLine != null && ttsLine.isNotEmpty) {
      _speakChatLine(ttsLine);
    }

    _bannerTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _activeBannerType = null);
    });
  }

  Future<void> _speakChatLine(String text) async {
    try {
      await _tts.stop();
      await _tts.setLanguage('pt-PT');
      await _tts.setPitch(1.05);
      await _tts.setSpeechRate(0.54);
      await _tts.speak(text);
    } catch (_) {}
  }

  void _openAddSponsorDialog() {
    final brandCtrl = TextEditingController();
    final textCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF060C1F),
        title: const Text('Novo Banner / Código', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: brandCtrl, decoration: const InputDecoration(labelText: 'Marca / Código', isDense: true)),
            const SizedBox(height: 8),
            TextField(controller: textCtrl, decoration: const InputDecoration(labelText: 'Mensagem no Overlay', isDense: true)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              if (brandCtrl.text.trim().isNotEmpty && textCtrl.text.trim().isNotEmpty) {
                setState(() {
                  _creatorSponsors.add({
                    'brand': brandCtrl.text.trim().toUpperCase(),
                    'text': textCtrl.text.trim(),
                    'color': '0xFF38BDF8',
                  });
                  _activeSponsorIndex = _creatorSponsors.length - 1;
                });
                _saveSponsors();
                Navigator.pop(ctx);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'live_connectors.dart';

class LiveSupporter {
  final String name;
  final int coins;
  final int likes;
  final Color accent;

  LiveSupporter({
    required this.name,
    required this.coins,
    required this.likes,
    required this.accent,
  });

  LiveSupporter copyWith({int? coins, int? likes}) => LiveSupporter(
        name: name,
        coins: coins ?? this.coins,
        likes: likes ?? this.likes,
        accent: accent,
      );
}

class JarBallParticle {
  double x;
  double y;
  double vy;
  final double radius;
  final Color color;
  final String initial;

  JarBallParticle({
    required this.x,
    required this.y,
    required this.vy,
    required this.radius,
    required this.color,
    required this.initial,
  });
}

class LiveOverlaysStudioScreen extends StatefulWidget {
  final Function(String, dynamic)? onSendDeckCommand;

  const LiveOverlaysStudioScreen({super.key, this.onSendDeckCommand});

  @override
  State<LiveOverlaysStudioScreen> createState() => _LiveOverlaysStudioScreenState();
}

class _LiveOverlaysStudioScreenState extends State<LiveOverlaysStudioScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  final FlutterTts _tts = FlutterTts();

  bool _isVerticalStage = true;
  final Map<String, Offset> _widgetPositions = <String, Offset>{
    'podium_coins': const Offset(0.06, 0.06),
    'multi_goal': const Offset(0.06, 0.28),
    'gift_jar': const Offset(0.60, 0.45),
    'sponsor_rotator': const Offset(0.06, 0.80),
  };

  final Map<String, bool> _enabledOverlays = <String, bool>{
    'podium_coins': true,
    'gift_jar': true,
    'multi_goal': true,
    'tug_of_war': true,
    'sponsor_rotator': true,
    'tts_chat': true,
  };

  final List<LiveSupporter> _supporters = <LiveSupporter>[
    LiveSupporter(name: 'Maitii', coins: 1850, likes: 9800, accent: const Color(0xFFF59E0B)),
    LiveSupporter(name: 'AnaVIP', coins: 1340, likes: 8700, accent: const Color(0xFF38BDF8)),
    LiveSupporter(name: 'EndGame', coins: 860, likes: 7600, accent: const Color(0xFFEC4899)),
  ];

  List<Map<String, String>> _creatorSponsors = <Map<String, String>>[
    {'brand': 'CÓDIGO CRIADOR', 'text': 'Usa o código HELL na loja oficial!', 'color': '0xFF38BDF8'},
    {'brand': 'DISCORD OFICIAL', 'text': 'Junta-te ao nosso servidor ao vivo!', 'color': '0xFF6366F1'},
  ];
  int _activeSponsorIndex = 0;
  Timer? _sponsorTimer;

  final List<JarBallParticle> _jarBalls = <JarBallParticle>[];
  Timer? _physicsTimer;

  String? _activeBannerType;
  String _activeBannerUser = '';
  String _activeBannerDetail = '';
  Timer? _bannerTimer;

  int _goalLevel = 1;
  int _goalCurrent = 34;
  int _goalTarget = 50;
  final String _goalTitle = 'Meta de Novos Seguidores';

  double _tugRatio = 0.54;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
    _loadSponsors();
    _seedInitialJarBalls();
    _startJarPhysics();
    _startSponsorRotation();
  }

  Future<void> _loadSponsors() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('hell_creator_sponsors_v1');
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List;
        if (mounted) {
          setState(() {
            _creatorSponsors = list.map((e) => Map<String, String>.from(e as Map)).toList();
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _saveSponsors() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('hell_creator_sponsors_v1', jsonEncode(_creatorSponsors));
  }

  void _startSponsorRotation() {
    _sponsorTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!mounted || _creatorSponsors.isEmpty || _enabledOverlays['sponsor_rotator'] != true) return;
      setState(() {
        _activeSponsorIndex = (_activeSponsorIndex + 1) % _creatorSponsors.length;
      });
    });
  }

  void _seedInitialJarBalls() {
    final colors = [const Color(0xFFF59E0B), const Color(0xFF38BDF8), const Color(0xFFEC4899), const Color(0xFF22C55E)];
    final letters = ['M', 'A', 'E', 'B'];
    final rng = Random(7);
    for (int i = 0; i < 12; i++) {
      _jarBalls.add(
        JarBallParticle(
          x: 0.24 + rng.nextDouble() * 0.52,
          y: 0.55 + rng.nextDouble() * 0.34,
          vy: 0,
          radius: 8.5,
          color: colors[i % colors.length],
          initial: letters[i % letters.length],
        ),
      );
    }
  }

  void _startJarPhysics() {
    _physicsTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
      if (!mounted || _jarBalls.isEmpty) return;
      bool changed = false;
      for (int i = 0; i < _jarBalls.length; i++) {
        final b = _jarBalls[i];
        final double floorY = 0.88 - ((i ~/ 5) * 0.11).clamp(0.0, 0.62);
        if (b.y < floorY) {
          b.vy += 0.008;
          b.y = (b.y + b.vy).clamp(0.05, floorY);
          if (b.y >= floorY) {
            b.vy = -b.vy * 0.28;
            if (b.vy.abs() < 0.005) b.vy = 0;
          }
          changed = true;
        }
      }
      if (changed) setState(() {});
    });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _physicsTimer?.cancel();
    _bannerTimer?.cancel();
    _sponsorTimer?.cancel();
    _tts.stop();
    super.dispose();
  }

  void _triggerCelebrationBanner({
    required String type,
    required String user,
    required String detail,
    String? ttsLine,
  }) {
    _bannerTimer?.cancel();
    HapticFeedback.heavyImpact();
    setState(() {
      _activeBannerType = type;
      _activeBannerUser = user;
      _activeBannerDetail = detail;
    });

    if (_enabledOverlays['tts_chat'] == true && ttsLine != null && ttsLine.isNotEmpty) {
      _speakChatLine(ttsLine);
    }

    _bannerTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _activeBannerType = null);
    });
  }

  Future<void> _speakChatLine(String text) async {
    try {
      await _tts.stop();
      await _tts.setLanguage('pt-PT');
      await _tts.setPitch(1.05);
      await _tts.setSpeechRate(0.54);
      await _tts.speak(text);
    } catch (_) {}
  }

  void _openAddSponsorDialog() {
    final brandCtrl = TextEditingController();
    final textCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF060C1F),
        title: const Text('Novo Banner / Código', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: brandCtrl, decoration: const InputDecoration(labelText: 'Marca / Código', isDense: true)),
            const SizedBox(height: 8),
            TextField(controller: textCtrl, decoration: const InputDecoration(labelText: 'Mensagem no Overlay', isDense: true)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              if (brandCtrl.text.trim().isNotEmpty && textCtrl.text.trim().isNotEmpty) {
                setState(() {
                  _creatorSponsors.add({
                    'brand': brandCtrl.text.trim().toUpperCase(),
                    'text': textCtrl.text.trim(),
                    'color': '0xFF38BDF8',
                  });
                  _activeSponsorIndex = _creatorSponsors.length - 1;
                });
                _saveSponsors();
                Navigator.pop(ctx);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
  void _simulateNewFollower() {
    final names = ['LucasGamer', 'SofiaStream', 'TiagoPro', 'MarianaVIP'];
    final user = names[Random().nextInt(names.length)];
    setState(() {
      _goalCurrent++;
      if (_goalCurrent >= _goalTarget) {
        _goalLevel++;
        _goalCurrent = 0;
        _goalTarget = (_goalTarget * 1.5).round();
      }
    });
    _triggerCelebrationBanner(
      type: 'follower',
      user: user,
      detail: 'NOVO SEGUIDOR NA FAMÍLIA! 🎉',
      ttsLine: 'Bem-vindo à live, $user!',
    );
  }

  void _simulateGiftAndMvpCoins() {
    final rng = Random();
    final idx = rng.nextInt(_supporters.length);
    final addedCoins = [100, 299, 500, 1000][rng.nextInt(4)];
    final updated = _supporters[idx].copyWith(coins: _supporters[idx].coins + addedCoins);

    setState(() {
      _supporters[idx] = updated;
      _supporters.sort((a, b) => b.coins.compareTo(a.coins));
      _tugRatio = (_tugRatio + 0.08).clamp(0.10, 0.90);

      if (_jarBalls.length >= 24) _jarBalls.removeAt(0);
      _jarBalls.add(
        JarBallParticle(
          x: 0.25 + rng.nextDouble() * 0.50,
          y: 0.08,
          vy: 0.01,
          radius: 9.5,
          color: updated.accent,
          initial: updated.name[0].toUpperCase(),
        ),
      );
    });

    _triggerCelebrationBanner(
      type: 'mvp_coins',
      user: updated.name,
      detail: '👑 +$addedCoins COINS NA LIVE · TOTAL ${updated.coins}!',
      ttsLine: 'Obrigado pelos $addedCoins coins, ${updated.name}!',
    );
  }

  void _simulateLikesTapTap() {
    final rng = Random();
    final idx = rng.nextInt(_supporters.length);
    final addedLikes = [500, 1200, 2500][rng.nextInt(3)];
    final updated = _supporters[idx].copyWith(likes: _supporters[idx].likes + addedLikes);

    setState(() {
      _supporters[idx] = updated;
      _tugRatio = (_tugRatio - 0.07).clamp(0.10, 0.90);
    });

    _triggerCelebrationBanner(
      type: 'mvp_likes',
      user: updated.name,
      detail: '💖 +$addedLikes TAP-TAPS · TOTAL ${updated.likes}!',
      ttsLine: 'Obrigado pelos likes, ${updated.name}!',
    );
  }

  @override
  Widget build(BuildContext context) {
    final topCoins = [..._supporters]..sort((a, b) => b.coins.compareTo(a.coins));
    final obsUrl = 'http://${LocalObsServer.localIp}:${LocalObsServer.port}/overlay';
    final currentSponsor = _creatorSponsors.isNotEmpty
        ? _creatorSponsors[_activeSponsorIndex % _creatorSponsors.length]
        : null;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFF02040A),
        body: Stack(
          children: [
            Column(
              children: [
                // METADE SUPERIOR: PALCO VISUAL COMPACTO (SEM SCROLL INFINITO)
                Expanded(
                  flex: 5,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF060C1F),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.5)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            SegmentedButton<bool>(
                              segments: const [
                                ButtonSegment<bool>(value: true, label: Text('9:16 TikTok', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800))),
                                ButtonSegment<bool>(value: false, label: Text('16:9 OBS', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800))),
                              ],
                              selected: {_isVerticalStage},
                              onSelectionChanged: (s) => setState(() => _isVerticalStage = s.first),
                            ),
                            const Spacer(),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1E78FF),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              ),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: obsUrl));
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ Link OBS / TikTok Studio copiado: $obsUrl')));
                              },
                              icon: const Icon(Icons.copy_rounded, size: 14),
                              label: const Text('Copiar Link Live', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: _isVerticalStage ? 9 / 15 : 16 / 9,
                              child: LayoutBuilder(
                                builder: (ctx, box) {
                                  return Container(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF030712),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: const Color(0xFF38BDF8), width: 1.5),
                                    ),
                                    child: Stack(
                                      children: [
                                        const Positioned(
                                          right: 8,
                                          bottom: 5,
                                          child: Text('ALPHA TRANSPARENTE', style: TextStyle(fontSize: 8, color: Colors.white24, fontWeight: FontWeight.w800)),
                                        ),
                                        if (_enabledOverlays['podium_coins'] == true)
                                          _buildDraggableStageItem(
                                            keyId: 'podium_coins',
                                            maxW: box.maxWidth,
                                            maxH: box.maxHeight,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF0A1433).withOpacity(0.92),
                                                borderRadius: BorderRadius.circular(10),
                                                border: Border.all(color: Colors.amberAccent),
                                              ),
                                              child: Text('🏆 #1 ${topCoins[0].name} (${topCoins[0].coins}🪙)', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.amberAccent)),
                                            ),
                                          ),
                                        if (_enabledOverlays['multi_goal'] == true)
                                          _buildDraggableStageItem(
                                            keyId: 'multi_goal',
                                            maxW: box.maxWidth,
                                            maxH: box.maxHeight,
                                            child: Container(
                                              width: 145,
                                              padding: const EdgeInsets.all(6),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF0A1433).withOpacity(0.92),
                                                borderRadius: BorderRadius.circular(10),
                                                border: Border.all(color: const Color(0xFF22C55E)),
                                              ),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text('🎯 $_goalCurrent/$_goalTarget', style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: Colors.white)),
                                                  const SizedBox(height: 3),
                                                  LinearProgressIndicator(value: (_goalCurrent / _goalTarget).clamp(0.0, 1.0), minHeight: 5, color: const Color(0xFF22C55E), backgroundColor: Colors.white12),
                                                ],
                                              ),
                                            ),
                                          ),
                                        if (_enabledOverlays['gift_jar'] == true)
                                          _buildDraggableStageItem(
                                            keyId: 'gift_jar',
                                            maxW: box.maxWidth,
                                            maxH: box.maxHeight,
                                            child: Container(
                                              width: 68,
                                              height: 76,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF0A1433).withOpacity(0.85),
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(color: const Color(0xFF38BDF8)),
                                              ),
                                              child: CustomPaint(painter: _GiftJarPainter(balls: _jarBalls)),
                                            ),
                                          ),
                                        if (_enabledOverlays['sponsor_rotator'] == true && currentSponsor != null)
                                          _buildDraggableStageItem(
                                            keyId: 'sponsor_rotator',
                                            maxW: box.maxWidth,
                                            maxH: box.maxHeight,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF0A1433).withOpacity(0.92),
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(color: const Color(0xFFA855F7)),
                                              ),
                                              child: Text('📢 ${currentSponsor['brand']}', style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white)),
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // METADE INFERIOR: ABAS COMPACTAS SEM SCROLL INFINITO
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF060C1F),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: const TabBar(
                    indicatorColor: Color(0xFF38BDF8),
                    labelColor: Color(0xFF38BDF8),
                    unselectedLabelColor: Colors.white60,
                    labelStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900),
                    tabs: [
                      Tab(text: 'Widgets'),
                      Tab(text: 'Patrocínios'),
                      Tab(text: 'Testar'),
                    ],
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: TabBarView(
                    children: [
                      ListView(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                        children: [
                          _compactSwitch('🏆 Pódio de Coins (Top 3)', 'podium_coins'),
                          _compactSwitch('🎯 Meta Multi-Nível (Nível $_goalLevel)', 'multi_goal'),
                          _compactSwitch('🏺 Jarro de Presentes 3D', 'gift_jar'),
                          _compactSwitch('📢 Rotador de Patrocinadores', 'sponsor_rotator'),
                          _compactSwitch('⚔️ Cabo de Guerra (Batalha)', 'tug_of_war'),
                        ],
                      ),
                      ListView(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                        children: [
                          ElevatedButton.icon(
                            onPressed: _openAddSponsorDialog,
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: const Text('Adicionar Banner / Código Criador', style: TextStyle(fontSize: 12)),
                          ),
                          const SizedBox(height: 8),
                          ..._creatorSponsors.map((sp) => ListTile(
                                dense: true,
                                leading: const Icon(Icons.campaign_rounded, color: Color(0xFF38BDF8)),
                                title: Text(sp['brand'] ?? '', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                                subtitle: Text(sp['text'] ?? '', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                              )),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            ElevatedButton.icon(
                              onPressed: _simulateNewFollower,
                              icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                              label: const Text('Testar Seguidor', style: TextStyle(fontSize: 12)),
                            ),
                            ElevatedButton.icon(
                              onPressed: _simulateGiftAndMvpCoins,
                              icon: const Icon(Icons.workspace_premium_rounded, size: 16, color: Colors.amberAccent),
                              label: const Text('Testar Presente', style: TextStyle(fontSize: 12)),
                            ),
                            ElevatedButton.icon(
                              onPressed: _simulateLikesTapTap,
                              icon: const Icon(Icons.favorite_rounded, size: 16, color: Colors.pinkAccent),
                              label: const Text('Testar Likes', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_activeBannerType != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: Colors.black.withOpacity(0.75),
                    alignment: Alignment.center,
                    child: Container(
                      width: 290,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.amberAccent, width: 2),
                        color: const Color(0xFF060C1F),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.workspace_premium_rounded, size: 54, color: Colors.amberAccent),
                          const SizedBox(height: 8),
                          Text(_activeBannerUser.toUpperCase(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
                          const SizedBox(height: 4),
                          Text(_activeBannerDetail, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.amberAccent)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _compactSwitch(String label, String keyId) {
    return SwitchListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      activeColor: const Color(0xFF38BDF8),
      title: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
      value: _enabledOverlays[keyId] ?? true,
      onChanged: (v) => setState(() => _enabledOverlays[keyId] = v),
    );
  }

  Widget _buildDraggableStageItem({
    required String keyId,
    required double maxW,
    required double maxH,
    required Widget child,
  }) {
    final pos = _widgetPositions[keyId] ?? const Offset(0.1, 0.1);
    return Positioned(
      left: (pos.dx * maxW).clamp(4.0, (maxW - 100).clamp(4.0, maxW)),
      top: (pos.dy * maxH).clamp(4.0, (maxH - 36).clamp(4.0, maxH)),
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            final nx = (pos.dx + details.delta.dx / maxW).clamp(0.02, 0.72);
            final ny = (pos.dy + details.delta.dy / maxH).clamp(0.02, 0.85);
            _widgetPositions[keyId] = Offset(nx, ny);
          });
        },
        child: child,
      ),
    );
  }
}
  }


class _GiftJarPainter extends CustomPainter {
  final List<JarBallParticle> balls;
  _GiftJarPainter({required this.balls});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final jarRect = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.22, h * 0.14, w * 0.56, h * 0.80), const Radius.circular(16));

    canvas.drawRRect(
      jarRect,
      Paint()
        ..color = Colors.white.withOpacity(0.05)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      jarRect,
      Paint()
        ..color = const Color(0xFF38BDF8).withOpacity(0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    for (final b in balls) {
      final center = Offset(w * b.x, h * b.y);
      canvas.drawCircle(center, b.radius, Paint()..color = b.color);
      final tp = TextPainter(
        text: TextSpan(text: b.initial, style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: Colors.white)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _GiftJarPainter oldDelegate) => true;
}
