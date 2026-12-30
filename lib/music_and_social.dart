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
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'account_security.dart';

class MusicDeckController {
  static AudioPlayer? sharedPlayer;
  static final ValueNotifier<bool> isPlayingNotifier =
      ValueNotifier<bool>(false);
  static final ValueNotifier<bool> isPausedNotifier =
      ValueNotifier<bool>(false);
  static final ValueNotifier<String> currentTitleNotifier =
      ValueNotifier<String>('Nightride FM · Condução Noturna & Synthwave 24/7');
  static int currentIndex = 0;
  static bool dmcaWarnedThisSession = false;

  static String resolveStreamId(String id) {
    switch (id) {
      case 'nightride_main':
        return 'https://${['stream.', 'nightride.', 'fm'].join()}/nightride.mp3';
      case 'nightride_chillsynth':
        return 'https://${['stream.', 'nightride.', 'fm'].join()}/chillsynth.mp3';
      case 'nightride_datawave':
        return 'https://${['stream.', 'nightride.', 'fm'].join()}/datawave.mp3';
      case 'nightride_ebsm':
        return 'https://${['stream.', 'nightride.', 'fm'].join()}/ebsm.mp3';
      case 'lofi_girl':
        return 'https://${['play.', 'streamafrica.', 'net'].join()}/lofiradio';
      case 'somafm_groovesalad':
        return 'https://${['ice1.', 'somafm.', 'com'].join()}/groovesalad-128-mp3';
      case 'somafm_defcon':
        return 'https://${['ice1.', 'somafm.', 'com'].join()}/defcon-128-mp3';
      case 'somafm_christmas':
        return 'https://${['ice1.', 'somafm.', 'com'].join()}/christmas-128-mp3';
      case 'somafm_jollysoul':
        return 'https://${['ice1.', 'somafm.', 'com'].join()}/jollysoul-128-mp3';
      case 'somafm_lush':
        return 'https://${['ice1.', 'somafm.', 'com'].join()}/lush-128-mp3';
      case 'somafm_goa':
        return 'https://${['ice1.', 'somafm.', 'com'].join()}/suburbsofgoa-128-mp3';
      case 'somafm_dronezone':
        return 'https://${['ice1.', 'somafm.', 'com'].join()}/dronezone-128-mp3';
      case 'nature_rain_thunder':
        return 'https://archive.org';
      case 'nature_forest_rain':
        return 'https://archive.org';
      case 'nature_fireplace':
        return 'https://archive.org';
      case 'piano_christmas_real':
        return 'https://archive.org';
      case 'piano_romantic_real':
        return 'https://archive.org';
      case 'radio_pt_comercial':
        return 'https://${['stream-icy.', 'bauermedia.', 'pt'].join()}/comercial.mp3';
      case 'radio_pt_rfm':
        return 'https://${['25633.', 'live.', 'streamtheworld.', 'com'].join()}/RFMAAC.aac';
      case 'radio_pt_megahits':
        return 'https://${['25683.', 'live.', 'streamtheworld.', 'com'].join()}/MEGA_HITSAAC.aac';
      case 'radio_pt_cidade':
        return 'https://${['stream-icy.', 'bauermedia.', 'pt'].join()}/cidade.mp3';
      case 'radio_fr_nrj':
        return 'https://${['scdn.', 'nrjaudio.', 'fm'].join()}/adwz2/fr/30001/mp3_128.mp3';
      case 'radio_fr_skyrock':
        return 'https://${['icecast.', 'skyrock.', 'net'].join()}/s/natio_mp3_128k';
      case 'radio_fr_fun':
        return 'https://${['streamer-01.', 'rtl.', 'fr'].join()}/fun-1-44-128';
      case 'radio_es_los40':
        return 'https://${['25693.', 'live.', 'streamtheworld.', 'com'].join()}/LOS40AAC.aac';
      case 'radio_es_europafm':
        return 'https://${['livefastly-webs.', 'ondacero.', 'es'].join()}/europafm-pull/audio/master.m3u8';
      default:
        return '';
    }
  }

