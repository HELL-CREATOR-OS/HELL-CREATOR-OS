import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'account_security.dart';

class MusicDeckController {
  static AudioPlayer? sharedPlayer;
  static final ValueNotifier<bool> isPlayingNotifier =
      ValueNotifier<bool>(false);
  static final ValueNotifier<bool> isPausedNotifier =
      ValueNotifier<bool>(false);
  static final ValueNotifier<String> currentTitleNotifier =
      ValueNotifier<String>('Lofi Girl · Beats 24/7 (Stream-Safe)');
  static int currentIndex = 0;

  static final List<Map<String, String>> radioStations = <Map<String, String>>[
    {
      'title': 'Lofi Girl · Beats 24/7 (Stream-Safe)',
      'category': 'Just Chatting / Lo-Fi',
      'genre': 'Lo-Fi Chill · Sem Copyright · Resposta Instantânea',
      'safeForLive': 'true',
      'url': 'https://streamafrica.net',
    },
    {
      'title': 'Nightride FM · Synthwave & Gaming',
      'category': 'Sci-Fi & Cyberpunk',
      'genre': 'Synthwave & Retrowave · Stream-Safe',
      'safeForLive': 'true',
      'url': 'https://nightride.fm',
    },
    {
      'title': 'Chillsynth FM · Foco & Estúdio',
      'category': 'Intro & Já Volto (BRB)',
      'genre': 'Ambient Synth · Stream-Safe',
      'safeForLive': 'true',
      'url': 'https://nightride.fm',
    },
    {
      'title': 'Datawave FM · Cyberpunk & Action',
      'category': 'Gaming FPS & Ação',
      'genre': 'Darksynth & Gaming · Stream-Safe',
      'safeForLive': 'true',
      'url': 'https://nightride.fm',
    },
    {
      'title': 'Horrorsynth FM · Terror & Suspense',
      'category': 'Terror & Suspense',
      'genre': 'Dark Ambient & Horror · Stream-Safe',
      'safeForLive': 'true',
      'url': 'https://nightride.fm',
    },
    {
      'title': 'SomaFM Groove Salad · Chill & Relax',
      'category': 'Natureza & Relaxamento',
      'genre': 'Downtempo & Lounge · Stream-Safe',
      'safeForLive': 'true',
      'url': 'https://somafm.com',
    },
    {
      'title': 'SomaFM DEF CON · Hacker & Tech',
      'category': 'Gaming FPS & Ação',
      'genre': 'Electronic & Tech · Stream-Safe',
      'safeForLive': 'true',
      'url': 'https://somafm.com',
    },
    {
      'title': 'SomaFM Space Station · Sci-Fi',
      'category': 'RPG & Épico Medieval',
      'genre': 'Space Ambient · Stream-Safe',
      'safeForLive': 'true',
      'url': 'https://somafm.com',
    },
    {
      'title': 'Rádio Comercial (Portugal · Direto)',
      'category': 'Rádios Oficiais (Aviso DMCA)',
      'genre': 'Rádio Comercial · Pode conter música com copyright',
      'safeForLive': 'false',
      'url': 'https://bauermedia.pt',
    },
    {
      'title': 'RFM (Portugal · Direto)',
      'category': 'Rádios Oficiais (Aviso DMCA)',
      'genre': 'RFM · Pode conter música com copyright',
      'safeForLive': 'false',
      'url': 'https://streamtheworld.com',
    },
    {
      'title': 'Mega Hits (Portugal · Direto)',
      'category': 'Rádios Oficiais (Aviso DMCA)',
      'genre': 'Mega Hits · Pode conter música com copyright',
      'safeForLive': 'false',
      'url': 'https://streamtheworld.com',
    },
    {
      'title': 'Cidade FM (Portugal · Direto)',
      'category': 'Rádios Oficiais (Aviso DMCA)',
      'genre': 'Cidade FM · Pode conter música com copyright',
      'safeForLive': 'false',
      'url': 'https://bauermedia.pt',
    },
  ];

