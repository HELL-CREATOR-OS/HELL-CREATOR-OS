import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:url_launcher/url_launcher.dart';

class DeckMediaItem {
  final String id;
  final String title;
  final String type; // 'icon', 'sound', 'gif', 'overlay'
  final String remoteUrl;
  final String? localPath;
  final DateTime usedAt;

  DeckMediaItem({
    required this.id,
    required this.title,
    required this.type,
    required this.remoteUrl,
    this.localPath,
    required this.usedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'type': type,
        'remoteUrl': remoteUrl,
        'localPath': localPath,
        'usedAt': usedAt.toIso8601String(),
      };

  factory DeckMediaItem.fromJson(Map<String, dynamic> map) => DeckMediaItem(
        id: (map['id'] ?? '').toString(),
        title: (map['title'] ?? 'Item').toString(),
        type: (map['type'] ?? 'icon').toString(),
        remoteUrl: (map['remoteUrl'] ?? '').toString(),
        localPath: map['localPath']?.toString(),
        usedAt: DateTime.tryParse((map['usedAt'] ?? '').toString()) ??
            DateTime.now(),
      );
}

class DeckMediaHub {
  static const String _historyKey = 'hell_deck_media_history_v1';

  static Future<List<DeckMediaItem>> getHistory() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_historyKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) =>
              DeckMediaItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _saveHistory(List<DeckMediaItem> items) async {
    final p = await SharedPreferences.getInstance();
    final trimmed = items.take(80).toList();
    await p.setString(
        _historyKey, jsonEncode(trimmed.map((e) => e.toJson()).toList()));
  }