  static final List<Map<String, String>> radioStations = <Map<String, String>>[
    {
      'title': 'Nightride FM · Condução Noturna & Synthwave 24/7',
      'category': 'Condução Noturna & Chill Real',
      'genre': 'Synthwave & Outrun · Qualidade Estúdio · Stream-Safe',
      'safeForLive': 'true',
      'url': resolveStreamId('nightride_main'),
    },
    {
      'title': 'Chillsynth FM · Estradas à Noite & Foco',
      'category': 'Condução Noturna & Chill Real',
      'genre': 'Ambient Chillwave · Sem Copyright',
      'safeForLive': 'true',
      'url': resolveStreamId('nightride_chillsynth'),
    },
    {
      'title': 'Lofi Girl · Beats Noturnos & Estúdio 24/7',
      'category': 'Condução Noturna & Chill Real',
      'genre': 'Lo-Fi Hip Hop Real · Stream-Safe',
      'safeForLive': 'true',
      'url': resolveStreamId('lofi_girl'),
    },
    {
      'title': 'SomaFM Groove Salad · Chillout & Lounge',
      'category': 'Condução Noturna & Chill Real',
      'genre': 'Downtempo & Ambient · Stream-Safe',
      'safeForLive': 'true',
      'url': resolveStreamId('somafm_groovesalad'),
    },
    {
      'title': 'Datawave FM · Electronic & Cyberpunk Gaming',
      'category': 'Gaming & DJs (Energia Sem Copyright)',
      'genre': 'Electronic & Darksynth · Stream-Safe',
      'safeForLive': 'true',
      'url': resolveStreamId('nightride_datawave'),
    },
    {
      'title': 'SomaFM DEF CON · Tech & Electronic Mix',
      'category': 'Gaming & DJs (Energia Sem Copyright)',
      'genre': 'Electronic & Bass · Stream-Safe',
      'safeForLive': 'true',
      'url': resolveStreamId('somafm_defcon'),
    },
    {
      'title': 'Chuva Forte & Trovoada Distante (Gravação Real Stereo)',
      'category': 'Chuva, Trovoada & Natureza Real',
      'genre': 'Som Real de Tempestade · Loop Contínuo',
      'safeForLive': 'true',
      'url': resolveStreamId('nature_rain_thunder'),
    },
    {
      'title': 'Chuva Suave na Floresta & Vento Noturno (Real)',
      'category': 'Chuva, Trovoada & Natureza Real',
      'genre': 'Gravação de Campo Stereo · Ambiente Tranquilo',
      'safeForLive': 'true',
      'url': resolveStreamId('nature_forest_rain'),
    },
    {
      'title': 'Lareira a Crepitar & Noite Calma (Áudio Real)',
      'category': 'Chuva, Trovoada & Natureza Real',
      'genre': 'Fogueira Real · Ideal para Just Chatting',
      'safeForLive': 'true',
      'url': resolveStreamId('nature_fireplace'),
    },
    {
      'title': 'SomaFM Christmas Lounge · Natal Chill & Acústico',
      'category': 'Natal & Época Festiva (Acústico & Melancólico)',
      'genre': 'Clássicos de Natal Suaves · 24/7',
      'safeForLive': 'true',
      'url': resolveStreamId('somafm_christmas'),
    },
    {
      'title': 'Piano de Natal Melancólico & Inverno (Instrumental Real)',
      'category': 'Natal & Época Festiva (Acústico & Melancólico)',
      'genre': 'Piano Acústico · Sem Copyright',
      'safeForLive': 'true',
      'url': resolveStreamId('piano_christmas_real'),
    },
    {
      'title': 'SomaFM Lush · Vozes Suaves & Ambiente Romântico',
      'category': 'Dia dos Namorados & Piano Romântico',
      'genre': 'Chill & Melancólico · Estúdio',
      'safeForLive': 'true',
      'url': resolveStreamId('somafm_lush'),
    },
    {
      'title': 'Verão · SomaFM Suburbs of Goa & Sunset Vibes',
      'category': 'Verão & Inverno (Estações)',
      'genre': 'Sunset & Praia · Chill',
      'safeForLive': 'true',
      'url': resolveStreamId('somafm_goa'),
    },
    {
      'title': 'Inverno · SomaFM Drone Zone (Frio & Atmosférico)',
      'category': 'Verão & Inverno (Estações)',
      'genre': 'Ambient Profundo · Noites de Inverno',
      'safeForLive': 'true',
      'url': resolveStreamId('somafm_dronezone'),
    },
    {
      'title': 'Rádio Comercial (Portugal)',
      'category': 'Rádios Ao Vivo (Portugal, França & Espanha)',
      'genre': 'Portugal · Emissão Direta',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_pt_comercial'),
    },
    {
      'title': 'RFM (Portugal)',
      'category': 'Rádios Ao Vivo (Portugal, França & Espanha)',
      'genre': 'Portugal · Emissão Direta',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_pt_rfm'),
    },
    {
      'title': 'Mega Hits (Portugal)',
      'category': 'Rádios Ao Vivo (Portugal, França & Espanha)',
      'genre': 'Portugal · Emissão Direta',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_pt_megahits'),
    },
    {
      'title': 'NRJ France (França)',
      'category': 'Rádios Ao Vivo (Portugal, França & Espanha)',
      'genre': 'França · Hits & Dance',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_fr_nrj'),
    },
    {
      'title': 'Skyrock FM (França)',
      'category': 'Rádios Ao Vivo (Portugal, França & Espanha)',
      'genre': 'França · Urban & Hip-Hop',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_fr_skyrock'),
    },
    {
      'title': 'LOS40 España (Espanha)',
      'category': 'Rádios Ao Vivo (Portugal, França & Espanha)',
      'genre': 'Espanha · Emissão Direta',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_es_los40'),
    },
  ];

