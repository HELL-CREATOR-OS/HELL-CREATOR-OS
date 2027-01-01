import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'account_security.dart';

class MusicDeckController {
  static AudioPlayer? sharedPlayer;
  static final ValueNotifier<bool> isPlayingNotifier =
      ValueNotifier<bool>(false);
  static final ValueNotifier<bool> isPausedNotifier =
      ValueNotifier<bool>(false);
  static final ValueNotifier<bool> shuffleNotifier =
      ValueNotifier<bool>(false);
  static final ValueNotifier<bool> repeatListNotifier =
      ValueNotifier<bool>(true);
  static final ValueNotifier<String> currentTitleNotifier =
      ValueNotifier<String>('Nightride FM · Condução Noturna & Synthwave 24/7');
  static final ValueNotifier<String> nowPlayingMetaNotifier =
      ValueNotifier<String>('');
  static final ValueNotifier<Duration> positionNotifier =
      ValueNotifier<Duration>(Duration.zero);
  static final ValueNotifier<Duration> durationNotifier =
      ValueNotifier<Duration>(Duration.zero);

  static final Set<String> selectedTrackKeys = <String>{};
  static List<int> activeQueueIndices = <int>[];
  static int currentIndex = 0;
  static bool dmcaWarnedThisSession = false;
  static Timer? _icyPollTimer;
  static StreamSubscription<Duration>? _posSub;
  static StreamSubscription<Duration>? _durSub;
  static StreamSubscription<void>? _completeSub;

  static String trackKey(Map<String, String> st) =>
      '${st['title'] ?? ''}||${st['url'] ?? ''}';