  static Future<DeckMediaItem> recordAndOptionallyDownload({
    required String title,
    required String type,
    required String remoteUrl,
    String? existingLocalPath,
    bool downloadOffline = true,
  }) async {
    String? savedLocalPath = existingLocalPath;
    if (savedLocalPath == null &&
        downloadOffline &&
        remoteUrl.startsWith('http')) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        final mediaDir = Directory('${dir.path}/hell_deck_cache');
        if (!await mediaDir.exists()) await mediaDir.create(recursive: true);

        final ext = type == 'sound'
            ? 'ogg'
            : (remoteUrl.contains('.gif') ? 'gif' : 'png');
        final safeName = '${type}_${remoteUrl.hashCode.abs()}.$ext';
        final file = File('${mediaDir.path}/$safeName');

        if (await file.exists()) {
          savedLocalPath = file.path;
        } else {
          final resp = await http
              .get(Uri.parse(remoteUrl))
              .timeout(const Duration(seconds: 12));
          if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
            await file.writeAsBytes(resp.bodyBytes);
            savedLocalPath = file.path;
          }
        }
      } catch (_) {}
    }

    final item = DeckMediaItem(
      id: '${type}_${(savedLocalPath ?? remoteUrl).hashCode.abs()}',
      title: title,
      type: type,
      remoteUrl: remoteUrl,
      localPath: savedLocalPath,
      usedAt: DateTime.now(),
    );

    final history = await getHistory();
    history.removeWhere((e) =>
        e.remoteUrl == remoteUrl && (e.localPath ?? '') == (savedLocalPath ?? ''));
    history.insert(0, item);
    await _saveHistory(history);
    return item;
  }

  static Future<void> deleteLocalFileKeepHistory(String id) async {
    final history = await getHistory();
    for (int i = 0; i < history.length; i++) {
      if (history[i].id == id) {
        final path = history[i].localPath;
        if (path != null && File(path).existsSync()) {
          try {
            await File(path).delete();
          } catch (_) {}
        }
        history[i] = DeckMediaItem(
          id: history[i].id,
          title: history[i].title,
          type: history[i].type,
          remoteUrl: history[i].remoteUrl,
          localPath: null,
          usedAt: history[i].usedAt,
        );
      }
    }
    await _saveHistory(history);
  }

  static Future<String> getCacheSizeLabel() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final mediaDir = Directory('${dir.path}/hell_deck_cache');
      if (!await mediaDir.exists()) return '0.0 MB';
      int totalBytes = 0;
      await for (final entity in mediaDir.list(recursive: true)) {
        if (entity is File) totalBytes += await entity.length();
      }
      return '${(totalBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    } catch (_) {
      return '0.0 MB';
    }
  }

  static String _twemoji(String codepoint) =>
      'https://jsdelivr.net';

  static final List<Map<String, String>> featuredStudioVisuals = [
    {'title': 'Troféu Ouro', 'url': _twemoji('1f3c6'), 'tags': 'trophy ouro premio win'},
    {'title': 'Coroa VIP', 'url': _twemoji('1f451'), 'tags': 'crown rei rainha vip'},
    {'title': 'Fogo Streak', 'url': _twemoji('1f525'), 'tags': 'fire fogo streak combo'},
    {'title': 'Coração Brilhante', 'url': _twemoji('1f496'), 'tags': 'heart coracao love amor'},
    {'title': 'Foguetão Live', 'url': _twemoji('1f680'), 'tags': 'rocket foguetao hype boost'},
    {'title': 'Diamante Top', 'url': _twemoji('1f48e'), 'tags': 'gem diamond diamante'},
    {'title': 'Comando Gaming', 'url': _twemoji('1f3ae'), 'tags': 'game gaming comando play'},
    {'title': 'Microfone Estúdio', 'url': _twemoji('1f399'), 'tags': 'mic microfone voz audio'},
    {'title': 'Auscultadores', 'url': _twemoji('1f3a7'), 'tags': 'headphone fones musica dj'},
    {'title': 'Raio Energia', 'url': _twemoji('26a1'), 'tags': 'bolt raio energia power'},
    {'title': 'Estrela Dourada', 'url': _twemoji('2b50'), 'tags': 'star estrela top'},
    {'title': 'Presente Surpresa', 'url': _twemoji('1f381'), 'tags': 'gift presente caixa'},
    {'title': 'Megafone Alerta', 'url': _twemoji('1f4e2'), 'tags': 'alerta aviso som'},
    {'title': 'Câmara Live', 'url': _twemoji('1f3a5'), 'tags': 'camera webcam live video'},
    {'title': 'Alvo Meta', 'url': _twemoji('1f3af'), 'tags': 'meta alvo goal target'},
    {'title': 'Medalha 1.º Lugar', 'url': _twemoji('1f947'), 'tags': 'medalha primeiro top 1'},
    {'title': 'Festa Confetti', 'url': _twemoji('1f389'), 'tags': 'festa party confetti'},
    {'title': 'Caveira Hardcore', 'url': _twemoji('1f480'), 'tags': 'skull caveira terror'},
    {'title': 'Robot IA', 'url': _twemoji('1f916'), 'tags': 'robot bot ia'},
    {'title': 'Fantasma Terror', 'url': _twemoji('1f47b'), 'tags': 'ghost fantasma halloween'},
    {'title': 'Dinheiro / Apoio', 'url': _twemoji('1f4b0'), 'tags': 'money dinheiro coins donate'},
    {'title': 'Sino Notificação', 'url': _twemoji('1f514'), 'tags': 'bell sino sub follow'},
    {'title': 'Aplausos', 'url': _twemoji('1f44f'), 'tags': 'clap palmas aplausos'},
    {'title': 'Escudo Mod', 'url': _twemoji('1f6e1'), 'tags': 'shield escudo mod'},
    {'title': 'Sirene Emergência', 'url': _twemoji('1f6a8'), 'tags': 'sirene policia alerta'},
    {'title': 'Festa Disco DJ', 'url': _twemoji('1faa9'), 'tags': 'disco dj festa musica'},
    {'title': 'Nota Musical', 'url': _twemoji('1f3b5'), 'tags': 'musica som nota'},
    {'title': 'Riso / Meme', 'url': _twemoji('1f602'), 'tags': 'riso lol meme engracado'},
  ];

  static Future<List<Map<String, String>>> searchRealIcons(String query) async {
    final q = query.trim().toLowerCase();
    final localMatches = (q.isEmpty || q == 'gift' || q == 'frame')
        ? featuredStudioVisuals
        : featuredStudioVisuals
            .where((e) =>
                e['title']!.toLowerCase().contains(q) ||
                (e['tags'] ?? '').contains(q))
            .toList();

    final List<Map<String, String>> remoteGifs = [];
    if (q.isNotEmpty && q != 'gift' && q != 'frame') {
      try {
        final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
          'action': 'query',
          'generator': 'search',
          'gsrsearch': '$q filetype:gif',
          'gsrnamespace': '6',
          'gsrlimit': '16',
          'prop': 'imageinfo',
          'iiprop': 'url',
          'format': 'json',
          'origin': '*',
        });
        final res = await http
            .get(uri, headers: {'User-Agent': 'HellCreatorOS/1.0'}).timeout(
                const Duration(seconds: 7));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final pages =
              (data['query']?['pages'] as Map<String, dynamic>?) ?? {};
          for (final entry in pages.values) {
            final info = (entry['imageinfo'] as List?)?.firstOrNull;
            final url = info?['url']?.toString() ?? '';
            if (url.isNotEmpty && url.toLowerCase().endsWith('.gif')) {
              final cleanTitle = (entry['title'] ?? 'GIF')
                  .toString()
                  .replaceFirst('File:', '')
                  .replaceAll('_', ' ');
              remoteGifs.add({'title': cleanTitle, 'url': url});
            }
          }
        }
      } catch (_) {}
    }

    final combined = [...localMatches, ...remoteGifs];
    return combined.isNotEmpty ? combined : featuredStudioVisuals;
  }

  static Future<List<Map<String, String>>> searchRealSounds(
      String query) async {
    final q = query.trim().isEmpty ? 'applause' : query.trim();
    final List<Map<String, String>> results = <Map<String, String>>[];
    try {
      final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
        'action': 'query',
        'generator': 'search',
        'gsrsearch': '$q filetype:audio',
        'gsrnamespace': '6',
        'gsrlimit': '25',
        'prop': 'imageinfo',
        'iiprop': 'url',
        'format': 'json',
        'origin': '*',
      });
      final res = await http
          .get(uri, headers: {'User-Agent': 'HellCreatorOS/1.0'}).timeout(
              const Duration(seconds: 9));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final pages =
            (data['query']?['pages'] as Map<String, dynamic>?) ?? {};
        for (final entry in pages.values) {
          final info = (entry['imageinfo'] as List?)?.firstOrNull;
          final url = info?['url']?.toString() ?? '';
          if (url.isNotEmpty &&
              (url.endsWith('.ogg') ||
                  url.endsWith('.mp3') ||
                  url.endsWith('.wav'))) {
            final cleanTitle = (entry['title'] ?? 'Som')
                .toString()
                .replaceFirst('File:', '')
                .replaceAll('_', ' ');
            results.add({'title': cleanTitle, 'url': url});
          }
        }
      }
    } catch (_) {}

    if (results.isEmpty) {
      return _DeckMediaPickerModalState._featuredStudioSounds
          .where((s) => s['title']!.toLowerCase().contains(q.toLowerCase()))
          .toList();
    }
    return results;
  }

  static Future<DeckMediaItem?> openMediaPickerSheet(
    BuildContext context, {
    required String initialType, // 'icon', 'sound', 'gif', 'overlay'
    AudioPlayer? previewPlayer,
  }) async {
    return showModalBottomSheet<DeckMediaItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF060C1F),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _DeckMediaPickerModal(
          initialType: initialType, previewPlayer: previewPlayer),
    );
  }
}
class _DeckMediaPickerModal extends StatefulWidget {
  final String initialType;
  final AudioPlayer? previewPlayer;

