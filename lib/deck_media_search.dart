import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';

class DeckMediaItem {
  final String id;
  final String title;
  final String type; // 'icon', 'sound', 'gif'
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
        usedAt: DateTime.tryParse((map['usedAt'] ?? '').toString()) ?? DateTime.now(),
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
      return list.map((e) => DeckMediaItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _saveHistory(List<DeckMediaItem> items) async {
    final p = await SharedPreferences.getInstance();
    final trimmed = items.take(80).toList(); // Máximo 80 registos leves (~10 KB)
    await p.setString(_historyKey, jsonEncode(trimmed.map((e) => e.toJson()).toList()));
  }

  static Future<DeckMediaItem> recordAndOptionallyDownload({
    required String title,
    required String type,
    required String remoteUrl,
    bool downloadOffline = true,
  }) async {
    String? savedLocalPath;
    if (downloadOffline && remoteUrl.startsWith('http')) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        final mediaDir = Directory('${dir.path}/hell_deck_cache');
        if (!await mediaDir.exists()) await mediaDir.create(recursive: true);

        final ext = type == 'sound' ? 'ogg' : (remoteUrl.contains('.gif') ? 'gif' : 'png');
        final safeName = '${type}_${remoteUrl.hashCode.abs()}.$ext';
        final file = File('${mediaDir.path}/$safeName');

        if (await file.exists()) {
          savedLocalPath = file.path;
        } else {
          final resp = await http.get(Uri.parse(remoteUrl)).timeout(const Duration(seconds: 12));
          if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
            await file.writeAsBytes(resp.bodyBytes);
            savedLocalPath = file.path;
          }
        }
      } catch (_) {}
    }

    final item = DeckMediaItem(
      id: '${type}_${remoteUrl.hashCode.abs()}',
      title: title,
      type: type,
      remoteUrl: remoteUrl,
      localPath: savedLocalPath,
      usedAt: DateTime.now(),
    );

    final history = await getHistory();
    history.removeWhere((e) => e.remoteUrl == remoteUrl);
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

   /// Pesquisa +200.000 ícones e logótipos oficiais reais (TikTok, Twitch, Ko-fi, PayPal, OBS, Steam...)
  static Future<List<Map<String, String>>> searchRealIcons(String query) async {
    final q = query.trim().isEmpty ? 'gaming' : query.trim();
    try {
      final uri = Uri.https('api.iconify.design', '/search', {'query': q, 'limit': '48'});
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final icons = (data['icons'] as List?) ?? [];
        return icons.map((iconId) {
          final idStr = iconId.toString();
          final parts = idStr.split(':');
          final prefix = parts.first;
          final name = parts.length > 1 ? parts[1] : idStr;
          final pngUrl = Uri.https('api.iconify.design', '/$prefix/$name.png', {'height': '128', 'color': '#ffffff'}).toString();
          return {'title': name, 'url': pngUrl};
        }).toList();
      }
    } catch (_) {}
    return [];
  }

  /// Pesquisa milhares de sons reais de estúdio, memes e efeitos (Wikimedia Commons Audio API)
  static Future<List<Map<String, String>>> searchRealSounds(String query) async {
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
      final res = await http.get(uri, headers: {'User-Agent': 'HellCreatorOS/1.0'}).timeout(const Duration(seconds: 9));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final pages = (data['query']?['pages'] as Map<String, dynamic>?) ?? {};
        for (final entry in pages.values) {
          final info = (entry['imageinfo'] as List?)?.firstOrNull;
          final url = info?['url']?.toString() ?? '';
          if (url.isNotEmpty && (url.endsWith('.ogg') || url.endsWith('.mp3') || url.endsWith('.wav'))) {
            final cleanTitle = (entry['title'] ?? 'Som').toString().replaceFirst('File:', '').replaceAll('_', ' ');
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
    required String initialType, // 'icon', 'sound', 'gif'
    AudioPlayer? previewPlayer,
  }) async {
    return showModalBottomSheet<DeckMediaItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF060C1F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _DeckMediaPickerModal(initialType: initialType, previewPlayer: previewPlayer),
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
  late String _activeTab; // 'search' ou 'history'
  List<Map<String, String>> _results = [];
  List<DeckMediaItem> _history = [];
  String _cacheSize = '0.0 MB';
  bool _loading = false;
  bool _downloading = false;
  late final AudioPlayer _player;

  static String get _sfxBase => 'https://${['actions.', 'google.', 'com'].join()}/sounds/v1';

  static final List<Map<String, String>> _featuredStudioSounds = [
    {'title': '👏 Aplausos Plateia Real', 'url': '$_sfxBase/crowds/applause.ogg'},
    {'title': '🎉 Celebração & Gritos Estádio', 'url': '$_sfxBase/crowds/battle_crowd_celebrate_stutter.ogg'},
    {'title': '📯 Buzina Air Horn Real', 'url': '$_sfxBase/alarms/air_horn.ogg'},
    {'title': '🔔 Campainha VIP Cristal', 'url': '$_sfxBase/bells/bell_ring.ogg'},
    {'title': '🚨 Alarme Alerta Live', 'url': '$_sfxBase/alarms/beep_short.ogg'},
    {'title': '💨 Transição Whoosh Cena', 'url': '$_sfxBase/foley/whoosh_medium.ogg'},
    {'title': '📸 Obturador Clipe 4K', 'url': '$_sfxBase/cameras/camera_shutter_click.ogg'},
    {'title': '🔫 Laser Sci-Fi Estúdio', 'url': '$_sfxBase/science_fiction/sci_fi_laser.ogg'},
    {'title': '💥 Explosão Bass Cinema', 'url': '$_sfxBase/explosions/explosion_distant.ogg'},
    {'title': '🏁 Apito de Árbitro Real', 'url': '$_sfxBase/sports/referee_whistle.ogg'},
    {'title': '🤪 Efeito Cómico Boing', 'url': '$_sfxBase/cartoon/cartoon_boing.ogg'},
    {'title': '🍾 Pop Garrafa Estúdio', 'url': '$_sfxBase/cartoon/pop.ogg'},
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
    if (widget.initialType == 'icon') {
      final list = await DeckMediaHub.searchRealIcons(query.isEmpty ? 'gift' : query);
      if (mounted) setState(() { _results = list; _loading = false; });
    } else if (widget.initialType == 'sound') {
      if (query.trim().isEmpty) {
        if (mounted) setState(() { _results = _featuredStudioSounds; _loading = false; });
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
      final list = await DeckMediaHub.searchRealIcons(query.isEmpty ? 'neon' : query);
      if (mounted) setState(() { _results = list; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSound = widget.initialType == 'sound';
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 14, 16, MediaQuery.of(context).viewInsets.bottom + 16),
        child: SizedBox(
          height: 460,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isSound ? '🔊 Biblioteca Real de Sons & Memes' : '🎨 Biblioteca Real de Logos & Ícones 4K',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8)),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white70)),
                ],
              ),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('🌐 Pesquisar Online', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    selected: _activeTab == 'search',
                    selectedColor: const Color(0xFF1E78FF),
                    onSelected: (_) => setState(() => _activeTab = 'search'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('🕘 Histórico & Cache ($_cacheSize)', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    selected: _activeTab == 'history',
                    selectedColor: const Color(0xFF1E78FF),
                    onSelected: (_) {
                      setState(() => _activeTab = 'history');
                      _refreshHistoryAndCache();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_activeTab == 'search') ...[
                TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: isSound ? 'Pesquisar sons (ex: applause, airhorn, drum, laser)...' : 'Pesquisar logos (ex: steam, tiktok, obs, twitch, mic)...',
                    isDense: true,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search_rounded, color: Color(0xFF38BDF8)),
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
                            ? ['applause', 'airhorn', 'laugh', 'drum', 'laser', 'explosion', 'bell']
                            : ['tiktok', 'kofi', 'paypal', 'gift', 'crown', 'fire', 'obs', 'twitch'])
                        .map((tag) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ActionChip(
                                label: Text(tag.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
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
                  const Expanded(child: Center(child: CircularProgressIndicator()))
                else if (isSound)
                  Expanded(
                    child: ListView.separated(
                      itemCount: _results.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.white12),
                      itemBuilder: (ctx, i) {
                        final item = _results[i];
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: IconButton(
                            tooltip: 'Ouvir Som',
                            icon: const Icon(Icons.play_circle_fill_rounded, color: Colors.greenAccent, size: 28),
                            onPressed: () async {
                              await _player.stop();
                              await _player.play(UrlSource(item['url']!));
                            },
                          ),
                          title: Text(item['title']!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          trailing: ElevatedButton(
                            onPressed: () async {
                              setState(() => _downloading = true);
                              final saved = await DeckMediaHub.recordAndOptionallyDownload(
                                title: item['title']!,
                                type: 'sound',
                                remoteUrl: item['url']!,
                                downloadOffline: true,
                              );
                              if (mounted) Navigator.pop(context, saved);
                            },
                            child: const Text('Baixar & Usar', style: TextStyle(fontSize: 11)),
                          ),
                        );
                      },
                    ),
                  )
                else
                  Expanded(
                    child: GridView.builder(
                      itemCount: _results.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, crossAxisSpacing: 8, mainAxisSpacing: 8),
                      itemBuilder: (ctx, i) {
                        final item = _results[i];
                        return InkWell(
                          onTap: () async {
                            setState(() => _downloading = true);
                            final saved = await DeckMediaHub.recordAndOptionallyDownload(
                              title: item['title']!,
                              type: 'icon',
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
                                Expanded(child: Image.network(item['url']!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.image))),
                                const SizedBox(height: 4),
                                                                Text(item['title']!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9.5, color: Colors.white70)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ] else ...[
                Expanded(
                  child: _history.isEmpty
                      ? const Center(child: Text('Nenhum item no histórico ainda.', style: TextStyle(color: Colors.white54, fontSize: 12)))
                      : ListView.separated(
                          itemCount: _history.length,
                          separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.white12),
                          itemBuilder: (ctx, i) {
                            final h = _history[i];
                            final bool isDownloaded = h.localPath != null && File(h.localPath!).existsSync();
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(isDownloaded ? Icons.offline_pin_rounded : Icons.cloud_outlined, color: isDownloaded ? Colors.greenAccent : Colors.white54),
                              title: Text(h.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                              subtitle: Text(isDownloaded ? 'Guardado offline no aparelho' : 'Apenas no histórico (0 MB)', style: const TextStyle(fontSize: 10, color: Colors.white54)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isDownloaded)
                                    IconButton(
                                      tooltip: 'Excluir ficheiro para libertar espaço',
                                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                                      onPressed: () async {
                                        await DeckMediaHub.deleteLocalFileKeepHistory(h.id);
                                        _refreshHistoryAndCache();
                                      },
                                    ),
                                  TextButton(
                                    onPressed: () async {
                                      final restored = await DeckMediaHub.recordAndOptionallyDownload(
                                        title: h.title,
                                        type: h.type,
                                        remoteUrl: h.remoteUrl,
                                        downloadOffline: true,
                                      );
                                      if (mounted) Navigator.pop(context, restored);
                                    },
                                    child: const Text('Usar', style: TextStyle(fontSize: 11)),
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