  static bool isLiveRadioStation(Map<String, String> st) {
    final local = (st['localPath'] ?? '').isNotEmpty;
    final yt = (st['ytSource'] ?? '').isNotEmpty;
    if (local || yt) return false;
    final url = (st['url'] ?? '').toLowerCase();
    return !url.contains('archive.org');
  }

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
      'genre': 'Synthwave & Outrun · Stream-Safe',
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
      'title': 'Chuva Forte & Trovoada Distante (Gravação Real)',
      'category': 'Chuva, Trovoada & Natureza Real',
      'genre': 'Som Real de Tempestade · Loop Contínuo',
      'safeForLive': 'true',
      'url': resolveStreamId('nature_rain_thunder'),
    },
    {
      'title': 'Chuva Suave na Floresta & Vento Noturno',
      'category': 'Chuva, Trovoada & Natureza Real',
      'genre': 'Gravação de Campo Stereo',
      'safeForLive': 'true',
      'url': resolveStreamId('nature_forest_rain'),
    },
    {
      'title': 'Lareira a Crepitar & Noite Calma',
      'category': 'Chuva, Trovoada & Natureza Real',
      'genre': 'Fogueira Real · Just Chatting',
      'safeForLive': 'true',
      'url': resolveStreamId('nature_fireplace'),
    },
    {
      'title': 'SomaFM Christmas Lounge · Natal Chill',
      'category': 'Natal & Época Festiva',
      'genre': 'Clássicos de Natal Suaves · 24/7',
      'safeForLive': 'true',
      'url': resolveStreamId('somafm_christmas'),
    },
    {
      'title': 'Piano de Natal Melancólico & Inverno',
      'category': 'Natal & Época Festiva',
      'genre': 'Piano Acústico · Sem Copyright',
      'safeForLive': 'true',
      'url': resolveStreamId('piano_christmas_real'),
    },
    {
      'title': 'SomaFM Lush · Vozes Suaves & Romântico',
      'category': 'Dia dos Namorados & Piano Romântico',
      'genre': 'Chill & Melancólico · Estúdio',
      'safeForLive': 'true',
      'url': resolveStreamId('somafm_lush'),
    },
    {
      'title': 'Verão · SomaFM Suburbs of Goa',
      'category': 'Verão & Inverno (Estações)',
      'genre': 'Sunset & Praia · Chill',
      'safeForLive': 'true',
      'url': resolveStreamId('somafm_goa'),
    },
    {
      'title': 'Inverno · SomaFM Drone Zone',
      'category': 'Verão & Inverno (Estações)',
      'genre': 'Ambient Profundo · Noites de Inverno',
      'safeForLive': 'true',
      'url': resolveStreamId('somafm_dronezone'),
    },
    {
      'title': 'Rádio Comercial (Portugal)',
      'category': 'Rádios Ao Vivo (PT / FR / ES / Mundo)',
      'genre': 'Portugal · Emissão Direta',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_pt_comercial'),
    },
    {
      'title': 'RFM (Portugal)',
      'category': 'Rádios Ao Vivo (PT / FR / ES / Mundo)',
      'genre': 'Portugal · Emissão Direta',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_pt_rfm'),
    },
    {
      'title': 'Mega Hits (Portugal)',
      'category': 'Rádios Ao Vivo (PT / FR / ES / Mundo)',
      'genre': 'Portugal · Emissão Direta',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_pt_megahits'),
    },
    {
      'title': 'Cidade FM (Portugal)',
      'category': 'Rádios Ao Vivo (PT / FR / ES / Mundo)',
      'genre': 'Portugal · Emissão Direta',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_pt_cidade'),
    },
        {
      'title': 'NRJ France (França)',
      'category': 'Rádios Ao Vivo (PT / FR / ES / Mundo)',
      'genre': 'França · Hits & Dance',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_fr_nrj'),
    },
    {
      'title': 'Skyrock FM (França)',
      'category': 'Rádios Ao Vivo (PT / FR / ES / Mundo)',
      'genre': 'França · Urban & Hip-Hop',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_fr_skyrock'),
    },
    {
      'title': 'LOS40 España (Espanha)',
      'category': 'Rádios Ao Vivo (PT / FR / ES / Mundo)',
      'genre': 'Espanha · Emissão Direta',
      'safeForLive': 'false',
      'url': resolveStreamId('radio_es_los40'),
    },
  ];

  static void attachPlayerListeners(AudioPlayer player) {
    sharedPlayer = player;
    _posSub?.cancel();
    _durSub?.cancel();
    _completeSub?.cancel();
    _posSub = player.onPositionChanged.listen((pos) {
      positionNotifier.value = pos;
    });
    _durSub = player.onDurationChanged.listen((dur) {
      durationNotifier.value = dur;
    });
    _completeSub = player.onPlayerComplete.listen((_) async {
      await handleTrackEnded();
    });
  }

  static List<int> _effectivePlayableIndices() {
    if (selectedTrackKeys.isNotEmpty) {
      final chosen = <int>[];
      for (int i = 0; i < radioStations.length; i++) {
        if (selectedTrackKeys.contains(trackKey(radioStations[i]))) {
          chosen.add(i);
        }
      }
      if (chosen.isNotEmpty) return chosen;
    }
    if (activeQueueIndices.isNotEmpty) {
      return activeQueueIndices
          .where((i) => i >= 0 && i < radioStations.length)
          .toList();
    }
    return List<int>.generate(radioStations.length, (i) => i);
  }

  static Future<void> handleTrackEnded() async {
    final pool = _effectivePlayableIndices();
    if (pool.isEmpty) {
      isPlayingNotifier.value = false;
      isPausedNotifier.value = false;
      return;
    }
    if (shuffleNotifier.value) {
      final rng = Random();
      final nextIdx = pool[rng.nextInt(pool.length)];
      await playIndex(nextIdx);
      return;
    }
    final posInPool = pool.indexOf(currentIndex);
    if (posInPool >= 0 && posInPool + 1 < pool.length) {
      await playIndex(pool[posInPool + 1]);
    } else if (repeatListNotifier.value) {
      await playIndex(pool.first);
    } else {
      isPlayingNotifier.value = false;
      isPausedNotifier.value = false;
      positionNotifier.value = Duration.zero;
    }
  }

  static Future<void> fetchIcyNowPlaying(String streamUrl) async {
    if (!streamUrl.startsWith('http')) {
      nowPlayingMetaNotifier.value = '';
      return;
    }
    final client = http.Client();
    try {
      final req = http.Request('GET', Uri.parse(streamUrl));
      req.headers['Icy-MetaData'] = '1';
      req.headers['User-Agent'] = 'HellCreatorOS/2.0';
      final streamed =
          await client.send(req).timeout(const Duration(seconds: 5));
      final metaint =
          int.tryParse(streamed.headers['icy-metaint'] ?? '') ?? 0;
      if (metaint <= 0) {
        client.close();
        return;
      }
      final bytes = <int>[];
      await for (final chunk in streamed.stream) {
        bytes.addAll(chunk);
        if (bytes.length >= metaint + 512) break;
      }
      client.close();
      if (bytes.length > metaint) {
        final metaLen = bytes[metaint] * 16;
        if (metaLen > 0 && bytes.length >= metaint + 1 + metaLen) {
          final metaStr = utf8.decode(
              bytes.sublist(metaint + 1, metaint + 1 + metaLen),
              allowMalformed: true);
          final match = RegExp(r"StreamTitle='([^']*)';").firstMatch(metaStr);
          final song = (match?.group(1) ?? '').trim();
          if (song.isNotEmpty) {
            nowPlayingMetaNotifier.value = song;
          }
        }
      }
    } catch (_) {
      try {
        client.close();
      } catch (_) {}
    }
  }

  static void _startIcyMonitor(String streamUrl, bool isRadio) {
    _icyPollTimer?.cancel();
    nowPlayingMetaNotifier.value = '';
    if (!isRadio) return;
    fetchIcyNowPlaying(streamUrl);
    _icyPollTimer = Timer.periodic(const Duration(seconds: 18), (_) {
      if (isPlayingNotifier.value) {
        fetchIcyNowPlaying(streamUrl);
      }
    });
  }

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

class MusicBackgroundScreen extends StatefulWidget {
  final AudioPlayer bgPlayer;
  const MusicBackgroundScreen({super.key, required this.bgPlayer});