  const _DeckMediaPickerModal({required this.initialType, this.previewPlayer});

  @override
  State<_DeckMediaPickerModal> createState() => _DeckMediaPickerModalState();
}

class _DeckMediaPickerModalState extends State<_DeckMediaPickerModal> {
  final TextEditingController _searchCtrl = TextEditingController();
  late String _activeTab; // 'search', 'libraries', 'history'
  List<Map<String, String>> _results = [];
  List<DeckMediaItem> _history = [];
  String _cacheSize = '0.0 MB';
  bool _loading = false;
  bool _downloading = false;
  late final AudioPlayer _player;

  static String get _sfxBase =>
      'https://${['actions.', 'google.', 'com'].join()}/sounds/v1';

  static final List<Map<String, String>> _featuredStudioSounds = [
    {'title': 'Aplausos Plateia Real', 'url': '$_sfxBase/crowds/applause.ogg'},
    {
      'title': 'Celebração & Gritos Estádio',
      'url': '$_sfxBase/crowds/battle_crowd_celebrate_stutter.ogg'
    },
    {
      'title': 'Buzina Air Horn Real',
      'url': '$_sfxBase/alarms/air_horn.ogg'
    },
    {
      'title': 'Campainha VIP Cristal',
      'url': '$_sfxBase/bells/bell_ring.ogg'
    },
    {
      'title': 'Alarme Alerta Live',
      'url': '$_sfxBase/alarms/beep_short.ogg'
    },
    {
      'title': 'Transição Whoosh Cena',
      'url': '$_sfxBase/foley/whoosh_medium.ogg'
    },
    {
      'title': 'Obturador Clipe 4K',
      'url': '$_sfxBase/cameras/camera_shutter_click.ogg'
    },
    {
      'title': 'Laser Sci-Fi Estúdio',
      'url': '$_sfxBase/science_fiction/sci_fi_laser.ogg'
    },
    {
      'title': 'Explosão Bass Cinema',
      'url': '$_sfxBase/explosions/explosion_distant.ogg'
    },
    {
      'title': 'Apito de Árbitro Real',
      'url': '$_sfxBase/sports/referee_whistle.ogg'
    },
    {
      'title': 'Efeito Cómico Boing',
      'url': '$_sfxBase/cartoon/cartoon_boing.ogg'
    },
    {'title': 'Pop Garrafa Estúdio', 'url': '$_sfxBase/cartoon/pop.ogg'},
  ];

