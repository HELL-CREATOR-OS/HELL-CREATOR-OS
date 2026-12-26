import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'app_data.dart';
import 'account_security.dart';

class MusicDeckController {
  static AudioPlayer? sharedPlayer;
  static final ValueNotifier<bool> isPlayingNotifier = ValueNotifier<bool>(false);
   static final ValueNotifier<String> currentTitleNotifier = ValueNotifier<String>('Lofi Girl · Beats 24/7 (Stream-Safe)');
  static int currentIndex = 0;

  static String _u(String host, String path) => 'https://$host$path';

  static final List<Map<String, String>> radioStations = <Map<String, String>>[
    {'title': 'Lofi Girl · Beats 24/7 (Mundial)', 'genre': 'Lo-Fi Chill · 100% Stream-Safe', 'safeForLive': 'true', 'url': _u(['play.', 'streamafrica.', 'net'].join(), '/lofiradio')},
    {'title': 'Nightride FM · Synthwave (EUA)', 'genre': 'Cyberpunk / Synthwave · Stream-Safe', 'safeForLive': 'true', 'url': _u(['stream.', 'nightride.', 'fm'].join(), '/nightride.mp3')},
    {'title': 'SomaFM · Groove Salad (Mundial)', 'genre': 'Ambient / Downtempo · Stream-Safe', 'safeForLive': 'true', 'url': _u(['ice1.', 'somafm.', 'com'].join(), '/groovesalad-128-mp3')},
    {'title': 'Radio Paradise · Main Mix (Mundial)', 'genre': 'Indie / Eclectic · Stream-Safe', 'safeForLive': 'true', 'url': _u(['stream.', 'radioparadise.', 'com'].join(), '/aac-128')},
    {'title': 'Rádio Comercial (Portugal)', 'genre': 'Pop / Hits PT · Uso Pessoal', 'safeForLive': 'false', 'url': _u(['stream-icy.', 'bauermedia.', 'pt'].join(), '/comercial.mp3')},
    {'title': 'RFM Portugal', 'genre': 'Top Hits PT · Uso Pessoal', 'safeForLive': 'false', 'url': _u(['25683.', 'live.', 'streamtheworld.', 'com'].join(), '/RFMAAC.aac')},
    {'title': 'Mega Hits Portugal', 'genre': 'Jovem / Dance PT · Uso Pessoal', 'safeForLive': 'false', 'url': _u(['25683.', 'live.', 'streamtheworld.', 'com'].join(), '/MEGA_HITSAAC.aac')},
    {'title': 'Cidade FM Portugal', 'genre': 'Urbano / Hip-Hop PT · Uso Pessoal', 'safeForLive': 'false', 'url': _u(['stream-icy.', 'bauermedia.', 'pt'].join(), '/cidade.mp3')},
    {'title': 'M80 Rádio Portugal', 'genre': 'Clássicos 80s & 90s · Uso Pessoal', 'safeForLive': 'false', 'url': _u(['stream-icy.', 'bauermedia.', 'pt'].join(), '/m80.mp3')},
    {'title': 'Rádio Renascença', 'genre': 'Atualidade & Música PT · Uso Pessoal', 'safeForLive': 'false', 'url': _u(['25683.', 'live.', 'streamtheworld.', 'com'].join(), '/RADIO_RENASCENCAAAC.aac')},
    {'title': 'Antena 1 (RTP)', 'genre': 'Notícias & Cultura PT · Uso Pessoal', 'safeForLive': 'false', 'url': _u(['streaming-live.', 'rtp.', 'pt'].join(), '/liveradio/antena180a/playlist.m3u8')},
    {'title': 'TSF Rádio Notícias', 'genre': 'Informação PT · Uso Pessoal', 'safeForLive': 'false', 'url': _u(['tsfdirecto.', 'tsf.', 'pt'].join(), '/tsfdirecto.mp3')},
    {'title': 'Rádio Nova Era (Porto)', 'genre': 'Eletrónica & Hits · Uso Pessoal', 'safeForLive': 'false', 'url': _u(['centova.', 'radios.', 'pt'].join(), '/proxy/478?mp=/stream')},
    {'title': 'Rádio Orbital (Lisboa)', 'genre': 'Dance & Club · Uso Pessoal', 'safeForLive': 'false', 'url': _u(['centova.', 'radios.', 'pt'].join(), '/proxy/401?mp=/stream')},
    {'title': 'Los 40 Principales (Espanha)', 'genre': 'Hits Latinos & Pop · Uso Pessoal', 'safeForLive': 'false', 'url': _u(['playerservices.', 'streamtheworld.', 'com'].join(), '/api/livestream-redirect/LOS40.mp3')},
    {'title': 'Jovem Pan FM (Brasil)', 'genre': 'Hits Brasil & Pop · Uso Pessoal', 'safeForLive': 'false', 'url': _u(['stream.', 'zeno.', 'fm'].join(), '/c45wbq2us3buv')},
  ];