  @override
  State<MusicBackgroundScreen> createState() => _MusicBackgroundScreenState();
}
  static Future<void> playIndex(int index) async {
    final player = sharedPlayer ?? AudioPlayer();
    attachPlayerListeners(player);
    if (radioStations.isEmpty) return;
    currentIndex = index % radioStations.length;
    final station = radioStations[currentIndex];
    final localPath = (station['localPath'] ?? '').toString();
    String url = station['url'] ?? '';
    final ytSource = (station['ytSource'] ?? '').toString();
    final isRadio = isLiveRadioStation(station);
    currentTitleNotifier.value = station['title'] ?? 'Áudio Estúdio';
    positionNotifier.value = Duration.zero;
    durationNotifier.value = Duration.zero;

    try {
      await player.stop();
      await player.setReleaseMode(
          isRadio ? ReleaseMode.loop : ReleaseMode.release);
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
      _startIcyMonitor(url, isRadio);
    } catch (_) {
      isPlayingNotifier.value = false;
      isPausedNotifier.value = false;
    }
  }

  static Future<void> togglePlayPause() async {
    final player = sharedPlayer ?? AudioPlayer();
    attachPlayerListeners(player);
    if (radioStations.isEmpty) return;
    if (isPlayingNotifier.value) {
      await player.pause();
      isPlayingNotifier.value = false;
      isPausedNotifier.value = true;
    } else if (isPausedNotifier.value) {
      final currentSt = radioStations[currentIndex % radioStations.length];
      if (isLiveRadioStation(currentSt)) {
        await playIndex(currentIndex);
      } else {
        await player.resume();
        isPlayingNotifier.value = true;
        isPausedNotifier.value = false;
      }
    } else {
      final pool = _effectivePlayableIndices();
      await playIndex(pool.isNotEmpty ? pool.first : currentIndex);
    }
  }

  static Future<void> stopImmediately() async {
    _icyPollTimer?.cancel();
    try {
      await sharedPlayer?.stop();
    } catch (_) {}
    isPlayingNotifier.value = false;
    isPausedNotifier.value = false;
    positionNotifier.value = Duration.zero;
  }

  static Future<void> nextTrack() async {
    final pool = _effectivePlayableIndices();
    if (pool.isEmpty) return;
    if (shuffleNotifier.value) {
      final rng = Random();
      await playIndex(pool[rng.nextInt(pool.length)]);
      return;
    }
    final pos = pool.indexOf(currentIndex);
    final nextPos = (pos < 0) ? 0 : (pos + 1) % pool.length;
    await playIndex(pool[nextPos]);
  }

  static Future<void> previousTrack() async {
    final pool = _effectivePlayableIndices();
    if (pool.isEmpty) return;
    final pos = pool.indexOf(currentIndex);
    final prevPos =
        (pos <= 0) ? (pool.length - 1) : (pos - 1) % pool.length;
    await playIndex(pool[prevPos]);
  }
}

class FloatingMusicEdgeHandle extends StatefulWidget {
  final VoidCallback onOpenMusicScreen;
  static final ValueNotifier<bool> visibleNotifier = ValueNotifier<bool>(true);
  const FloatingMusicEdgeHandle({super.key, required this.onOpenMusicScreen});