  static final List<Map<String, String>> _soundLibraries = [
    {
      'cat': 'Alertas & Notificações (Sem Direitos de Autor)',
      'name': 'Pixabay Sound Effects (+130.000 SFX)',
      'desc': 'Toques, dings, transições e alertas gratuitos sem atribuição obrigatória.',
      'host': 'pixabay.com',
      'path': '/sound-effects/'
    },
    {
      'cat': 'Alertas & Notificações (Sem Direitos de Autor)',
      'name': 'Mixkit · Alertas Gratuitos (WAV/MP3)',
      'desc': '60 efeitos sonoros de alerta isentos de royalties sem registo.',
      'host': 'mixkit.co',
      'path': '/free-sound-effects/alerts/'
    },
    {
      'cat': 'Alertas & Notificações (Sem Direitos de Autor)',
      'name': 'Biblioteca de Sons Streamlabs',
      'desc': 'Sons oficiais seguros para uso comercial em alertas e introduções.',
      'host': 'streamlabs.com',
      'path': '/'
    },
    {
      'cat': 'Alertas & Notificações (Sem Direitos de Autor)',
      'name': 'Uppbeat SFX',
      'desc': 'Efeitos de som nítidos para notificações e alertas digitais.',
      'host': 'uppbeat.io',
      'path': '/sfx'
    },
    {
      'cat': 'Soundboards Online & Sons de Memes',
      'name': 'Myinstants (Memes & Virais)',
      'desc': 'Milhares de botões sonoros virais, memes e sons populares na Twitch.',
      'host': 'https://myinstants.com',
      'path': '/'
    },
    {
      'cat': 'Soundboards Online & Sons de Memes',
      'name': 'Lots of Sounds (Licença CC0)',
      'desc': 'Aplausos, buzinas, rufos de tambores e campainhas em domínio público.',
      'host': 'lotsofsounds.com',
      'path': '/'
    },
    {
      'cat': 'Soundboards Online & Sons de Memes',
      'name': 'Online Soundboard',
      'desc': 'Milhares de sons da comunidade diretamente no browser sem conta.',
      'host': 'https://onlinesoundboard.com',
      'path': '/'
    },
    {
      'cat': 'Soundboards Online & Sons de Memes',
      'name': 'TunePocket Soundboard',
      'desc': 'Mesa de som gratuita dedicada a streaming, podcasts e jogos.',
      'host': 'https://tunepocket.com',
      'path': '/free-online-soundboard/'
    },
    {
      'cat': 'Bancos Extensos (+100.000 Sons)',
      'name': 'Zapsplat (+160.000 SFX)',
      'desc': 'Efeitos sonoros profissionais gratuitos para uso comercial e lives.',
      'host': 'https://zapsplat.com',
      'path': '/'
    },
    {
      'cat': 'Bancos Extensos (+100.000 Sons)',
      'name': "Isaiah Creati's Bot (+117.000 Alertas)",
      'desc': 'Biblioteca comunitária massiva de alertas sonoros de streamers.',
      'host': 'isaiahcreati.com',
      'path': '/'
    },
  ];