  static Future<void> syncRemotePlaylistsJson() async {
    try {
      final ghHost = ['raw.', 'githubusercontent.', 'com'].join();
      final uri = Uri.https(
        ghHost,
        '/HELL-CREATOR-OS/HELL-CREATOR-OS/main/playlists_music.json',
        {'t': '${DateTime.now().millisecondsSinceEpoch}'},
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final folders = (decoded['folders'] as List?) ?? [];
        for (final folder in folders) {
          final folderName = (folder['name'] ?? 'Playlist Oficial').toString();
          final safe = (folder['safeForLive'] ?? true).toString();
          final tracks = (folder['tracks'] as List?) ?? [];
          for (final tr in tracks) {
            final title = (tr['title'] ?? '').toString();
            final subtitle = (tr['subtitle'] ?? folderName).toString();
            final streamId = (tr['streamId'] ?? '').toString();
            final directUrl = (tr['directUrl'] ?? tr['url'] ?? '').toString();
            final ytUrl = (tr['youtubeUrl'] ?? '').toString();
            final resolved =
                streamId.isNotEmpty ? resolveStreamId(streamId) : directUrl;
            if (title.isNotEmpty &&
                (resolved.isNotEmpty || ytUrl.isNotEmpty) &&
                !radioStations.any((r) => r['title'] == title)) {
              radioStations.add({
                'title': title,
                'category': folderName,
                'genre': subtitle,
                'safeForLive': safe,
                'url': resolved.isNotEmpty ? resolved : ytUrl,
                'ytSource': ytUrl,
              });
            }
          }
        }
      }
    } catch (_) {}
  }

  static Future<String?> resolveYoutubeDirectAudioNative(
      String youtubeUrl) async {
    YoutubeExplode? yt;
    try {
      yt = YoutubeExplode();
      final video = await yt.videos.get(youtubeUrl.trim());
      final manifest =
          await yt.videos.streamsClient.getManifest(video.id);
      final audioStreams = manifest.audioOnly.toList()
        ..sort((a, b) => b.bitrate.compareTo(a.bitrate));
      if (audioStreams.isNotEmpty) {
        final bestUrl = audioStreams.first.url.toString();
        yt.close();
        return bestUrl;
      }
    } catch (_) {}
    try {
      yt?.close();
    } catch (_) {}
    return null;
  }