  @override
  State<FloatingMusicEdgeHandle> createState() =>
      _FloatingMusicEdgeHandleState();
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
    final double clampedY =
        _topY.clamp(24.0, (size.height - 54.0).clamp(24.0, size.height));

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
                    _topY = (_topY + details.delta.dy).clamp(
                        24.0, (size.height - 54.0).clamp(24.0, size.height));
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
                    padding: EdgeInsets.symmetric(
                        horizontal: _expanded ? 6 : 2,
                        vertical: _expanded ? 5 : 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B1433)
                          .withOpacity(_expanded ? 0.96 : 0.65),
                      borderRadius: _expanded
                          ? BorderRadius.circular(16)
                          : (_onRightEdge
                              ? const BorderRadius.horizontal(
                                  left: Radius.circular(10))
                              : const BorderRadius.horizontal(
                                  right: Radius.circular(10))),
                      border: Border.all(
                        color: const Color(0xFF38BDF8)
                            .withOpacity(_expanded ? 0.9 : 0.45),
                        width: 1.0,
                      ),
                    ),
                    child: _expanded
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: Icon(
                                  _onRightEdge
                                      ? Icons.chevron_right_rounded
                                      : Icons.chevron_left_rounded,
                                  color: Colors.white70,
                                  size: 18,
                                ),
                                onPressed: () =>
                                    setState(() => _expanded = false),
                              ),
                              IconButton(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                constraints: const BoxConstraints(),
                                tooltip: 'Anterior',
                                icon: const Icon(Icons.skip_previous_rounded,
                                    color: Color(0xFF38BDF8), size: 20),
                                onPressed: () async {
                                  await MusicDeckController.previousTrack();
                                  setState(() {});
                                },
                              ),
                              IconButton(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                constraints: const BoxConstraints(),
                                icon: Icon(
                                  isPlaying
                                      ? Icons.pause_circle_filled
                                      : Icons.play_circle_filled,
                                  color: Colors.amberAccent,
                                  size: 22,
                                ),
                                onPressed: () =>
                                    MusicDeckController.togglePlayPause(),
                              ),
                              IconButton(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                constraints: const BoxConstraints(),
                                tooltip: 'Seguinte',
                                icon: const Icon(Icons.skip_next_rounded,
                                    color: Color(0xFF38BDF8), size: 20),
                                onPressed: () async {
                                  await MusicDeckController.nextTrack();
                                  setState(() {});
                                },
                              ),
                              IconButton(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                constraints: const BoxConstraints(),
                                tooltip: 'Baixar Volume',
                                icon: const Icon(Icons.volume_down_rounded,
                                    color: Colors.white70, size: 18),
                                onPressed: () => _changeVolume(-0.12),
                              ),
                              IconButton(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                constraints: const BoxConstraints(),
                                tooltip: 'Aumentar Volume',
                                icon: const Icon(Icons.volume_up_rounded,
                                    color: Colors.white, size: 18),
                                onPressed: () => _changeVolume(0.12),
                              ),
                            ],
                          )
                        : InkWell(
                            onTap: () => setState(() => _expanded = true),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                  vertical: 6, horizontal: 1),
                              child: Icon(Icons.music_note_rounded,
                                  color: Color(0xFF38BDF8), size: 13),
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
  late final AnimationController _waveCtrl;

  double _volume = 0.80;
  String? _openedFolder;
  bool _hideRadioDmcaWarning = false;
  List<String> _customFolders = <String>[];

  static const List<String> _baseFolders = <String>[
    'Minhas Playlists & Links',
    'Condução Noturna & Chill Real',
    'Gaming & DJs (Energia Sem Copyright)',
    'Chuva, Trovoada & Natureza Real',
    'Natal & Época Festiva',
    'Dia dos Namorados & Piano Romântico',
    'Verão & Inverno (Estações)',
    'Rádios Ao Vivo (PT / FR / ES / Mundo)',
  ];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    MusicDeckController.attachPlayerListeners(widget.bgPlayer);
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) {
        setState(() {
          _hideRadioDmcaWarning =
              prefs.getBool('hell_hide_radio_dmca_warning') ?? false;
          _customFolders =
              prefs.getStringList('hell_custom_music_folders') ?? <String>[];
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
    _waveCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<String> get _allFolders {
    final set = <String>{..._baseFolders, ..._customFolders};
    for (final s in MusicDeckController.radioStations) {
      final cat = (s['category'] ?? '').trim();
      if (cat.isNotEmpty) set.add(cat);
    }
    return set.toList();
  }

  String _formatDuration(Duration d) {
    final totalSecs = d.inSeconds;
    final mins = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _createNewFolderDialog() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A1535),
        title: const Text('Criar Nova Pasta / Playlist',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nome da Pasta (Ex: Intro Live, Rock, Lo-Fi)',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Criar Pasta'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        if (!_customFolders.contains(name)) _customFolders.add(name);
        _openedFolder = name;
      });
      await prefs.setStringList('hell_custom_music_folders', _customFolders);
    }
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
                  'Responsabilidade de Direitos de Autor',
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
                'Cada criador é responsável por transmitir rádios comerciais ou faixas protegidas durante a live e pelas respetivas consequências de direitos de autor (DMCA).',
                style: TextStyle(fontSize: 12.5, color: Colors.white70),
              ),
              const SizedBox(height: 10),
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
              child: const Text('Aceito e Ouvir'),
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
        : (_openedFolder ?? 'Minhas Playlists & Links');
    bool acceptedTerms = isEditing;

    final folderOptions = _allFolders;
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
                      ? 'Editar Nome & Pasta'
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
                    labelText: 'Nome da Música / Rádio',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Link YouTube, MP3 Direto ou Stream de Rádio',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: folder,
                  dropdownColor: const Color(0xFF0A1535),
                  decoration: const InputDecoration(
                    labelText: 'Pasta / Playlist',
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
                if (!isEditing) ...[
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeColor: const Color(0xFF10B981),
                    value: acceptedTerms,
                    title: const Text(
                      'Assumo total responsabilidade pelos direitos de autor dos links ou músicas adicionados por mim.',
                      style: TextStyle(fontSize: 11.5, color: Colors.white70),
                    ),
                    onChanged: (v) =>
                        setDlg(() => acceptedTerms = v ?? false),
                  ),
                ],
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
                      label: Text(isEditing ? 'Guardar' : 'Adicionar'),
                      onPressed: (!acceptedTerms)
                          ? null
                          : () async {
                              final rawUrl = urlCtrl.text.trim();
                              final customName = nameCtrl.text.trim();
                              if (rawUrl.isEmpty) return;
                              final isYt = rawUrl.contains('youtube.com') ||
                                  rawUrl.contains('youtu.be');
                              final finalTitle = customName.isNotEmpty
                                  ? customName
                                  : (isYt
                                      ? 'Mix YouTube Guardado'
                                      : 'Áudio / Rádio Guardada');

                              setState(() {
                                if (isEditing) {
                                  existingItem['title'] = finalTitle;
                                  existingItem['category'] = folder;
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
                                        ? 'YouTube Direto · Personalizado'
                                        : 'Link / Stream · Personalizado',
                                    'safeForLive': 'true',
                                    'url': rawUrl,
                                    'ytSource': isYt ? rawUrl : '',
                                    'isUserCustom': 'true',
                                  });
                                  _openedFolder = folder;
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

  Future<void> _openOnlineRadioDirectoryDialog() async {
    final queryCtrl = TextEditingController(text: 'Portugal');
    List<Map<String, String>> found = [];
    bool loading = false;

    Future<void> searchRadios(StateSetter setDlg) async {
      setDlg(() => loading = true);
      try {
        final host = ['de1.', 'api.', 'radio-browser.', 'info'].join();
        final uri = Uri.https(host, '/json/stations/search', {
          'name': queryCtrl.text.trim(),
          'limit': '25',
          'hidebroken': 'true',
          'order': 'votes',
          'reverse': 'true',
        });
        final res = await http.get(uri, headers: {
          'User-Agent': 'HellCreatorOS/2.0',
        }).timeout(const Duration(seconds: 7));
        if (res.statusCode == 200) {
          final list = jsonDecode(res.body) as List;
          found = list
              .map((e) => {
                    'title': (e['name'] ?? 'Rádio').toString().trim(),
                    'url': (e['url_resolved'] ?? e['url'] ?? '').toString(),
                    'country': (e['country'] ?? 'Online').toString(),
                    'tags': (e['tags'] ?? 'Ao Vivo').toString(),
                  })
              .where((m) => m['url']!.startsWith('http'))
              .toList();
        }
      } catch (_) {}
      setDlg(() => loading = false);
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0A1535),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => SizedBox(
          height: 490,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('🌐 Biblioteca Mundial de Rádios Online',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF38BDF8))),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: queryCtrl,
                        decoration: const InputDecoration(
                          hintText:
                              'Nome da rádio ou país (ex: RFM, Hits, Chill)...',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (_) => searchRadios(setDlg),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () => searchRadios(setDlg),
                      child: const Text('Pesquisar'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (loading)
                  const Expanded(
                      child: Center(child: CircularProgressIndicator()))
                else if (found.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Pesquisa qualquer rádio do mundo para ouvir e adicionar à tua pasta.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.white60),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: found.length,
                      itemBuilder: (_, idx) {
                        final r = found[idx];
                        return ListTile(
                          dense: true,
                          title: Text(r['title']!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text('${r['country']} · ${r['tags']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.white60)),
                          trailing: ElevatedButton.icon(
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: const Text('Adicionar'),
                            onPressed: () async {
                              final targetFolder = _openedFolder ??
                                  'Rádios Ao Vivo (PT / FR / ES / Mundo)';
                              setState(() {
                                MusicDeckController.radioStations.insert(0, {
                                  'title': r['title']!,
                                  'category': targetFolder,
                                  'genre': '${r['country']} · Rádio Online',
                                  'safeForLive': 'false',
                                  'url': r['url']!,
                                  'isUserCustom': 'true',
                                });
                                _openedFolder = targetFolder;
                              });
                              await MusicDeckController.saveCustomRadios();
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                          ),
                        );
                      },
                    ),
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
      final targetFolder = _openedFolder ?? 'Minhas Playlists & Links';
      setState(() {
        MusicDeckController.radioStations.insert(0, {
          'title': name.replaceAll(
              RegExp(r'\.(mp3|wav|ogg|m4a)$', caseSensitive: false), ''),
          'category': targetFolder,
          'genre': 'Ficheiro Local · Offline',
          'safeForLive': 'true',
          'url': path,
          'localPath': path,
          'isUserCustom': 'true',
        });
        _openedFolder = targetFolder;
      });
      await MusicDeckController.saveCustomRadios();
      await MusicDeckController.playIndex(0);
      if (mounted) setState(() {});
    }
  }

  Widget _buildAnimatedEqualizer(bool active) {
    return AnimatedBuilder(
      animation: _waveCtrl,
      builder: (_, __) {
        final v = _waveCtrl.value;
        final heights = active
            ? [
                6.0 + (v * 14.0),
                18.0 - (v * 12.0),
                8.0 + ((1.0 - v) * 14.0),
                16.0 - (v * 10.0),
              ]
            : [5.0, 5.0, 5.0, 5.0];
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: heights
              .map((h) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    width: 3.5,
                    height: h,
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFF10B981) : Colors.white24,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ))
              .toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final allStations = MusicDeckController.radioStations;
    final q = _searchCtrl.text.trim().toLowerCase();
    final folders = _allFolders;

    final folderStations = _openedFolder == null
        ? allStations
        : allStations
            .where((s) => (s['category'] ?? '') == _openedFolder)
            .toList();

    final visibleStations = folderStations.where((s) {
      if (q.isEmpty) return true;
      return (s['title'] ?? '').toLowerCase().contains(q) ||
          (s['genre'] ?? '').toLowerCase().contains(q);
    }).toList();

    MusicDeckController.activeQueueIndices = visibleStations
        .map((s) => allStations.indexOf(s))
        .where((i) => i >= 0)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // CARTÃO REPRODUTOR CLÁSSICO (ESTILO 2.ª IMAGEM)
        AnimatedBuilder(
          animation: Listenable.merge([
            MusicDeckController.isPlayingNotifier,
            MusicDeckController.isPausedNotifier,
            MusicDeckController.shuffleNotifier,
            MusicDeckController.repeatListNotifier,
            MusicDeckController.positionNotifier,
            MusicDeckController.durationNotifier,
            MusicDeckController.nowPlayingMetaNotifier,
          ]),
          builder: (context, _) {
            final isPlaying = MusicDeckController.isPlayingNotifier.value;
            final isShuffle = MusicDeckController.shuffleNotifier.value;
            final isRepeat = MusicDeckController.repeatListNotifier.value;
            final pos = MusicDeckController.positionNotifier.value;
            final dur = MusicDeckController.durationNotifier.value;
            final metaSong = MusicDeckController.nowPlayingMetaNotifier.value;
            final currentSt = allStations.isNotEmpty
                ? allStations[
                    MusicDeckController.currentIndex % allStations.length]
                : <String, String>{};
            final isRadio = MusicDeckController.isLiveRadioStation(currentSt);

            final maxMs = dur.inMilliseconds > 0 ? dur.inMilliseconds : 1;
            final curMs = pos.inMilliseconds.clamp(0, maxMs);
            final remaining =
                dur > pos ? (dur - pos) : Duration.zero;

            return Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0E1D47), Color(0xFF060E24)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isPlaying
                      ? const Color(0xFF10B981)
                      : const Color(0xFF1E78FF).withOpacity(0.45),
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      _buildAnimatedEqualizer(isPlaying),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isRadio
                              ? 'RÁDIO AO VIVO · EMISSÃO DIRETA'
                              : 'HELL ESTÚDIO SONORO',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                            color: Color(0xFF38BDF8),
                          ),
                        ),
                      ),
                      if (MusicDeckController.selectedTrackKeys.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${MusicDeckController.selectedTrackKeys.length} selecionadas',
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF10B981)),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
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
                  if (metaSong.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withOpacity(0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '🎵 A passar agora: $metaSong',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  // BARRA DE TEMPO (ESTILO 2.ª IMAGEM)
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3.5,
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 6.5),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 12),
                    ),
                    child: Slider(
                      activeColor: const Color(0xFF38BDF8),
                      inactiveColor: Colors.white24,
                      value: isRadio ? 1.0 : (curMs / maxMs).clamp(0.0, 1.0),
                      onChanged: isRadio
                          ? null
                          : (v) async {
                              final target = Duration(
                                  milliseconds: (v * maxMs).round());
                              await widget.bgPlayer.seek(target);
                            },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isRadio ? 'EM DIRETO' : _formatDuration(pos),
                          style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white60),
                        ),
                        Text(
                          isRadio
                              ? '24/7 LIVE'
                              : '-${_formatDuration(remaining)}',
                          style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white60),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // OS 5 CONTROLOS CENTRAIS (ESTILO 2.ª IMAGEM)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // 1. ALEATÓRIO (SELECIONÁVEL)
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          MusicDeckController.shuffleNotifier.value =
                              !isShuffle;
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isShuffle
                                ? const Color(0xFF38BDF8).withOpacity(0.22)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isShuffle
                                  ? const Color(0xFF38BDF8)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Icon(
                            Icons.shuffle_rounded,
                            size: 22,
                            color: isShuffle
                                ? const Color(0xFF38BDF8)
                                : Colors.white54,
                          ),
                        ),
                      ),
                      // 2. ANTERIOR
                      IconButton(
                        tooltip: 'Anterior',
                        icon: const Icon(Icons.fast_rewind_rounded,
                            size: 32, color: Colors.white),
                        onPressed: () async {
                          await MusicDeckController.previousTrack();
                          if (mounted) setState(() {});
                        },
                      ),
                      // 3. CÍRCULO CENTRAL PLAY / PAUSE
                      InkWell(
                        borderRadius: BorderRadius.circular(40),
                        onTap: () async {
                          await MusicDeckController.togglePlayPause();
                          if (mounted) setState(() {});
                        },
                        child: Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isPlaying
                                ? const Color(0xFF10B981).withOpacity(0.18)
                                : const Color(0xFF38BDF8).withOpacity(0.18),
                            border: Border.all(
                              color: isPlaying
                                  ? const Color(0xFF10B981)
                                  : Colors.white,
                              width: 3.0,
                            ),
                          ),
                          child: Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 36,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      // 4. SEGUINTE
                      IconButton(
                        tooltip: 'Seguinte',
                        icon: const Icon(Icons.fast_forward_rounded,
                            size: 32, color: Colors.white),
                        onPressed: () async {
                          await MusicDeckController.nextTrack();
                          if (mounted) setState(() {});
                        },
                      ),
                      // 5. REPETIR LISTA (SELECIONÁVEL)
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          MusicDeckController.repeatListNotifier.value =
                              !isRepeat;
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isRepeat
                                ? const Color(0xFF10B981).withOpacity(0.22)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isRepeat
                                  ? const Color(0xFF10B981)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Icon(
                            Icons.repeat_rounded,
                            size: 22,
                            color: isRepeat
                                ? const Color(0xFF10B981)
                                : Colors.white54,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.volume_down_rounded,
                          size: 18, color: Colors.white54),
                      Expanded(
                        child: Slider(
                          activeColor: const Color(0xFF38BDF8),
                          value: _volume,
                          onChanged: (v) async {
                            setState(() => _volume = v);
                            await widget.bgPlayer.setVolume(v);
                          },
                        ),
                      ),
                      const Icon(Icons.volume_up_rounded,
                          size: 18, color: Colors.white54),
                    ],
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: FloatingMusicEdgeHandle.visibleNotifier,
                    builder: (_, isVis, __) => SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: isVis,
                      activeColor: const Color(0xFF38BDF8),
                      title: const Text(
                        'Botão Flutuante de Música no Ecrã',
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
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E78FF)),
              onPressed: () => _openAddOrRenameDialog(),
              icon: const Icon(Icons.add_link_rounded, size: 17),
              label: const Text('+ Link / Música',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900)),
            ),
            OutlinedButton.icon(
              onPressed: _openOnlineRadioDirectoryDialog,
              icon: const Icon(Icons.public_rounded,
                  size: 16, color: Color(0xFF38BDF8)),
              label: const Text('Rádios Online',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
            ),
            OutlinedButton.icon(
              onPressed: _createNewFolderDialog,
              icon: const Icon(Icons.create_new_folder_rounded,
                  size: 16, color: Colors.amberAccent),
              label: const Text('Nova Pasta',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
            ),
            OutlinedButton.icon(
              onPressed: _importLocalMp3,
              icon: const Icon(Icons.upload_file_rounded, size: 16),
              label: const Text('MP3 Local',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_openedFolder == null) ...[
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'PASTAS & PLAYLISTS ORGANIZADAS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
                color: Color(0xFF38BDF8),
              ),
            ),
          ),
          ...folders.map((folderName) {
            final count = allStations
                .where((s) => (s['category'] ?? '') == folderName)
                .length;
            final isRadioFolder =
                folderName.toLowerCase().contains('rádios');
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0A1535),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF182A5A)),
              ),
              child: ListTile(
                leading: Icon(
                  isRadioFolder
                      ? Icons.radio_rounded
                      : Icons.folder_special_rounded,
                  color: isRadioFolder
                      ? Colors.amberAccent
                      : const Color(0xFF38BDF8),
                  size: 26,
                ),
                title: Text(folderName,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13)),
                subtitle: Text('$count faixas / estações',
                    style:
                        const TextStyle(fontSize: 11, color: Colors.white54)),
                trailing: const Icon(Icons.chevron_right_rounded,
                    color: Color(0xFF38BDF8)),
                onTap: () => setState(() => _openedFolder = folderName),
              ),
            );
          }),
        ] else ...[
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded,
                    color: Color(0xFF38BDF8)),
                onPressed: () => setState(() {
                  _openedFolder = null;
                  _searchCtrl.clear();
                }),
              ),
              Expanded(
                child: Text(
                  _openedFolder!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF38BDF8)),
                ),
              ),
              if (MusicDeckController.selectedTrackKeys.isNotEmpty)
                TextButton(
                  onPressed: () => setState(
                      () => MusicDeckController.selectedTrackKeys.clear()),
                  child: const Text('Limpar Seleção',
                      style: TextStyle(fontSize: 11, color: Colors.amberAccent)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _searchCtrl,
            onChanged: (val) => setState(() {}),
            style: const TextStyle(fontSize: 12.5),
            decoration: InputDecoration(
              prefixIcon:
                  const Icon(Icons.search_rounded, color: Color(0xFF38BDF8)),
              hintText: 'Filtrar dentro desta pasta...',
              filled: true,
              fillColor: const Color(0xFF0A1535),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF182A5A)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ...visibleStations.map((st) {
            final realIdx = allStations.indexOf(st);
            final key = MusicDeckController.trackKey(st);
            final isChecked =
                MusicDeckController.selectedTrackKeys.contains(key);
            final isSafe = (st['safeForLive'] ?? 'true') == 'true';
            final active =
                (MusicDeckController.currentIndex % allStations.length) ==
                        realIdx &&
                    MusicDeckController.isPlayingNotifier.value;

            return Container(
              margin: const EdgeInsets.only(bottom: 7),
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
                contentPadding: const EdgeInsets.only(left: 4, right: 6),
                leading: Checkbox(
                  value: isChecked,
                  activeColor: const Color(0xFF10B981),
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        MusicDeckController.selectedTrackKeys.add(key);
                      } else {
                        MusicDeckController.selectedTrackKeys.remove(key);
                      }
                    });
                  },
                ),
                title: Text(st['title'] ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 12.5)),
                subtitle: Text(
                  '${isSafe ? 'STREAM-SAFE' : 'RÁDIO · DMCA'} · ${st['genre'] ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 10.5,
                      color: isSafe
                          ? const Color(0xFF10B981)
                          : Colors.amberAccent),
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
                    IconButton(
                      tooltip: 'Renomear',
                      icon: const Icon(Icons.edit_rounded,
                          color: Color(0xFF38BDF8), size: 18),
                      onPressed: () =>
                          _openAddOrRenameDialog(existingItem: st),
                    ),
                    IconButton(
                      tooltip: 'Excluir',
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Colors.redAccent, size: 18),
                      onPressed: () async {
                        setState(() {
                          MusicDeckController.selectedTrackKeys.remove(key);
                          MusicDeckController.radioStations.removeAt(realIdx);
                        });
                        await MusicDeckController.saveCustomRadios();
                      },
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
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
        colors: [
          Color(0xFF1D4ED8),
          Color(0xFF0F296E),
          Color(0xFF04091A),
          Color(0xFF02040A)
        ],
      ).createShader(rect);
    canvas.drawCircle(center, r, oceanPaint);

    final shift = rotation * r * 3.2;
    final landDayPaint = Paint()
      ..color = const Color(0xFF15803D).withOpacity(0.75);
    final cityLightsPaint = Paint()..color = const Color(0xFFFACC15);

    final continents = <Offset>[
      Offset(-r * 0.4, -r * 0.25),
      Offset(r * 0.25, -r * 0.35),
      Offset(-r * 0.15, r * 0.30),
      Offset(r * 0.55, r * 0.15),
    ];

    for (int rep = -1; rep <= 1; rep++) {
      for (int i = 0; i < continents.length; i++) {
        final rawX = center.dx +
            continents[i].dx +
            (shift % (r * 2.2)) +
            (rep * r * 2.2) -
            r;
        final rawY = center.dy + continents[i].dy;
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(rawX, rawY), width: r * 0.62, height: r * 0.44),
            landDayPaint);
        if (rawX > center.dx - r * 0.1) {
          for (int k = 0; k < 5; k++) {
            canvas.drawCircle(
                Offset(rawX + ((k - 2) * 9), rawY + (((k % 3) - 1) * 8)),
                1.6,
                cityLightsPaint);
          }
        }
      }
    }
    canvas.restore();
    canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..color = const Color(0xFF38BDF8).withOpacity(0.75));
  }

  @override
  bool shouldRepaint(covariant _EarthDayNightPainter oldDelegate) =>
      oldDelegate.rotation != rotation;
}

