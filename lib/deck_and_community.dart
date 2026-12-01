import 'episode_recorder_studio.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:url_launcher/url_launcher.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'deck_media_search.dart';
import 'app_data.dart';
import 'live_connectors.dart';


class StreamDeckScreen extends StatefulWidget {
  final IO.Socket socket;
  final String activeRoom;
  final String? generatedCode;
  final String? pairedRoom;
  final bool isMuted;
  final VoidCallback onToggleMute;
  final VoidCallback onGenerateCode;
  final Function(String) onJoinWithCode;
  final Function(String, dynamic) onSendCommand;
  final VoidCallback onMinimizeDeck;

  const StreamDeckScreen({
    super.key,
    required this.socket,
    required this.activeRoom,
    this.generatedCode,
    this.pairedRoom,
    required this.isMuted,
    required this.onToggleMute,
    required this.onGenerateCode,
    required this.onJoinWithCode,
    required this.onSendCommand,
    required this.onMinimizeDeck,
  });

  @override
  State<StreamDeckScreen> createState() => _StreamDeckScreenState();
}

class _StreamDeckScreenState extends State<StreamDeckScreen> with SingleTickerProviderStateMixin {
  int _cols = 4;
  int _rows = 3;
  final Map<int, bool> _activeContinuousStates = <int, bool>{1: true};
  final AudioPlayer _deckAudioPlayer = AudioPlayer();
  final FlutterTts _deckTts = FlutterTts();
  final AudioRecorder _deckRecorder = AudioRecorder();

  bool _borderlessFullMode = false;
  bool _previewPopupEnabled = true;

  // Predefinições Clean & Premium OLED 4K QHD+
  String _bgThemeMode = 'oled_black'; // 'oled_black', 'gradient_blue', 'gradient_purple', 'rgb_wave'
  String _keyRgbMode = 'off'; // 'off', 'ripple', 'aurora', 'radar', 'plasma', 'pulse', 'starlight', 'wave', 'scanline', 'matrix'
  String _keyRgbZone = 'both'; // 'both', 'borders', 'inside'
  double _rgbBrightness = 0.65; // 0.0 a 1.0
  double _rgbSpeed = 1.0; // 0.2x a 3.0x
  double _keyGlassFrost = 0.22; // 0.0 (100% transparente) a 1.0 (vidro fosco 3D)
  bool _useGlobalKeyColor = true;
  int _globalKeyColorVal = 0xFFF8FAFC;
  int _customBgColorVal = 0xFF02040A; // Preto Profundo OLED por defeito

  int? _rippleOriginIndex;
  DateTime? _rippleStartTime;

  late AnimationController _rgbCtrl;
  final PageController _pageCtrl = PageController();
  int _currentPage = 0;

  final Map<String, Map<String, dynamic>> _logoCatalog = <String, Map<String, dynamic>>{
    'bolt': {'icon': Icons.bolt_rounded, 'label': 'Raio'},
    'obs': {'icon': Icons.album_rounded, 'label': 'OBS Studio'},
    'twitch': {'icon': Icons.live_tv_rounded, 'label': 'Twitch'},
    'youtube': {'icon': Icons.play_circle_fill_rounded, 'label': 'YouTube'},
    'tiktok': {'icon': Icons.music_video_rounded, 'label': 'TikTok'},
    'kick': {'icon': Icons.sports_mma_rounded, 'label': 'Kick'},
    'discord': {'icon': Icons.headset_mic_rounded, 'label': 'Discord'},
    'spotify': {'icon': Icons.graphic_eq_rounded, 'label': 'Spotify'},
    'ps': {'icon': Icons.sports_esports_rounded, 'label': 'PlayStation'},
    'xbox': {'icon': Icons.gamepad_rounded, 'label': 'Xbox / PC'},
    'steam': {'icon': Icons.rocket_launch_rounded, 'label': 'Steam'},
    'mic': {'icon': Icons.mic_rounded, 'label': 'Mic Pro'},
    'scene': {'icon': Icons.videocam_rounded, 'label': 'Câmara 4K'},
    'pause': {'icon': Icons.pause_circle_filled_rounded, 'label': 'Pausa BRB'},
    'clip': {'icon': Icons.movie_creation_rounded, 'label': 'Clipe 9:16'},
    'rec': {'icon': Icons.fiber_manual_record_rounded, 'label': 'Gravar'},
    'music': {'icon': Icons.music_note_rounded, 'label': 'Música'},
    'skip': {'icon': Icons.skip_next_rounded, 'label': 'Seguinte'},
    'clap': {'icon': Icons.celebration_rounded, 'label': 'Aplausos'},
    'horn': {'icon': Icons.campaign_rounded, 'label': 'Buzina'},
    'wheel': {'icon': Icons.casino_rounded, 'label': 'Roleta'},
    'vip': {'icon': Icons.workspace_premium_rounded, 'label': 'Coroa VIP'},
    'alert': {'icon': Icons.notifications_active_rounded, 'label': 'Alerta'},
    'fire': {'icon': Icons.local_fire_department_rounded, 'label': 'Fogo Hype'},
    'trophy': {'icon': Icons.emoji_events_rounded, 'label': 'Contador'},
  };

  late List<Map<String, dynamic>> _buttons;

  void _applyRgbSpeed(double speed) {
    _rgbSpeed = speed.clamp(0.2, 3.0);
    final int ms = (4000 / _rgbSpeed).round().clamp(800, 20000);
    _rgbCtrl.duration = Duration(milliseconds: ms);
    if (_rgbCtrl.isAnimating) {
      _rgbCtrl.repeat();
    }
  }