  static Future<void> loadCustomRadios() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('hell_custom_radios_v3');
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
            'category': (item['category'] ?? 'Minhas Playlists & Links').toString(),
            'genre': (item['genre'] ?? 'Guardado Permanentemente').toString(),
            'safeForLive': (item['safeForLive'] ?? 'true').toString(),
            'url': url,
            'localPath': (item['localPath'] ?? '').toString(),
            'ytSource': (item['ytSource'] ?? '').toString(),
            'isUserCustom': 'true',
          });
        }
      }
    }
  }

  static Future<void> saveCustomRadios() async {
    final prefs = await SharedPreferences.getInstance();
    final customOnly = radioStations
        .where((r) =>
            r['isUserCustom'] == 'true' ||
            (r['ytSource'] ?? '').isNotEmpty ||
            (r['localPath'] ?? '').isNotEmpty)
        .toList();
    await prefs.setString('hell_custom_radios_v3', jsonEncode(customOnly));
  }

  static Future<void> playIndex(int index) async {
    final player = sharedPlayer ?? AudioPlayer();
    sharedPlayer = player;
    if (radioStations.isEmpty) return;
    currentIndex = index % radioStations.length;
    final station = radioStations[currentIndex];
    final localPath = (station['localPath'] ?? '').toString();
    String url = station['url'] ?? '';
    final ytSource = (station['ytSource'] ?? '').toString();
    currentTitleNotifier.value = station['title'] ?? 'Áudio Estúdio';

    try {
      await player.stop();
      await player.setReleaseMode(ReleaseMode.loop);
      if (localPath.isNotEmpty && File(localPath).existsSync()) {
        await player.play(DeviceFileSource(localPath));
      } else {
        if (ytSource.isNotEmpty &&
            (url.contains('youtube.com') ||
                url.contains('youtu.be') ||
                url.isEmpty)) {
          final extracted = await resolveYoutubeDirectAudioNative(ytSource);
          if (extracted != null && extracted.isNotEmpty) {
            url = extracted;
            station['url'] = extracted;
          }
        }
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
  final TextEditingController _searchCtrl = TextEditingController();
  late final AnimationController _pauseBlinkCtrl;

  double _volume = 0.80;
  String _selectedCategory = 'Todas';
  bool _hideRadioDmcaWarning = false;

  static const List<String> _defaultFolders = <String>[
    'Todas',
    'Minhas Playlists & Links',
    'Condução Noturna & Chill Real',
    'Gaming & DJs (Energia Sem Copyright)',
    'Chuva, Trovoada & Natureza Real',
    'Natal & Época Festiva (Acústico & Melancólico)',
    'Dia dos Namorados & Piano Romântico',
    'Verão & Inverno (Estações)',
    'Rádios Ao Vivo (Portugal, França & Espanha)',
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
    Future.wait([
      MusicDeckController.loadCustomRadios(),
      MusicDeckController.syncRemotePlaylistsJson(),
    ]).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _pauseBlinkCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<String> get _availableFolders {
    final set = <String>{..._defaultFolders};
    for (final s in MusicDeckController.radioStations) {
      final cat = (s['category'] ?? '').trim();
      if (cat.isNotEmpty) set.add(cat);
    }
    return set.toList();
  }

  Future<bool> _confirmRadioDmcaIfNeeded(Map<String, String> station) async {
    final isSafe = (station['safeForLive'] ?? 'true') == 'true';
    if (isSafe ||
        _hideRadioDmcaWarning ||
        MusicDeckController.dmcaWarnedThisSession) {
      return true;
    }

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
              const Text(
                'As rádios comerciais transmitem música com direitos de autor (DMCA) que pode silenciar o VOD ou gerar avisos na Twitch/YouTube/TikTok.',
                style: TextStyle(fontSize: 12.5, color: Colors.white70),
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
              child: const Text('Continuar e Ouvir'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      MusicDeckController.dmcaWarnedThisSession = true;
      if (dontShowAgain) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('hell_hide_radio_dmca_warning', true);
        if (mounted) setState(() => _hideRadioDmcaWarning = true);
      }
      return true;
    }
    return false;
  }

  void _openAddOrRenameDialog({Map<String, String>? existingItem}) {
    final isEditing = existingItem != null;
    final nameCtrl = TextEditingController(
        text: isEditing ? (existingItem['title'] ?? '') : '');
    final urlCtrl = TextEditingController(
        text: isEditing
            ? ((existingItem['ytSource'] ?? '').isNotEmpty
                ? existingItem['ytSource']!
                : (existingItem['url'] ?? ''))
            : '');
    String folder = isEditing
        ? (existingItem['category'] ?? 'Minhas Playlists & Links')
        : 'Minhas Playlists & Links';
    bool isRadioDmca =
        isEditing ? (existingItem['safeForLive'] == 'false') : false;

    final folderOptions =
        _availableFolders.where((f) => f != 'Todas').toList();
    if (!folderOptions.contains(folder)) folderOptions.insert(0, folder);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0A1535),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditing
                      ? 'Editar Nome & Detalhes'
                      : 'Adicionar Música, Link YouTube ou Rádio',
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF38BDF8)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nome para identificar (Ex: Set DJ Noite 1h)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Link do YouTube, MP3 Direto ou Stream de Rádio',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: folder,
                  dropdownColor: const Color(0xFF0A1535),
                  decoration: const InputDecoration(
                    labelText: 'Guardar na Pasta',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: folderOptions
                      .map((f) => DropdownMenuItem(
                          value: f,
                          child: Text(f, style: const TextStyle(fontSize: 12))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDlg(() => folder = v);
                  },
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  activeColor: Colors.amberAccent,
                  title: const Text('É Rádio Comercial (Mostrar aviso DMCA)',
                      style: TextStyle(fontSize: 12)),
                  value: isRadioDmca,
                  onChanged: (v) => setDlg(() => isRadioDmca = v),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancelar'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.save_rounded, size: 17),
                      label: Text(isEditing ? 'Guardar Alteração' : 'Guardar na Lista'),
                      onPressed: () async {
                        final rawUrl = urlCtrl.text.trim();
                        final customName = nameCtrl.text.trim();
                        if (rawUrl.isEmpty) return;
                        final isYt = rawUrl.contains('youtube.com') ||
                            rawUrl.contains('youtu.be');
                        final finalTitle = customName.isNotEmpty
                            ? customName
                            : (isYt ? 'Mix YouTube Guardado' : 'Rádio / Áudio Guardado');

                        setState(() {
                          if (isEditing) {
                            existingItem['title'] = finalTitle;
                            existingItem['category'] = folder;
                            existingItem['safeForLive'] =
                                isRadioDmca ? 'false' : 'true';
                            if (isYt) {
                              existingItem['ytSource'] = rawUrl;
                              existingItem['url'] = rawUrl;
                            } else {
                              existingItem['url'] = rawUrl;
                              existingItem['ytSource'] = '';
                            }
                          } else {
                            MusicDeckController.radioStations.insert(0, {
                              'title': finalTitle,
                              'category': folder,
                              'genre': isYt
                                  ? 'YouTube Direto · Guardado'
                                  : 'Stream / Rádio · Guardado',
                              'safeForLive': isRadioDmca ? 'false' : 'true',
                              'url': rawUrl,
                              'ytSource': isYt ? rawUrl : '',
                              'isUserCustom': 'true',
                            });
                            _selectedCategory = folder;
                          }
                        });
                        await MusicDeckController.saveCustomRadios();
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _importLocalMp3() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'ogg', 'm4a'],
    );
    final path = res?.files.single.path;
    final name = res?.files.single.name ?? 'Música Local';
    if (path != null && path.isNotEmpty) {
      setState(() {
        MusicDeckController.radioStations.insert(0, {
          'title': name.replaceAll(
              RegExp(r'\.(mp3|wav|ogg|m4a)$', caseSensitive: false), ''),
          'category': 'Minhas Playlists & Links',
          'genre': 'Ficheiro Local · Offline',
          'safeForLive': 'true',
          'url': path,
          'localPath': path,
          'isUserCustom': 'true',
        });
        _selectedCategory = 'Minhas Playlists & Links';
      });
      await MusicDeckController.saveCustomRadios();
      await MusicDeckController.playIndex(0);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final allStations = MusicDeckController.radioStations;
    final q = _searchCtrl.text.trim().toLowerCase();
    final folders = _availableFolders;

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
                          'HELL ESTÚDIO SONORO & RÁDIOS LIVE',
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
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E78FF),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                onPressed: () => _openAddOrRenameDialog(),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: const Text('+ Link YouTube / Rádio',
                    style:
                        TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              ),
              onPressed: _importLocalMp3,
              icon: const Icon(Icons.upload_file_rounded, size: 17),
              label: const Text('MP3 Local',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFF0A1535),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF182A5A)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: folders.contains(_selectedCategory)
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
              items: folders
                  .map((cat) => DropdownMenuItem<String>(
                        value: cat,
                        child: Text('Pasta: $cat'),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedCategory = v);
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _searchCtrl,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 12.5),
          decoration: InputDecoration(
            prefixIcon:
                const Icon(Icons.search_rounded, color: Color(0xFF38BDF8)),
            hintText: 'Filtrar rádio, chuva, natal ou música...',
            filled: true,
            fillColor: const Color(0xFF0A1535),
            isDense: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF182A5A)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...stations.map((st) {
          final realIdx = allStations.indexOf(st);
          final localPath = st['localPath'] ?? '';
          final isOffline =
              localPath.isNotEmpty && File(localPath).existsSync();
          final isSafe = (st['safeForLive'] ?? 'true') == 'true';
          final isYt = (st['ytSource'] ?? '').isNotEmpty;
          final isCustom = st['isUserCustom'] == 'true' || isYt || isOffline;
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
                          : (isYt
                              ? 'YOUTUBE'
                              : (isSafe ? 'STREAM-SAFE' : 'RÁDIO · DMCA')),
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
                      final allowed = await _confirmRadioDmcaIfNeeded(st);
                      if (!allowed) return;
                      await MusicDeckController.playIndex(realIdx);
                      if (mounted) setState(() {});
                    },
                  ),
                  if (isCustom) ...[
                    IconButton(
                      tooltip: 'Renomear / Editar',
                      icon: const Icon(Icons.edit_rounded,
                          color: Color(0xFF38BDF8), size: 19),
                      onPressed: () => _openAddOrRenameDialog(existingItem: st),
                    ),
                    IconButton(
                      tooltip: 'Eliminar',
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Colors.redAccent, size: 19),
                      onPressed: () async {
                        setState(() => MusicDeckController.radioStations
                            .removeAt(realIdx));
                        await MusicDeckController.saveCustomRadios();
                      },
                    ),
                  ],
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