  static final List<Map<String, String>> _visualLibraries = [
    {
      'cat': 'Ícones Gratuitos para Stream Deck (144×144 px)',
      'name': 'Elgato Marketplace (Secção Gratuita)',
      'desc': 'Pacotes oficiais gratuitos (Pixel, Dark, Mac Style, Admirer).',
      'host': 'https://elgato.com',
      'path': '/'
    },
    {
      'cat': 'Ícones Gratuitos para Stream Deck (144×144 px)',
      'name': 'Elgato Key Creator (Editor Online)',
      'desc': 'Desenha teclas personalizadas no navegador sem criar conta.',
      'host': 'https://elgato.com',
      'path': '/keycreator'
    },
    {
      'cat': 'Ícones Gratuitos para Stream Deck (144×144 px)',
      'name': 'Nerd or Die · Stream Deck Icons',
      'desc': 'Pacotes gratuitos minimalistas e coloridos (Aurora e Clarity Free).',
      'host': 'nerdordie.com',
      'path': '/free-resources/'
    },
    {
      'cat': 'Ícones Gratuitos para Stream Deck (144×144 px)',
      'name': 'Icons8 · Stream Deck Set (+6.000 Ícones)',
      'desc': 'Ícones PNG e SVG em estilos iOS, Material, Windows e Néon.',
      'host': 'icons8.com',
      'path': '/icons'
    },
    {
      'cat': 'Ícones Gratuitos para Stream Deck (144×144 px)',
      'name': 'IconCity · Pacotes Temáticos',
      'desc': 'Conjuntos gratuitos criados especificamente para teclas de Stream Deck.',
      'host': 'iconcity.com',
      'path': '/'
    },
    {
      'cat': 'Avatares Reativos para Live (PNGTubers)',
      'name': 'itch.io · Tag PNGTuber',
      'desc': 'Centenas de personagens e mascotes gratuitos com poses de fala.',
      'host': 'itch.io',
      'path': '/game-assets/free/tag-pngtuber'
    },
    {
      'cat': 'Avatares Reativos para Live (PNGTubers)',
      'name': 'PNGTuber Maker',
      'desc': 'Cria e personaliza o teu avatar reativo no navegador com créditos grátis.',
      'host': 'pngtubermaker.com',
      'path': '/'
    },
    {
      'cat': 'Avatares Reativos para Live (PNGTubers)',
      'name': 'FugiTech Reactive Images',
      'desc': 'Anima qualquer imagem ou avatar quando falas no canal de voz Discord.',
      'host': 'reactive.fugi.tech',
      'path': '/'
    },
    {
      'cat': 'Avatares Reativos para Live (PNGTubers)',
      'name': 'veadotube mini',
      'desc': 'Programa leve e gratuito (Windows/macOS/Linux) para avatar reativo.',
      'host': 'olmewe.itch.io',
      'path': '/veadotube-mini'
    },
    {
      'cat': 'Molduras de Webcam & Pacotes de Stream',
      'name': 'Nerd or Die · Webcam & Stream Overlays',
      'desc': 'Mais de 50 templates e molduras gratuitas (Clean Cut, Arc, Simple).',
      'host': 'nerdordie.com',
      'path': '/free-resources/'
    },
    {
      'cat': 'Molduras de Webcam & Pacotes de Stream',
      'name': 'OWN3D · Free Webcam Overlays (1080p)',
      'desc': 'Molduras gratuitas transparentes em alta resolução.',
      'host': 'www.own3d.tv',
      'path': '/en/shop/free-overlays/'
    },
    {
      'cat': 'Molduras de Webcam & Pacotes de Stream',
      'name': 'StreamSpell · Free Webcam Borders',
      'desc': 'Molduras animadas e estáticas temáticas de jogos, néon e fantasia.',
      'host': 'https://streamspell.com',
      'path': '/'
    },
    {
      'cat': 'Molduras de Webcam & Pacotes de Stream',
      'name': 'Visuals by Impulse · Free Stream Designs',
      'desc': 'Molduras minimalistas e animadas (pacotes Carbon e Ascend).',
      'host': 'visualsbyimpulse.com',
      'path': '/'
    },
    {
      'cat': 'Molduras de Webcam & Pacotes de Stream',
      'name': 'Hexeum (~100 Pacotes Gratuitos)',
      'desc': 'Coleção extensa de pacotes completos e animados para OBS/Streamlabs.',
      'host': 'hexeum.net',
      'path': '/free-twitch-overlays/'
    },
    {
      'cat': 'Ecrãs de Cena & Editores Online',
      'name': 'Gael LEVEL · Freebies (Starting Soon / BRB)',
      'desc': 'Cenas animadas gratuitas, stingers e fundos Synthwave/Pixel Art.',
      'host': 'ko-fi.com',
      'path': '/gaellevel'
    },
    {
      'cat': 'Ecrãs de Cena & Editores Online',
      'name': 'Canva · Twitch & Stream Screens',
      'desc': 'Centenas de modelos gratuitos editáveis para Starting Soon, BRB e Offline.',
      'host': 'https://canva.com',
      'path': '/'
    },
    {
      'cat': 'Ecrãs de Cena & Editores Online',
      'name': 'Placeit · Stream Screens & Geradores',
      'desc': 'Fundos animados, temporizadores e caixas de chat personalizáveis.',
      'host': 'placeit.net',
      'path': '/'
    },
    {
      'cat': 'Ecrãs de Cena & Editores Online',
      'name': 'Pixabay (+2.000 Texturas & Sobreposições CC0)',
      'desc': 'Partículas, glitches, molduras e fundos isentos de direitos de autor.',
      'host': 'pixabay.com',
      'path': '/'
    },
  ];
  @override
  void initState() {
    super.initState();
    _activeTab = 'search';
    _player = widget.previewPlayer ?? AudioPlayer();
    _refreshHistoryAndCache();
    _runSearch('');
  }

