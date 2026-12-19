import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'app_data.dart';
import 'deck_media_search.dart';
import 'deck_pro_keycaps.dart';

class ElgatoKeyInspectorDialog {
  static Future<Map<String, dynamic>?> show({
    required BuildContext context,
    Map<String, dynamic>? existing,
    required AudioPlayer deckAudioPlayer,
    required AudioRecorder deckRecorder,
    required Map<String, Map<String, dynamic>> logoCatalog,
    required List<Map<String, String>> offlineSynthCatalog,
    required Future<void> Function({String? audioPath, String? ttsText, String synthId}) onPreviewAudio,
  }) async {
    final isEditing = existing != null;
    final data = existing != null ? Map<String, dynamic>.from(existing) : <String, dynamic>{};

    final labelCtrl = TextEditingController(text: (data['label'] ?? '').toString());
    final targetUrlCtrl = TextEditingController(text: (data['targetUrl'] ?? '').toString());
    final ttsCtrl = TextEditingController(text: (data['ttsText'] ?? '').toString());
    final descCtrl = TextEditingController(text: (data['scenePreview'] ?? '').toString());
    final imgUrlCtrl = TextEditingController(
      text: (data['imagePath'] ?? '').toString().startsWith('http') ? data['imagePath'].toString() : '',
    );

    String selectedCmd = (data['cmd'] ?? 'open_url').toString();
    String selectedIconKey = (data['iconKey'] ?? 'tiktok').toString();
    String selectedSynthId = (data['synthId'] ?? 'click').toString();
    String titleAlign = (data['titleAlign'] ?? 'bottom').toString(); // 'top', 'center', 'bottom'
    int selectedColor = (data['colorVal'] as int?) ?? 0xFF1E78FF;
    int selectedGlowColor = (data['glowColor'] as int?) ?? 0xFF22C55E;
    bool isContinuous = data['isContinuous'] == true;
    String? imagePath = data['imagePath']?.toString();
    String? soundPath = data['soundPath']?.toString();
    bool isRecordingVoice = false;

    const categories = <Map<String, dynamic>>[
      {
        'id': 'web',
        'label': '🌐 Sistema & Web',
        'actions': <Map<String, String>>[
          {'cmd': 'open_url', 'name': 'Abrir Plataforma / Site / App (TikTok, Twitch, OBS...)'},
          {'cmd': 'pc_hotkey', 'name': 'Atalho de Teclado / Macro PC (OBS / Streamlabs)'},
        ],
      },
      {
        'id': 'obs',
        'label': '🎬 OBS & Studio',
        'actions': <Map<String, String>>[
          {'cmd': 'scene_game', 'name': 'Mudar Cena: Jogo / Principal'},
          {'cmd': 'scene_cam', 'name': 'Mudar Cena: Câmara Ecrã Inteiro'},
          {'cmd': 'scene_brb', 'name': 'Mudar Cena: Pausa / BRB'},
          {'cmd': 'toggle_mute', 'name': 'Silenciar / Ativar Microfone'},
          {'cmd': 'save_clip', 'name': 'Gravar Clipe Vertical 9:16 Agora'},
          {'cmd': 'open_episode_recorder', 'name': 'Abrir Gravador de Episódios & Replay'},
        ],
      },
      {
        'id': 'audio',
        'label': '🔊 Áudio & Voz',
        'actions': <Map<String, String>>[
          {'cmd': 'play_sound_only', 'name': 'Tocar Som / Efeito / Voz TTS'},
          {'cmd': 'music_toggle', 'name': 'Música / Rádio Play / Pause'},
          {'cmd': 'music_next', 'name': 'Próxima Música / Rádio'},
        ],
      },
      {
        'id': 'live',
        'label': '✨ Overlays & Live',
        'actions': <Map<String, String>>[
          {'cmd': 'trigger_overlay', 'name': 'Disparar Overlay / Alerta / Patrocinador'},
          {'cmd': 'counter_inc', 'name': 'Contador ao Vivo (+1 na Tecla)'},
          {'cmd': 'spin_wheel', 'name': 'Girar Roleta Interativa 3D'},
          {'cmd': 'macro_show', 'name': 'Multi-Ação (Cena + Alerta + Música)'},
        ],
      },
    ];

    String activeCategory = 'web';
    for (final cat in categories) {
      final acts = cat['actions'] as List<Map<String, String>>;
      if (acts.any((a) => a['cmd'] == selectedCmd)) {
        activeCategory = cat['id'] as String;
        break;
      }
    }

    const palette = <int>[
      0xFFF8FAFC, 0xFF38BDF8, 0xFF1E78FF, 0xFF22C55E,
      0xFFEF4444, 0xFFF59E0B, 0xFFA855F7, 0xFFEC4899,
    ];

    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final currentCat = categories.firstWhere((c) => c['id'] == activeCategory);
          final currentActions = currentCat['actions'] as List<Map<String, String>>;
          if (!currentActions.any((a) => a['cmd'] == selectedCmd)) {
            selectedCmd = currentActions.first['cmd']!;
          }
          final double keyHue = HSVColor.fromColor(Color(selectedColor)).hue;

          return AlertDialog(
            backgroundColor: const Color(0xFF060C1F),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: Color(selectedGlowColor).withOpacity(0.55), width: 1.5),
            ),
            titlePadding: const EdgeInsets.fromLTRB(16, 12, 10, 4),
            title: Row(
              children: [
                const Icon(Icons.tune_rounded, color: Color(0xFF38BDF8), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isEditing ? 'Elgato Inspector · Editar Tecla' : 'Elgato Inspector · Nova Tecla',
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 19, color: Colors.white60),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            content: SizedBox(
              width: 390,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. PRÉ-VISUALIZAÇÃO LCD 3D AO VIVO (ESTILO ELGATO STREAM DECK)
                    Center(
                      child: Container(
                        width: 102,
                        height: 102,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(selectedColor), Color(selectedColor).withOpacity(0.58)],
                          ),
                          border: Border.all(color: Color(selectedGlowColor), width: 2.2),
                          boxShadow: [BoxShadow(color: Color(selectedGlowColor).withOpacity(0.45), blurRadius: 18)],
                        ),
                        child: Column(
                          mainAxisAlignment: titleAlign == 'top'
                              ? MainAxisAlignment.start
                              : (titleAlign == 'center' ? MainAxisAlignment.center : MainAxisAlignment.end),
                          children: [
                            if (titleAlign == 'top')
                              Text(
                                labelCtrl.text.isEmpty ? 'TECLA PRO' : labelCtrl.text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Colors.white, shadows: [Shadow(color: Colors.black87, blurRadius: 6)]),
                              ),
                            if (titleAlign != 'center') const Spacer(),
                            if (imagePath != null && imagePath!.startsWith('http'))
                              Image.network(imagePath!, width: 40, height: 40, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.bolt, color: Colors.white, size: 36))
                            else if (imagePath != null && imagePath!.isNotEmpty && File(imagePath!).existsSync())
                              Image.file(File(imagePath!), width: 40, height: 40, fit: BoxFit.contain)
                            else
                              DeckProKeycaps.buildBrandVectorGraphic(
                                selectedIconKey,
                                40,
                                fallbackIcon: (logoCatalog[selectedIconKey]?['icon'] as IconData?) ?? Icons.bolt_rounded,
                              ),
                            if (titleAlign != 'center') const Spacer(),
                            if (titleAlign != 'top')
                              Text(
                                labelCtrl.text.isEmpty ? 'TECLA PRO' : labelCtrl.text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Colors.white, shadows: [Shadow(color: Colors.black87, blurRadius: 6)]),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 2. SEPARADORES DE CATEGORIAS ESTILO ELGATO
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                                             children: categories.map((cat) {
                        final sel = cat['id'] == activeCategory;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(cat['label'] as String, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                            selected: sel,
                            selectedColor: const Color(0xFF1E78FF),
                            onSelected: (_) => setDlg(() {
                              activeCategory = cat['id'] as String;
                              final list = cat['actions'] as List<Map<String, String>>;
                              selectedCmd = list.first['cmd']!;
                            }),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: selectedCmd,
                    dropdownColor: const Color(0xFF030612),
                    decoration: const InputDecoration(labelText: 'Ação da Tecla', isDense: true),
                    items: currentActions.map((a) => DropdownMenuItem(value: a['cmd'], child: Text(a['name']!, style: const TextStyle(fontSize: 12)))).toList(),
                    onChanged: (v) => setDlg(() => selectedCmd = v ?? selectedCmd),
                  ),

                    // 4. PARÂMETROS DA AÇÃO (URL / ATALHO PC / SOM / TTS)
                    if (selectedCmd == 'open_url' || selectedCmd == 'pc_hotkey') ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: targetUrlCtrl,
                        decoration: InputDecoration(
                          labelText: selectedCmd == 'open_url'
                              ? 'URL da Plataforma / Canal (ex: https://tiktok.com)'
                              : 'Tecla / Atalho PC (ex: CTRL+SHIFT+M ou F13)',
                          isDense: true,
                        ),
                      ),
                      if (selectedCmd == 'open_url') ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: const [
                            {'label': 'TikTok', 'url': 'https://tiktok.com', 'icon': 'tiktok'},
                            {'label': 'Twitch', 'url': 'https://twitch.tv', 'icon': 'twitch'},
                            {'label': 'YouTube', 'url': 'https://youtube.com', 'icon': 'youtube'},
                            {'label': 'Kick', 'url': 'https://kick.com', 'icon': 'kick'},
                            {'label': 'Discord', 'url': 'https://discord.com', 'icon': 'discord'},
                            {'label': 'Spotify', 'url': 'https://spotify.com', 'icon': 'spotify'},
                            {'label': 'Instagram', 'url': 'https://instagram.com', 'icon': 'insta'},
                          ].map((p) => ActionChip(
                                label: Text(p['label']!, style: const TextStyle(fontSize: 10.5)),
                                onPressed: () => setDlg(() {
                                  targetUrlCtrl.text = p['url']!;
                                  selectedIconKey = p['icon']!;
                                  if (labelCtrl.text.trim().isEmpty) labelCtrl.text = p['label']!;
                                }),
                              )).toList(),
                        ),
                      ],
                    ],