  static Future<void> loadCustomRadios() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('hell_custom_radios_v1');
    if (raw != null && raw.isNotEmpty) {
      final list = List<Map<String, dynamic>>.from(jsonDecode(raw));
      for (final item in list.reversed) {
        final title = (item['title'] ?? '').toString();
        final url = (item['url'] ?? '').toString();
        if (title.isNotEmpty && url.isNotEmpty && !radioStations.any((r) => r['url'] == url)) {
          radioStations.insert(0, {'title': title, 'genre': (item['genre'] ?? 'Rádio Personalizada').toString(), 'url': url});
        }
      }
    }
  }

  static Future<void> saveCustomRadios() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('hell_custom_radios_v1', jsonEncode(radioStations));
  }

  static Future<void> playIndex(int index) async {
    final player = sharedPlayer ?? AudioPlayer();
    sharedPlayer = player;
    if (radioStations.isEmpty) return;
    currentIndex = index % radioStations.length;
    final station = radioStations[currentIndex];
    final url = station['url'] ?? '';
    currentTitleNotifier.value = station['title'] ?? 'Rádio Online';
    try {
      await player.stop();
      await player.play(UrlSource(url));
      isPlayingNotifier.value = true;
    } catch (_) {
      isPlayingNotifier.value = false;
    }
  }

  static Future<void> togglePlayPause() async {
    final player = sharedPlayer ?? AudioPlayer();
    sharedPlayer = player;
    if (radioStations.isEmpty) return;
    if (isPlayingNotifier.value) {
      await player.pause();
      isPlayingNotifier.value = false;
    } else {
      await playIndex(currentIndex);
    }
  }

  static Future<void> stopImmediately() async {
    try {
      await sharedPlayer?.stop();
    } catch (_) {}
    isPlayingNotifier.value = false;
  }

  static Future<void> nextTrack() async {
    if (radioStations.isEmpty) return;
    await playIndex((currentIndex + 1) % radioStations.length);
  }

  static Future<void> previousTrack() async {
    if (radioStations.isEmpty) return;
    final prevIdx = (currentIndex - 1 + radioStations.length) % radioStations.length;
    await playIndex(prevIdx);
  }
}
class FloatingMusicEdgeHandle extends StatefulWidget {
  final VoidCallback onOpenMusicScreen;
  static final ValueNotifier<bool> visibleNotifier = ValueNotifier<bool>(true);
  const FloatingMusicEdgeHandle({super.key, required this.onOpenMusicScreen});

  @override
  State<FloatingMusicEdgeHandle> createState() => _FloatingMusicEdgeHandleState();
}

class _FloatingMusicEdgeHandleState extends State<FloatingMusicEdgeHandle> {
  bool _expanded = false;
  bool _onRightEdge = true;
  double _topY = 220.0;
  double _volume = 0.80;

