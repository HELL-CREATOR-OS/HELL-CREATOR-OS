import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'live_connectors.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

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

  final Map<String, bool> _enabledOverlays = <String, bool>{
    'podium_coins': true,
    'gift_jar': true,
    'mvp_alert': true,
    'new_follower': true,
    'multi_goal': true,
    'tug_of_war': true,
    'sponsor_rotator': true,
    'tts_chat': true,
  };

  List<LiveSupporter> _supporters = <LiveSupporter>[
    LiveSupporter(name: 'Maitii', coins: 1850, likes: 9800, accent: const Color(0xFFF59E0B)),
    LiveSupporter(name: 'AnaVIP', coins: 1340, likes: 8700, accent: const Color(0xFF38BDF8)),
    LiveSupporter(name: 'EndGame', coins: 860, likes: 7600, accent: const Color(0xFFEC4899)),
    LiveSupporter(name: 'BrunoLive', coins: 540, likes: 6100, accent: const Color(0xFF22C55E)),
    LiveSupporter(name: 'CarolPro', coins: 410, likes: 4900, accent: const Color(0xFFA855F7)),
  ];

  // Patrocinadores / Publicidades Reais configurados pelo próprio criador
  List<Map<String, String>> _creatorSponsors = <Map<String, String>>[
    {'brand': 'CÓDIGO CRIADOR', 'text': 'Usa o código HELL na loja oficial para 10% OFF!', 'color': '0xFF38BDF8'},
    {'brand': 'DISCORD OFICIAL', 'text': 'Junta-te ao nosso servidor para jogar connosco ao vivo!', 'color': '0xFF6366F1'},
  ];
  int _activeSponsorIndex = 0;
  Timer? _sponsorTimer;

  final List<JarBallParticle> _jarBalls = <JarBallParticle>[];
  Timer? _physicsTimer;

  String? _activeBannerType; // 'mvp_coins', 'mvp_likes', 'follower', 'sponsor'
  String _activeBannerUser = '';
  String _activeBannerDetail = '';
  Timer? _bannerTimer;

  int _goalLevel = 1;
  int _goalCurrent = 34;
  int _goalTarget = 50;
  String _goalTitle = 'Meta de Novos Seguidores';

  double _tugRatio = 0.54;
  final String _teamLeftName = 'EQUIPA AZUL';
  final String _teamRightName = 'EQUIPA ROSA';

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
    final colors = [const Color(0xFFF59E0B), const Color(0xFF38BDF8), const Color(0xFFEC4899), const Color(0xFF22C55E), const Color(0xFFA855F7)];
    final letters = ['M', 'A', 'E', 'B', 'C'];
    final rng = Random(7);
    for (int i = 0; i < 16; i++) {
      _jarBalls.add(
        JarBallParticle(
          x: 0.24 + rng.nextDouble() * 0.52,
          y: 0.55 + rng.nextDouble() * 0.34,
          vy: 0,
          radius: 9.5,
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
    required String type, // 'mvp_coins', 'mvp_likes', 'follower', 'sponsor'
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
    int selectedCol = 0xFF38BDF8;
    const colors = [0xFF38BDF8, 0xFF22C55E, 0xFFF59E0B, 0xFFEC4899, 0xFF6366F1, 0xFFEF4444];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF060C1F),
          title: const Text('📢 Novo Patrocinador / Banner Live', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: brandCtrl, decoration: const InputDecoration(labelText: 'Nome da Marca / Código (ex: CÓDIGO HELL)', isDense: true)),
              const SizedBox(height: 8),
              TextField(controller: textCtrl, decoration: const InputDecoration(labelText: 'Mensagem no Overlay (ex: 10% OFF na loja!)', isDense: true)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: colors.map((c) => GestureDetector(
                      onTap: () => setDlg(() => selectedCol = c),
                      child: CircleAvatar(
                        radius: 13,
                        backgroundColor: Color(c),
                        child: selectedCol == c ? const Icon(Icons.check, size: 15, color: Colors.white) : null,
                      ),
                    )).toList(),
              ),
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
                      'color': '0x${selectedCol.toRadixString(16).toUpperCase()}',
                    });
                    _activeSponsorIndex = _creatorSponsors.length - 1;
                  });
                  _saveSponsors();
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Guardar Banner'),
            ),
          ],
        ),
      ),
    );
  }

  void _simulateNewFollower() {
    final names = ['LucasGamer', 'SofiaStream', 'TiagoPro', 'MarianaVIP', 'KikoLive', 'BeatrizPT'];
    final user = names[Random().nextInt(names.length)];
    setState(() {
      _goalCurrent++;
      if (_goalCurrent >= _goalTarget) {
        _goalLevel++;
        _goalCurrent = 0;
        _goalTarget = (_goalTarget * 1.5).round();
        widget.onSendDeckCommand?.call('test_alert', 'goal_level_up');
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

      if (_jarBalls.length >= 34) _jarBalls.removeAt(0);
      _jarBalls.add(
        JarBallParticle(
          x: 0.25 + rng.nextDouble() * 0.50,
          y: 0.08,
          vy: 0.01,
          radius: 10.5,
          color: updated.accent,
          initial: updated.name[0].toUpperCase(),
        ),
      );
    });

    if (_supporters.first.name == updated.name) {
      _triggerCelebrationBanner(
        type: 'mvp_coins',
        user: updated.name,
        detail: '👑 NOVO MVP REI DOS PRESENTES · ${updated.coins} COINS!',
        ttsLine: '${updated.name} assumiu o trono como Rei dos Presentes com ${updated.coins} moedas!',
      );
    } else {
      _triggerCelebrationBanner(
        type: 'mvp_coins',
        user: updated.name,
        detail: '💎 ENVIOU +$addedCoins COINS NA LIVE!',
        ttsLine: 'Obrigado pelos $addedCoins coins, ${updated.name}!',
      );
    }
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

    final topLiker = [..._supporters]..sort((a, b) => b.likes.compareTo(a.likes));
    if (topLiker.first.name == updated.name) {
      _triggerCelebrationBanner(
        type: 'mvp_likes',
        user: updated.name,
        detail: '💖 NOVO MVP REI DOS LIKES · ${updated.likes} TAP-TAPS!',
        ttsLine: '${updated.name} é o novo campeão de likes com ${updated.likes} toques!',
      );
    }
    }
       static const List<Map<String, String>> _cinematicAlertThemes = <Map<String, String>>[
    {'id': 'mvp_throne', 'name': '👑 Trono Dourado MVP & Chamas'},
    {'id': 'neon_portal', 'name': '🌌 Portal Cyber Néon (Novo Seguidor)'},
    {'id': 'gold_coins', 'name': '🪙 Explosão de Moedas & Ouro 3D'},
    {'id': 'heart_storm', 'name': '💖 Chuva de Corações & Hype'},
  ];

  String _selectedCinematicTheme = 'mvp_throne';
  final TextEditingController _overlaySearchCtrl = TextEditingController();
  bool _searchingOverlays = false;
  List<Map<String, String>> _onlineOverlayResults = <Map<String, String>>[];
  List<Map<String, String>> _savedOfflineOverlays = <Map<String, String>>[];

  Future<void> _searchOnlineOverlays(String query) async {
    final q = query.trim().isEmpty ? 'neon frame' : query.trim();
    setState(() => _searchingOverlays = true);
    try {
      final encoded = Uri.encodeComponent('$q filetype:bitmap|drawing');
      final uri = Uri.parse(
        'https://wikimedia.org|size&iiurlwidth=480&format=json&origin=*',
      );
      final res = await http.get(uri, headers: {'User-Agent': 'HellCreatorOS/1.0'}).timeout(const Duration(seconds: 8));
      final List<Map<String, String>> found = [];
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final pages = data['query']?['pages'] as Map<String, dynamic>?;
        if (pages != null) {
          for (final entry in pages.values) {
            final info = (entry['imageinfo'] as List?)?.first;
            final thumb = info?['thumburl']?.toString() ?? info?['url']?.toString() ?? '';
            final title = entry['title']?.toString().replaceFirst('File:', '') ?? 'Overlay HD';
            if (thumb.isNotEmpty) {
              found.add({'title': title, 'url': thumb});
            }
          }
        }
      }
      if (mounted) {
        setState(() {
          _onlineOverlayResults = found;
          _searchingOverlays = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _searchingOverlays = false);
    }
  }

  Future<void> _downloadAndPreviewOverlay(Map<String, String> item) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final ovDir = Directory('${dir.path}/hell_overlays_cache');
      if (!await ovDir.exists()) await ovDir.create(recursive: true);
      final file = File('${ovDir.path}/ov_${DateTime.now().millisecondsSinceEpoch}.png');
      final res = await http.get(Uri.parse(item['url']!)).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        await file.writeAsBytes(res.bodyBytes);
        setState(() {
          _savedOfflineOverlays.insert(0, {'title': item['title']!, 'path': file.path, 'url': item['url']!});
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('✅ Overlay "${item['title']}" baixado e pronto a usar!')),
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _clearOverlayCache() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final ovDir = Directory('${dir.path}/hell_overlays_cache');
      if (await ovDir.exists()) await ovDir.delete(recursive: true);
      setState(() => _savedOfflineOverlays.clear());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🗑️ Cache de overlays limpa com sucesso!')));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final topCoins = [..._supporters]..sort((a, b) => b.coins.compareTo(a.coins));
    final obsUrl = 'http://${LocalObsServer.localIp}:${LocalObsServer.port}/overlay';
    final currentSponsor = _creatorSponsors.isNotEmpty
        ? _creatorSponsors[_activeSponsorIndex % _creatorSponsors.length]
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFF02040A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF060C1F),
        title: const Text('✨ Sobreposições & Eventos TikTok Live', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
            tooltip: 'Copiar Link OBS / TikTok LIVE Studio',
            icon: const Icon(Icons.link_rounded, color: Color(0xFF38BDF8)),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: obsUrl));
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Link copiado: $obsUrl')));
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
            children: [
              // Painel de Teste Instantâneo ao Vivo
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF060C1F),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('⚡ DISPARAR & TESTAR EVENTOS AO VIVO:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _simulateNewFollower,
                          icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                          label: const Text('+ Novo Seguidor', style: TextStyle(fontSize: 11.5)),
                        ),
                        ElevatedButton.icon(
                          onPressed: _simulateGiftAndMvpCoins,
                          icon: const Icon(Icons.workspace_premium_rounded, size: 16, color: Colors.amberAccent),
                          label: const Text('+ Presente / MVP Coins', style: TextStyle(fontSize: 11.5)),
                        ),
                        ElevatedButton.icon(
                          onPressed: _simulateLikesTapTap,
                          icon: const Icon(Icons.favorite_rounded, size: 16, color: Colors.pinkAccent),
                          label: const Text('+ Tap-Tap / MVP Likes', style: TextStyle(fontSize: 11.5)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: _selectedCinematicTheme,
                      dropdownColor: const Color(0xFF030612),
                      decoration: const InputDecoration(labelText: '🎬 Tema Cinematográfico de Alerta', isDense: true),
                      items: _cinematicAlertThemes.map((t) => DropdownMenuItem(value: t['id'], child: Text(t['name']!, style: const TextStyle(fontSize: 12)))).toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedCinematicTheme = v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 1. Rotador de Patrocinadores & Publicidades Reais do Criador
              _buildOverlayCard(
                id: 'sponsor_rotator',
                title: '📢 Patrocinadores & Publicidades Reais (Rotação Live)',
                subtitle: '$obsUrl?v=patrocinadores',
                preview: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (currentSponsor != null)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: LinearGradient(
                            colors: [
                              Color(int.tryParse(currentSponsor['color'] ?? '0xFF38BDF8') ?? 0xFF38BDF8).withOpacity(0.32),
                              const Color(0xFF060C1F),
                            ],
                          ),
                          border: Border.all(color: Color(int.tryParse(currentSponsor['color'] ?? '0xFF38BDF8') ?? 0xFF38BDF8)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.campaign_rounded, color: Colors.amberAccent, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(currentSponsor['brand'] ?? '', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Colors.amberAccent)),
                                  Text(currentSponsor['text'] ?? '', style: const TextStyle(fontSize: 11.5, color: Colors.white)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: _openAddSponsorDialog,
                          icon: const Icon(Icons.add, size: 15),
                          label: const Text('Adicionar Marca / Código', style: TextStyle(fontSize: 11)),
                        ),
                        const SizedBox(width: 8),
                        if (currentSponsor != null)
                          TextButton.icon(
                            onPressed: () => _triggerCelebrationBanner(
                              type: 'sponsor',
                              user: currentSponsor['brand'] ?? 'PATROCÍNIO',
                              detail: currentSponsor['text'] ?? '',
                              ttsLine: currentSponsor['text'],
                            ),
                            icon: const Icon(Icons.play_arrow_rounded, size: 16),
                            label: const Text('Passar na Live Agora', style: TextStyle(fontSize: 11)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // 2. Pódio de Coins
              _buildOverlayCard(
                id: 'podium_coins',
                title: '🏆 Pódio de Coins (Horizontal & Vertical)',
                subtitle: '$obsUrl?v=podio_coins',
                preview: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildPodiumAvatar(topCoins[1], 2, const Color(0xFF38BDF8)),
                    _buildPodiumAvatar(topCoins[0], 1, const Color(0xFFF59E0B)),
                    _buildPodiumAvatar(topCoins[2], 3, const Color(0xFFEC4899)),
                  ],
                ),
              ),

              // 3. Jarro de Presentes com Física Real
              _buildOverlayCard(
                id: 'gift_jar',
                title: '🏺 Jarro de Presentes (Física Real)',
                subtitle: '$obsUrl?v=jarro',
                preview: SizedBox(
                  height: 120,
                  child: CustomPaint(
                    painter: _GiftJarPainter(balls: _jarBalls),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),

              // 4. Meta Multi-Nível
              _buildOverlayCard(
                id: 'multi_goal',
                title: '🎯 Meta Multi-Nível (Nível $_goalLevel)',
                subtitle: '$obsUrl?v=meta',
                preview: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('$_goalTitle · Nível $_goalLevel', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                        Text('$_goalCurrent / $_goalTarget', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (_goalCurrent / _goalTarget).clamp(0.0, 1.0),
                        minHeight: 12,
                        backgroundColor: Colors.white12,
                        color: const Color(0xFF22C55E),
                      ),
                    ),
                  ],
                ),
              ),

              // 5. Cabo de Guerra (Batalha de Equipas)
              _buildOverlayCard(
                id: 'tug_of_war',
                title: '⚔️ Cabo de Guerra (Batalha ao Vivo)',
                subtitle: '$obsUrl?v=batalha',
                preview: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('$_teamLeftName (${(_tugRatio * 100).round()}%)', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                        Text('${((1 - _tugRatio) * 100).round()}% $_teamRightName', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.pinkAccent)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Row(
                        children: [
                          Expanded(flex: (_tugRatio * 100).round().clamp(10, 90), child: Container(height: 12, color: const Color(0xFF1E78FF))),
                          Expanded(flex: ((1 - _tugRatio) * 100).round().clamp(10, 90), child: Container(height: 12, color: Colors.pinkAccent)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
              // 6. Biblioteca Online Pesquisável de Overlays 3D & HD
              _buildOverlayCard(
                id: 'online_library',
                title: '🌐 Biblioteca Online de Overlays 3D & HD (Pesquisar & Baixar)',
                subtitle: 'Pesquisa molduras, coroas, alertas transparentes e stickers HD',
                preview: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _overlaySearchCtrl,
                            decoration: const InputDecoration(hintText: 'Ex: neon frame, crown, fire, confetti...', isDense: true),
                            onSubmitted: _searchOnlineOverlays,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _searchingOverlays ? null : () => _searchOnlineOverlays(_overlaySearchCtrl.text),
                          icon: const Icon(Icons.search_rounded, size: 16),
                          label: const Text('Pesquisar', style: TextStyle(fontSize: 11.5)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: ['Neon Frame', 'Gold Crown', 'Fire Flame', 'Confetti', 'Cyberpunk', 'Heart'].map((tag) => ActionChip(
                            label: Text(tag, style: const TextStyle(fontSize: 10.5)),
                            onPressed: () {
                              _overlaySearchCtrl.text = tag;
                              _searchOnlineOverlays(tag);
                            },
                          )).toList(),
                    ),
                    if (_searchingOverlays)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_onlineOverlayResults.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 130,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _onlineOverlayResults.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final item = _onlineOverlayResults[i];
                            return Container(
                              width: 115,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF060C1F),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.35)),
                              ),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Image.network(item['url']!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(item['title']!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9.5)),
                                  const SizedBox(height: 4),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 24,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(padding: EdgeInsets.zero),
                                      onPressed: () => _downloadAndPreviewOverlay(item),
                                      child: const Text('Baixar', style: TextStyle(fontSize: 10)),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    if (_savedOfflineOverlays.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('📦 Baixados no Dispositivo (${_savedOfflineOverlays.length})', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF22C55E))),
                          TextButton.icon(
                            onPressed: _clearOverlayCache,
                            icon: const Icon(Icons.delete_outline, size: 14, color: Colors.redAccent),
                            label: const Text('Limpar Cache', style: TextStyle(fontSize: 10.5, color: Colors.redAccent)),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

          // Sobreposição Cinematográfica em Ecrã Cheio (MVP / Novo Seguidor / Patrocinador)
          if (_activeBannerType != null)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  color: Colors.black.withOpacity(0.75),
                  alignment: Alignment.center,
                  child: Container(
                    width: 310,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: _activeBannerType == 'mvp_coins'
                            ? Colors.amberAccent
                            : (_activeBannerType == 'mvp_likes' ? Colors.pinkAccent : const Color(0xFF38BDF8)),
                        width: 2.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (_activeBannerType == 'mvp_coins' ? Colors.amberAccent : const Color(0xFF38BDF8)).withOpacity(0.6),
                          blurRadius: 28,
                        ),
                      ],
                      color: const Color(0xFF060C1F),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _activeBannerType == 'mvp_coins'
                              ? Icons.workspace_premium_rounded
                              : (_activeBannerType == 'mvp_likes'
                                  ? Icons.favorite_rounded
                                  : (_activeBannerType == 'sponsor' ? Icons.campaign_rounded : Icons.auto_awesome_rounded)),
                          size: 64,
                          color: _activeBannerType == 'mvp_coins' ? Colors.amberAccent : const Color(0xFF38BDF8),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _activeBannerUser.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1.2),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _activeBannerDetail,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.amberAccent),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPodiumAvatar(LiveSupporter s, int rank, Color ringColor) {
    final double radius = rank == 1 ? 26 : 20;
    return Column(
      children: [
        AnimatedBuilder(
          animation: _animCtrl,
          builder: (_, __) => Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                transform: GradientRotation(_animCtrl.value * 2 * pi),
                colors: [ringColor, Colors.white, ringColor],
              ),
            ),
            child: CircleAvatar(
              radius: radius,
              backgroundColor: const Color(0xFF0B132B),
              child: Text(s.name[0], style: TextStyle(fontWeight: FontWeight.w900, fontSize: rank == 1 ? 18 : 14, color: Colors.white)),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text('#$rank ${s.name}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
        Text('${s.coins} 🪙', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: ringColor)),
      ],
    );
  }

  Widget _buildOverlayCard({
    required String id,
    required String title,
    required String subtitle,
    required Widget preview,
  }) {
    final active = _enabledOverlays[id] ?? true;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF060C1F),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: active ? const Color(0xFF38BDF8).withOpacity(0.45) : Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900))),
              Switch(
                value: active,
                activeColor: const Color(0xFF38BDF8),
                onChanged: (v) => setState(() => _enabledOverlays[id] = v),
              ),
            ],
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF02040A),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: preview,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Colors.white54))),
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: subtitle));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('URL do Overlay copiado!')));
                },
                icon: const Icon(Icons.copy, size: 13),
                label: const Text('Copiar Link', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GiftJarPainter extends CustomPainter {
  final List<JarBallParticle> balls;
  _GiftJarPainter({required this.balls});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final jarRect = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.22, h * 0.14, w * 0.56, h * 0.80), const Radius.circular(18));

    canvas.drawRRect(
      jarRect,
      Paint()..color = Colors.white.withOpacity(0.05)..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      jarRect,
      Paint()..color = const Color(0xFF38BDF8).withOpacity(0.45)..style = PaintingStyle.stroke..strokeWidth = 1.6,
    );

    for (final b in balls) {
      final center = Offset(w * b.x, h * b.y);
      canvas.drawCircle(center, b.radius, Paint()..color = b.color);
      final tp = TextPainter(
        text: TextSpan(text: b.initial, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.white)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _GiftJarPainter oldDelegate) => true;
}

