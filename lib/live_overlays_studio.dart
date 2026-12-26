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

class MetallicGlassCard extends StatelessWidget {
  final Widget child;
  final Color accentColor;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool monochrome;

  const MetallicGlassCard({
    super.key,
    required this.child,
    this.accentColor = const Color(0xFF38BDF8),
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    this.borderRadius = 14,
    this.monochrome = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveAccent = monochrome ? const Color(0xFFE2E8F0) : accentColor;

    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF182848).withOpacity(0.92),
            const Color(0xFF0A1128).withOpacity(0.95),
            const Color(0xFF040814).withOpacity(0.98),
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
        border: Border.all(
          color: effectiveAccent.withOpacity(0.75),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.75),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
          BoxShadow(
            color: effectiveAccent.withOpacity(0.22),
            blurRadius: 12,
            spreadRadius: -2,
          ),
        ],
      ),
      child: child,
    );

    if (!monochrome) return card;
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        0.2126, 0.7152, 0.0722, 0, 0,
        0.2126, 0.7152, 0.0722, 0, 0,
        0.2126, 0.7152, 0.0722, 0, 0,
        0,      0,      0,      1, 0,
      ]),
      child: card,
    );
  }
}

class StudioVectorBadge extends StatelessWidget {
  final String kind;
  final Color color;
  final double size;

  const StudioVectorBadge({
    super.key,
    required this.kind,
    required this.color,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.35),
          radius: 0.95,
          colors: [
            Colors.white.withOpacity(0.9),
            color,
            const Color(0xFF060C1F),
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.45),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(
        _iconForKind(kind),
        size: size * 0.58,
        color: Colors.white,
      ),
    );
  }

  IconData _iconForKind(String k) {
    switch (k) {
      case 'trophy':
        return Icons.emoji_events_rounded;
      case 'streak':
        return Icons.local_fire_department_rounded;
      case 'gift':
        return Icons.redeem_rounded;
      case 'goal':
        return Icons.track_changes_rounded;
      case 'poll':
        return Icons.bar_chart_rounded;
      case 'sponsor':
      default:
        return Icons.verified_rounded;
    }
  }
}

class LiveOverlaysStudioScreen extends StatefulWidget {
  final Function(String, dynamic)? onSendDeckCommand;

  const LiveOverlaysStudioScreen({super.key, this.onSendDeckCommand});

  @override
  State<LiveOverlaysStudioScreen> createState() =>
      _LiveOverlaysStudioScreenState();
}