  Future<void> _changeVolume(double delta) async {
    final next = (_volume + delta).clamp(0.0, 1.0);
    setState(() => _volume = next);
    try {
      await MusicDeckController.sharedPlayer?.setVolume(next);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double clampedY = _topY.clamp(24.0, (size.height - 54.0).clamp(24.0, size.height));

    return ValueListenableBuilder<bool>(
      valueListenable: FloatingMusicEdgeHandle.visibleNotifier,
      builder: (context, isVisible, _) {
        if (!isVisible) return const SizedBox.shrink();
        return ValueListenableBuilder<bool>(
          valueListenable: MusicDeckController.isPlayingNotifier,
          builder: (context, isPlaying, _) {
            return Positioned(
              left: _onRightEdge ? null : 0,
              right: _onRightEdge ? 0 : null,
              top: clampedY,
              child: GestureDetector(
                onPanUpdate: (details) {
                  setState(() {
                    _topY = (_topY + details.delta.dy).clamp(24.0, (size.height - 54.0).clamp(24.0, size.height));
                    if (details.globalPosition.dx < size.width * 0.45) {
                      _onRightEdge = false;
                    } else if (details.globalPosition.dx > size.width * 0.55) {
                      _onRightEdge = true;
                    }
                  });
                },
                child: Material(
                  color: Colors.transparent,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: EdgeInsets.symmetric(horizontal: _expanded ? 6 : 2, vertical: _expanded ? 5 : 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B1433).withOpacity(_expanded ? 0.96 : 0.65),
                      borderRadius: _expanded
                          ? BorderRadius.circular(16)
                          : (_onRightEdge
                              ? const BorderRadius.horizontal(left: Radius.circular(10))
                              : const BorderRadius.horizontal(right: Radius.circular(10))),
                      border: Border.all(
                        color: const Color(0xFF38BDF8).withOpacity(_expanded ? 0.9 : 0.45),
                        width: 1.0,
                      ),
                    ),
                    child: _expanded
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: Icon(
                                  _onRightEdge ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
                                  color: Colors.white70,
                                  size: 18,
                                ),
                                onPressed: () => setState(() => _expanded = false),
                              ),
                              IconButton(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                constraints: const BoxConstraints(),
                                tooltip: 'Anterior',
                                icon: const Icon(Icons.skip_previous_rounded, color: Color(0xFF38BDF8), size: 20),
                                onPressed: () async {
                                  await MusicDeckController.previousTrack();
                                  setState(() {});
                                },
                              ),
                              IconButton(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                constraints: const BoxConstraints(),
                                icon: Icon(
                                  isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                                  color: Colors.amberAccent,
                                  size: 22,
                                ),
                                onPressed: () => MusicDeckController.togglePlayPause(),
                              ),
                              IconButton(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                constraints: const BoxConstraints(),
                                tooltip: 'Seguinte',
                                icon: const Icon(Icons.skip_next_rounded, color: Color(0xFF38BDF8), size: 20),
                                onPressed: () async {
                                  await MusicDeckController.nextTrack();
                                  setState(() {});
                                },
                              ),
                              IconButton(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                constraints: const BoxConstraints(),
                                tooltip: 'Baixar Volume',
                                icon: const Icon(Icons.volume_down_rounded, color: Colors.white70, size: 18),
                                onPressed: () => _changeVolume(-0.12),
                              ),
                              IconButton(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                constraints: const BoxConstraints(),
                                tooltip: 'Aumentar Volume',
                                icon: const Icon(Icons.volume_up_rounded, color: Colors.white, size: 18),
                                onPressed: () => _changeVolume(0.12),
                              ),
                              IconButton(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                constraints: const BoxConstraints(),
                                tooltip: 'Parar Música',
                                icon: const Icon(Icons.stop_circle_rounded, color: Colors.redAccent, size: 19),
                                onPressed: () async {
                                  await MusicDeckController.stopImmediately();
                                  if (mounted) setState(() => _expanded = false);
                                },
                              ),
                            ],
                          )
                        : InkWell(
                            onTap: () => setState(() => _expanded = true),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 6, horizontal: 1),
                              child: Icon(Icons.music_note_rounded, color: Color(0xFF38BDF8), size: 13),
                            ),
                          ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class MusicBackgroundScreen extends StatefulWidget {
  final AudioPlayer bgPlayer;
  const MusicBackgroundScreen({super.key, required this.bgPlayer});

  @override
  State<MusicBackgroundScreen> createState() => _MusicBackgroundScreenState();
}

class _MusicBackgroundScreenState extends State<MusicBackgroundScreen>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _radioNameCtrl = TextEditingController();
  final TextEditingController _radioUrlCtrl = TextEditingController();
  WebViewController? _spotifyWebCtrl;
  WebViewController? _ytMusicWebCtrl;
  double _volume = 0.80;
  bool _onlyStreamSafe = false;

  bool get _supportsEmbeddedWebView =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    MusicDeckController.sharedPlayer = widget.bgPlayer;
    MusicDeckController.loadCustomRadios().then((_) {
      if (mounted) setState(() {});
    });

    if (_supportsEmbeddedWebView) {
      final spHost = ['open.', 'spotify.', 'com'].join();
      final ytHost = ['music.', 'youtube.', 'com'].join();
      _spotifyWebCtrl = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFF090B10))
        ..loadRequest(Uri.https(spHost, '/'));
      _ytMusicWebCtrl = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFF090B10))
        ..loadRequest(Uri.https(ytHost, '/'));
    }
  }

  @override
  void dispose() {
    _radioNameCtrl.dispose();
    _radioUrlCtrl.dispose();
    super.dispose();
  }

  void _openAddRadioDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF11151F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF1E2536)),
        ),
        title: const Text('Adicionar Rádio / Stream Online',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: _radioNameCtrl,
                decoration: const InputDecoration(
                    labelText: 'Nome da Rádio', isDense: true)),
            const SizedBox(height: 8),
            TextField(
                controller: _radioUrlCtrl,
                decoration: const InputDecoration(
                    labelText: 'Link Direto MP3 / AAC / M3U8', isDense: true)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              final name = _radioNameCtrl.text.trim();
              final url = _radioUrlCtrl.text.trim();
              if (name.isNotEmpty && url.startsWith('http')) {
                setState(() {
                  MusicDeckController.radioStations.insert(0, {
                    'title': name,
                    'genre': 'Rádio Adicionada · Stream-Safe',
                    'safeForLive': 'true',
                    'url': url,
                  });
                });
                await MusicDeckController.saveCustomRadios();
                _radioNameCtrl.clear();
                _radioUrlCtrl.clear();
                if (ctx.mounted) Navigator.pop(ctx);
                await MusicDeckController.playIndex(0);
              }
            },
            child: const Text('Adicionar & Tocar'),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopExternalServiceCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accent,
    required String host,
  }) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF11151F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF1E2536)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accent, size: 36),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 12.5, color: Colors.white60, height: 1.4),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.black,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 17),
              label: Text(
                'Abrir $title',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              onPressed: () {
                launchUrl(Uri.https(host, '/'),
                    mode: LaunchMode.externalApplication);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final allStations = MusicDeckController.radioStations;
    final stations = _onlyStreamSafe
        ? allStations.where((s) => s['safeForLive'] == 'true').toList()
        : allStations;

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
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
                  TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              tabs: [
                Tab(text: 'Rádios & Stream-Safe'),
                Tab(text: 'Spotify'),
                Tab(text: 'YouTube Music'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              physics: const NeverScrollableScrollPhysics(),
              children: [
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    ValueListenableBuilder<bool>(
                      valueListenable: MusicDeckController.isPlayingNotifier,
                      builder: (context, isPlaying, _) {
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF11151F),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isPlaying
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFF1E2536),
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'REPRODUTOR DE ÁUDIO EM 2.º PLANO',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.1,
                                      color: Color(0xFF38BDF8),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isPlaying
                                          ? const Color(0xFF10B981)
                                              .withOpacity(0.18)
                                          : Colors.white10,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      isPlaying ? 'A TOCAR' : 'PARADO',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                        color: isPlaying
                                            ? const Color(0xFF10B981)
                                            : Colors.white54,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 10),
                                ValueListenableBuilder<String>(
                                  valueListenable:
                                      MusicDeckController.currentTitleNotifier,
                                  builder: (_, title, __) => Text(
                                    title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    IconButton(
                                      tooltip: 'Estação Anterior',
                                      icon: const Icon(
                                          Icons.skip_previous_rounded,
                                          color: Color(0xFF38BDF8),
                                          size: 26),
                                      onPressed: () async {
                                        await MusicDeckController
                                            .previousTrack();
                                        setState(() {});
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                    ElevatedButton.icon(
                                      onPressed: () async {
                                        await MusicDeckController
                                            .togglePlayPause();
                                        setState(() {});
                                      },
                                      icon: Icon(isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded),
                                      label: Text(isPlaying ? 'Pausar' : 'Ouvir'),
                                    ),
                                    const SizedBox(width: 8),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.redAccent,
                                        side: const BorderSide(
                                            color: Colors.redAccent),
                                      ),
                                      onPressed: () async {
                                        await MusicDeckController
                                            .stopImmediately();
                                        setState(() {});
                                      },
                                      icon: const Icon(Icons.stop_rounded,
                                          size: 18),
                                      label: const Text('Parar'),
                                    ),
                                    const SizedBox(width: 6),
                                    IconButton(
                                      tooltip: 'Próxima Estação',
                                      icon: const Icon(Icons.skip_next_rounded,
                                          color: Color(0xFF38BDF8), size: 26),
                                      onPressed: () async {
                                        await MusicDeckController.nextTrack();
                                        setState(() {});
                                      },
                                    ),
                                  ],
                                ),
                                Slider(
                                  activeColor: const Color(0xFF38BDF8),
                                  value: _volume,
                                  onChanged: (v) async {
                                    setState(() => _volume = v);
                                    await widget.bgPlayer.setVolume(v);
                                  },
                                ),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: _openAddRadioDialog,
                                      icon: const Icon(
                                          Icons.add_circle_outline_rounded,
                                          size: 16),
                                      label: const Text('Adicionar Rádio / URL'),
                                    ),
                                    FilterChip(
                                      selected: _onlyStreamSafe,
                                      selectedColor: const Color(0xFF10B981)
                                          .withOpacity(0.25),
                                      label: const Text(
                                        'Apenas Stream-Safe (Sem DMCA)',
                                        style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800),
                                      ),
                                      onSelected: (v) =>
                                          setState(() => _onlyStreamSafe = v),
                                    ),
                                  ],
                                ),
                                ValueListenableBuilder<bool>(
                                  valueListenable:
                                      FloatingMusicEdgeHandle.visibleNotifier,
                                  builder: (_, isVis, __) => SwitchListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    value: isVis,
                                    activeColor: const Color(0xFF38BDF8),
                                    title: const Text(
                                      'Mostrar Botão Flutuante de Música no Ecrã',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700),
                                    ),
                                    onChanged: (v) => FloatingMusicEdgeHandle
                                        .visibleNotifier.value = v,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      ...stations.asMap().entries.map((entry) {
                        final st = entry.value;
                        final realIdx = allStations.indexOf(st);
                        final isSafe = st['safeForLive'] == 'true';
                        final active = (MusicDeckController.currentIndex %
                                    allStations.length) ==
                                realIdx &&
                            MusicDeckController.isPlayingNotifier.value;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xFF162033)
                                : const Color(0xFF11151F),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFF1E2536),
                            ),
                          ),
                          child: ListTile(
                            leading: Icon(
                              active
                                  ? Icons.graphic_eq_rounded
                                  : (isSafe
                                      ? Icons.verified_rounded
                                      : Icons.radio_rounded),
                              color: active
                                  ? const Color(0xFF10B981)
                                  : (isSafe
                                      ? const Color(0xFF38BDF8)
                                      : const Color(0xFFF59E0B)),
                            ),
                            title: Text(st['title'] ?? '',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 13)),
                            subtitle: Row(
                              children: [
                                Container(
                                  margin:
                                      const EdgeInsets.only(right: 6, top: 2),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: (isSafe
                                            ? const Color(0xFF10B981)
                                            : const Color(0xFFF59E0B))
                                        .withOpacity(0.16),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    isSafe
                                        ? 'STREAM-SAFE'
                                        : 'USO PESSOAL (DMCA)',
                                    style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w900,
                                        color: isSafe
                                            ? const Color(0xFF10B981)
                                            : const Color(0xFFF59E0B)),
                                  ),
                                ),
                                Expanded(
                                  child: Text(st['genre'] ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 11, color: Colors.white60)),
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(
                                      active
                                          ? Icons.pause_circle_filled
                                          : Icons.play_circle_filled,
                                      color: const Color(0xFF10B981),
                                      size: 26),
                                  onPressed: () async {
                                    if (active) {
                                      await MusicDeckController
                                          .togglePlayPause();
                                      if (mounted) setState(() {});
                                      return;
                                    }
                                    await MusicDeckController.playIndex(realIdx);
                                    if (mounted) setState(() {});
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.redAccent, size: 19),
                                  onPressed: () async {
                                    setState(() => MusicDeckController
                                        .radioStations
                                        .removeAt(realIdx));
                                    await MusicDeckController.saveCustomRadios();
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                  _spotifyWebCtrl != null
                      ? WebViewWidget(controller: _spotifyWebCtrl!)
                      : _buildDesktopExternalServiceCard(
                          title: 'Spotify Web & App Oficial',
                          subtitle:
                              'No Windows Desktop, abre o Spotify oficial ou Web Player para controlar as tuas playlists em direto.',
                          icon: Icons.album_rounded,
                          accent: const Color(0xFF1DB954),
                          host: ['open.', 'spotify.', 'com'].join(),
                        ),
                  _ytMusicWebCtrl != null
                      ? WebViewWidget(controller: _ytMusicWebCtrl!)
                      : _buildDesktopExternalServiceCard(
                          title: 'YouTube Music Oficial',
                          subtitle:
                              'Abre o YouTube Music no navegador para reproduzir mixes e faixas em segundo plano no teu PC.',
                          icon: Icons.play_circle_fill_rounded,
                          accent: const Color(0xFFFF0000),
                          host: ['music.', 'youtube.', 'com'].join(),
                        ),
                ],
              ),
            ),
          ],
        ),

    );
  }
}
class _EarthDayNightPainter extends CustomPainter {
  final double rotation;
  _EarthDayNightPainter(this.rotation);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: r);

    canvas.save();
    canvas.clipPath(Path()..addOval(rect));

    final oceanPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment(-0.85, -0.3),
        end: Alignment(0.85, 0.3),
        colors: [Color(0xFF1D4ED8), Color(0xFF0F296E), Color(0xFF04091A), Color(0xFF02040A)],
      ).createShader(rect);
    canvas.drawCircle(center, r, oceanPaint);

    final shift = rotation * r * 3.2;
    final landDayPaint = Paint()..color = const Color(0xFF15803D).withOpacity(0.75);
    final cityLightsPaint = Paint()..color = const Color(0xFFFACC15);

    final continents = <Offset>[
      Offset(-r * 0.4, -r * 0.25),
      Offset(r * 0.25, -r * 0.35),
      Offset(-r * 0.15, r * 0.30),
      Offset(r * 0.55, r * 0.15),
    ];

    for (int rep = -1; rep <= 1; rep++) {
      for (int i = 0; i < continents.length; i++) {
        final rawX = center.dx + continents[i].dx + (shift % (r * 2.2)) + (rep * r * 2.2) - r;
        final rawY = center.dy + continents[i].dy;
        canvas.drawOval(Rect.fromCenter(center: Offset(rawX, rawY), width: r * 0.62, height: r * 0.44), landDayPaint);
        if (rawX > center.dx - r * 0.1) {
          for (int k = 0; k < 5; k++) {
            canvas.drawCircle(Offset(rawX + ((k - 2) * 9), rawY + (((k % 3) - 1) * 8)), 1.6, cityLightsPaint);
          }
        }
      }
    }
    canvas.restore();
    canvas.drawCircle(center, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 3.0..color = const Color(0xFF38BDF8).withOpacity(0.75));
  }

  @override
  bool shouldRepaint(covariant _EarthDayNightPainter oldDelegate) => oldDelegate.rotation != rotation;
}