  static Future<List<Map<String, String>>> searchNoCopyrightTracks(
      String query) async {
    final q = query.trim().isEmpty ? 'electronic gaming' : query.trim();
    try {
      final uri = Uri.https('archive.org', '/advancedsearch.php', {
        'q':
            '($q) AND mediatype:(audio) AND (licenseurl:*creativecommons* OR licenseurl:*publicdomain* OR subject:"no copyright" OR subject:"royalty free")',
        'fl[]': 'identifier,title,creator',
        'rows': '14',
        'page': '1',
        'output': 'json',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 7));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final docs = (data['response']?['docs'] as List?) ?? [];
        final List<Map<String, String>> out = [];
        for (final d in docs) {
          final id = (d['identifier'] ?? '').toString();
          final title = (d['title'] ?? id).toString();
          final creator = (d['creator'] ?? 'CC0 / Royalty-Free').toString();
          if (id.isEmpty) continue;
          final metaUri = Uri.https('archive.org', '/metadata/$id/files');
          final metaRes =
              await http.get(metaUri).timeout(const Duration(seconds: 5));
          if (metaRes.statusCode == 200) {
            final meta = jsonDecode(metaRes.body) as Map<String, dynamic>;
            final files = (meta['result'] as List?) ?? [];
            final mp3File = files.cast<Map>().firstWhere(
                  (f) => (f['name'] ?? '')
                      .toString()
                      .toLowerCase()
                      .endsWith('.mp3'),
                  orElse: () => {},
                );
            final fileName = (mp3File['name'] ?? '').toString();
            if (fileName.isNotEmpty) {
              out.add({
                'title': title,
                'category': 'Pesquisa Online (Sem Copyright)',
                'genre': '$creator · MP3 Sem Copyright',
                'safeForLive': 'true',
                'url': Uri.https('archive.org', '/download/$id/$fileName')
                    .toString(),
              });
            }
          }
          if (out.length >= 6) break;
        }
        return out;
      }
    } catch (_) {}
    return [];
  }

  static Future<String?> downloadTrackOffline(String title, String url) async {
    if (!url.startsWith('http')) return url;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final musicDir = Directory('${dir.path}/hell_music_offline');
      if (!await musicDir.exists()) await musicDir.create(recursive: true);
      final file = File('${musicDir.path}/track_${url.hashCode.abs()}.mp3');
      if (await file.exists()) return file.path;
      final res =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 25));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        await file.writeAsBytes(res.bodyBytes);
        return file.path;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> loadCustomRadios() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('hell_custom_radios_v2');
    if (raw != null && raw.isNotEmpty) {
      final list = List<Map<String, dynamic>>.from(jsonDecode(raw));
      for (final item in list.reversed) {
        final title = (item['title'] ?? '').toString();
        final url = (item['url'] ?? '').toString();
        if (title.isNotEmpty &&
            url.isNotEmpty &&
            !radioStations.any((r) => r['title'] == title && r['url'] == url)) {
          radioStations.insert(0, {
            'title': title,
            'category': (item['category'] ?? 'Minha Lista YT / MP3').toString(),
            'genre': (item['genre'] ?? 'Guardado na Playlist').toString(),
            'safeForLive': (item['safeForLive'] ?? 'true').toString(),
            'url': url,
            'localPath': (item['localPath'] ?? '').toString(),
            'ytSource': (item['ytSource'] ?? '').toString(),
          });
        }
      }
    }
  }

  static Future<void> saveCustomRadios() async {
    final prefs = await SharedPreferences.getInstance();
    final customOnly = radioStations
        .where((r) =>
            r['category'] == 'Minha Lista YT / MP3' ||
            (r['ytSource'] ?? '').isNotEmpty ||
            (r['localPath'] ?? '').isNotEmpty)
        .toList();
    await prefs.setString('hell_custom_radios_v2', jsonEncode(customOnly));
  }

  static Future<void> playIndex(int index) async {
    final player = sharedPlayer ?? AudioPlayer();
    sharedPlayer = player;
    if (radioStations.isEmpty) return;
    currentIndex = index % radioStations.length;
    final station = radioStations[currentIndex];
    final localPath = (station['localPath'] ?? '').toString();
    final url = station['url'] ?? '';
    currentTitleNotifier.value = station['title'] ?? 'Áudio Estúdio';
    try {
      await player.stop();
      if (localPath.isNotEmpty && File(localPath).existsSync()) {
        await player.play(DeviceFileSource(localPath));
      } else {
        await player.play(UrlSource(url));
      }
      isPlayingNotifier.value = true;
      isPausedNotifier.value = false;
    } catch (_) {
      isPlayingNotifier.value = false;
      isPausedNotifier.value = false;
    }
  }

  static Future<void> togglePlayPause() async {
    final player = sharedPlayer ?? AudioPlayer();
    sharedPlayer = player;
    if (radioStations.isEmpty) return;
    if (isPlayingNotifier.value) {
      await player.pause();
      isPlayingNotifier.value = false;
      isPausedNotifier.value = true;
    } else if (isPausedNotifier.value) {
      await player.resume();
      isPlayingNotifier.value = true;
      isPausedNotifier.value = false;
    } else {
      await playIndex(currentIndex);
    }
  }

  static Future<void> stopImmediately() async {
    try {
      await sharedPlayer?.stop();
    } catch (_) {}
    isPlayingNotifier.value = false;
    isPausedNotifier.value = false;
  }

  static Future<void> nextTrack() async {
    if (radioStations.isEmpty) return;
    await playIndex((currentIndex + 1) % radioStations.length);
  }

  static Future<void> previousTrack() async {
    if (radioStations.isEmpty) return;
    final prevIdx =
        (currentIndex - 1 + radioStations.length) % radioStations.length;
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
    with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  final TextEditingController _ytTitleCtrl = TextEditingController();
  final TextEditingController _ytUrlCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  late final AnimationController _pauseBlinkCtrl;

  double _volume = 0.80;
  String _selectedCategory = 'Todas';
  bool _isResolvingYoutube = false;
  bool _isSearchingOnline = false;
  bool _hideRadioDmcaWarning = false;
  String? _downloadingUrl;

  static const List<String> _categories = <String>[
    'Todas',
    'Rádios Oficiais (Aviso DMCA)',
    'Minha Lista YT / MP3',
    'Pesquisa Online (Sem Copyright)',
    'Gaming FPS & Ação',
    'Sci-Fi & Cyberpunk',
    'RPG & Épico Medieval',
    'Terror & Suspense',
    'Just Chatting / Lo-Fi',
    'Intro & Já Volto (BRB)',
    'Natureza & Relaxamento',
  ];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _pauseBlinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..repeat(reverse: true);

    MusicDeckController.sharedPlayer = widget.bgPlayer;
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) {
        setState(() {
          _hideRadioDmcaWarning =
              prefs.getBool('hell_hide_radio_dmca_warning') ?? false;
        });
      }
    });
    MusicDeckController.loadCustomRadios().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _pauseBlinkCtrl.dispose();
    _ytTitleCtrl.dispose();
    _ytUrlCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<bool> _confirmRadioDmcaIfNeeded(Map<String, String> station) async {
    final isSafe = (station['safeForLive'] ?? 'true') == 'true';
    if (isSafe || _hideRadioDmcaWarning) return true;

    bool dontShowAgain = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF0A1535),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.amberAccent),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Aviso de Direitos de Autor (Rádio)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Estás prestes a ligar "${station['title']}". As rádios comerciais passam música protegida por direitos de autor (DMCA) que pode silenciar o VOD ou causar avisos na Twitch/YouTube/TikTok.',
                style: const TextStyle(fontSize: 12.5, color: Colors.white70),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                activeColor: const Color(0xFF38BDF8),
                value: dontShowAgain,
                title: const Text(
                  'Não mostrar esta mensagem novamente',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                onChanged: (v) => setDlg(() => dontShowAgain = v ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ligar Rádio Mesmo Assim'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      if (dontShowAgain) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('hell_hide_radio_dmca_warning', true);
        if (mounted) setState(() => _hideRadioDmcaWarning = true);
      }
      return true;
    }
    return false;
  }

  Future<void> _searchOnlineNoCopyright() async {
    final q = _searchCtrl.text.trim();
    setState(() => _isSearchingOnline = true);
    final found = await MusicDeckController.searchNoCopyrightTracks(q);
    if (!mounted) return;
    setState(() {
      for (final track in found.reversed) {
        if (!MusicDeckController.radioStations
            .any((r) => r['url'] == track['url'])) {
          MusicDeckController.radioStations.insert(0, track);
        }
      }
      if (found.isNotEmpty) {
        _selectedCategory = 'Pesquisa Online (Sem Copyright)';
      }
      _isSearchingOnline = false;
    });
  }

  Future<void> _importLocalMp3() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'ogg', 'm4a'],
    );
    final path = res?.files.single.path;
    final name = res?.files.single.name ?? 'Música Local NCS';
    if (path != null && path.isNotEmpty) {
      setState(() {
        MusicDeckController.radioStations.insert(0, {
          'title': name.replaceAll(
              RegExp(r'\.(mp3|wav|ogg|m4a)$', caseSensitive: false), ''),
          'category': 'Minha Lista YT / MP3',
          'genre': 'Ficheiro Local Guardado · Offline',
          'safeForLive': 'true',
          'url': path,
          'localPath': path,
        });
        _selectedCategory = 'Todas';
      });
      await MusicDeckController.saveCustomRadios();
      await MusicDeckController.playIndex(0);
      if (mounted) setState(() {});
    }
  }

  Future<void> _openOfficialNcsPortal() async {
    final uri = Uri.https('ncs.io', '/music');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String? _extractYoutubeVideoId(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return null;
    if (uri.host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
      return uri.pathSegments.first;
    }
    if (uri.queryParameters.containsKey('v')) {
      return uri.queryParameters['v'];
    }
    if (uri.pathSegments.contains('shorts') && uri.pathSegments.length >= 2) {
      final idx = uri.pathSegments.indexOf('shorts');
      if (idx + 1 < uri.pathSegments.length) return uri.pathSegments[idx + 1];
    }
    return null;
  }

  Future<String?> _resolveYoutubeDirectAudio(String videoId) async {
    final instances = <String>[
      'pipedapi.kavin.rocks',
      'pipedapi.tokhmi.xyz',
      'api.piped.projectsegfau.lt',
    ];
    for (final host in instances) {
      try {
        final client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 6);
        final req = await client.getUrl(Uri.https(host, '/streams/$videoId'));
        final res = await req.close();
        if (res.statusCode == 200) {
          final raw = await res.transform(utf8.decoder).join();
          final data = jsonDecode(raw) as Map<String, dynamic>;
          final streams = (data['audioStreams'] as List?) ?? [];
          if (streams.isNotEmpty) {
            final best = streams.first as Map;
            final audioUrl = (best['url'] ?? '').toString();
            client.close();
            if (audioUrl.startsWith('http')) return audioUrl;
          }
        }
        client.close();
      } catch (_) {}
    }
    return null;
  }

  Future<void> _addAndSaveYoutubeOrMp3() async {
    final rawUrl = _ytUrlCtrl.text.trim();
    if (!rawUrl.startsWith('http')) return;
    setState(() => _isResolvingYoutube = true);
    String finalAudioUrl = rawUrl;
    String defaultTitle = _ytTitleCtrl.text.trim();
    final ytId = _extractYoutubeVideoId(rawUrl);
    if (ytId != null) {
      final resolved = await _resolveYoutubeDirectAudio(ytId);
      if (resolved != null) {
        finalAudioUrl = resolved;
        if (defaultTitle.isEmpty) defaultTitle = 'YouTube NCS ($ytId)';
      } else {
        if (mounted) setState(() => _isResolvingYoutube = false);
        return;
      }
    } else if (defaultTitle.isEmpty) {
      defaultTitle = 'Faixa Personalizada';
    }

    setState(() {
      MusicDeckController.radioStations.insert(0, {
        'title': defaultTitle,
        'category': 'Minha Lista YT / MP3',
        'genre': ytId != null ? 'YouTube · Guardado' : 'Stream Direto',
        'safeForLive': 'true',
        'url': finalAudioUrl,
        'ytSource': rawUrl,
      });
      _selectedCategory = 'Todas';
      _isResolvingYoutube = false;
    });

    await MusicDeckController.saveCustomRadios();
    _ytTitleCtrl.clear();
    _ytUrlCtrl.clear();
    await MusicDeckController.playIndex(0);
    if (mounted) setState(() {});
  }

  Future<void> _playStationSafe(int realIdx) async {
    final st = MusicDeckController.radioStations[realIdx];
    final allowed = await _confirmRadioDmcaIfNeeded(st);
    if (!allowed) return;

    final ytSource = (st['ytSource'] ?? '').toString();
    if (ytSource.isNotEmpty && (st['localPath'] ?? '').isEmpty) {
      final ytId = _extractYoutubeVideoId(ytSource);
      if (ytId != null) {
        final freshUrl = await _resolveYoutubeDirectAudio(ytId);
        if (freshUrl != null) st['url'] = freshUrl;
      }
    }
    await MusicDeckController.playIndex(realIdx);
    if (mounted) setState(() {});
  }
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final allStations = MusicDeckController.radioStations;
    final q = _searchCtrl.text.trim().toLowerCase();

    final stations = allStations.where((s) {
      final catMatch = _selectedCategory == 'Todas' ||
          (s['category'] ?? '') == _selectedCategory;
      if (!catMatch) return false;
      if (q.isEmpty) return true;
      return (s['title'] ?? '').toLowerCase().contains(q) ||
          (s['genre'] ?? '').toLowerCase().contains(q) ||
          (s['category'] ?? '').toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        AnimatedBuilder(
          animation: Listenable.merge([
            MusicDeckController.isPlayingNotifier,
            MusicDeckController.isPausedNotifier,
            _pauseBlinkCtrl,
          ]),
          builder: (context, _) {
            final isPlaying = MusicDeckController.isPlayingNotifier.value;
            final isPaused = MusicDeckController.isPausedNotifier.value;
            final blinkAlpha = isPaused
                ? (0.35 + (_pauseBlinkCtrl.value * 0.65))
                : 1.0;

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0E1D47), Color(0xFF07102B)],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isPlaying
                      ? const Color(0xFF10B981)
                      : (isPaused
                          ? Colors.amberAccent.withOpacity(blinkAlpha)
                          : const Color(0xFF1E78FF).withOpacity(0.45)),
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'HELL STREAM-SAFE & RÁDIOS LIVE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                            color: Color(0xFF38BDF8),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isPlaying
                              ? const Color(0xFF10B981).withOpacity(0.18)
                              : (isPaused
                                  ? Colors.amberAccent.withOpacity(0.22)
                                  : Colors.white10),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isPlaying
                              ? 'A TOCAR'
                              : (isPaused ? 'EM PAUSA' : 'PRONTO'),
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            color: isPlaying
                                ? const Color(0xFF10B981)
                                : (isPaused
                                    ? Colors.amberAccent
                                    : Colors.white54),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ValueListenableBuilder<String>(
                    valueListenable: MusicDeckController.currentTitleNotifier,
                    builder: (_, title, __) => Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: 'Anterior',
                        icon: const Icon(Icons.skip_previous_rounded,
                            color: Color(0xFF38BDF8), size: 28),
                        onPressed: () async {
                          await MusicDeckController.previousTrack();
                          setState(() {});
                        },
                      ),
                      const SizedBox(width: 8),
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 120),
                        opacity: isPaused ? blinkAlpha : 1.0,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isPlaying
                                ? const Color(0xFF0284C7)
                                : (isPaused
                                    ? Colors.amber.shade700
                                    : const Color(0xFF10B981)),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 10),
                          ),
                          onPressed: () async {
                            await MusicDeckController.togglePlayPause();
                            setState(() {});
                          },
                          icon: Icon(isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded),
                          label: Text(
                            isPlaying ? 'Pausa' : 'Ouvir',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                        ),
                        onPressed: () async {
                          await MusicDeckController.stopImmediately();
                          setState(() {});
                        },
                        icon: const Icon(Icons.stop_rounded, size: 18),
                        label: const Text('Parar',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Seguinte',
                        icon: const Icon(Icons.skip_next_rounded,
                            color: Color(0xFF38BDF8), size: 28),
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
                  ValueListenableBuilder<bool>(
                    valueListenable: FloatingMusicEdgeHandle.visibleNotifier,
                    builder: (_, isVis, __) => SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: isVis,
                      activeColor: const Color(0xFF38BDF8),
                      title: const Text(
                        'Mostrar Botão Flutuante de Música no Ecrã',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      onChanged: (v) =>
                          FloatingMusicEdgeHandle.visibleNotifier.value = v,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF0A1535),
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: const Color(0xFF38BDF8).withOpacity(0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'MÚSICAS NCS & PLAYLIST PESSOAL',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                  color: Color(0xFF38BDF8),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openOfficialNcsPortal,
                      icon: const Icon(Icons.open_in_new_rounded, size: 15),
                      label: const Text('Catálogo NCS',
                          style: TextStyle(fontSize: 11.5)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _importLocalMp3,
                      icon: const Icon(Icons.upload_file_rounded, size: 15),
                      label: const Text('Importar MP3',
                          style: TextStyle(fontSize: 11.5)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: TextField(
                      controller: _ytTitleCtrl,
                      style: const TextStyle(fontSize: 12),
                      decoration: const InputDecoration(
                        hintText: 'Nome (opcional)',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 6,
                    child: TextField(
                      controller: _ytUrlCtrl,
                      style: const TextStyle(fontSize: 12),
                      decoration: const InputDecoration(
                        hintText: 'Link YouTube / MP3',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed:
                        _isResolvingYoutube ? null : _addAndSaveYoutubeOrMp3,
                    child: Text(_isResolvingYoutube ? '...' : 'Guardar'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // DROPDOWN LIMPO DE CATEGORIAS (SUBSTITUI O SCROLL INFINITO HORIZONTAL)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFF0A1535),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF182A5A)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _categories.contains(_selectedCategory)
                  ? _selectedCategory
                  : 'Todas',
              isExpanded: true,
              dropdownColor: const Color(0xFF0A1535),
              icon: const Icon(Icons.keyboard_arrow_down_rounded,
                  color: Color(0xFF38BDF8)),
              style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white),
              items: _categories
                  .map((cat) => DropdownMenuItem<String>(
                        value: cat,
                        child: Text('Categoria: $cat'),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedCategory = v);
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _searchOnlineNoCopyright(),
                style: const TextStyle(fontSize: 12.5),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: Color(0xFF38BDF8)),
                  hintText: 'Pesquisar rádio ou música sem copyright...',
                  filled: true,
                  fillColor: const Color(0xFF0A1535),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF182A5A)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _isSearchingOnline ? null : _searchOnlineNoCopyright,
              icon: _isSearchingOnline
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.cloud_download_rounded, size: 16),
              label:
                  const Text('Pesquisar', style: TextStyle(fontSize: 11.5)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...stations.map((st) {
          final realIdx = allStations.indexOf(st);
          final url = st['url'] ?? '';
          final localPath = st['localPath'] ?? '';
          final isOffline =
              localPath.isNotEmpty && File(localPath).existsSync();
          final isSafe = (st['safeForLive'] ?? 'true') == 'true';
          final isYt = (st['ytSource'] ?? '').isNotEmpty;
          final isDownloadingThis = _downloadingUrl == url;
          final active =
              (MusicDeckController.currentIndex % allStations.length) ==
                      realIdx &&
                  MusicDeckController.isPlayingNotifier.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: active
                  ? const Color(0xFF102559)
                  : const Color(0xFF0A1535),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: active
                    ? const Color(0xFF10B981)
                    : const Color(0xFF182A5A),
              ),
            ),
            child: ListTile(
              leading: Icon(
                active
                    ? Icons.graphic_eq_rounded
                    : (isSafe
                        ? Icons.music_note_rounded
                        : Icons.radio_rounded),
                color: active
                    ? const Color(0xFF10B981)
                    : (isSafe ? const Color(0xFF38BDF8) : Colors.amberAccent),
              ),
              title: Text(st['title'] ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13)),
              subtitle: Row(
                children: [
                  Container(
                    margin: const EdgeInsets.only(right: 6, top: 2),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: (isSafe
                              ? const Color(0xFF10B981)
                              : Colors.amberAccent)
                          .withOpacity(0.16),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      isOffline
                          ? 'OFFLINE'
                          : (isSafe ? 'STREAM-SAFE' : 'RÁDIO · DMCA'),
                      style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          color: isSafe
                              ? const Color(0xFF10B981)
                              : Colors.amberAccent),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      st['genre'] ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11, color: Colors.white60),
                    ),
                  ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isOffline &&
                      !isYt &&
                      st['category'] == 'Pesquisa Online (Sem Copyright)')
                    IconButton(
                      tooltip: 'Baixar Offline na App',
                      icon: isDownloadingThis
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_for_offline_outlined,
                              color: Color(0xFF38BDF8), size: 22),
                      onPressed: isDownloadingThis
                          ? null
                          : () async {
                              setState(() => _downloadingUrl = url);
                              final savedPath =
                                  await MusicDeckController.downloadTrackOffline(
                                      st['title'] ?? 'Faixa', url);
                              if (!mounted) return;
                              setState(() {
                                _downloadingUrl = null;
                                if (savedPath != null) {
                                  st['localPath'] = savedPath;
                                }
                              });
                              await MusicDeckController.saveCustomRadios();
                            },
                    ),
                  IconButton(
                    icon: Icon(
                        active
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_filled,
                        color: const Color(0xFF10B981),
                        size: 26),
                    onPressed: () async {
                      if (active) {
                        await MusicDeckController.togglePlayPause();
                        if (mounted) setState(() {});
                        return;
                      }
                      await _playStationSafe(realIdx);
                    },
                  ),
                  if (isYt || isOffline)
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.redAccent, size: 19),
                      onPressed: () async {
                        setState(() => MusicDeckController.radioStations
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