class CommunitySocialScreen extends StatefulWidget {
  final String serverUrl;
  final Map<String, dynamic> currentUser;
  const CommunitySocialScreen(
      {super.key, required this.serverUrl, required this.currentUser});

  @override
  State<CommunitySocialScreen> createState() => _CommunitySocialScreenState();
}

class _CommunitySocialScreenState extends State<CommunitySocialScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _globeRotCtrl;
  double _manualSpin = 0.0;
  final TextEditingController _chatCtrl = TextEditingController();
  final TextEditingController _appealCtrl = TextEditingController();

  int _warningCount = 0;
  bool _isChatBanned = false;
  bool _appealSubmitted = false;
  final List<Map<String, String>> _infractionScreenshots =
      List<Map<String, String>>.empty(growable: true);

  static const List<String> _blockedWords = <String>[
    'idiota',
    'estupido',
    'estúpido',
    'lixo',
    'otario',
    'otário',
    'morre',
    'matar',
    'racista',
    'cabrao',
    'cabrão',
    'filho da puta',
    'burro',
  ];

  final List<Map<String, dynamic>> _communityMessages = <Map<String, dynamic>>[
    {
      'user': '@HELLCreator',
      'msg': 'Bem-vindos à Comunidade Global! Respeito mútuo acima de tudo.',
      'isVip': true
    },
    {
      'user': '@SofiaLive',
      'msg': 'Adorei o novo globo dia e noite!',
      'isVip': true
    },
    {
      'user': '@CarlosPT',
      'msg': 'Alguém para jogar em equipa hoje à noite?',
      'isVip': false
    },
  ];

  final List<Map<String, dynamic>> _globeUserAvatars = <Map<String, dynamic>>[
    {
      'nick': '@HELLCreator',
      'country': 'Portugal',
      'dx': -0.12,
      'dy': -0.22,
      'isVip': true,
      'live': true,
      'color': 0xFFF59E0B,
      'initial': 'H'
    },
    {
      'nick': '@SofiaLive',
      'country': 'Portugal',
      'dx': -0.05,
      'dy': -0.16,
      'isVip': true,
      'live': true,
      'color': 0xFF38BDF8,
      'initial': 'S'
    },
    {
      'nick': '@CarlosBR',
      'country': 'Brasil',
      'dx': -0.34,
      'dy': 0.28,
      'isVip': true,
      'live': true,
      'color': 0xFF10B981,
      'initial': 'C'
    },
    {
      'nick': '@AlexUSA',
      'country': 'EUA',
      'dx': -0.52,
      'dy': -0.24,
      'isVip': true,
      'live': false,
      'color': 0xFFA855F7,
      'initial': 'A'
    },
    {
      'nick': '@ElenaES',
      'country': 'Espanha',
      'dx': 0.04,
      'dy': -0.20,
      'isVip': false,
      'live': true,
      'color': 0xFFEC4899,
      'initial': 'E'
    },
  ];

  @override
  void initState() {
    super.initState();
    _globeRotCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 26))
          ..repeat();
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
      _communityMessages.insert(0, {
        'user': '@${widget.currentUser['nickname'] ?? 'Criador'}',
        'msg': txt,
        'isVip': isOwner
      });
      _chatCtrl.clear();
    });
  }

  void _openInfractionsAndAppealDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: const Color(0xFF0A1433),
          title: const Text('🛡️ Registo de Infrações (Prints IA) & Recurso',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                      'Estado: ${_isChatBanned ? "BANIDO (3/3)" : "Ativo ($_warningCount/3 avisos)"}'),
                  ..._infractionScreenshots.map((inf) => ListTile(
                        dense: true,
                        title: Text('📸 ${inf['id']} · ${inf['status']}'),
                        subtitle: Text('Mensagem: "${inf['message']}"'),
                      )),
                  if (_isChatBanned) ...[
                    TextField(
                        controller: _appealCtrl,
                        decoration: const InputDecoration(
                            hintText: 'Escreve o teu recurso...')),
                    ElevatedButton(
                      onPressed: () {
                        if (_appealCtrl.text.trim().isNotEmpty) {
                          setModal(() => _appealSubmitted = true);
                          setState(() => _appealSubmitted = true);
                        }
                      },
                      child: Text(
                          _appealSubmitted ? '✓ Recurso Enviado' : 'Enviar Recurso'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sortedMembers = List<Map<String, dynamic>>.from(_globeUserAvatars)
      ..sort((a, b) =>
          (b['isVip'] == true ? 1 : 0).compareTo(a['isVip'] == true ? 1 : 0));

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            indicatorColor: Color(0xFF38BDF8),
            tabs: [
              Tab(text: '🌍 Globo 3D Dia/Noite'),
              Tab(text: '⭐ Destaque & Online'),
              Tab(text: '💬 Chat & Moderação IA')
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                GestureDetector(
                  onHorizontalDragUpdate: (d) =>
                      setState(() => _manualSpin += d.delta.dx * 0.002),
                  child: Center(
                    child: SizedBox(
                      width: 310,
                      height: 310,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedBuilder(
                            animation: _globeRotCtrl,
                            builder: (ctx, child) => CustomPaint(
                                size: const Size(265, 265),
                                painter: _EarthDayNightPainter(
                                    (_globeRotCtrl.value + _manualSpin) % 1.0)),
                          ),
                          ..._globeUserAvatars.map((u) => Transform.translate(
                                offset: Offset((u['dx'] as double) * 195,
                                    (u['dy'] as double) * 195),
                                child: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: Color(u['color'] as int),
                                  child: Text(u['initial'].toString(),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white)),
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
                      color: isVip
                          ? const Color(0xFF122659)
                          : const Color(0xFF0B1636),
                      child: ListTile(
                        leading: CircleAvatar(
                            backgroundColor: Color(m['color'] as int),
                            child: Text(m['initial'].toString())),
                        title: Row(children: [
                          Text(m['nick'].toString()),
                          if (isVip)
                            const Icon(Icons.verified_rounded,
                                color: Colors.amberAccent, size: 16)
                        ]),
                        subtitle: Text(
                            '${m['country']} · ${m['live'] == true ? "🔴 Em Direto" : "🟢 Online"}'),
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
                        Text('🛡️ Moderação IA · Avisos: $_warningCount/3',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.amberAccent)),
                        TextButton(
                            onPressed: _openInfractionsAndAppealDialog,
                            child: const Text('Infrações / Recurso')),
                      ],
                    ),
                    ..._communityMessages.map((m) => ListTile(
                        dense: true,
                        title: Text(m['user'].toString()),
                        subtitle: Text(m['msg'].toString()))),
                    Row(
                      children: [
                        Expanded(
                            child: TextField(
                                controller: _chatCtrl,
                                enabled: !_isChatBanned,
                                decoration: const InputDecoration(
                                    hintText: 'Escrever no chat...'))),
                        IconButton(
                            icon: const Icon(Icons.send_rounded,
                                color: Color(0xFF38BDF8)),
                            onPressed: _handleSendMessage),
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