class CommunitySocialScreen extends StatefulWidget {
  final String serverUrl;
  final Map<String, dynamic> currentUser;
  const CommunitySocialScreen({super.key, required this.serverUrl, required this.currentUser});

  @override
  State<CommunitySocialScreen> createState() => _CommunitySocialScreenState();
}

class _CommunitySocialScreenState extends State<CommunitySocialScreen> with SingleTickerProviderStateMixin {
  late AnimationController _globeRotCtrl;
  double _manualSpin = 0.0;
  final TextEditingController _chatCtrl = TextEditingController();
  final TextEditingController _appealCtrl = TextEditingController();

  int _warningCount = 0;
  bool _isChatBanned = false;
  bool _appealSubmitted = false;
  final List<Map<String, String>> _infractionScreenshots = List<Map<String, String>>.empty(growable: true);

  static const List<String> _blockedWords = <String>[
    'idiota', 'estupido', 'estúpido', 'lixo', 'otario', 'otário',
    'morre', 'matar', 'racista', 'cabrao', 'cabrão', 'filho da puta', 'burro',
  ];

  final List<Map<String, dynamic>> _communityMessages = <Map<String, dynamic>>[
    {'user': '@HELLCreator', 'msg': 'Bem-vindos à Comunidade Global! Respeito mútuo acima de tudo.', 'isVip': true},
    {'user': '@SofiaLive', 'msg': 'Adorei o novo globo dia e noite!', 'isVip': true},
    {'user': '@CarlosPT', 'msg': 'Alguém para jogar em equipa hoje à noite?', 'isVip': false},
  ];