class _LiveOverlaysStudioScreenState extends State<LiveOverlaysStudioScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  final FlutterTts _tts = FlutterTts();

  bool _isVerticalStage = true;
  bool _monochromeMode = false;

  final Map<String, Offset> _widgetPositions = <String, Offset>{
    'top_gift': const Offset(0.05, 0.06),
    'top_streak': const Offset(0.52, 0.06),
    'gift_counter': const Offset(0.05, 0.23),
    'live_poll': const Offset(0.05, 0.40),
    'multi_goal': const Offset(0.05, 0.62),
    'gift_jar': const Offset(0.68, 0.58),
    'sponsor_rotator': const Offset(0.05, 0.82),
  };

  final Map<String, bool> _enabledOverlays = <String, bool>{
    'top_gift': true,
    'top_streak': true,
    'gift_counter': true,
    'live_poll': true,
    'multi_goal': true,
    'gift_jar': true,
    'sponsor_rotator': true,
    'tts_chat': true,
  };

  String _topGiftUser = 'Aguardar Presente';
  String _topGiftName = '—';
  int _topGiftCoins = 0;

  String _topStreakUser = 'Aguardar Combo';
  int _topStreakCount = 0;

  String _counterGiftName = 'Rosa';
  int _counterCurrent = 0;
  int _counterTarget = 50;

  final List<LiveSupporter> _supporters = <LiveSupporter>[
    LiveSupporter(
        name: 'Top #1', coins: 0, likes: 0, accent: const Color(0xFFF59E0B)),
    LiveSupporter(
        name: 'Top #2', coins: 0, likes: 0, accent: const Color(0xFF38BDF8)),
    LiveSupporter(
        name: 'Top #3', coins: 0, likes: 0, accent: const Color(0xFFEC4899)),
  ];

  List<Map<String, String>> _creatorSponsors = <Map<String, String>>[
    {
      'brand': 'CÓDIGO CRIADOR',
      'text': 'Usa o código HELL na loja oficial!',
      'color': '0xFF38BDF8'
    },
    {
      'brand': 'DISCORD OFICIAL',
      'text': 'Junta-te ao nosso servidor ao vivo!',
      'color': '0xFF6366F1'
    },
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
  int _goalCurrent = 0;
  int _goalTarget = 50;
  @override
  void initState() {
    super.initState();
    _animCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..repeat();
    _loadSponsors();
    _startJarPhysics();
    _startSponsorRotation();
    _syncOverlayStateToServer();
  }

  Future<void> _loadSponsors() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('hell_creator_sponsors_v1');
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List;
        if (mounted) {
          setState(() {
            _creatorSponsors =
                list.map((e) => Map<String, String>.from(e as Map)).toList();
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _saveSponsors() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('hell_creator_sponsors_v1', jsonEncode(_creatorSponsors));
  }

  void _syncOverlayStateToServer() {
    LocalObsServer.overlayState['podium'] = _supporters
        .map((s) => <String, dynamic>{'name': s.name, 'coins': s.coins})
        .toList();
    LocalObsServer.overlayState['topGift'] = <String, dynamic>{
      'user': _topGiftUser,
      'gift': _topGiftName,
      'coins': _topGiftCoins,
    };
    LocalObsServer.overlayState['topStreak'] = <String, dynamic>{
      'user': _topStreakUser,
      'count': _topStreakCount,
    };
    LocalObsServer.overlayState['giftCounter'] = <String, dynamic>{
      'gift': _counterGiftName,
      'current': _counterCurrent,
      'target': _counterTarget,
    };
    if (_creatorSponsors.isNotEmpty) {
      final sp =
          _creatorSponsors[_activeSponsorIndex % _creatorSponsors.length];
      LocalObsServer.overlayState['sponsor'] = <String, dynamic>{
        'brand': sp['brand'] ?? 'HELL CREATOR OS',
        'code': sp['text'] ?? 'LIVE',
        'active': _enabledOverlays['sponsor_rotator'] ?? true,
      };
    }
  }

  void _startSponsorRotation() {
    _sponsorTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!mounted ||
          _creatorSponsors.isEmpty ||
          _enabledOverlays['sponsor_rotator'] != true) return;
      setState(() {
        _activeSponsorIndex =
            (_activeSponsorIndex + 1) % _creatorSponsors.length;
        _syncOverlayStateToServer();
      });
    });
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

    if (_enabledOverlays['tts_chat'] == true &&
        ttsLine != null &&
        ttsLine.isNotEmpty) {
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

  void _openGiftCounterConfigDialog() {
    final giftCtrl = TextEditingController(text: _counterGiftName);
    final targetCtrl = TextEditingController(text: '$_counterTarget');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF11151F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF38BDF8)),
        ),
        title: const Text(
          'Configurar Contador de Presentes',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: giftCtrl,
              decoration: const InputDecoration(
                labelText: 'Nome do Presente (ex: Rosa, TikTok, Coração)',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Objetivo (ex: 50, 100, 500)',
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _counterCurrent = 0;
                _syncOverlayStateToServer();
              });
              Navigator.pop(ctx);
            },
            child: const Text('Zerar Atual',
                style: TextStyle(color: Colors.amberAccent)),
          ),
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                if (giftCtrl.text.trim().isNotEmpty) {
                  _counterGiftName = giftCtrl.text.trim();
                }
                final parsed = int.tryParse(targetCtrl.text.trim());
                if (parsed != null && parsed > 0) {
                  _counterTarget = parsed;
                }
                _syncOverlayStateToServer();
              });
              Navigator.pop(ctx);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _openAddSponsorDialog() {
    final brandCtrl = TextEditingController();
    final textCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF11151F),
        title: const Text('Novo Banner / Código',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: Color(0xFF38BDF8))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: brandCtrl,
                decoration: const InputDecoration(
                    labelText: 'Marca / Código', isDense: true)),
            const SizedBox(height: 8),
            TextField(
                controller: textCtrl,
                decoration: const InputDecoration(
                    labelText: 'Mensagem no Overlay', isDense: true)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              if (brandCtrl.text.trim().isNotEmpty &&
                  textCtrl.text.trim().isNotEmpty) {
                setState(() {
                  _creatorSponsors.add({
                    'brand': brandCtrl.text.trim().toUpperCase(),
                    'text': textCtrl.text.trim(),
                    'color': '0xFF38BDF8',
                  });
                  _activeSponsorIndex = _creatorSponsors.length - 1;
                  _syncOverlayStateToServer();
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

  void _resetAllSessionCounters() {
    setState(() {
      _topGiftUser = 'Aguardar Presente';
      _topGiftName = '—';
      _topGiftCoins = 0;
      _topStreakUser = 'Aguardar Combo';
      _topStreakCount = 0;
      _counterCurrent = 0;
      _goalCurrent = 0;
      _goalLevel = 1;
      _jarBalls.clear();
      _syncOverlayStateToServer();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Contadores da sessão reiniciados a zero.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _previewEventOnStage(String kind) {
    final rng = Random();
    if (kind == 'follower') {
      setState(() {
        _goalCurrent++;
        if (_goalCurrent >= _goalTarget) {
          _goalLevel++;
          _goalCurrent = 0;
          _goalTarget = (_goalTarget * 1.5).round();
        }
        LocalObsServer.latestGoal = {
          'title': 'Meta Nível $_goalLevel',
          'current': _goalCurrent,
          'target': _goalTarget,
        };
      });
      LocalObsServer.pushAlert(
          'Teste OBS', 'Novo Seguidor (Pré-visualização)', '');
      _triggerCelebrationBanner(
        type: 'follower',
        user: 'Seguidor_Teste',
        detail: 'NOVO SEGUIDOR NA FAMÍLIA',
        ttsLine: 'Obrigado pelo follow!',
      );
    } else if (kind == 'gift') {
      const coins = 500;
      setState(() {
        if (coins >= _topGiftCoins) {
          _topGiftUser = 'Apoiante_Teste';
          _topGiftName = 'Super Presente';
          _topGiftCoins = coins;
        }
        _counterCurrent++;
        if (_jarBalls.length >= 24) _jarBalls.removeAt(0);
        _jarBalls.add(
          JarBallParticle(
            x: 0.25 + rng.nextDouble() * 0.50,
            y: 0.08,
            vy: 0.01,
            radius: 9.0,
            color: const Color(0xFFF59E0B),
            initial: 'A',
          ),
        );
        _syncOverlayStateToServer();
      });
      LocalObsServer.pushAlert(
          'Apoiante_Teste', '+$coins Coins (Pré-visualização)', '');
      _triggerCelebrationBanner(
        type: 'mvp_coins',
        user: 'Apoiante_Teste',
        detail: '+$coins COINS · TOP GIFT ATUALIZADO',
        ttsLine: 'Obrigado pelos $coins coins!',
      );
    } else if (kind == 'streak') {
      setState(() {
        _topStreakUser = 'Combo_Teste';
        _topStreakCount += 15;
        _counterCurrent += 15;
        _syncOverlayStateToServer();
      });
      _triggerCelebrationBanner(
        type: 'streak',
        user: 'Combo_Teste',
        detail: 'COMBO X$_topStreakCount · TOP STREAK!',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final obsAllUrl =
        'http://${LocalObsServer.localIp}:${LocalObsServer.port}/overlay';
    final currentSponsor = _creatorSponsors.isNotEmpty
        ? _creatorSponsors[_activeSponsorIndex % _creatorSponsors.length]
        : null;
    final pollData = LocalObsServer.activePoll;
    final pollQuestion = (pollData['question'] ?? 'Votação ao Vivo').toString();
    final pollOpts = (pollData['options'] as List?) ?? [];

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFF090B10),
        body: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  flex: 6,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF11151F),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF1E2536)),
                    ),
                    child: Column(
                      children: [
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              SegmentedButton<bool>(
                                segments: const [
                                  ButtonSegment<bool>(
                                    value: true,
                                    icon: Icon(Icons.smartphone_rounded,
                                        size: 14),
                                    label: Text('Smartphone 9:16',
                                        style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800)),
                                  ),
                                  ButtonSegment<bool>(
                                    value: false,
                                    icon: Icon(Icons.desktop_windows_rounded,
                                        size: 14),
                                    label: Text('Monitor PC 16:9',
                                        style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800)),
                                  ),
                                ],
                                selected: {_isVerticalStage},
                                onSelectionChanged: (s) =>
                                    setState(() => _isVerticalStage = s.first),
                              ),
                              const SizedBox(width: 8),
                              FilterChip(
                                selected: _monochromeMode,
                                selectedColor: Colors.white24,
                                label: Text(
                                  _monochromeMode ? 'P&B Ativo' : 'Cor HD',
                                  style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800),
                                ),
                                onSelected: (v) =>
                                    setState(() => _monochromeMode = v),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0284C7),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                ),
                                onPressed: () {
                                  Clipboard.setData(
                                      ClipboardData(text: obsAllUrl));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(
                                            'URL OBS / TikTok Studio copiado: $obsAllUrl')),
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded, size: 14),
                                label: const Text('Copiar URL Geral',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: Center(
                            child: AspectRatio(
                              aspectRatio:
                                  _isVerticalStage ? 9 / 15.5 : 16 / 9,
                              child: LayoutBuilder(
                                builder: (ctx, box) {
                                  return Container(
                                    padding: EdgeInsets.all(
                                        _isVerticalStage ? 7 : 5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1A1F2E),
                                      borderRadius: BorderRadius.circular(
                                          _isVerticalStage ? 28 : 14),
                                      border: Border.all(
                                        color: const Color(0xFF334155),
                                        width: _isVerticalStage ? 2.4 : 2.0,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.75),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                          _isVerticalStage ? 21 : 9),
                                      child: Container(
                                        decoration: const BoxDecoration(
                                          gradient: RadialGradient(
                                            center: Alignment(0, -0.15),
                                            radius: 1.15,
                                            colors: [
                                              Color(0xFF131B2E),
                                              Color(0xFF070A12),
                                            ],
                                          ),
                                        ),
                                        child: Stack(
                                          children: [
                                            Positioned.fill(
                                              child: CustomPaint(
                                                painter:
                                                    _StudioHardwareFramePainter(
                                                  isVertical: _isVerticalStage,
                                                ),
                                              ),
                                            ),
                                            if (_enabledOverlays['top_gift'] ==
                                                true)
                                              _buildDraggableStageItem(
                                                keyId: 'top_gift',
                                                maxW: box.maxWidth,
                                                maxH: box.maxHeight,
                                                child: MetallicGlassCard(
                                                  accentColor:
                                                      const Color(0xFFF59E0B),
                                                  monochrome: _monochromeMode,
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const StudioVectorBadge(
                                                        kind: 'trophy',
                                                        color:
                                                            Color(0xFFF59E0B),
                                                        size: 22,
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          const Text(
                                                            'TOP GIFT',
                                                            style: TextStyle(
                                                              fontSize: 8,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w900,
                                                              color: Color(
                                                                  0xFFFBBF24),
                                                            ),
                                                          ),
                                                          Text(
                                                            '$_topGiftUser · $_topGiftCoins',
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 9.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w900,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            if (_enabledOverlays[
                                                    'top_streak'] ==
                                                true)
                                              _buildDraggableStageItem(
                                                keyId: 'top_streak',
                                                maxW: box.maxWidth,
                                                maxH: box.maxHeight,
                                                child: MetallicGlassCard(
                                                  accentColor:
                                                      const Color(0xFFEC4899),
                                                  monochrome: _monochromeMode,
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const StudioVectorBadge(
                                                        kind: 'streak',
                                                        color:
                                                            Color(0xFFEC4899),
                                                        size: 22,
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          const Text(
                                                            'TOP STREAK',
                                                            style: TextStyle(
                                                              fontSize: 8,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w900,
                                                              color: Color(
                                                                  0xFFF472B6),
                                                            ),
                                                          ),
                                                          Text(
                                                            '$_topStreakUser x$_topStreakCount',
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 9.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w900,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            if (_enabledOverlays[
                                                    'gift_counter'] ==
                                                true)
                                              _buildDraggableStageItem(
                                                keyId: 'gift_counter',
                                                maxW: box.maxWidth,
                                                maxH: box.maxHeight,
                                                child: MetallicGlassCard(
                                                  accentColor:
                                                      const Color(0xFF38BDF8),
                                                  monochrome: _monochromeMode,
                                                  child: SizedBox(
                                                    width: 155,
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Row(
                                                          children: [
                                                            const StudioVectorBadge(
                                                              kind: 'gift',
                                                              color: Color(
                                                                  0xFF38BDF8),
                                                              size: 18,
                                                            ),
                                                            const SizedBox(
                                                                width: 5),
                                                            Expanded(
                                                              child: Text(
                                                                '${_counterGiftName.toUpperCase()} $_counterCurrent/$_counterTarget',
                                                                maxLines: 1,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                                style:
                                                                    const TextStyle(
                                                                  fontSize: 9.5,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w900,
                                                                  color: Colors
                                                                      .white,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        const SizedBox(
                                                            height: 4),
                                                        ClipRRect(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(99),
                                                          child:
                                                              LinearProgressIndicator(
                                                            value: (_counterCurrent /
                                                                    max(
                                                                        1,
                                                                        _counterTarget))
                                                                .clamp(
                                                                    0.0, 1.0),
                                                            minHeight: 5,
                                                            color: const Color(
                                                                0xFF38BDF8),
                                                            backgroundColor:
                                                                Colors.white12,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            if (_enabledOverlays['live_poll'] ==
                                                true)
                                              _buildDraggableStageItem(
                                                keyId: 'live_poll',
                                                maxW: box.maxWidth,
                                                maxH: box.maxHeight,
                                                child: MetallicGlassCard(
                                                  accentColor:
                                                      const Color(0xFF22C55E),
                                                  monochrome: _monochromeMode,
                                                  child: SizedBox(
                                                    width: 175,
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Row(
                                                          children: [
                                                            const StudioVectorBadge(
                                                              kind: 'poll',
                                                              color: Color(
                                                                  0xFF22C55E),
                                                              size: 18,
                                                            ),
                                                            const SizedBox(
                                                                width: 5),
                                                            Expanded(
                                                              child: Text(
                                                                pollQuestion,
                                                                maxLines: 1,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                                style:
                                                                    const TextStyle(
                                                                  fontSize: 9.5,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w900,
                                                                  color: Colors
                                                                      .white,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        const SizedBox(
                                                            height: 4),
                                                        ...pollOpts
                                                            .take(2)
                                                            .map((opt) {
                                                          final m = opt as Map;
                                                          return Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .only(
                                                                    top: 2),
                                                            child: Text(
                                                              '${m['cmd']} ${m['label']} (${m['votes']})',
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style:
                                                                  const TextStyle(
                                                                fontSize: 8.5,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w800,
                                                                color: Color(
                                                                    0xFF4ADE80),
                                                              ),
                                                            ),
                                                          );
                                                        }),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            if (_enabledOverlays[
                                                    'multi_goal'] ==
                                                true)
                                              _buildDraggableStageItem(
                                                keyId: 'multi_goal',
                                                maxW: box.maxWidth,
                                                maxH: box.maxHeight,
                                                child: MetallicGlassCard(
                                                  accentColor:
                                                      const Color(0xFF10B981),
                                                  monochrome: _monochromeMode,
                                                  child: SizedBox(
                                                    width: 145,
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Text(
                                                      'META NV.$_goalLevel · $_goalCurrent/$_goalTarget',
                                                      style: const TextStyle(
                                                          fontSize: 9,
                                                          fontWeight:
                                                              FontWeight.w900,
                                                          color: Colors.white),
                                                    ),
                                                    const SizedBox(height: 3),
                                                    LinearProgressIndicator(
                                                      value: (_goalCurrent /
                                                              max(1,
                                                                  _goalTarget))
                                                          .clamp(0.0, 1.0),
                                                      minHeight: 5,
                                                      color: const Color(
                                                          0xFF22C55E),
                                                      backgroundColor:
                                                          Colors.white12,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        if (_enabledOverlays['gift_jar'] ==
                                            true)
                                          _buildDraggableStageItem(
                                            keyId: 'gift_jar',
                                            maxW: box.maxWidth,
                                            maxH: box.maxHeight,
                                            child: MetallicGlassCard(
                                              padding: EdgeInsets.zero,
                                              accentColor:
                                                  const Color(0xFF38BDF8),
                                              monochrome: _monochromeMode,
                                              child: SizedBox(
                                                width: 66,
                                                height: 74,
                                                child: CustomPaint(
                                                    painter: _GiftJarPainter(
                                                        _jarBalls)),
                                              ),
                                            ),
                                          ),
                                        if (_enabledOverlays[
                                                    'sponsor_rotator'] ==
                                                true &&
                                            currentSponsor != null)
                                          _buildDraggableStageItem(
                                            keyId: 'sponsor_rotator',
                                            maxW: box.maxWidth,
                                            maxH: box.maxHeight,
                                            child: MetallicGlassCard(
                                              accentColor:
                                                  const Color(0xFFA855F7),
                                              monochrome: _monochromeMode,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const StudioVectorBadge(
                                                    kind: 'sponsor',
                                                    color: Color(0xFFA855F7),
                                                    size: 18,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    '${currentSponsor['brand']}',
                                                    style: const TextStyle(
                                                        fontSize: 9.5,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        color: Colors.white),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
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
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF11151F),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF1E2536)),
                  ),
                  child: const TabBar(
                    indicatorColor: Color(0xFF38BDF8),
                    labelColor: Color(0xFF38BDF8),
                    unselectedLabelColor: Colors.white60,
                    labelStyle:
                        TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900),
                    tabs: [
                      Tab(text: 'Widgets 3D'),
                      Tab(text: 'Patrocínios'),
                      Tab(text: 'Pré-visualizar'),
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
                          _compactSwitch(
                              'Top Gift (Maior Presente)', 'top_gift'),
                          _compactSwitch(
                              'Top Streak (Maior Combo)', 'top_streak'),
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Contador: $_counterGiftName ($_counterCurrent/$_counterTarget)',
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w800),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.tune_rounded,
                                      size: 18, color: Color(0xFF38BDF8)),
                                  onPressed: _openGiftCounterConfigDialog,
                                ),
                                Switch(
                                  activeColor: const Color(0xFF38BDF8),
                                  value:
                                      _enabledOverlays['gift_counter'] ?? true,
                                  onChanged: (v) => setState(() =>
                                      _enabledOverlays['gift_counter'] = v),
                                ),
                              ],
                            ),
                          ),
                          _compactSwitch(
                              'Votação ao Vivo (!1 - !4)', 'live_poll'),
                          _compactSwitch(
                              'Meta Multi-Nível (Nível $_goalLevel)',
                              'multi_goal'),
                          _compactSwitch('Jarro de Presentes 3D', 'gift_jar'),
                          _compactSwitch(
                              'Rotador de Patrocinadores', 'sponsor_rotator'),
                        ],
                      ),
                      ListView(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                        children: [
                          ElevatedButton.icon(
                            onPressed: _openAddSponsorDialog,
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: const Text('Adicionar Banner / Código',
                                style: TextStyle(fontSize: 12)),
                          ),
                          const SizedBox(height: 8),
                          ..._creatorSponsors.map((sp) => ListTile(
                                dense: true,
                                leading: const Icon(Icons.campaign_rounded,
                                    color: Color(0xFF38BDF8)),
                                title: Text(sp['brand'] ?? '',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12)),
                                subtitle: Text(sp['text'] ?? '',
                                    style: const TextStyle(
                                        fontSize: 11, color: Colors.white70)),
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
                              onPressed: () =>
                                  _previewEventOnStage('follower'),
                              icon: const Icon(Icons.person_add_alt_1_rounded,
                                  size: 16),
                              label: const Text('Testar Seguidor',
                                  style: TextStyle(fontSize: 12)),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => _previewEventOnStage('gift'),
                              icon: const Icon(Icons.workspace_premium_rounded,
                                  size: 16, color: Colors.amberAccent),
                              label: const Text('Testar Top Gift',
                                  style: TextStyle(fontSize: 12)),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => _previewEventOnStage('streak'),
                              icon: const Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 16,
                                  color: Colors.pinkAccent),
                              label: const Text('Testar Top Streak',
                                  style: TextStyle(fontSize: 12)),
                            ),
                            OutlinedButton.icon(
                              onPressed: _resetAllSessionCounters,
                              icon: const Icon(Icons.restart_alt_rounded,
                                  size: 16),
                              label: const Text('Zerar Sessão',
                                  style: TextStyle(fontSize: 12)),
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
                    child: MetallicGlassCard(
                      accentColor: Colors.amberAccent,
                      borderRadius: 22,
                      padding: const EdgeInsets.all(18),
                      child: SizedBox(
                        width: 270,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const StudioVectorBadge(
                              kind: 'trophy',
                              color: Color(0xFFF59E0B),
                              size: 52,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _activeBannerUser.toUpperCase(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _activeBannerDetail,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.amberAccent,
                              ),
                            ),
                          ],
                        ),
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
      title: Text(label,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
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

class _GiftJarPainter extends CustomPainter {
  final List<JarBallParticle> balls;
  _GiftJarPainter(this.balls);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final jarRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.22, h * 0.14, w * 0.56, h * 0.80),
        const Radius.circular(16));

    canvas.drawRRect(
      jarRect,
      Paint()
        ..color = Colors.white.withOpacity(0.05)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      jarRect,
      Paint()
        ..color = const Color(0xFF38BDF8).withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    for (final b in balls) {
      final center = Offset(w * b.x, h * b.y);
      canvas.drawCircle(center, b.radius, Paint()..color = b.color);
      final tp = TextPainter(
        text: TextSpan(
            text: b.initial,
            style: const TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                color: Colors.white)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
          canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _GiftJarPainter oldDelegate) => true;
}

class _StudioHardwareFramePainter extends CustomPainter {
  final bool isVertical;
  _StudioHardwareFramePainter({required this.isVertical});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(w / 3, 0), Offset(w / 3, h), gridPaint);
    canvas.drawLine(Offset(w * 2 / 3, 0), Offset(w * 2 / 3, h), gridPaint);
    canvas.drawLine(Offset(0, h / 3), Offset(w, h / 3), gridPaint);
    canvas.drawLine(Offset(0, h * 2 / 3), Offset(w, h * 2 / 3), gridPaint);

    if (isVertical) {
      final islandRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5, 13),
          width: w * 0.26,
          height: 11,
        ),
        const Radius.circular(99),
      );
      canvas.drawRRect(islandRect, Paint()..color = const Color(0xFF020408));
      canvas.drawCircle(
        Offset(w * 0.5 + w * 0.08, 13),
        2.3,
        Paint()..color = const Color(0xFF1E293B),
      );

      final safePaint = Paint()
        ..color = Colors.white.withOpacity(0.06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w - 34, h * 0.46, 26, h * 0.36),
          const Radius.circular(8),
        ),
        safePaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(10, h * 0.72, w - 52, h * 0.21),
          const Radius.circular(8),
        ),
        safePaint,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(w * 0.5, h - 6),
            width: w * 0.34,
            height: 3.2,
          ),
          const Radius.circular(99),
        ),
        Paint()..color = Colors.white.withOpacity(0.28),
      );
    } else {
      canvas.drawCircle(
        const Offset(14, 13),
        3.5,
        Paint()..color = const Color(0xFFEF4444),
      );
      final tp = TextPainter(
        text: const TextSpan(
          text: 'REC · 1080p60 · OBS / TIKTOK STUDIO',
          style: TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
            color: Colors.white38,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, const Offset(23, 8));
    }
  }

  @override
  bool shouldRepaint(covariant _StudioHardwareFramePainter oldDelegate) =>
      oldDelegate.isVertical != isVertical;
}