  @override
  void initState() {
    super.initState();
    _rgbCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    _buttons = _defaultButtons();
    _loadDeckPrefs();
    _bindRealtimeSync();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndShowDeckTutorial());
  }

  List<Map<String, dynamic>> _defaultButtons() => <Map<String, dynamic>>[
        {'label': 'CORTAR SOM', 'cmd': 'toggle_mute', 'val': '', 'iconKey': 'mic', 'colorVal': 0xFFEF4444, 'glowColor': 0xFFEF4444, 'isContinuous': true, 'sceneGroup': false, 'synthId': 'click', 'scenePreview': '🔇 Microfone silenciado/reativado na transmissão.'},
        {'label': 'CENA LIVE', 'cmd': 'scene_game', 'val': 'game', 'iconKey': 'obs', 'colorVal': 0xFFF8FAFC, 'glowColor': 0xFF22C55E, 'isContinuous': true, 'sceneGroup': true, 'synthId': 'whoosh', 'scenePreview': '🎮 Transição para a Cena Principal da Live!'},
        {'label': 'CÂMARA FULL', 'cmd': 'scene_cam', 'val': 'cam', 'iconKey': 'scene', 'colorVal': 0xFFF8FAFC, 'glowColor': 0xFF22C55E, 'isContinuous': true, 'sceneGroup': true, 'synthId': 'whoosh', 'scenePreview': '📷 Câmara em Ecrã Inteiro destacada.'},
        {'label': 'PAUSA / BRB', 'cmd': 'scene_brb', 'val': 'brb', 'iconKey': 'pause', 'colorVal': 0xFFF59E0B, 'glowColor': 0xFF22C55E, 'isContinuous': true, 'sceneGroup': true, 'synthId': 'click', 'scenePreview': '⏸️ Ecrã de Pausa (Volto Já) ativo.'},
        {'label': 'PLAY / PAUSE', 'cmd': 'music_toggle', 'val': '', 'iconKey': 'spotify', 'colorVal': 0xFFF8FAFC, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'synthId': 'click', 'scenePreview': '🎵 Música / Rádio alternada.'},
        {'label': 'CRIAR CLIPE', 'cmd': 'save_clip', 'val': '', 'iconKey': 'clip', 'colorVal': 0xFFF43F5E, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'synthId': 'clip', 'scenePreview': '🎬 Últimos 30s guardados em formato Vertical 9:16!'},
        {'label': 'APLAUSOS', 'cmd': 'sound_clap', 'val': '', 'iconKey': 'clap', 'colorVal': 0xFFF8FAFC, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'synthId': 'clap', 'scenePreview': '👏 Aplausos reais disparados na live!'},
        {'label': 'BUZINA MLG', 'cmd': 'sound_horn', 'val': '', 'iconKey': 'horn', 'colorVal': 0xFFF97316, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'synthId': 'horn', 'scenePreview': '📯 Buzina Air Horn disparada na live!'},
        {'label': 'GIRAR ROLETA', 'cmd': 'spin_wheel', 'val': '', 'iconKey': 'wheel', 'colorVal': 0xFFF8FAFC, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'synthId': 'wheel', 'scenePreview': '🎡 Roleta 3D interativa a girar!'},
        {'label': 'VITÓRIAS', 'cmd': 'counter_inc', 'val': '0', 'counterVal': 0, 'iconKey': 'trophy', 'colorVal': 0xFF38BDF8, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'synthId': 'coin', 'scenePreview': '🏆 Contador atualizado no overlay da live!'},
        {'label': 'INICIAR SHOW', 'cmd': 'macro_show', 'val': '', 'iconKey': 'tiktok', 'colorVal': 0xFFEC4899, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'synthId': 'fanfare', 'scenePreview': '🚀 Cadeia de Ações: Cena Live + Música + Alerta Hype!'},
      ];

  Future<void> _loadDeckPrefs() async {
    final p = await SharedPreferences.getInstance();
    final rawBtns = p.getString('hell_streamdeck_buttons_v8');
    if (rawBtns != null && rawBtns.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawBtns) as List;
        _buttons = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _cols = p.getInt('hell_deck_cols_v8') ?? 4;
        _rows = p.getInt('hell_deck_rows_v8') ?? 3;
        _bgThemeMode = p.getString('hell_deck_bg_v8') ?? 'custom_color';
        _customBgColorVal = p.getInt('hell_deck_bg_col_v8') ?? 0xFF02040A;
        _keyRgbMode = p.getString('hell_deck_key_rgb_v8') ?? 'off';
        _keyRgbZone = p.getString('hell_deck_key_zone_v8') ?? 'both';
        _rgbBrightness = p.getDouble('hell_deck_rgb_bright_v8') ?? 0.65;
        _keyGlassFrost = p.getDouble('hell_deck_glass_frost_v8') ?? 0.22;
        _applyRgbSpeed(p.getDouble('hell_deck_rgb_speed_v8') ?? 1.0);
        _useGlobalKeyColor = p.getBool('hell_deck_use_global_col_v8') ?? true;
        _globalKeyColorVal = p.getInt('hell_deck_global_col_v8') ?? 0xFFF8FAFC;
        _previewPopupEnabled = p.getBool('hell_deck_prev_v8') ?? true;
      });
    }
  }

  Future<void> _saveDeckPrefs() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('hell_streamdeck_buttons_v8', jsonEncode(_buttons));
    await p.setInt('hell_deck_cols_v8', _cols);
    await p.setInt('hell_deck_rows_v8', _rows);
    await p.setString('hell_deck_bg_v8', _bgThemeMode);
    await p.setInt('hell_deck_bg_col_v8', _customBgColorVal);
    await p.setString('hell_deck_key_rgb_v8', _keyRgbMode);
    await p.setString('hell_deck_key_zone_v8', _keyRgbZone);
    await p.setDouble('hell_deck_rgb_bright_v8', _rgbBrightness);
    await p.setDouble('hell_deck_glass_frost_v8', _keyGlassFrost);
    await p.setDouble('hell_deck_rgb_speed_v8', _rgbSpeed);
    await p.setBool('hell_deck_use_global_col_v8', _useGlobalKeyColor);
    await p.setInt('hell_deck_global_col_v8', _globalKeyColorVal);
    await p.setBool('hell_deck_prev_v8', _previewPopupEnabled);
  }

  Future<void> _checkAndShowDeckTutorial() async {
    final p = await SharedPreferences.getInstance();
    final hideTutorial = p.getBool('hell_deck_hide_tutorial_v3') ?? false;
    if (!hideTutorial && mounted) {
      _openDeckHelpTutorialDialog();
    }
  }

  void _openDeckHelpTutorialDialog() async {
    final p = await SharedPreferences.getInstance();
    bool dontShowAgain = p.getBool('hell_deck_hide_tutorial_v3') ?? false;
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => DefaultTabController(
          length: 3,
          child: AlertDialog(
            backgroundColor: const Color(0xFF060C1F),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFF38BDF8), width: 1.4),
            ),
            title: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(Icons.menu_book_rounded, color: Color(0xFF38BDF8)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text('Manual Pro · Stream Deck HELL', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                TabBar(
                  isScrollable: true,
                  indicatorColor: Color(0xFF38BDF8),
                  labelColor: Color(0xFF38BDF8),
                  unselectedLabelColor: Colors.white60,
                  labelStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                  tabs: [
                    Tab(text: '📱 TikTok Live & PC'),
                    Tab(text: '⚡ Funções Pro'),
                    Tab(text: '👆 Gestos & Atalhos'),
                  ],
                ),
              ],
            ),
            content: SizedBox(
              width: 380,
              height: 290,
              child: TabBarView(
                children: [
                  SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('1. LIVE NO TIKTOK (2 TELEMÓVEIS):', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Colors.pinkAccent)),
                        const SizedBox(height: 4),
                        const Text(
                          '• Instala o HELL CREATOR OS nos 2 aparelhos e entra com a mesma conta.\n'
                          '• No telemóvel principal (onde está a correr a tua live), toca no ícone de Sincronizar (⇄) para copiar o Código.\n'
                          '• No 2.º telemóvel, cola o Código e carrega em "Sincronizar Agora". Passas a disparar sons, alertas, roleta, cenas e clipes sem tocar no ecrã da câmara!',
                          style: TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.35),
                        ),
                        const Divider(height: 16),
                        const Text('2. TIKTOK LIVE STUDIO / OBS NO PC:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                        const SizedBox(height: 4),
                        Text(
                          '• No TikTok LIVE Studio ou OBS Studio do PC, adiciona uma fonte "Link / Browser" com o endereço local da app:\n'
                          '  http://${LocalObsServer.localIp}:${LocalObsServer.port}\n'
                          '• Sempre que carregares numa tecla do Stream Deck no teu telemóvel, os overlays, sons, roleta 3D e contadores aparecem ao vivo na transmissão!',
                          style: const TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  const SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('🚀 UTILIDADES PARA CRIADORES:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Colors.greenAccent)),
                        SizedBox(height: 6),
                        Text(
                          '• Cadeia de Ações (Macro Show): Um só toque muda de cena, toca som e dispara alerta hype automaticamente.\n'
                          '• Contadores ao Vivo (Vitórias / Mortes): Cada toque soma +1 na tecla e atualiza o overlay da live em tempo real.\n'
                          '• Criador de Clipes 9:16: Guarda os últimos 30s prontos para TikTok/Reels/Shorts.\n'
                          '• Gravador de Episódios (0 MB): Grava podcasts/lives em segmentos automáticos sem encher o telemóvel.\n'
                          '• Biblioteca de +25 Sons & Logos Reais: Pré-ouve efeitos sonoros offline ou baixa novos da internet.',
                          style: TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('🎛️ CONTROLOS RÁPIDOS:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Colors.amberAccent)),
                        SizedBox(height: 6),
                        Text(
                          '• Toque rápido na tecla: Executa ação + som + pré-visualização.\n'
                          '• Pressionar sem arrastar: Abre a personalização individual (ícone, logo, som, cor, voz TTS).\n'
                          '• Pressionar e arrastar: Move a tecla para qualquer posição da grelha.\n'
                          '• Ícone Lápis (topo): Abre configurações de grelha, efeitos RGB QHD+, brilho e velocidade.\n'
                          '• Afasta 2 dedos no ecrã: Entra em Ecrã Cheio sem bordas (junta 2 dedos ou F11/ESC no PC para sair).',
                          style: TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: const Color(0xFF38BDF8),
                      title: const Text('Não voltar a mostrar ao abrir', style: TextStyle(fontSize: 11)),
                      value: dontShowAgain,
                      onChanged: (v) async {
                        final val = v ?? false;
                        setDlg(() => dontShowAgain = val);
                        await p.setBool('hell_deck_hide_tutorial_v3', val);
                      },
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Fechar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _bindRealtimeSync() {
    widget.socket.on('deck_command', (data) {
      if (!mounted || data is! Map) return;
      final idx = data['index'];
      if (idx is int && idx >= 0 && idx < _buttons.length) {
        _syncButtonVisualState(idx, _buttons[idx]);
      }
    });
  }

  Future<void> _setTrueBorderlessFullScreen(bool enable) async {
    if (_borderlessFullMode == enable) return;
    setState(() => _borderlessFullMode = enable);
    if (enable) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _rgbCtrl.dispose();
    _deckAudioPlayer.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }
  void _openPairDeviceDialog() async {
    final p = await SharedPreferences.getInstance();
    bool dontShowPairGuide = p.getBool('hell_deck_hide_pair_guide_v2') ?? false;
    if (!mounted) return;

    final code = widget.generatedCode ?? 'HELL-482910';
    final codeCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF060C1F),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF38BDF8), width: 1.4),
          ),
          title: const Row(
            children: [
              Icon(Icons.sync_alt_rounded, color: Color(0xFF38BDF8)),
              SizedBox(width: 8),
              Expanded(
                child: Text('Emparelhar 2.º Equipamento', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!dontShowPairGuide) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF38BDF8).withOpacity(0.10),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.40)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('📖 COMO EMPARELHAR (1.ª VEZ):', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                        const SizedBox(height: 4),
                        const Text(
                          '1. Instala o HELL CREATOR OS no 2.º equipamento (Telemóvel, Tablet ou PC) com a mesma conta.\n'
                          '2. Copia o Código abaixo no aparelho principal (onde decorre a live) e cola-o no 2.º aparelho.\n'
                          '3. Carrega em "Sincronizar Agora" para controlar cenas, sons, roleta e gravação em simultâneo!',
                          style: TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.35),
                        ),
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          activeColor: const Color(0xFF38BDF8),
                          title: const Text('Não voltar a mostrar este guia', style: TextStyle(fontSize: 11)),
                          value: dontShowPairGuide,
                          onChanged: (v) async {
                            final val = v ?? false;
                            setDlg(() => dontShowPairGuide = val);
                            await p.setBool('hell_deck_hide_pair_guide_v2', val);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const Text('CÓDIGO DESTE EQUIPAMENTO:', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SelectableText(code, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2)),
                    ElevatedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: code));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Código copiado!')));
                      },
                      icon: const Icon(Icons.copy, size: 15),
                      label: const Text('Copiar'),
                    ),
                  ],
                ),
                const Divider(height: 22),
                TextField(
                  controller: codeCtrl,
                  decoration: InputDecoration(
                    labelText: 'Colar código do equipamento principal',
                    hintText: code,
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
            ElevatedButton(
              onPressed: () {
                if (codeCtrl.text.trim().isNotEmpty) {
                  widget.onJoinWithCode(codeCtrl.text.trim());
                  widget.socket.emit('join_room', codeCtrl.text.trim());
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('🟢 Equipamentos sincronizados em tempo real!')),
                  );
                }
              },
              child: const Text('Sincronizar Agora'),
            ),
          ],
        ),
      ),
    );
  }

  void _openDeckSettingsSheet() {
    const gridOptions = <String>['4x1', '4x2', '4x3', '4x4', '5x1', '5x2', '5x3', '5x4'];
    const bgModes = <Map<String, String>>[
      {'id': 'oled_black', 'label': '🌑 Preto Profundo OLED (Padrão Clean)'},
      {'id': 'gradient_blue', 'label': '🌌 Gradiente Azul Estúdio'},
      {'id': 'gradient_purple', 'label': '🔮 Gradiente Cyber Roxo'},
      {'id': 'rgb_wave', 'label': '🌈 Fundo RGB Onda Contínua'},
    ];
    const keyRgbModes = <Map<String, String>>[
      {'id': 'off', 'label': '⚪ Desligado (Clean / Cor Fixa da Tecla)'},
      {'id': 'ripple', 'label': '💧 Gota de Água (Ilumina ao Redor ao Tocar)'},
      {'id': 'aurora', 'label': '🌌 Aurora Boreal (Fluido OLED QHD+)'},
      {'id': 'radar', 'label': '🎯 Radar 360° (Feixe Circular Pro)'},
      {'id': 'plasma', 'label': '🔥 Fogo / Plasma Ascendente'},
      {'id': 'pulse', 'label': '💓 Pulsar (Respiração Néon Suave)'},
      {'id': 'starlight', 'label': '✨ Céu Estrelado (Cintilação OLED)'},
      {'id': 'wave', 'label': '🌊 Onda Diagonal Tecla a Tecla'},
      {'id': 'scanline', 'label': '📡 Linha a Linha (Varrimento Pro)'},
      {'id': 'matrix', 'label': '⚡ Matrix / Cyber Aleatório'},
    ];
    const keyRgbZones = <Map<String, String>>[
      {'id': 'both', 'label': '✨ Bordas + Interior da Tecla'},
      {'id': 'borders', 'label': '🔲 Apenas nas Bordas (Contorno)'},
      {'id': 'inside', 'label': '💡 Interior (Ilumina Toda a Tecla)'},
    ];
    const quickColors = <int>[
      0xFFF8FAFC, 0xFF38BDF8, 0xFF1E78FF, 0xFF22C55E,
      0xFFEF4444, 0xFFF59E0B, 0xFFA855F7, 0xFFEC4899,
    ];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF060C1F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final double currentHue = HSVColor.fromColor(Color(_globalKeyColorVal)).hue;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('⚙️ Configurações · Stream Deck Pro', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                        IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, color: Colors.white70)),
                      ],
                    ),
                    const Text('💡 Pressiona sem arrastar numa tecla para personalizá-la, ou arrasta para mudar de lugar.', style: TextStyle(fontSize: 11, color: Colors.white60)),
                    const Divider(height: 18),
                    const Text('Disposição da Grelha (Adapta auto Vertical/Horizontal):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: gridOptions.map((label) {
                        final parts = label.split('x');
                        final c = int.parse(parts.first);
                        final r = int.parse(parts.last);
                        final sel = _cols == c && _rows == r;
                        return ChoiceChip(
                          label: Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                          selected: sel,
                          selectedColor: const Color(0xFF1E78FF),
                          onSelected: (_) {
                            setState(() {
                              _cols = c;
                              _rows = r;
                              _currentPage = 0;
                            });
                            setSheet(() {});
                            _saveDeckPrefs();
                          },
                        );
                      }).toList(),
                    ),
                    const Divider(height: 18),
                    DropdownButtonFormField<String>(
                      value: _keyRgbMode,
                      dropdownColor: const Color(0xFF030612),
                      decoration: const InputDecoration(labelText: '🌈 Efeito RGB Tecla a Tecla (OLED QHD+)', isDense: true),
                      items: keyRgbModes.map((m) => DropdownMenuItem(value: m['id'], child: Text(m['label']!, style: const TextStyle(fontSize: 12)))).toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _keyRgbMode = v);
                          setSheet(() {});
                          _saveDeckPrefs();
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: _keyRgbZone,
                      dropdownColor: const Color(0xFF030612),
                      decoration: const InputDecoration(labelText: '💡 Zona da Luz RGB na Tecla', isDense: true),
                      items: keyRgbZones.map((m) => DropdownMenuItem(value: m['id'], child: Text(m['label']!, style: const TextStyle(fontSize: 12)))).toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _keyRgbZone = v);
                          setSheet(() {});
                          _saveDeckPrefs();
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('🔆 Intensidade / Brilho da Luz RGB:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        Text('${(_rgbBrightness * 100).round()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                      ],
                    ),
                    Slider(
                      value: _rgbBrightness,
                      min: 0.0,
                      max: 1.0,
                      activeColor: const Color(0xFF38BDF8),
                      onChanged: (v) {
                        setState(() => _rgbBrightness = v);
                        setSheet(() {});
                        _saveDeckPrefs();
                      },
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('⚡ Velocidade das Animações RGB:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        Text('${_rgbSpeed.toStringAsFixed(1)}x', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.amberAccent)),
                      ],
                    ),
                    Slider(
                      value: _rgbSpeed,
                      min: 0.2,
                      max: 3.0,
                      activeColor: Colors.amberAccent,
                      onChanged: (v) {
                        setState(() => _applyRgbSpeed(v));
                        setSheet(() {});
                        _saveDeckPrefs();
                      },
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: const Color(0xFF38BDF8),
                      title: const Text('Iluminar Todas as Teclas com a Mesma Cor Global', style: TextStyle(fontSize: 12)),
                      subtitle: const Text('Desativa para usar a cor individual escolhida em cada tecla', style: TextStyle(fontSize: 10.5, color: Colors.white54)),
                      value: _useGlobalKeyColor,
                      onChanged: (v) {
                        setState(() => _useGlobalKeyColor = v);
                        setSheet(() {});
                        _saveDeckPrefs();
                      },
                    ),
                    if (_useGlobalKeyColor) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: quickColors.map((c) => GestureDetector(
                              onTap: () {
                                setState(() => _globalKeyColorVal = c);
                                setSheet(() {});
                                _saveDeckPrefs();
                              },
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(c),
                                  border: Border.all(
                                    color: _globalKeyColorVal == c ? const Color(0xFF38BDF8) : Colors.white24,
                                    width: _globalKeyColorVal == c ? 2.5 : 1,
                                  ),
                                ),
                                child: _globalKeyColorVal == c ? Icon(Icons.check, size: 15, color: c == 0xFFF8FAFC ? Colors.black : Colors.white) : null,
                              ),
                            )).toList(),
                      ),
                      const SizedBox(height: 8),
                      const Text('🎯 Círculo Cromático Livre (Qualquer Cor):', style: TextStyle(fontSize: 11, color: Colors.white70)),
                      Slider(
                        value: currentHue,
                        min: 0.0,
                        max: 360.0,
                        activeColor: HSVColor.fromAHSV(1.0, currentHue, 0.90, 1.0).toColor(),
                        onChanged: (h) {
                          final picked = HSVColor.fromAHSV(1.0, h, 0.90, 1.0).toColor().value;
  void _openDeckSettingsSheet() {
    const grid4x = <String>['4x1', '4x2', '4x3', '4x4'];
    const grid5x = <String>['5x1', '5x2', '5x3', '5x4'];
    const bgModes = <Map<String, String>>[
      {'id': 'custom_color', 'label': '🎨 Cor Sólida Livre (OLED / Qualquer Cor)'},
      {'id': 'gradient_blue', 'label': '🌌 Gradiente Azul Estúdio'},
      {'id': 'gradient_purple', 'label': '🔮 Gradiente Cyber Roxo'},
      {'id': 'rgb_wave', 'label': '🌈 Fundo RGB Onda Contínua'},
    ];
    const keyRgbModes = <Map<String, String>>[
      {'id': 'off', 'label': '⚪ Desligado (Clean)'},
      {'id': 'ripple', 'label': '💧 Gota de Água'},
      {'id': 'aurora', 'label': '🌌 Aurora Boreal'},
      {'id': 'radar', 'label': '🎯 Radar 360°'},
      {'id': 'plasma', 'label': '🔥 Fogo / Plasma'},
      {'id': 'pulse', 'label': '💓 Pulsar Néon'},
      {'id': 'starlight', 'label': '✨ Céu Estrelado'},
      {'id': 'wave', 'label': '🌊 Onda Diagonal'},
      {'id': 'scanline', 'label': '📡 Linha a Linha'},
      {'id': 'matrix', 'label': '⚡ Matrix Cyber'},
    ];
    const keyRgbZones = <Map<String, String>>[
      {'id': 'both', 'label': '✨ Bordas + Interior'},
      {'id': 'borders', 'label': '🔲 Apenas Bordas'},
      {'id': 'inside', 'label': '💡 Apenas Interior'},
    ];
    const quickColors = <int>[
      0xFFF8FAFC, 0xFF38BDF8, 0xFF1E78FF, 0xFF22C55E,
      0xFFEF4444, 0xFFF59E0B, 0xFFA855F7, 0xFFEC4899,
    ];
    const bgQuickColors = <int>[
      0xFF02040A, 0xFF090D16, 0xFF0F172A, 0xFF1E1B4B,
      0xFF2E1065, 0xFF3B0764, 0xFF042F2E, 0xFF1C1917,
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF060C1F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final double currentHue = HSVColor.fromColor(Color(_globalKeyColorVal)).hue;
          final double bgHue = HSVColor.fromColor(Color(_customBgColorVal)).hue;
          final String? val4x = _cols == 4 ? '4x$_rows' : null;
          final String? val5x = _cols == 5 ? '5x$_rows' : null;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('⚙️ Configurações · Stream Deck Pro', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                        IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, color: Colors.white70)),
                      ],
                    ),
                    const Text('💡 Pressiona sem arrastar numa tecla para personalizá-la, ou arrasta para mudar de lugar.', style: TextStyle(fontSize: 11, color: Colors.white60)),
                    const Divider(height: 18),
                    const Text('Disposição da Grelha:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: val4x,
                            hint: const Text('Formato 4x...', style: TextStyle(fontSize: 12)),
                            dropdownColor: const Color(0xFF030612),
                            decoration: const InputDecoration(labelText: 'Grelha 4x', isDense: true),
                            items: grid4x.map((g) => DropdownMenuItem(value: g, child: Text(g, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)))).toList(),
                            onChanged: (v) {
                              if (v != null) {
                                final r = int.parse(v.split('x').last);
                                setState(() { _cols = 4; _rows = r; _currentPage = 0; });
                                setSheet(() {});
                                _saveDeckPrefs();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: val5x,
                            hint: const Text('Formato 5x...', style: TextStyle(fontSize: 12)),
                            dropdownColor: const Color(0xFF030612),
                            decoration: const InputDecoration(labelText: 'Grelha 5x', isDense: true),
                            items: grid5x.map((g) => DropdownMenuItem(value: g, child: Text(g, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)))).toList(),
                            onChanged: (v) {
                              if (v != null) {
                                final r = int.parse(v.split('x').last);
                                setState(() { _cols = 5; _rows = r; _currentPage = 0; });
                                setSheet(() {});
                                _saveDeckPrefs();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _keyRgbMode,
                            dropdownColor: const Color(0xFF030612),
                            decoration: const InputDecoration(labelText: '🌈 Efeitos RGB', isDense: true),
                            items: keyRgbModes.map((m) => DropdownMenuItem(value: m['id'], child: Text(m['label']!, style: const TextStyle(fontSize: 11.5)))).toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _keyRgbMode = v);
                                setSheet(() {});
                                _saveDeckPrefs();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _keyRgbZone,
                            dropdownColor: const Color(0xFF030612),
                            decoration: const InputDecoration(labelText: '💡 Iluminação', isDense: true),
                            items: keyRgbZones.map((m) => DropdownMenuItem(value: m['id'], child: Text(m['label']!, style: const TextStyle(fontSize: 11.5)))).toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _keyRgbZone = v);
                                setSheet(() {});
                                _saveDeckPrefs();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('🪟 Vidro Fosco 3D (0% Cristal -> 100% Fosco):', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                        Text('${(_keyGlassFrost * 100).round()}%', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Colors.cyanAccent)),
                      ],
                    ),
                    Slider(
                      value: _keyGlassFrost,
                      min: 0.0,
                      max: 1.0,
                      activeColor: Colors.cyanAccent,
                      onChanged: (v) {
                        setState(() => _keyGlassFrost = v);
                        setSheet(() {});
                        _saveDeckPrefs();
                      },
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('🔆 Brilho RGB:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                        Text('${(_rgbBrightness * 100).round()}%', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                      ],
                    ),
                    Slider(
                      value: _rgbBrightness,
                      min: 0.0,
                      max: 1.0,
                      activeColor: const Color(0xFF38BDF8),
                      onChanged: (v) {
                        setState(() => _rgbBrightness = v);
                        setSheet(() {});
                        _saveDeckPrefs();
                      },
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                                                const Text('⚡ Velocidade RGB:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                        Text('${_rgbSpeed.toStringAsFixed(1)}x', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Colors.amberAccent)),
                      ],
                    ),
                    Slider(
                      value: _rgbSpeed,
                      min: 0.2,
                      max: 3.0,
                      activeColor: Colors.amberAccent,
                      onChanged: (v) {
                        setState(() => _applyRgbSpeed(v));
                        setSheet(() {});
                        _saveDeckPrefs();
                      },
                    ),
                    SwitchListTile(

                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: const Color(0xFF38BDF8),
                      title: const Text('Iluminar Todas as Teclas com a Mesma Cor Global', style: TextStyle(fontSize: 12)),
                      value: _useGlobalKeyColor,
                      onChanged: (v) {
                        setState(() => _useGlobalKeyColor = v);
                        setSheet(() {});
                        _saveDeckPrefs();
                      },
                    ),
                    if (_useGlobalKeyColor) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: quickColors.map((c) => GestureDetector(
                              onTap: () {
                                setState(() => _globalKeyColorVal = c);
                                setSheet(() {});
                                _saveDeckPrefs();
                              },
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(c),
                                  border: Border.all(
                                    color: _globalKeyColorVal == c ? const Color(0xFF38BDF8) : Colors.white24,
                                    width: _globalKeyColorVal == c ? 2.5 : 1,
                                  ),
                                ),
                                child: _globalKeyColorVal == c ? Icon(Icons.check, size: 14, color: c == 0xFFF8FAFC ? Colors.black : Colors.white) : null,
                              ),
                            )).toList(),
                      ),
                      Slider(
                        value: currentHue,
                        min: 0.0,
                        max: 360.0,
                        activeColor: HSVColor.fromAHSV(1.0, currentHue, 0.90, 1.0).toColor(),
                        onChanged: (h) {
                          setState(() => _globalKeyColorVal = HSVColor.fromAHSV(1.0, h, 0.90, 1.0).toColor().value);
                          setSheet(() {});
                          _saveDeckPrefs();
                        },
                      ),
                    ],
                    const Divider(height: 18),
                    DropdownButtonFormField<String>(
                      value: _bgThemeMode,
                      dropdownColor: const Color(0xFF030612),
                      decoration: const InputDecoration(labelText: 'Fundo por Trás das Teclas', isDense: true),
                      items: bgModes.map((m) => DropdownMenuItem(value: m['id'], child: Text(m['label']!, style: const TextStyle(fontSize: 12)))).toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _bgThemeMode = v);
                          setSheet(() {});
                          _saveDeckPrefs();
                        }
                      },
                    ),
                    if (_bgThemeMode == 'custom_color') ...[
                      const SizedBox(height: 8),
                      const Text('🎨 Cor do Fundo (OLED / Paleta Livre):', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: bgQuickColors.map((c) => GestureDetector(
                              onTap: () {
                                setState(() => _customBgColorVal = c);
                                setSheet(() {});
                                _saveDeckPrefs();
                              },
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(c),
                                  border: Border.all(
                                    color: _customBgColorVal == c ? const Color(0xFF38BDF8) : Colors.white30,
                                    width: _customBgColorVal == c ? 2.5 : 1,
                                  ),
                                ),
                              ),
                            )).toList(),
                      ),
                      Slider(
                        value: bgHue,
                        min: 0.0,
                        max: 360.0,
                        activeColor: HSVColor.fromAHSV(1.0, bgHue, 0.85, 0.65).toColor(),
                        onChanged: (h) {
                          setState(() => _customBgColorVal = HSVColor.fromAHSV(1.0, h, 0.85, 0.25).toColor().value);
                          setSheet(() {});
                          _saveDeckPrefs();
                        },
                      ),
                    ],
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: const Color(0xFF38BDF8),
                      title: const Text('Pré-visualização Visual ao Carregar na Tecla', style: TextStyle(fontSize: 12)),
                      value: _previewPopupEnabled,
                      onChanged: (v) {
                        setState(() => _previewPopupEnabled = v);
                        setSheet(() {});
                        _saveDeckPrefs();
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }


  static const List<Map<String, String>> _offlineSynthCatalog = <Map<String, String>>[
    {'id': 'horn', 'name': '📯 Buzina MLG / Estádio'},
    {'id': 'clap', 'name': '👏 Aplausos da Plateia'},
    {'id': 'drum', 'name': '🥁 Ba-Dum-Tss (Piada)'},
    {'id': 'error', 'name': '❌ Erro / Buzz Game Show'},
    {'id': 'levelup', 'name': '🆙 Vitória / Level Up'},
    {'id': 'coin', 'name': '🪙 Moeda Arcade / Ponto'},
    {'id': 'laser', 'name': '🔫 Laser Sci-Fi'},
    {'id': 'explosion', 'name': '💥 Explosão Bass Grave'},
    {'id': 'boxing', 'name': '🔔 Sino de Ringue Boxe'},
    {'id': 'alarm', 'name': '🚨 Sirene / Alarme Hype'},
    {'id': 'vip_bell', 'name': '✨ Campainha Alerta VIP'},
    {'id': 'fanfare', 'name': '🎺 Fanfarra Início de Show'},
    {'id': 'whoosh', 'name': '💨 Transição Whoosh Cena'},
    {'id': 'clip', 'name': '📸 Obturador Clipe 9:16'},
    {'id': 'wheel', 'name': '🎡 Roleta da Sorte a Girar'},
    {'id': 'click', 'name': '🎛️ Clique Estúdio Pro'},
  ];

  Uint8List _buildSynthEffectWav(String synthId) {
    const int sampleRate = 22050;
    final rng = Random(42);
    double durationSec = 0.45;
    if (synthId == 'horn' || synthId == 'alarm' || synthId == 'fanfare') durationSec = 0.95;
    if (synthId == 'clap' || synthId == 'explosion' || synthId == 'wheel') durationSec = 1.15;
    if (synthId == 'drum' || synthId == 'levelup' || synthId == 'vip_bell') durationSec = 0.75;

    final int numSamples = (sampleRate * durationSec).round();
    final pcm = Int16List(numSamples);

    for (int i = 0; i < numSamples; i++) {
      final double t = i / sampleRate;
      double val = 0.0;

      switch (synthId) {
        case 'horn':
          final double env = (t < 0.03) ? (t / 0.03) : (t > durationSec - 0.08 ? ((durationSec - t) / 0.08).clamp(0.0, 1.0) : 1.0);
          val = ((sin(2 * pi * 370 * t) + sin(2 * pi * 466.16 * t) + sin(2 * pi * 554.37 * t)) / 3.0) * env * 0.85;
          break;
        case 'clap':
          final double masterEnv = sin((t / durationSec) * pi).clamp(0.0, 1.0);
          final double pulse = pow((0.5 + 0.5 * sin(2 * pi * 11.5 * t)), 4).toDouble();
          val = (rng.nextDouble() * 2.0 - 1.0) * (0.25 + 0.75 * pulse) * masterEnv * 0.78;
          break;
        case 'drum':
          if (t < 0.18) {
            val = sin(2 * pi * (160 - t * 300) * t) * exp(-t * 16) * 0.85;
          } else if (t < 0.36) {
            final double lt = t - 0.18;
            val = sin(2 * pi * (140 - lt * 260) * lt) * exp(-lt * 16) * 0.85;
          } else {
            final double lt = t - 0.36;
            val = (rng.nextDouble() * 2.0 - 1.0) * exp(-lt * 5.5) * 0.65;
          }
          break;
        case 'error':
          final double f = t < 0.22 ? 150.0 : 110.0;
          val = (sin(2 * pi * f * t).sign * 0.5 + sin(2 * pi * f * t) * 0.5) * 0.55;
          break;
        case 'levelup':
          final int step = (t / 0.12).floor().clamp(0, 5);
          const notes = <double>[523.25, 659.25, 783.99, 1046.50, 783.99, 1046.50];
          val = sin(2 * pi * notes[step] * t) * exp(-(t % 0.12) * 8) * 0.75;
          break;
        case 'coin':
          final double f = t < 0.10 ? 987.77 : 1318.51;
          val = sin(2 * pi * f * t) * exp(-t * 6.5) * 0.75;
          break;
        case 'laser':
          final double f = 1400.0 * exp(-t * 6.5);
          val = sin(2 * pi * f * t) * exp(-t * 4.5) * 0.75;
          break;
        case 'explosion':
          val = (rng.nextDouble() * 2.0 - 1.0) * exp(-t * 3.2) * 0.85;
          break;
        case 'boxing':
          val = (sin(2 * pi * 820 * t) + 0.5 * sin(2 * pi * 1640 * t)) * exp(-t * 2.8) * 0.75;
          break;
        case 'alarm':
          final double f = 620.0 + 260.0 * sin(2 * pi * 6.0 * t);
          val = sin(2 * pi * f * t) * 0.68;
          break;
        case 'vip_bell':
          final double f = t < 0.28 ? 880.0 : 1174.66;
          final double lt = t < 0.28 ? t : (t - 0.28);
          val = sin(2 * pi * f * t) * exp(-lt * 6.0) * 0.8;
          break;
        case 'fanfare':
          final int idx = (t / 0.22).floor().clamp(0, 3);
          const chord = <double>[523.25, 659.25, 783.99, 1046.50];
          val = sin(2 * pi * chord[idx] * t) * 0.75;
          break;
        case 'whoosh':
          final double env = sin((t / durationSec) * pi).clamp(0.0, 1.0);
          val = (rng.nextDouble() * 2.0 - 1.0) * env * 0.55;
          break;
        case 'clip':
          val = (sin(2 * pi * 1046.5 * t) + 0.5 * sin(2 * pi * 1567.98 * t)) * exp(-t * 9.0) * 0.65;
          break;
        case 'wheel':
          final double freq = 18.0 * (1.0 - t * 0.65);
          final double tick = sin(2 * pi * freq * t) > 0.88 ? 1.0 : 0.0;
          val = tick * sin(2 * pi * 920.0 * t) * 0.72;
          break;
        default:
          val = sin(2 * pi * 540.0 * t) * exp(-t * 28.0) * 0.52;
      }

      pcm[i] = (val.clamp(-1.0, 1.0) * 32767).round();
    }

    final int dataSize = pcm.lengthInBytes;
    final header = ByteData(44);
    header.setUint32(0, 0x52494646, Endian.big);
    header.setUint32(4, 36 + dataSize, Endian.little);
    header.setUint32(8, 0x57415645, Endian.big);
    header.setUint32(12, 0x666d7420, Endian.big);
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, 1, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, sampleRate * 2, Endian.little);
    header.setUint16(32, 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    header.setUint32(36, 0x64617461, Endian.big);
    header.setUint32(40, dataSize, Endian.little);

    final out = BytesBuilder(copy: false);
    out.add(header.buffer.asUint8List());
    out.add(pcm.buffer.asUint8List());
    return out.toBytes();
  }
  Future<void> _playDeckAudioOrTts({String? audioPath, String? ttsText, String synthId = 'click'}) async {
    try {
      await _deckAudioPlayer.stop();
      await _deckTts.stop();

      if (audioPath != null && audioPath.isNotEmpty) {
        if (audioPath.startsWith('sounds/')) {
          await _deckAudioPlayer.play(AssetSource(audioPath));
        } else if (!audioPath.startsWith('http') && File(audioPath).existsSync()) {
          await _deckAudioPlayer.play(DeviceFileSource(audioPath));
        } else if (audioPath.startsWith('http')) {
          try {
            await _deckAudioPlayer.play(UrlSource(audioPath));
          } catch (_) {
            await _deckAudioPlayer.play(BytesSource(_buildSynthEffectWav(synthId)));
          }
        }
      } else {
        await _deckAudioPlayer.play(BytesSource(_buildSynthEffectWav(synthId)));
      }

      if (ttsText != null && ttsText.trim().isNotEmpty) {
        await _deckTts.setLanguage('pt-PT');
        await _deckTts.setSpeechRate(0.54);
        await _deckTts.speak(ttsText.trim());
      }
    } catch (_) {}
  }

  void _syncButtonVisualState(int index, Map<String, dynamic> b) {
    setState(() {
      _rippleOriginIndex = index;
      _rippleStartTime = DateTime.now();

      if (b['sceneGroup'] == true) {
        for (int i = 0; i < _buttons.length; i++) {
          if (_buttons[i]['sceneGroup'] == true) {
            _activeContinuousStates[i] = (i == index);
          }
        }
      } else if (b['isContinuous'] == true) {
        _activeContinuousStates[index] = !(_activeContinuousStates[index] == true);
      } else {
        _activeContinuousStates[index] = true;
        Timer(const Duration(milliseconds: 420), () {
          if (mounted) setState(() => _activeContinuousStates[index] = false);
        });
      }
    });
  }

  void _executeKeyAction(int index, Map<String, dynamic> b) {
    final cmd = (b['cmd'] ?? '').toString();
    final val = (b['val'] ?? '').toString();
    final label = (b['label'] ?? 'Tecla').toString();
    final color = Color((b['colorVal'] as int?) ?? 0xFFF8FAFC);
    final soundPath = b['soundPath']?.toString();
    final synthId = (b['synthId'] ?? 'click').toString();
    final ttsText = (b['ttsText'] ?? '').toString();
    String previewDesc = (b['scenePreview'] ?? 'Ação [$cmd] executada na live!').toString();

    HapticFeedback.mediumImpact();
    _playDeckAudioOrTts(audioPath: soundPath, ttsText: ttsText, synthId: synthId);
    _syncButtonVisualState(index, b);

    if (cmd == 'open_episode_recorder') {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: const Color(0xFF060C1F),
        builder: (_) => Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
          child: SingleChildScrollView(
            child: HellEpisodeRecorderPanel(onSendDeckCommand: widget.onSendCommand),
          ),
        ),
      );
      return;
    }

    if (cmd == 'counter_inc') {
      final int nextVal = ((b['counterVal'] as int?) ?? 0) + 1;
      setState(() => _buttons[index]['counterVal'] = nextVal);
      _saveDeckPrefs();
      previewDesc = '🏆 $label atualizado para: $nextVal';
      widget.onSendCommand('counter_update', '$label:$nextVal');
    } else if (cmd == 'macro_show') {
      // Cadeia de Ações em Cascata (Macro Show)
      widget.onSendCommand('scene_game', 'game');
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) widget.onSendCommand('test_alert', 'hype');
      });
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) widget.onSendCommand('music_toggle', 'true');
      });
      previewDesc = '🚀 Cadeia de Ações executada: Cena Live + Alerta Hype + Música!';
    } else if (cmd == 'toggle_mute') {
      widget.onToggleMute();
    } else {
      widget.onSendCommand(cmd, val);
    }

    try {
      widget.socket.emit('deck_command', {
        'room': widget.pairedRoom ?? widget.activeRoom,
        'index': index,
        'cmd': cmd,
        'val': cmd == 'counter_inc' ? (_buttons[index]['counterVal'] ?? 0).toString() : val,
      });
    } catch (_) {}

    if (_previewPopupEnabled && mounted) {
      LiveActionSimulator.showSimulatedOverlay(
        context,
        category: 'STREAM DECK · $label',
        title: cmd == 'counter_inc' ? '$label: ${_buttons[index]['counterVal']}' : label,
        subtitle: previewDesc,
        mediaUrl: b['imagePath']?.toString().startsWith('http') == true ? b['imagePath'].toString() : null,
        accent: color,
      );
    }
  }
  void _openProKeyEditorModal(int? editIndex) {
    final isEditing = editIndex != null;
    final existing = isEditing ? Map<String, dynamic>.from(_buttons[editIndex]) : <String, dynamic>{};

    final labelCtrl = TextEditingController(text: (existing['label'] ?? '').toString());
    final ttsCtrl = TextEditingController(text: (existing['ttsText'] ?? '').toString());
    final descCtrl = TextEditingController(text: (existing['scenePreview'] ?? '').toString());
    final imgUrlCtrl = TextEditingController(text: existing['imagePath']?.toString().startsWith('http') == true ? existing['imagePath'].toString() : '');
    String selectedCmd = (existing['cmd'] ?? 'scene_game').toString();
    String selectedIconKey = (existing['iconKey'] ?? 'bolt').toString();
    String selectedSynthId = (existing['synthId'] ?? 'click').toString();
    int selectedColor = (existing['colorVal'] as int?) ?? 0xFFF8FAFC;
    int selectedGlowColor = (existing['glowColor'] as int?) ?? 0xFF22C55E;
    bool isContinuous = existing['isContinuous'] == true;
    String? imagePath = existing['imagePath']?.toString();
    String? soundPath = existing['soundPath']?.toString();
    bool isRecordingVoice = false;

    const actionsList = <Map<String, String>>[
      {'cmd': 'play_sound_only', 'name': '🔊 Tocar Som / Voz / TTS'},
      {'cmd': 'scene_game', 'name': '🎮 Cena Principal Live'},
      {'cmd': 'scene_cam', 'name': '📷 Câmara Ecrã Inteiro'},
      {'cmd': 'scene_brb', 'name': '⏸️ Pausa / BRB (Luz Ativa)'},
      {'cmd': 'toggle_mute', 'name': '🔇 Mutar / Ativar Microfone'},
      {'cmd': 'save_clip', 'name': '🎬 Criar Clipe 9:16 Agora'},
      {'cmd': 'counter_inc', 'name': '🏆 Contador ao Vivo (+1 na Tecla)'},
      {'cmd': 'macro_show', 'name': '🚀 Cadeia de Ações (Macro Show)'},
      {'cmd': 'open_episode_recorder', 'name': '🎥 Abrir Gravador de Episódios & Replay'},
      {'cmd': 'music_toggle', 'name': '🎵 Música / Rádio Play / Pause'},
      {'cmd': 'music_next', 'name': '⏭️ Próxima Música / Rádio'},
      {'cmd': 'spin_wheel', 'name': '🎡 Girar Roleta 3D'},
      {'cmd': 'test_alert', 'name': '🔔 Disparar Alerta na Live'},
    ];

    if (!actionsList.any((a) => a['cmd'] == selectedCmd)) selectedCmd = 'play_sound_only';
    const palette = <int>[0xFFF8FAFC, 0xFF38BDF8, 0xFF1E78FF, 0xFF22C55E, 0xFFEF4444, 0xFFF59E0B, 0xFFA855F7, 0xFFEC4899];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final double keyHue = HSVColor.fromColor(Color(selectedColor)).hue;
          return AlertDialog(
            backgroundColor: const Color(0xFF060C1F),
            title: Text(isEditing ? '🎛️ Personalizar Tecla' : '➕ Nova Tecla', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(controller: labelCtrl, decoration: const InputDecoration(labelText: 'Nome da Tecla', isDense: true)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: selectedCmd,
                    dropdownColor: const Color(0xFF030612),
                    decoration: const InputDecoration(labelText: 'Ação da Tecla', isDense: true),
                    items: actionsList.map((a) => DropdownMenuItem(value: a['cmd'], child: Text(a['name']!, style: const TextStyle(fontSize: 12)))).toList(),
                    onChanged: (v) => setDlg(() => selectedCmd = v ?? 'scene_game'),
                  ),
                  const SizedBox(height: 10),
                  const Text('Logos & Símbolos Reais:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _logoCatalog.entries.map((e) {
                      final sel = selectedIconKey == e.key && (imagePath == null || imagePath!.isEmpty);
                      return Tooltip(
                        message: e.value['label'] as String,
                        child: InkWell(
                          onTap: () => setDlg(() {
                            selectedIconKey = e.key;
                            imagePath = null;
                          }),
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: sel ? Color(selectedColor).withOpacity(0.25) : const Color(0xFF030612),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: sel ? Colors.white : Colors.white12),
                            ),
                            child: Icon(e.value['icon'] as IconData, size: 18, color: Color(selectedColor)),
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
                      if (v.trim().startsWith('http')) imagePath = v.trim();
                    },
                  ),
                  const Divider(height: 18),
                  const Text('🔊 Efeito Sonoro Offline (+16 Sons Reais):', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: selectedSynthId,
                          dropdownColor: const Color(0xFF030612),
                          decoration: const InputDecoration(isDense: true),
                          items: _offlineSynthCatalog.map((s) => DropdownMenuItem(value: s['id'], child: Text(s['name']!, style: const TextStyle(fontSize: 12)))).toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDlg(() {
                                selectedSynthId = v;
                                soundPath = null;
                              });
                              _playDeckAudioOrTts(synthId: v);
                            }
                          },
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ouvir Som',
                        icon: const Icon(Icons.play_circle_fill_rounded, color: Colors.greenAccent, size: 28),
                        onPressed: () => _playDeckAudioOrTts(audioPath: soundPath, synthId: selectedSynthId),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                                            ElevatedButton.icon(
                        onPressed: () async {
                          final picked = await DeckMediaHub.openMediaPickerSheet(
                            context,
                            initialType: 'sound',
                            previewPlayer: _deckAudioPlayer,
                          );
                          if (picked != null) {
                            setDlg(() => soundPath = picked.localPath ?? picked.remoteUrl);
                          }
                        },
                        icon: const Icon(Icons.library_music_rounded, size: 15),
                        label: const Text('Sons Estúdio & Memes', style: TextStyle(fontSize: 11)),
                      ),

                      ElevatedButton.icon(
                        onPressed: () async {
                          if (!isRecordingVoice) {
                            if (await _deckRecorder.hasPermission()) {
                              final dir = await getApplicationDocumentsDirectory();
                              await _deckRecorder.start(const RecordConfig(), path: '${dir.path}/deck_voice_${DateTime.now().millisecondsSinceEpoch}.m4a');
                              setDlg(() => isRecordingVoice = true);
                            }
                          } else {
                            final saved = await _deckRecorder.stop();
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
                  TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Descrição na Pré-visualização', isDense: true)),
                  const SizedBox(height: 8),
                  TextField(controller: ttsCtrl, decoration: const InputDecoration(labelText: '🗣️ Frase Falada pela Voz TTS (Opcional)', isDense: true)),
                  const SizedBox(height: 10),
                  const Text('Cor Individual desta Tecla:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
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
                    onChanged: (h) {
                      setDlg(() => selectedColor = HSVColor.fromAHSV(1.0, h, 0.90, 1.0).toColor().value);
                    },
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
            actions: [
              if (isEditing)
                TextButton(
                  onPressed: () {
                    setState(() => _buttons.removeAt(editIndex));
                    _saveDeckPrefs();
                    Navigator.pop(ctx);
                  },
                  child: const Text('Remover', style: TextStyle(color: Colors.redAccent)),
                ),
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              ElevatedButton(
                onPressed: () {
                  final isScene = selectedCmd.startsWith('scene_');
                  final newKey = <String, dynamic>{
                    'label': labelCtrl.text.trim().isEmpty ? 'Tecla Pro' : labelCtrl.text.trim(),
                    'cmd': selectedCmd,
                    'val': 'true',
                    'counterVal': existing['counterVal'] ?? 0,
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
                  };
                  setState(() {
                    if (isEditing) {
                      _buttons[editIndex] = newKey;
                    } else {
                      _buttons.add(newKey);
                    }
                    _useGlobalKeyColor = false;
                  });
                  _saveDeckPrefs();
                  Navigator.pop(ctx);
                },
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      ),
    );
  }

  ({Color color, double intensity}) _computeProKeyLighting(int index, Color baseAccent, int effectiveCols, int effectiveRows) {
    final double t = _rgbCtrl.value;
    final int row = index ~/ effectiveCols;
    final int col = index % effectiveCols;

    if (_keyRgbMode == 'off') {
      return (color: baseAccent, intensity: _rgbBrightness);
    }

    if (_keyRgbMode == 'ripple') {
      double rippleBoost = 0.0;
      if (_rippleOriginIndex != null && _rippleStartTime != null) {
        final double elapsedSec = DateTime.now().difference(_rippleStartTime!).inMilliseconds / 1000.0;
        if (elapsedSec < 1.15) {
          final int oRow = _rippleOriginIndex! ~/ effectiveCols;
          final int oCol = _rippleOriginIndex! % effectiveCols;
          final double dist = sqrt(pow(row - oRow, 2) + pow(col - oCol, 2));
          final double waveRadius = elapsedSec * (5.2 * _rgbSpeed);
          final double diff = (dist - waveRadius).abs();
          if (diff < 1.15) {
            rippleBoost = (1.0 - (diff / 1.15)) * (1.0 - (elapsedSec / 1.15));
          }
        }
      }
      final double finalIntensity = (_rgbBrightness * 0.30 + rippleBoost * 0.95).clamp(0.0, 1.0);
      return (color: baseAccent, intensity: finalIntensity);
    }

    if (_keyRgbMode == 'aurora') {
      final double hue = (155.0 + 135.0 * sin(t * 2 * pi + (col * 0.55) + (row * 0.45))) % 360;
      return (color: HSVColor.fromAHSV(1.0, hue, 0.85, 1.0).toColor(), intensity: _rgbBrightness);
    }

    if (_keyRgbMode == 'radar') {
      final double cx = (effectiveCols - 1) / 2.0;
      final double cy = (effectiveRows - 1) / 2.0;
      final double angle = (atan2(row - cy, col - cx) + pi) / (2 * pi);
      double diff = (angle - t).abs();
      if (diff > 0.5) diff = 1.0 - diff;
      final double beam = diff < 0.16 ? (1.0 - diff / 0.16) : 0.14;
      return (color: baseAccent, intensity: (_rgbBrightness * beam).clamp(0.0, 1.0));
    }

    if (_keyRgbMode == 'plasma') {
      final double normRow = 1.0 - (row / effectiveRows.clamp(1, 10));
      final double flame = (0.5 + 0.5 * sin(t * 2 * pi * 2 + col * 1.1 - normRow * 3.0));
      final double hue = (12.0 + 34.0 * flame * normRow).clamp(0.0, 50.0);
      return (color: HSVColor.fromAHSV(1.0, hue, 0.95, 1.0).toColor(), intensity: (_rgbBrightness * (0.4 + 0.6 * flame)).clamp(0.0, 1.0));
    }

    if (_keyRgbMode == 'pulse') {
      final double pulse = 0.40 + 0.60 * (0.5 + 0.5 * sin(t * 2 * pi));
      return (color: baseAccent, intensity: (_rgbBrightness * pulse).clamp(0.0, 1.0));
    }

    if (_keyRgbMode == 'starlight') {
      final double phase = (index * 1.6180339) * 2 * pi;
      final double twinkle = pow(0.5 + 0.5 * sin(t * 2 * pi * 2 + phase), 3).toDouble();
      return (color: baseAccent, intensity: (_rgbBrightness * (0.12 + 0.88 * twinkle)).clamp(0.0, 1.0));
    }

    if (_keyRgbMode == 'scanline') {
      final double scanPos = (t * (effectiveRows + 1)) - 0.5;
      final double distRow = (row - scanPos).abs();
      final double factor = distRow < 1.0 ? (1.0 - distRow) : 0.14;
      return (color: baseAccent, intensity: (_rgbBrightness * factor).clamp(0.0, 1.0));
    }

    if (_keyRgbMode == 'matrix') {
      final double seed = ((index + 1) * 73.17 + (t * 8).floor() * 41.3) % 360;
      final Color matrixCol = _useGlobalKeyColor ? baseAccent : HSVColor.fromAHSV(1.0, seed, 0.92, 1.0).toColor();
      final double flicker = (((index * 19 + (t * 10).floor()) % 5) == 0) ? 1.0 : 0.25;
      return (color: matrixCol, intensity: (_rgbBrightness * flicker).clamp(0.0, 1.0));
    }

    final double waveHue = ((t * 360) + (col * 36) + (row * 28)) % 360;
    return (color: HSVColor.fromAHSV(1.0, waveHue, 0.90, 1.0).toColor(), intensity: _rgbBrightness);
  }
  Widget _buildAddSlotGlassKey(double iconSize, double fontSize) {
    return GestureDetector(
      onTap: () => _openProKeyEditorModal(null),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white24, width: 1.4),
          color: Colors.white.withOpacity(0.04),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, size: iconSize, color: Colors.white70),
            const SizedBox(height: 4),
            Text(
              'ADICIONAR',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: fontSize * 0.9, fontWeight: FontWeight.w800, color: Colors.white60, letterSpacing: 0.4),
            ),
          ],
        ),
      ),
    );
  }

   Widget _buildSingleGlassDeckKey(
    int index,
    Map<String, dynamic> b, {
    required int effectiveCols,
    required int effectiveRows,
    required double iconSize,
    required double fontSize,
    bool isDraggingHover = false,
  }) {
    final isMuteBtn = b['cmd'] == 'toggle_mute';
    final isCounterBtn = b['cmd'] == 'counter_inc';
    final isOn = isMuteBtn ? widget.isMuted : (_activeContinuousStates[index] == true);
    final Color baseAccent = isMuteBtn
        ? (widget.isMuted ? Colors.redAccent : const Color(0xFF38BDF8))
        : Color(_useGlobalKeyColor ? _globalKeyColorVal : ((b['colorVal'] as int?) ?? 0xFFF8FAFC));

    final lighting = _computeProKeyLighting(index, baseAccent, effectiveCols, effectiveRows);
    final Color lightCol = lighting.color;
    final double intensity = lighting.intensity;

    final bool lightBorders = _keyRgbZone == 'borders' || _keyRgbZone == 'both';
    final bool lightInside = _keyRgbZone == 'inside' || _keyRgbZone == 'both';

    final Color activeGlow = isMuteBtn
        ? Colors.redAccent
        : Color((b['glowColor'] as int?) ?? 0xFF22C55E);

    final Color borderColor = isDraggingHover
        ? Colors.amberAccent
        : (isOn
            ? activeGlow
            : (lightBorders
                ? lightCol.withOpacity((0.20 + 0.78 * intensity).clamp(0.0, 1.0))
                : Colors.white.withOpacity(0.18)));

    final IconData iconData = isMuteBtn
        ? (widget.isMuted ? Icons.mic_off_rounded : Icons.mic_rounded)
        : ((_logoCatalog[b['iconKey']]?['icon'] as IconData?) ?? Icons.bolt_rounded);
    final String? customImage = b['imagePath']?.toString();

    // Translucidez 3D: _keyGlassFrost = 0.0 -> 100% cristal transparente; 1.0 -> vidro fosco acetinado
    final double frostBlur = 1.0 + (_keyGlassFrost * 14.0);
    final double frostTintAlpha = 0.03 + (_keyGlassFrost * 0.28);

    // Cavidade física (Key Well) escura onde a tecla assenta
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(21),
        color: Colors.black.withOpacity(0.55),
        border: Border.all(color: Colors.white.withOpacity(0.06), width: 1.0),
      ),
      child: AnimatedScale(
        scale: isOn ? 0.965 : 1.0,
        duration: const Duration(milliseconds: 95),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18.5),
            border: Border.all(
              color: borderColor,
              width: isDraggingHover ? 2.3 : (isOn ? 2.2 : (lightBorders && intensity > 0.1 ? 1.6 : 1.15)),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.65),
                offset: const Offset(0, 4),
                blurRadius: 6,
              ),
              if (isOn)
                BoxShadow(
                  color: activeGlow.withOpacity(0.62),
                  blurRadius: 18,
                  spreadRadius: 1,
                )
              else if (lightBorders && intensity > 0.12)
                BoxShadow(
                  color: lightCol.withOpacity((0.36 * intensity).clamp(0.0, 0.7)),
                  blurRadius: 14 * intensity + 4,
                  spreadRadius: 0.4,
                ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17.2),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: frostBlur, sigmaY: frostBlur),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withOpacity(isOn ? 0.18 : frostTintAlpha),
                      (lightInside ? lightCol : baseAccent).withOpacity(
                        isOn ? 0.24 : (lightInside ? (0.24 * intensity) : 0.02),
                      ),
                      const Color(0xFF02040A).withOpacity(0.18 + _keyGlassFrost * 0.25),
                    ],
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Bisel especular superior 3D de vidro curvo
                    Positioned(
                      top: 0,
                      left: 8,
                      right: 8,
                      child: Container(
                        height: 2.0,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              Colors.white.withOpacity((0.30 + 0.45 * intensity).clamp(0.0, 0.88)),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Reflexo diagonal sutil de lente LCD
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.0, 0.45, 1.0],
                              colors: [
                                Colors.white.withOpacity(0.09),
                                Colors.transparent,
                                Colors.black.withOpacity(0.22),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (isOn)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: activeGlow,
                            boxShadow: [BoxShadow(color: activeGlow, blurRadius: 8)],
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: isCounterBtn
                                ? FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${b['counterVal'] ?? 0}',
                                      style: TextStyle(
                                        fontSize: iconSize * 1.05,
                                        fontWeight: FontWeight.w900,
                                        color: isOn ? Colors.white : lightCol,
                                        shadows: const [Shadow(color: Colors.black, blurRadius: 6)],
                                      ),
                                    ),
                                  )
                                : (customImage != null && customImage.isNotEmpty)
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: customImage.startsWith('http')
                                            ? Image.network(customImage, width: iconSize * 1.15, height: iconSize * 1.15, fit: BoxFit.contain, errorBuilder: (_, __, ___) => Icon(iconData, size: iconSize, color: lightCol))
                                            : Image.file(File(customImage), width: iconSize * 1.15, height: iconSize * 1.15, fit: BoxFit.contain, errorBuilder: (_, __, ___) => Icon(iconData, size: iconSize, color: lightCol)),
                                      )
                                    : FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Icon(
                                          iconData,
                                          size: iconSize,
                                          color: isOn
                                              ? Colors.white
                                              : lightCol.withOpacity((0.58 + 0.42 * intensity).clamp(0.45, 1.0)),
                                        ),
                                      ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isMuteBtn ? (widget.isMuted ? 'CORTADO' : 'SOM ATIVO') : (b['label'] ?? '').toString(),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: fontSize,
                              letterSpacing: 0.25,
                              shadows: const [Shadow(color: Colors.black, blurRadius: 6)],
                              color: isOn ? Colors.white : Colors.white.withOpacity(0.95),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  BoxDecoration _buildDynamicDeckBackground(double animVal) {
    if (_bgThemeMode == 'gradient_blue') {
      return const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A1B44), Color(0xFF02040A), Color(0xFF06253B)],
        ),
      );
    }
    if (_bgThemeMode == 'gradient_purple') {
      return const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF260D54), Color(0xFF02040A), Color(0xFF3F0415)],
        ),
      );
    }
    if (_bgThemeMode == 'rgb_wave') {
      final hueA = (animVal * 360) % 360;
      final hueB = (hueA + 120) % 360;
      final hueC = (hueA + 240) % 360;
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HSVColor.fromAHSV(1.0, hueA, 0.80, 0.18).toColor(),
            const Color(0xFF02040A),
            HSVColor.fromAHSV(1.0, hueB, 0.80, 0.16).toColor(),
            HSVColor.fromAHSV(1.0, hueC, 0.80, 0.14).toColor(),
          ],
        ),
      );
    }
    return BoxDecoration(color: Color(_customBgColorVal));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bool isPortrait = size.height > size.width;
    final int effectiveCols = isPortrait ? _rows : _cols;
    final int effectiveRows = isPortrait ? _cols : _rows;
    final int totalPerPage = effectiveCols * effectiveRows;

    final int remainder = _buttons.length % totalPerPage;
    final bool showAddSlot = _buttons.isEmpty || remainder != 0;
    final int displayTotalItems = _buttons.length + (showAddSlot ? 1 : 0);
    final int pageCount = (displayTotalItems / totalPerPage).ceil().clamp(1, 20);
    if (_currentPage >= pageCount) _currentPage = pageCount - 1;

    return PopScope(
      canPop: !_borderlessFullMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _borderlessFullMode) {
          _setTrueBorderlessFullScreen(false);
        }
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent) {
            final k = event.logicalKey;
            if (k == LogicalKeyboardKey.f11 || k == LogicalKeyboardKey.f12) {
              _setTrueBorderlessFullScreen(!_borderlessFullMode);
              return KeyEventResult.handled;
            }
            if (k == LogicalKeyboardKey.escape && _borderlessFullMode) {
              _setTrueBorderlessFullScreen(false);
              return KeyEventResult.handled;
            }
          }
          return KeyEventResult.ignored;
        },
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onScaleUpdate: (details) {
            if (details.pointerCount >= 2) {
              if (details.scale > 1.25 && !_borderlessFullMode) {
                _setTrueBorderlessFullScreen(true);
              } else if (details.scale < 0.80 && _borderlessFullMode) {
                _setTrueBorderlessFullScreen(false);
              }
            }
          },
          child: Scaffold(
            backgroundColor: const Color(0xFF02040A),
            body: AnimatedBuilder(
              animation: _rgbCtrl,
              builder: (context, child) {
                return Container(
                  width: double.infinity,
                  height: double.infinity,
                  decoration: _buildDynamicDeckBackground(_rgbCtrl.value),
                  child: child,
                );
              },
              child: SafeArea(
                top: !_borderlessFullMode,
                bottom: !_borderlessFullMode,
                left: !_borderlessFullMode,
                right: !_borderlessFullMode,
                child: Column(
                  children: [
                    if (!_borderlessFullMode)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        color: const Color(0xFF060C1F).withOpacity(0.90),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: 'Voltar',
                              icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: Color(0xFF38BDF8)),
                              onPressed: widget.onMinimizeDeck,
                            ),
                            const Expanded(
                              child: Center(
                                child: Text(
                                  'STREAM DECK HELL',
                                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, letterSpacing: 1.4),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Configurações do Deck (Grelha & RGB)',
                              icon: const Icon(Icons.edit_rounded, color: Colors.amberAccent, size: 20),
                              onPressed: _openDeckSettingsSheet,
                            ),
                            IconButton(
                              tooltip: 'Emparelhar 2.º Equipamento (Tempo Real)',
                              icon: const Icon(Icons.sync_alt_rounded, color: Color(0xFF38BDF8), size: 20),
                              onPressed: _openPairDeviceDialog,
                            ),
                            IconButton(
                              tooltip: 'Manual & Guião TikTok / PC',
                              icon: const Icon(Icons.help_outline_rounded, color: Colors.white70, size: 20),
                              onPressed: _openDeckHelpTutorialDialog,
                            ),
                            IconButton(
                              tooltip: 'Ecrã Completo Sem Bordas',
                              icon: const Icon(Icons.fullscreen_rounded, color: Colors.white70, size: 21),
                              onPressed: () => _setTrueBorderlessFullScreen(true),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.all(_borderlessFullMode ? 6.0 : 10.0),
                        child: Container(
                          // Chassis físico de alumínio escovado 3D com borda biselada
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                const Color(0xFF1A2234).withOpacity(0.85),
                                const Color(0xFF070B14).withOpacity(0.92),
                                const Color(0xFF111827).withOpacity(0.88),
                              ],
                            ),
                            border: Border.all(color: Colors.white.withOpacity(0.14), width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.85),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    const double spacing = 10.0;
                                    const double pad = 12.0;
                                    final double availW = (constraints.maxWidth - (pad * 2) - (spacing * (effectiveCols - 1))).clamp(80.0, 4000.0);
                                    final double availH = (constraints.maxHeight - (pad * 2) - (spacing * (effectiveRows - 1))).clamp(80.0, 4000.0);
                                    final double cellW = availW / effectiveCols;
                                    final double cellH = availH / effectiveRows;
                                    final double exactAspectRatio = (cellW / cellH).clamp(0.42, 3.2);
                                    final double minDim = min(cellW, cellH);
                                    final double dynamicIconSize = (minDim * 0.34).clamp(18.0, 46.0);
                                    final double dynamicFontSize = (minDim * 0.125).clamp(8.5, 14.0);

                                    return PageView.builder(
                                      controller: _pageCtrl,
                                      onPageChanged: (p) => setState(() => _currentPage = p),
                                      itemCount: pageCount,
                                      itemBuilder: (context, pageIndex) {
                                        final start = pageIndex * totalPerPage;
                                        final end = (start + totalPerPage).clamp(0, displayTotalItems);
                                        final int itemCountInPage = end - start;

                                        return Padding(
                                          padding: const EdgeInsets.all(pad),
                                          child: GridView.builder(
                                            physics: const NeverScrollableScrollPhysics(),
                                            itemCount: itemCountInPage,
                                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: effectiveCols,
                                              crossAxisSpacing: spacing,
                                              mainAxisSpacing: spacing,
                                              childAspectRatio: exactAspectRatio,
                                            ),
                                            itemBuilder: (ctx, idx) {
                                              final int realIndex = start + idx;
                                              if (realIndex >= _buttons.length) {
                                                return _buildAddSlotGlassKey(dynamicIconSize, dynamicFontSize);
                                              }

                                              final b = _buttons[realIndex];

                                              return DragTarget<int>(
                                                onWillAcceptWithDetails: (details) => details.data != realIndex,
                                                onAcceptWithDetails: (details) {
                                                  final fromIdx = details.data;
                                                  setState(() {
                                                    final moved = _buttons.removeAt(fromIdx);
                                                    _buttons.insert(realIndex, moved);
                                                  });
                                                  _saveDeckPrefs();
                                                },
                                                builder: (context, candidateData, _) {
                                                  final keyWidget = GestureDetector(
                                                    onTap: () => _executeKeyAction(realIndex, b),
                                                    onLongPress: () {
                                                      HapticFeedback.heavyImpact();
                                                      _openProKeyEditorModal(realIndex);
                                                    },
                                                    child: _buildSingleGlassDeckKey(
                                                      realIndex,
                                                      b,
                                                      effectiveCols: effectiveCols,
                                                      effectiveRows: effectiveRows,
                                                      iconSize: dynamicIconSize,
                                                      fontSize: dynamicFontSize,
                                                      isDraggingHover: candidateData.isNotEmpty,
                                                    ),
                                                  );

                                                  return Draggable<int>(
                                                    data: realIndex,
                                                    feedback: Material(
                                                      color: Colors.transparent,
                                                      child: SizedBox(
                                                        width: cellW.clamp(68.0, 180.0),
                                                        height: cellH.clamp(58.0, 150.0),
                                                        child: _buildSingleGlassDeckKey(
                                                          realIndex,
                                                          b,
                                                          effectiveCols: effectiveCols,
                                                          effectiveRows: effectiveRows,
                                                          iconSize: dynamicIconSize,
                                                          fontSize: dynamicFontSize,
                                                          isDraggingHover: true,
                                                        ),
                                                      ),
                                                    ),
                                                    childWhenDragging: Opacity(opacity: 0.25, child: keyWidget),
                                                    child: keyWidget,
                                                  );
                                                },
                                              );
                                            },
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                              if (pageCount > 1)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: List.generate(pageCount, (pIdx) {
                                      final active = pIdx == _currentPage;
                                      return GestureDetector(
                                        onTap: () => _pageCtrl.animateToPage(pIdx, duration: const Duration(milliseconds: 260), curve: Curves.easeOut),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 200),
                                          margin: const EdgeInsets.symmetric(horizontal: 4),
                                          width: active ? 18 : 7,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(999),
                                            color: active ? const Color(0xFF38BDF8) : Colors.white24,
                                          ),
                                        ),
                                      );
                                      );
                                    }),
                                  ),
                                ),
                              // Assinatura da marca gravada a laser no rodapé fino da moldura física
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                decoration: BoxDecoration(
                                  border: Border(top: BorderSide(color: Colors.white.withOpacity(0.06), width: 1)),
                                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(27)),
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      Colors.white.withOpacity(0.03),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.bolt_rounded, size: 11, color: Colors.white38),
                                    SizedBox(width: 5),
                                    Text(
                                                                            'STREAM DECK HELL',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 3.4,
                                        color: Colors.white38,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MarketplaceState {

  static final List<Map<String, dynamic>> studioPacks = <Map<String, dynamic>>[
    {'id': 'mp_1', 'title': 'Pack Overlays Néon Cyber 3D + Webcam HUD', 'creator': '@HELLCreator', 'category': 'Overlays & Webcam', 'price': 0.0, 'desc': 'Moldura webcam + barra de metas transparente.', 'owned': true},
    {'id': 'mp_2', 'title': 'Pack 25 Efeitos Sonoros & Alertas Épicos', 'creator': '@SofiaLive (VIP)', 'category': 'Sons & Áudio', 'price': 4.99, 'desc': 'Efeitos masterizados prontos a usar.', 'owned': false},
  ];

  static final List<Map<String, dynamic>> vipMerchProducts = <Map<String, dynamic>>[
    {'title': 'T-Shirt Oficial HELL CREATOR', 'seller': '@HELLCreator (VIP)', 'price': 24.90, 'desc': 'Algodão orgânico preto com emblema H Azul Néon.', 'url': 'https://hellcreator.app'},
    {'title': 'Caneca Térmica Streamer Pro', 'seller': '@SofiaLive (VIP)', 'price': 14.50, 'desc': 'Caneca preta fosca para lives.', 'url': 'https://hellcreator.app'},
  ];
}

class MarketplacePublicScreen extends StatefulWidget {
  final bool hasFreeOwnerOrStaffAccess;
  const MarketplacePublicScreen({super.key, this.hasFreeOwnerOrStaffAccess = false});

  @override
  State<MarketplacePublicScreen> createState() => _MarketplacePublicScreenState();
}

class _MarketplacePublicScreenState extends State<MarketplacePublicScreen> {
  String _billingCycle = 'Mensal';
  bool _isVipUnlocked = false;
  final TextEditingController _packTitleCtrl = TextEditingController();
  final TextEditingController _packPriceCtrl = TextEditingController(text: '5.00');
  final TextEditingController _merchTitleCtrl = TextEditingController();
  final TextEditingController _merchPriceCtrl = TextEditingController(text: '19.90');

  @override
  void dispose() {
    _packTitleCtrl.dispose();
    _packPriceCtrl.dispose();
    _merchTitleCtrl.dispose();
    _merchPriceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool vipActive = widget.hasFreeOwnerOrStaffAccess || _isVipUnlocked;
    final vipPrice = _billingCycle == '6 Meses' ? '49,99 € / 6 meses' : (_billingCycle == 'Anual' ? '89,99 € / ano' : '9,99 € / mês');
    final agencyPrice = _billingCycle == '6 Meses' ? '199,99 € / 6 meses' : (_billingCycle == 'Anual' ? '349,99 € / ano' : '39,99 € / mês');

    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: Color(0xFF38BDF8),
            tabs: [Tab(text: '🛒 Overlays & Sons'), Tab(text: '👕 Loja Merch VIP'), Tab(text: '👑 VIP & Agências'), Tab(text: '📢 Espaço Publicitário')],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    HellCockpitWindow(
                      title: 'ESTÚDIO DE CRIAÇÃO VIP · VENDER PACKS (APP RETÉM 30%)',
                      icon: Icons.design_services_rounded,
                      accent: const Color(0xFFA855F7),
                      badge: vipActive ? 'DESBLOQUEADO' : 'EXCLUSIVO VIP',
                      child: vipActive
                          ? Column(
                              children: [
                                TextField(controller: _packTitleCtrl, decoration: const InputDecoration(labelText: 'Nome do Overlay / Pack', isDense: true)),
                                const SizedBox(height: 6),
                                TextField(controller: _packPriceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Preço (€) - App retém 30%', isDense: true)),
                                const SizedBox(height: 8),
                                ElevatedButton(
                                  onPressed: () {
                                    if (_packTitleCtrl.text.trim().isNotEmpty) {
                                      setState(() {
                                        MarketplaceState.studioPacks.insert(0, {
                                          'id': 'mp_${DateTime.now().millisecondsSinceEpoch}',
                                          'title': _packTitleCtrl.text.trim(),
                                          'creator': '@Tu (VIP)',
                                          'category': 'Overlays & Sons',
                                          'price': double.tryParse(_packPriceCtrl.text.replaceAll(',', '.')) ?? 5.0,
                                          'desc': 'Comissão plataforma 30% aplicada.',
                                          'owned': true,
                                        });
                                        _packTitleCtrl.clear();
                                      });
                                    }
                                  },
                                  child: const Text('Publicar na Loja'),
                                ),
                              ],
                            )
                          : const Text('A app base é gratuita! Assina o plano VIP para criar e vender overlays e sons na loja (70% para ti / 30% app).'),
                    ),
                    const SizedBox(height: 10),
                    ...MarketplaceState.studioPacks.map((item) => Card(
                          color: const Color(0xFF0B1636),
                          child: ListTile(
                            title: Text(item['title']),
                            subtitle: Text('${item['creator']} · ${item['desc']}'),
                            trailing: Text((item['price'] as num) == 0 ? 'GRÁTIS' : '${(item['price'] as num).toStringAsFixed(2)} €', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                          ),
                        )),
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    if (vipActive) ...[
                      TextField(controller: _merchTitleCtrl, decoration: const InputDecoration(labelText: 'Nome do Produto (Camisola, Caneca...)', isDense: true)),
                      const SizedBox(height: 6),
                      TextField(controller: _merchPriceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Preço (€)', isDense: true)),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () {
                          if (_merchTitleCtrl.text.trim().isNotEmpty) {
                            setState(() {
                              MarketplaceState.vipMerchProducts.insert(0, {
                                'title': _merchTitleCtrl.text.trim(),
                                'seller': '@Tu (VIP)',
                                'price': double.tryParse(_merchPriceCtrl.text.replaceAll(',', '.')) ?? 19.90,
                                'desc': 'Artigo oficial dentro das normas de segurança.',
                                'url': 'https://hellcreator.app',
                              });
                              _merchTitleCtrl.clear();
                            });
                          }
                        },
                        child: const Text('Adicionar à Minha Loja VIP'),
                      ),
                    ],
                    ...MarketplaceState.vipMerchProducts.map((prod) => Card(
                          color: const Color(0xFF0B1636),
                          child: ListTile(
                            title: Text(prod['title']),
                            subtitle: Text('${prod['seller']} · ${prod['desc']}'),
                            trailing: Text('${(prod['price'] as num).toStringAsFixed(2)} €', style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold)),
                            onTap: () => launchUrl(Uri.parse(prod['url']), mode: LaunchMode.externalApplication),
                          ),
                        )),
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Wrap(
                      spacing: 8,
                      children: <String>['Mensal', '6 Meses', 'Anual']
                          .map((c) => ChoiceChip(label: Text(c), selected: _billingCycle == c, onSelected: (_) => setState(() => _billingCycle = c)))
                          .toList(),
                    ),
                    const SizedBox(height: 10),
                    HellCockpitWindow(
                      title: 'HELL VIP CRIADOR · $vipPrice',
                      icon: Icons.verified_rounded,
                      accent: const Color(0xFF38BDF8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• Símbolo VIP verificado no nome + Prioridade de destaque na Comunidade\n• Estúdio de criação de overlays/sons + Loja Pessoal Merch'),
                          const SizedBox(height: 8),
                          ElevatedButton(onPressed: () => setState(() => _isVipUnlocked = true), child: Text(vipActive ? '✓ VIP Ativo' : 'Ativar VIP')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    HellCockpitWindow(
                      title: 'HELL AGÊNCIAS · $agencyPrice',
                      icon: Icons.apartment_rounded,
                      accent: const Color(0xFFA855F7),
                      child: const Text('Gestão e supervisão multi-criador para agências e equipas profissionais.'),
                    ),
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    HellCockpitWindow(
                      title: 'PUBLICIDADE NO RODAPÉ DA APP',
                      icon: Icons.campaign_rounded,
                      accent: const Color(0xFF10B981),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• Starter Banner: 19,90 € / mês\n• Pro Destaque: 49,90 € / mês\n• Patrocinador Oficial: 129,90 € / mês'),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () => launchUrl(Uri.parse('mailto:hellcreatoros@gmail.com')),
                            child: const Text('Comprar Espaço Publicitário'),
                          ),
                        ],
                      ),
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