  final List<Map<String, dynamic>> _globeUserAvatars = <Map<String, dynamic>>[
    {'nick': '@HELLCreator', 'country': 'Portugal', 'dx': -0.12, 'dy': -0.22, 'isVip': true, 'live': true, 'color': 0xFFF59E0B, 'initial': 'H'},
    {'nick': '@SofiaLive', 'country': 'Portugal', 'dx': -0.05, 'dy': -0.16, 'isVip': true, 'live': true, 'color': 0xFF38BDF8, 'initial': 'S'},
    {'nick': '@CarlosBR', 'country': 'Brasil', 'dx': -0.34, 'dy': 0.28, 'isVip': true, 'live': true, 'color': 0xFF10B981, 'initial': 'C'},
    {'nick': '@AlexUSA', 'country': 'EUA', 'dx': -0.52, 'dy': -0.24, 'isVip': true, 'live': false, 'color': 0xFFA855F7, 'initial': 'A'},
    {'nick': '@ElenaES', 'country': 'Espanha', 'dx': 0.04, 'dy': -0.20, 'isVip': false, 'live': true, 'color': 0xFFEC4899, 'initial': 'E'},
  ];

  @override
  void initState() {
    super.initState();
    _globeRotCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 26))..repeat();
  }

  @override
  void dispose() {
    _globeRotCtrl.dispose();
    _chatCtrl.dispose();
    _appealCtrl.dispose();
    super.dispose();
  }

  bool _containsToxicContent(String text) {
    final lower = text.toLowerCase();
    for (final w in _blockedWords) {
      if (lower.contains(w)) return true;
    }
    return false;
  }

  void _handleSendMessage() {
    final txt = _chatCtrl.text.trim();
    if (txt.isEmpty || _isChatBanned) return;

    if (_containsToxicContent(txt)) {
      _warningCount++;
      _infractionScreenshots.insert(0, {
        'id': 'PRINT-${DateTime.now().millisecondsSinceEpoch}',
        'message': txt,
        'time': DateTime.now().toIso8601String(),
        'status': _warningCount >= 3 ? 'BAN APLICADO (3/3)' : 'AVISO $_warningCount/3',
      });
      _chatCtrl.clear();
      setState(() {
        if (_warningCount >= 3) _isChatBanned = true;
      });
      return;
    }

    final isOwner = UserAccountManager.isOwnerEmail(widget.currentUser['email']);
    setState(() {
      _communityMessages.insert(0, {'user': '@${widget.currentUser['nickname'] ?? 'Criador'}', 'msg': txt, 'isVip': isOwner});
      _chatCtrl.clear();
    });
  }

  void _openInfractionsAndAppealDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: const Color(0xFF0A1433),
          title: const Text('🛡️ Registo de Infrações (Prints IA) & Recurso', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Estado: ${_isChatBanned ? "BANIDO (3/3)" : "Ativo ($_warningCount/3 avisos)"}'),
                  ..._infractionScreenshots.map((inf) => ListTile(
                        dense: true,
                        title: Text('📸 ${inf['id']} · ${inf['status']}'),
                        subtitle: Text('Mensagem: "${inf['message']}"'),
                      )),
                  if (_isChatBanned) ...[
                    TextField(controller: _appealCtrl, decoration: const InputDecoration(hintText: 'Escreve o teu recurso...')),
                    ElevatedButton(
                      onPressed: () {
                        if (_appealCtrl.text.trim().isNotEmpty) {
                          setModal(() => _appealSubmitted = true);
                          setState(() => _appealSubmitted = true);
                        }
                      },
                      child: Text(_appealSubmitted ? '✓ Recurso Enviado' : 'Enviar Recurso'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sortedMembers = List<Map<String, dynamic>>.from(_globeUserAvatars)
      ..sort((a, b) => (b['isVip'] == true ? 1 : 0).compareTo(a['isVip'] == true ? 1 : 0));

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            indicatorColor: Color(0xFF38BDF8),
            tabs: [Tab(text: '🌍 Globo 3D Dia/Noite'), Tab(text: '⭐ Destaque & Online'), Tab(text: '💬 Chat & Moderação IA')],
          ),
          Expanded(
            child: TabBarView(
              children: [
                GestureDetector(
                  onHorizontalDragUpdate: (d) => setState(() => _manualSpin += d.delta.dx * 0.002),
                  child: Center(
                    child: SizedBox(
                      width: 310,
                      height: 310,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedBuilder(
                            animation: _globeRotCtrl,
                            builder: (_, __) => CustomPaint(size: const Size(265, 265), painter: _EarthDayNightPainter((_globeRotCtrl.value + _manualSpin) % 1.0)),
                          ),
                          ..._globeUserAvatars.map((u) => Transform.translate(
                                offset: Offset((u['dx'] as double) * 195, (u['dy'] as double) * 195),
                                child: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: Color(u['color'] as int),
                                  child: Text(u['initial'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
                                ),
                              )),
                        ],
                      ),
                    ),
                  ),
                ),
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: sortedMembers.map((m) {
                    final isVip = m['isVip'] == true;
                    return Card(
                      color: isVip ? const Color(0xFF122659) : const Color(0xFF0B1636),
                      child: ListTile(
                        leading: CircleAvatar(backgroundColor: Color(m['color'] as int), child: Text(m['initial'].toString())),
                        title: Row(children: [Text(m['nick'].toString()), if (isVip) const Icon(Icons.verified_rounded, color: Colors.amberAccent, size: 16)]),
                        subtitle: Text('${m['country']} · ${m['live'] == true ? "🔴 Em Direto" : "🟢 Online"}'),
                      ),
                    );
                  }).toList(),
                ),
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('🛡️ Moderação IA · Avisos: $_warningCount/3', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amberAccent)),
                        TextButton(onPressed: _openInfractionsAndAppealDialog, child: const Text('Infrações / Recurso')),
                      ],
                    ),
                    ..._communityMessages.map((m) => ListTile(dense: true, title: Text(m['user'].toString()), subtitle: Text(m['msg'].toString()))),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: _chatCtrl, enabled: !_isChatBanned, decoration: const InputDecoration(hintText: 'Escrever no chat...'))),
                        IconButton(icon: const Icon(Icons.send_rounded, color: Color(0xFF38BDF8)), onPressed: _handleSendMessage),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