                    const Divider(height: 18),

                    // 5. TÍTULO & POSIÇÃO ESTILO ELGATO (TOPO / CENTRO / BASE)
                    TextField(
                      controller: labelCtrl,
                      onChanged: (_) => setDlg(() {}),
                      decoration: const InputDecoration(labelText: 'Título da Tecla', isDense: true),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Text('Posição do Texto:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(value: 'top', label: Text('Topo', style: TextStyle(fontSize: 11))),
                              ButtonSegment(value: 'center', label: Text('Centro', style: TextStyle(fontSize: 11))),
                              ButtonSegment(value: 'bottom', label: Text('Base', style: TextStyle(fontSize: 11))),
                            ],
                            selected: {titleAlign},
                            onSelectionChanged: (s) => setDlg(() => titleAlign = s.first),
                          ),
                        ),
                      ],
                    ),

                    const Divider(height: 18),

                    // 6. ÍCONE LCD / GIF / IMAGEM
                    const Text('Ícone Oficial / GIF / Imagem:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: DeckProKeycaps.presets.map((preset) {
                        final sel = selectedIconKey == preset.id && (imagePath == null || imagePath!.isEmpty);
                        final fallback = (logoCatalog[preset.id]?['icon'] as IconData?) ?? Icons.bolt_rounded;
                        return Tooltip(
                          message: preset.label,
                          child: InkWell(
                            onTap: () => setDlg(() {
                              selectedIconKey = preset.id;
                              selectedColor = preset.bgColor.value;
                              imagePath = null;
                            }),
                            child: Container(
                              width: 36,
                              height: 36,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [preset.bgColor, preset.bgColor2 ?? preset.bgColor],
                                ),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: sel ? Colors.white : Colors.white24, width: sel ? 2.2 : 1.0),
                              ),
                              child: DeckProKeycaps.buildBrandVectorGraphic(preset.id, 20, fallbackIcon: fallback),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final picked = await DeckMediaHub.openMediaPickerSheet(context, initialType: 'icon');
                              if (picked != null) {
                                setDlg(() => imagePath = picked.localPath ?? picked.remoteUrl);
                              }
                            },
                            icon: const Icon(Icons.search_rounded, size: 15),
                            label: const Text('Logos Online (200k)', style: TextStyle(fontSize: 11)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final picked = await OnlineMediaRepository.openOnlineLibraryPicker(context, initialTab: 'gifs');
                              if (picked != null && picked['url'] != null) setDlg(() => imagePath = picked['url']);
                            },
                            icon: const Icon(Icons.cloud_download_outlined, size: 15),
                            label: const Text('Baixar Logo/GIF', style: TextStyle(fontSize: 11)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: imgUrlCtrl,
                      decoration: const InputDecoration(labelText: 'Ou cola URL de Logo PNG/GIF da Internet', isDense: true),
                      onChanged: (v) {
                        if (v.trim().startsWith('http')) setDlg(() => imagePath = v.trim());
                      },
                    ),

                    const Divider(height: 18),

                    // 7. ÁUDIO, VOZ & TTS
                    const Text('🔊 Som / Efeito / Voz TTS:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedSynthId,
                            dropdownColor: const Color(0xFF030612),
                            decoration: const InputDecoration(isDense: true),
                            items: offlineSynthCatalog.map((s) => DropdownMenuItem(value: s['id'], child: Text(s['name']!, style: const TextStyle(fontSize: 12)))).toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setDlg(() {
                                  selectedSynthId = v;
                                  soundPath = null;
                                });
                                onPreviewAudio(synthId: v);
                              }
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: 'Ouvir Som',
                          icon: const Icon(Icons.play_circle_fill_rounded, color: Colors.greenAccent, size: 28),
                          onPressed: () => onPreviewAudio(audioPath: soundPath, synthId: selectedSynthId),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () async {
                            final picked = await DeckMediaHub.openMediaPickerSheet(
                              context,
                              initialType: 'sound',
                              previewPlayer: deckAudioPlayer,
                            );
                            if (picked != null) {
                                setDlg(() => soundPath = picked.localPath ?? picked.remoteUrl);
                            }
                          },
                          icon: const Icon(Icons.library_music_rounded, size: 15),
                          label: const Text('Sons Online & Memes', style: TextStyle(fontSize: 11)),
                        ),
                        ElevatedButton.icon(
                          onPressed: () async {
                            if (!isRecordingVoice) {
                              if (await deckRecorder.hasPermission()) {
                                final dir = await getApplicationDocumentsDirectory();
                                await deckRecorder.start(const RecordConfig(), path: '${dir.path}/deck_voice_${DateTime.now().millisecondsSinceEpoch}.m4a');
                                setDlg(() => isRecordingVoice = true);
                              }
                            } else {
                              final saved = await deckRecorder.stop();
                              setDlg(() {
                                isRecordingVoice = false;
                                if (saved != null) soundPath = saved;
                              });
                            }
                          },
                          icon: Icon(isRecordingVoice ? Icons.stop : Icons.mic, size: 15),
                          label: Text(isRecordingVoice ? 'Parar' : 'Gravar Voz', style: const TextStyle(fontSize: 11)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(controller: ttsCtrl, decoration: const InputDecoration(labelText: '🗣️ Frase Falada pela Voz TTS (Opcional)', isDense: true)),
                    const SizedBox(height: 8),
                    TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Descrição na Pré-visualização', isDense: true)),

                    const Divider(height: 18),

                    // 8. COR DA TECLA & MODO CONTÍNUO
                    const Text('Cor da Tecla LCD:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: palette.map((c) => GestureDetector(
                            onTap: () => setDlg(() => selectedColor = c),
                            child: CircleAvatar(
                              radius: 12,
                              backgroundColor: Color(c),
                              child: selectedColor == c ? Icon(Icons.check, size: 14, color: c == 0xFFF8FAFC ? Colors.black : Colors.white) : null,
                            ),
                          )).toList(),
                    ),
                    Slider(
                      value: keyHue,
                      min: 0.0,
                      max: 360.0,
                      activeColor: HSVColor.fromAHSV(1.0, keyHue, 0.90, 1.0).toColor(),
                      onChanged: (h) => setDlg(() => selectedColor = HSVColor.fromAHSV(1.0, h, 0.90, 1.0).toColor().value),
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Manter Luz Acesa Enquanto Ativa', style: TextStyle(fontSize: 11.5)),
                      value: isContinuous,
                      onChanged: (v) => setDlg(() => isContinuous = v),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              if (isEditing)
                TextButton(
                  onPressed: () => Navigator.pop(ctx, <String, dynamic>{'__delete': true}),
                  child: const Text('Remover', style: TextStyle(color: Colors.redAccent)),
                ),
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              ElevatedButton(
                onPressed: () {
                  final isScene = selectedCmd.startsWith('scene_');
                  Navigator.pop(ctx, <String, dynamic>{
                    'label': labelCtrl.text.trim().isEmpty ? 'Tecla Pro' : labelCtrl.text.trim(),
                    'cmd': selectedCmd,
                    'targetUrl': targetUrlCtrl.text.trim(),
                    'titleAlign': titleAlign,
                    'val': 'true',
                    'counterVal': data['counterVal'] ?? 0,
                    'iconKey': selectedIconKey,
                    'synthId': selectedSynthId,
                    'colorVal': selectedColor,
                    'glowColor': selectedGlowColor,
                    'isContinuous': isContinuous || isScene,
                    'sceneGroup': isScene,
                    'imagePath': imagePath,
                    'soundPath': soundPath,
                    'ttsText': ttsCtrl.text.trim(),
                    'scenePreview': descCtrl.text.trim().isEmpty ? 'Ação "${labelCtrl.text.trim()}" ativada!' : descCtrl.text.trim(),
                  });
                },
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      ),
    );
  }
}