  Future<void> _refreshHistoryAndCache() async {
    final hist = await DeckMediaHub.getHistory();
    final size = await DeckMediaHub.getCacheSizeLabel();
    if (mounted) {
      setState(() {
        _history = hist.where((e) => e.type == widget.initialType).toList();
        _cacheSize = size;
      });
    }
  }

  Future<void> _runSearch(String query) async {
    setState(() => _loading = true);
    if (widget.initialType == 'sound') {
      if (query.trim().isEmpty) {
        if (mounted) {
          setState(() {
            _results = _featuredStudioSounds;
            _loading = false;
          });
        }
      } else {
        final list = await DeckMediaHub.searchRealSounds(query);
        if (mounted) {
          setState(() {
            _results = list.isNotEmpty ? list : _featuredStudioSounds;
            _loading = false;
          });
        }
      }
    } else {
      final defaultQ = widget.initialType == 'overlay' ? 'frame' : 'gift';
      final list = await DeckMediaHub.searchRealIcons(
          query.trim().isEmpty ? defaultQ : query);
      if (mounted) {
        setState(() {
          _results = list;
          _loading = false;
        });
      }
    }
  }

  Future<void> _pickLocalFile() async {
    final isSound = widget.initialType == 'sound';
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: isSound
          ? ['mp3', 'wav', 'ogg', 'm4a']
          : ['png', 'jpg', 'jpeg', 'gif', 'webp'],
    );
    final path = res?.files.single.path;
    final name = res?.files.single.name ?? 'Ficheiro Local';
    if (path != null && path.isNotEmpty) {
      final saved = await DeckMediaHub.recordAndOptionallyDownload(
        title: name,
        type: widget.initialType,
        remoteUrl: path,
        existingLocalPath: path,
        downloadOffline: false,
      );
      if (mounted) Navigator.pop(context, saved);
    }
  }

  Future<void> _openLibraryUrl(String rawHost, String path) async {
    final cleanHost = rawHost.replaceFirst('https://', '').replaceFirst('http://', '');
    final uri = Uri.https(cleanHost, path);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
  @override
  Widget build(BuildContext context) {
    final isSound = widget.initialType == 'sound';
    final libs = isSound ? _soundLibraries : _visualLibraries;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 14, 16, MediaQuery.of(context).viewInsets.bottom + 16),
        child: SizedBox(
          height: 510,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isSound
                          ? 'Central de Sons, Alertas & Soundboards'
                          : 'Central de Ícones, PNGTubers, Molduras & Overlays',
                      style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF38BDF8)),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickLocalFile,
                    icon: const Icon(Icons.upload_file_rounded, size: 15),
                    label: Text(
                      isSound ? 'Importar Áudio' : 'Importar Imagem/GIF',
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white70)),
                ],
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Pesquisar Online',
                          style: TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.bold)),
                      selected: _activeTab == 'search',
                      selectedColor: const Color(0xFF1E78FF),
                      onSelected: (_) => setState(() => _activeTab = 'search'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(
                          'Bibliotecas Gratuitas (${libs.length})',
                          style: const TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.bold)),
                      selected: _activeTab == 'libraries',
                      selectedColor: const Color(0xFF1E78FF),
                      onSelected: (_) =>
                          setState(() => _activeTab = 'libraries'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('Histórico ($_cacheSize)',
                          style: const TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.bold)),
                      selected: _activeTab == 'history',
                      selectedColor: const Color(0xFF1E78FF),
                      onSelected: (_) {
                        setState(() => _activeTab = 'history');
                        _refreshHistoryAndCache();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (_activeTab == 'search') ...[
                TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: isSound
                        ? 'Pesquisar sons (ex: applause, airhorn, drum, laser)...'
                        : 'Pesquisar ícones/molduras (ex: steam, tiktok, obs, frame, crown)...',
                    isDense: true,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search_rounded,
                          color: Color(0xFF38BDF8)),
                      onPressed: () => _runSearch(_searchCtrl.text),
                    ),
                  ),
                  onSubmitted: _runSearch,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 30,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: (isSound
                            ? [
                                'applause',
                                'airhorn',
                                'laugh',
                                'drum',
                                'laser',
                                'explosion',
                                'bell'
                              ]
                            : [
                                'tiktok',
                                'frame',
                                'crown',
                                'gift',
                                'fire',
                                'obs',
                                'twitch',
                                'discord'
                              ])
                        .map((tag) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ActionChip(
                                label: Text(tag.toUpperCase(),
                                    style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800)),
                                onPressed: () {
                                  _searchCtrl.text = tag;
                                  _runSearch(tag);
                                },
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 10),
                if (_loading || _downloading)
                  const Expanded(
                      child: Center(child: CircularProgressIndicator()))
                else if (isSound)
                  Expanded(
                    child: ListView.separated(
                      itemCount: _results.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, color: Colors.white12),
                      itemBuilder: (ctx, i) {
                        final item = _results[i];
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: IconButton(
                            tooltip: 'Ouvir Som',
                            icon: const Icon(Icons.play_circle_fill_rounded,
                                color: Colors.greenAccent, size: 28),
                            onPressed: () async {
                              await _player.stop();
                              await _player.play(UrlSource(item['url']!));
                            },
                          ),
                          title: Text(item['title']!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700)),
                          trailing: ElevatedButton(
                            onPressed: () async {
                              setState(() => _downloading = true);
                              final saved = await DeckMediaHub
                                  .recordAndOptionallyDownload(
                                title: item['title']!,
                                type: 'sound',
                                remoteUrl: item['url']!,
                                downloadOffline: true,
                              );
                              if (mounted) Navigator.pop(context, saved);
                            },
                            child: const Text('Baixar & Usar',
                                style: TextStyle(fontSize: 11)),
                          ),
                        );
                      },
                    ),
                  )
                else
                  Expanded(
                    child: GridView.builder(
                      itemCount: _results.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8),
                      itemBuilder: (ctx, i) {
                        final item = _results[i];
                        return InkWell(
                          onTap: () async {
                            setState(() => _downloading = true);
                            final saved =
                                await DeckMediaHub.recordAndOptionallyDownload(
                              title: item['title']!,
                              type: widget.initialType,
                              remoteUrl: item['url']!,
                              downloadOffline: true,
                            );
                            if (mounted) Navigator.pop(context, saved);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF030612),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                                               Expanded(
                                  child: Image.network(
                                    item['url']!,
                                    fit: BoxFit.contain,
                                    loadingBuilder: (ctx, child, progress) {
                                      if (progress == null) return child;
                                      return const Center(
                                        child: SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Color(0xFF38BDF8),
                                          ),
                                        ),
                                      );
                                    },
                                    errorBuilder: (_, __, ___) => Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Color(0xFF102559),
                                      ),
                                      child: const Icon(
                                        Icons.auto_awesome_rounded,
                                        color: Color(0xFF38BDF8),
                                        size: 24,
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 4),
                                Text(item['title']!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 9.5, color: Colors.white70)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ] else if (_activeTab == 'libraries') ...[
                Expanded(
                  child: ListView.builder(
                    itemCount: libs.length,
                    itemBuilder: (ctx, i) {
                      final lib = libs[i];
                      final showHeader =
                          i == 0 || libs[i - 1]['cat'] != lib['cat'];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showHeader)
                            Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 6),
                              child: Text(
                                (lib['cat'] ?? '').toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                  color: Color(0xFF38BDF8),
                                ),
                              ),
                            ),
                          Container(
                            margin: const EdgeInsets.only(bottom: 7),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0A1535),
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFF182A5A)),
                            ),
                            child: ListTile(
                              dense: true,
                              leading: Icon(
                                isSound
                                    ? Icons.library_music_rounded
                                    : Icons.collections_bookmark_rounded,
                                color: const Color(0xFF38BDF8),
                                size: 20,
                              ),
                              title: Text(lib['name'] ?? '',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900)),
                              subtitle: Text(lib['desc'] ?? '',
                                  style: const TextStyle(
                                      fontSize: 10.5, color: Colors.white60)),
                              trailing: OutlinedButton.icon(
                                onPressed: () => _openLibraryUrl(
                                    lib['host'] ?? '', lib['path'] ?? '/'),
                                icon: const Icon(Icons.open_in_new_rounded,
                                    size: 13),
                                label: const Text('Explorar',
                                    style: TextStyle(fontSize: 10.5)),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ] else ...[
                Expanded(
                  child: _history.isEmpty
                      ? const Center(
                          child: Text('Nenhum item no histórico ainda.',
                              style: TextStyle(
                                  color: Colors.white54, fontSize: 12)))
                      : ListView.separated(
                          itemCount: _history.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1, color: Colors.white12),
                          itemBuilder: (ctx, i) {
                            final h = _history[i];
                            final bool isDownloaded = h.localPath != null &&
                                File(h.localPath!).existsSync();
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                  isDownloaded
                                      ? Icons.offline_pin_rounded
                                      : Icons.cloud_outlined,
                                  color: isDownloaded
                                      ? Colors.greenAccent
                                      : Colors.white54),
                              title: Text(h.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12)),
                              subtitle: Text(
                                  isDownloaded
                                      ? 'Guardado offline no aparelho'
                                      : 'Apenas no histórico (0 MB)',
                                  style: const TextStyle(
                                      fontSize: 10, color: Colors.white54)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isDownloaded)
                                    IconButton(
                                      tooltip:
                                          'Excluir ficheiro para libertar espaço',
                                      icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: Colors.redAccent,
                                          size: 20),
                                      onPressed: () async {
                                        await DeckMediaHub
                                            .deleteLocalFileKeepHistory(h.id);
                                        _refreshHistoryAndCache();
                                      },
                                    ),
                                  TextButton(
                                    onPressed: () async {
                                      final restored = await DeckMediaHub
                                          .recordAndOptionallyDownload(
                                        title: h.title,
                                        type: h.type,
                                        remoteUrl: h.remoteUrl,
                                        downloadOffline: true,
                                      );
                                      if (mounted) {
                                        Navigator.pop(context, restored);
                                      }
                                    },
                                    child: const Text('Usar',
                                        style: TextStyle(fontSize: 11)),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
