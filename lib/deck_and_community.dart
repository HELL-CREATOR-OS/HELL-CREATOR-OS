import 'episode_recorder_studio.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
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
import 'package:qr_flutter/qr_flutter.dart';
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
  bool _editMode = false;
  bool _previewPopupEnabled = true;
  bool _showWatermark = true;
  String _bgThemeMode = 'dark';
  String _keyRgbMode = 'key_wave'; // 'off', 'key_wave', 'key_breathe', 'key_random'
  String _keyRgbZone = 'both'; // 'borders', 'inside', 'both'

  late AnimationController _rgbCtrl;
  final PageController _pageCtrl = PageController();
  int _currentPage = 0;

  static String get _sfxBase => 'https://${['actions.', 'google.', 'com'].join()}/sounds/v1';

  final Map<String, IconData> _iconCatalog = <String, IconData>{
    'bolt': Icons.bolt_rounded,
    'mic': Icons.mic_rounded,
    'music': Icons.music_note_rounded,
    'skip': Icons.skip_next_rounded,
    'clap': Icons.celebration_rounded,
    'horn': Icons.campaign_rounded,
    'scene': Icons.videocam_rounded,
    'game': Icons.sports_esports_rounded,
    'pause': Icons.pause_circle_filled_rounded,
    'clip': Icons.movie_creation_rounded,
    'wheel': Icons.casino_rounded,
    'alert': Icons.notifications_active_rounded,
    'fire': Icons.local_fire_department_rounded,
    'star': Icons.star_rounded,
  };

  late List<Map<String, dynamic>> _buttons;

  @override
  void initState() {
    super.initState();
    _rgbCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
    _buttons = _defaultButtons();
    _loadDeckPrefs();
    _bindRealtimeSync();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndShowDeckTutorial());
  }

   List<Map<String, dynamic>> _defaultButtons() => <Map<String, dynamic>>[
        {'label': 'CORTAR SOM', 'cmd': 'toggle_mute', 'val': '', 'iconKey': 'mic', 'colorVal': 0xFFEF4444, 'glowColor': 0xFFEF4444, 'isContinuous': true, 'sceneGroup': false, 'soundPath': 'sounds/tap_pulse.wav', 'scenePreview': '🔇 Microfone silenciado/reativado na transmissão.'},
        {'label': 'CENA LIVE', 'cmd': 'scene_game', 'val': 'game', 'iconKey': 'game', 'colorVal': 0xFF38BDF8, 'glowColor': 0xFF22C55E, 'isContinuous': true, 'sceneGroup': true, 'soundPath': 'sounds/tap_cyber.wav', 'scenePreview': '🎮 Transição para a Cena Principal da Live!'},
        {'label': 'CÂMARA FULL', 'cmd': 'scene_cam', 'val': 'cam', 'iconKey': 'scene', 'colorVal': 0xFF3B82F6, 'glowColor': 0xFF22C55E, 'isContinuous': true, 'sceneGroup': true, 'soundPath': 'sounds/tap_glass.wav', 'scenePreview': '📷 Câmara em Ecrã Inteiro destacada na live.'},
        {'label': 'PAUSA / BRB', 'cmd': 'scene_brb', 'val': 'brb', 'iconKey': 'pause', 'colorVal': 0xFFF59E0B, 'glowColor': 0xFF22C55E, 'isContinuous': true, 'sceneGroup': true, 'soundPath': 'sounds/tap_zerog.wav', 'scenePreview': '⏸️ Ecrã de Pausa (Volto Já) ativo com luz verde.'},
        {'label': 'PLAY / PAUSE', 'cmd': 'music_toggle', 'val': '', 'iconKey': 'music', 'colorVal': 0xFF10B981, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_glass.wav', 'scenePreview': '🎵 Música / Rádio de fundo alternada.'},
        {'label': 'PRÓXIMA FAIXA', 'cmd': 'music_next', 'val': '', 'iconKey': 'skip', 'colorVal': 0xFF06B6D4, 'glowColor': 0xFF38BDF8, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_cyber.wav', 'scenePreview': '⏭️ Faixa seguinte a tocar no leitor.'},
        {'label': 'CRIAR CLIPE', 'cmd': 'save_clip', 'val': '', 'iconKey': 'clip', 'colorVal': 0xFFF43F5E, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_pulse.wav', 'scenePreview': '🎬 Últimos 30s guardados em formato Vertical 9:16!'},
        {'label': 'APLAUSOS', 'cmd': 'sound_clap', 'val': '', 'iconKey': 'clap', 'colorVal': 0xFF8B5CF6, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_cyber.wav', 'ttsText': 'Aplausos para o chat!', 'scenePreview': '👏 Efeito sonoro de Aplausos disparado na live!'},
        {'label': 'BUZINA MLG', 'cmd': 'sound_horn', 'val': '', 'iconKey': 'horn', 'colorVal': 0xFFF97316, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_zerog.wav', 'ttsText': 'Buzina de alerta!', 'scenePreview': '📯 Buzina épica disparada na live!'},
        {'label': 'GIRAR ROLETA', 'cmd': 'spin_wheel', 'val': '', 'iconKey': 'wheel', 'colorVal': 0xFFEC4899, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_cyber.wav', 'scenePreview': '🎡 Roleta 3D interativa a girar no ecrã!'},
        {'label': 'ALERTA VIP', 'cmd': 'test_alert', 'val': '', 'iconKey': 'alert', 'colorVal': 0xFFEAB308, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_glass.wav', 'scenePreview': '🔔 Overlay de Alerta VIP exibido na live!'},
        {'label': 'HYPE FIRE', 'cmd': 'test_alert', 'val': 'hype', 'iconKey': 'fire', 'colorVal': 0xFF0EA5E9, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_pulse.wav', 'scenePreview': '🔥 Animação Hype Fire ativada no overlay!'},
      ];


  Future<void> _loadDeckPrefs() async {
    final p = await SharedPreferences.getInstance();
    final rawBtns = p.getString('hell_streamdeck_buttons_v4');
    if (rawBtns != null && rawBtns.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawBtns) as List;
        _buttons = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _cols = p.getInt('hell_deck_cols_v4') ?? 4;
        _rows = p.getInt('hell_deck_rows_v4') ?? 3;
        _bgThemeMode = p.getString('hell_deck_bg_v4') ?? 'dark';
        _keyRgbMode = p.getString('hell_deck_key_rgb_v1') ?? 'key_wave';
        _keyRgbZone = p.getString('hell_deck_key_zone_v1') ?? 'both';
        _showWatermark = p.getBool('hell_deck_wm_v4') ?? true;
        _previewPopupEnabled = p.getBool('hell_deck_prev_v4') ?? true;
      });
    }
  }

  Future<void> _saveDeckPrefs() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('hell_streamdeck_buttons_v4', jsonEncode(_buttons));
    await p.setInt('hell_deck_cols_v4', _cols);
    await p.setInt('hell_deck_rows_v4', _rows);
    await p.setString('hell_deck_bg_v4', _bgThemeMode);
    await p.setString('hell_deck_key_rgb_v1', _keyRgbMode);
    await p.setString('hell_deck_key_zone_v1', _keyRgbZone);
    await p.setBool('hell_deck_wm_v4', _showWatermark);
    await p.setBool('hell_deck_prev_v4', _previewPopupEnabled);
  }

  Future<void> _checkAndShowDeckTutorial() async {
    final p = await SharedPreferences.getInstance();
    final hideTutorial = p.getBool('hell_deck_hide_tutorial_v1') ?? false;
    if (!hideTutorial && mounted) {
      _openDeckHelpTutorialDialog();
    }
  }

  void _openDeckHelpTutorialDialog() async {
    final p = await SharedPreferences.getInstance();
    bool dontShowAgain = p.getBool('hell_deck_hide_tutorial_v1') ?? false;
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF0A1433),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF38BDF8), width: 1.5),
          ),
          title: const Row(
            children: [
              Icon(Icons.help_outline_rounded, color: Color(0xFF38BDF8)),
              SizedBox(width: 8),
              Expanded(
                child: Text('Guia Rápido · Stream Deck HELL Pro', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('🖥️ ECRÃ CHEIO SEM BORDAS (PRO):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                const SizedBox(height: 4),
                const Text(
                  '• No Telemóvel / Tablet: Afasta 2 dedos no ecrã para entrar em Ecrã Cheio. Junta 2 dedos ou usa o gesto retroceder para sair.\n'
                  '• No PC (Windows): Prime F11 ou F12 para alternar Ecrã Cheio, ou ESC para sair.',
                  style: TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.35),
                ),
                const Divider(height: 18),
                const Text('📱 EMPARELHAR 2.º EQUIPAMENTO:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.greenAccent)),
                const SizedBox(height: 4),
                const Text(
                  '1. Instala o HELL CREATOR OS no 2.º aparelho (Telemóvel, Tablet ou PC) e inicia sessão na tua conta.\n'
                  '2. No equipamento principal onde decorre a live, toca no ícone QR Code da barra superior.\n'
                  '3. Lê o QR Code ou cola o Código de Sincronização no 2.º aparelho para controlar cenas, sons e alertas em tempo real!',
                  style: TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.35),
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  activeColor: const Color(0xFF38BDF8),
                  title: const Text('Não voltar a mostrar esta mensagem ao abrir', style: TextStyle(fontSize: 11.5)),
                  value: dontShowAgain,
                  onChanged: (v) async {
                    final val = v ?? false;
                    setDlg(() => dontShowAgain = val);
                    await p.setBool('hell_deck_hide_tutorial_v1', val);
                  },
                ),
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Entendi'),
            ),
          ],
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
  void _openPairDeviceDialog() {
    final code = widget.generatedCode ?? 'HELL-482910';
    final room = widget.activeRoom.isEmpty ? 'default' : widget.activeRoom;
    final localUrl = 'http://${LocalObsServer.localIp}:${LocalObsServer.port}';
    final qrPayload = jsonEncode(<String, String>{
      'app': 'HELL_CREATOR_OS',
      'action': 'open_stream_deck',
      'room': room,
      'code': code,
      'host': localUrl,
    });
    final codeCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A1433),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF38BDF8), width: 1.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.qr_code_2_rounded, color: Color(0xFF38BDF8)),
            SizedBox(width: 8),
            Expanded(
              child: Text('Emparelhar 2.º Equipamento (Tempo Real)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF38BDF8).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.45)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('💡 COMO ATIVAR NO 2.º APARELHO:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                    SizedBox(height: 4),
                    Text(
                      '1. Mantém a live a correr no equipamento principal (PC ou Telemóvel).\n'
                      '2. Abre o HELL CREATOR OS no 2.º aparelho (Telemóvel/Tablet) com a mesma conta.\n'
                      '3. Lê o QR Code abaixo ou cola o Código de Sincronização para controlar cenas, sons e alertas sem tocar no ecrã principal!',
                      style: TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.35),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: QrImageView(
                    data: qrPayload,
                    version: QrVersions.auto,
                    size: 155,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  'Ligação Direta Wi-Fi: $localUrl',
                  style: const TextStyle(fontSize: 11, color: Colors.greenAccent, fontWeight: FontWeight.w700),
                ),
              ),
              const Divider(height: 20),
              const Text('CÓDIGO DESTE EQUIPAMENTO:', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SelectableText(code, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: 2)),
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
              const SizedBox(height: 10),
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
    );
  }


  void _openAppearanceAndGridDialog() {
    const gridOptions = <String>['4x1', '4x2', '4x3', '4x4', '5x1', '5x2', '5x3', '5x4'];
    const bgModes = <Map<String, String>>[
      {'id': 'dark', 'label': '🌑 Escuro Profundo OLED (Destaca Assinatura)'},
      {'id': 'gradient_blue', 'label': '🌌 Gradiente Azul Estúdio'},
      {'id': 'gradient_purple', 'label': '🔮 Gradiente Cyber Roxo'},
      {'id': 'rgb_wave', 'label': '🌈 Fundo RGB Onda Contínua'},
    ];
    const keyRgbModes = <Map<String, String>>[
      {'id': 'key_wave', 'label': '🌊 Onda Diagonal Tecla a Tecla'},
      {'id': 'key_breathe', 'label': '💓 Respiração Néon Sincronizada'},
      {'id': 'key_random', 'label': '⚡ Matrix / Cyber Aleatório Tecla a Tecla'},
      {'id': 'off', 'label': '🚫 Desligado (Cor Fixa da Tecla)'},
    ];
    const keyRgbZones = <Map<String, String>>[
      {'id': 'both', 'label': '✨ Bordas + Interior da Tecla'},
      {'id': 'borders', 'label': '🔲 Apenas nas Bordas (Contorno Néon)'},
      {'id': 'inside', 'label': '💡 Interior (Ilumina Toda a Tecla)'},
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF0B1636),
          title: const Text('🎨 Grelha, RGB Teclas & Aspeto Deck', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Disposição da Grelha (Stream Deck Pro):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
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
                        setDlg(() {});
                        _saveDeckPrefs();
                      },
                    );
                  }).toList(),
                ),
                const Divider(height: 18),
                DropdownButtonFormField<String>(
                  value: _keyRgbMode,
                  dropdownColor: const Color(0xFF04091A),
                  decoration: const InputDecoration(labelText: '🌈 Animação RGB Tecla a Tecla', isDense: true),
                  items: keyRgbModes.map((m) => DropdownMenuItem(value: m['id'], child: Text(m['label']!, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _keyRgbMode = v);
                      setDlg(() {});
                      _saveDeckPrefs();
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _keyRgbZone,
                  dropdownColor: const Color(0xFF04091A),
                  decoration: const InputDecoration(labelText: '💡 Zona da Luz RGB na Tecla', isDense: true),
                  items: keyRgbZones.map((m) => DropdownMenuItem(value: m['id'], child: Text(m['label']!, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _keyRgbZone = v);
                      setDlg(() {});
                      _saveDeckPrefs();
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _bgThemeMode,
                  dropdownColor: const Color(0xFF04091A),
                  decoration: const InputDecoration(labelText: 'Fundo por Trás das Teclas', isDense: true),
                  items: bgModes.map((m) => DropdownMenuItem(value: m['id'], child: Text(m['label']!, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _bgThemeMode = v);
                      setDlg(() {});
                      _saveDeckPrefs();
                    }
                  },
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  activeColor: const Color(0xFF38BDF8),
                  title: const Text('Assinatura "Stream Deck HELL" no Fundo', style: TextStyle(fontSize: 12)),
                  value: _showWatermark,
                  onChanged: (v) {
                    setState(() => _showWatermark = v);
                    setDlg(() {});
                    _saveDeckPrefs();
                  },
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  activeColor: const Color(0xFF38BDF8),
                  title: const Text('Ecrã Completo Sem Bordas', style: TextStyle(fontSize: 12)),
                  value: _borderlessFullMode,
                  onChanged: (v) {
                    _setTrueBorderlessFullScreen(v);
                    setDlg(() {});
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Concluir')),
          ],
        ),
      ),
    );
  }
  Future<void> _playDeckAudioOrTts({String? audioPath, String? ttsText}) async {
    try {
      await _deckAudioPlayer.stop();
      await _deckTts.stop();
      bool playedLocal = false;

      if (audioPath != null && audioPath.isNotEmpty) {
        if (audioPath.startsWith('sounds/')) {
          await _deckAudioPlayer.play(AssetSource(audioPath));
          playedLocal = true;
        } else if (!audioPath.startsWith('http') && File(audioPath).existsSync()) {
          await _deckAudioPlayer.play(DeviceFileSource(audioPath));
          playedLocal = true;
        } else if (audioPath.startsWith('http')) {
          try {
            await _deckAudioPlayer.play(UrlSource(audioPath));
            playedLocal = true;
          } catch (_) {
            // Sem internet: usa efeito local embutido como fallback imediato
            await _deckAudioPlayer.play(AssetSource('sounds/tap_cyber.wav'));
          }
        }
      }

      if (!playedLocal && (ttsText == null || ttsText.trim().isEmpty)) {
        await _deckAudioPlayer.play(AssetSource('sounds/tap_cyber.wav'));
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
    final color = Color((b['colorVal'] as int?) ?? 0xFF38BDF8);
    final soundPath = (b['soundPath'] ?? 'sounds/tap_cyber.wav').toString();
    final ttsText = (b['ttsText'] ?? '').toString();
    final previewDesc = (b['scenePreview'] ?? 'Ação [$cmd] executada na live!').toString();

    HapticFeedback.mediumImpact();
    _playDeckAudioOrTts(audioPath: soundPath, ttsText: ttsText);
    if (cmd == 'toggle_mute') {
      widget.onToggleMute();
    } else {
      _syncButtonVisualState(index, b);
      widget.onSendCommand(cmd, val);
      try {
        widget.socket.emit('deck_command', {
          'room': widget.pairedRoom ?? widget.activeRoom,
          'index': index,
          'cmd': cmd,
          'val': val,
        });
      } catch (_) {}
    }

    if (_previewPopupEnabled && mounted) {
      LiveActionSimulator.showSimulatedOverlay(
        context,
        category: 'STREAM DECK · $label',
        title: label,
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
    String selectedCmd = (existing['cmd'] ?? 'scene_game').toString();
    String selectedIconKey = (existing['iconKey'] ?? 'bolt').toString();
    int selectedColor = (existing['colorVal'] as int?) ?? 0xFF38BDF8;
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
      {'cmd': 'music_toggle', 'name': '🎵 Música / Rádio Play / Pause'},
      {'cmd': 'music_next', 'name': '⏭️ Próxima Música / Rádio'},
      {'cmd': 'spin_wheel', 'name': '🎡 Girar Roleta 3D'},
      {'cmd': 'test_alert', 'name': '🔔 Disparar Alerta na Live'},
    ];

    if (!actionsList.any((a) => a['cmd'] == selectedCmd)) selectedCmd = 'play_sound_only';
    const palette = <int>[0xFF38BDF8, 0xFF1E78FF, 0xFF22C55E, 0xFFEF4444, 0xFFF59E0B, 0xFFA855F7, 0xFFEC4899, 0xFF14B8A6];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF0B1636),
          title: Text(isEditing ? '🎛️ Personalizar Tecla 4K' : '➕ Nova Tecla', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: labelCtrl, decoration: const InputDecoration(labelText: 'Nome da Tecla', isDense: true)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedCmd,
                  dropdownColor: const Color(0xFF050B1E),
                  decoration: const InputDecoration(labelText: 'Ação da Tecla', isDense: true),
                  items: actionsList.map((a) => DropdownMenuItem(value: a['cmd'], child: Text(a['name']!, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (v) => setDlg(() => selectedCmd = v ?? 'scene_game'),
                ),
                const SizedBox(height: 10),
                const Text('Símbolo da Tecla:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _iconCatalog.entries.map((e) {
                    final sel = selectedIconKey == e.key;
                    return InkWell(
                      onTap: () => setDlg(() => selectedIconKey = e.key),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: sel ? Color(selectedColor).withOpacity(0.3) : const Color(0xFF04091A),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: sel ? Colors.white : Colors.white12),
                        ),
                        child: Icon(e.value, size: 18, color: Color(selectedColor)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Descrição da Cena na Pré-visualização', isDense: true)),
                const SizedBox(height: 8),
                TextField(controller: ttsCtrl, decoration: const InputDecoration(labelText: '🗣️ Frase Falada pela Voz TTS', isDense: true)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () async {
                        final picked = await OnlineMediaRepository.openOnlineLibraryPicker(context, initialTab: 'sounds', previewPlayer: _deckAudioPlayer);
                        if (picked != null && picked['url'] != null) setDlg(() => soundPath = picked['url']);
                      },
                      icon: const Icon(Icons.library_music_rounded, size: 15),
                      label: const Text('Sons Online', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final picked = await OnlineMediaRepository.openOnlineLibraryPicker(context, initialTab: 'gifs');
                        if (picked != null && picked['url'] != null) setDlg(() => imagePath = picked['url']);
                      },
                      icon: const Icon(Icons.gif_box_outlined, size: 15),
                      label: const Text('GIF / Imagem', style: TextStyle(fontSize: 11)),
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
                const Text('Cor da Tecla & Luz de Estado Ativo:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: palette.map((c) => GestureDetector(
                        onTap: () => setDlg(() => selectedColor = c),
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: Color(c),
                          child: selectedColor == c ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                        ),
                      )).toList(),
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
                  'iconKey': selectedIconKey,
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
                });
                _saveDeckPrefs();
                Navigator.pop(ctx);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

   Color _computeKeyRgbColor(int index, Color baseAccent) {
    if (_keyRgbMode == 'off') return baseAccent;
    final double t = _rgbCtrl.value;
    final int row = index ~/ _cols;
    final int col = index % _cols;

    if (_keyRgbMode == 'key_breathe') {
      final double hue = (t * 360) % 360;
      return HSVColor.fromAHSV(1.0, hue, 0.90, 1.0).toColor();
    }
    if (_keyRgbMode == 'key_random') {
      final double seed = ((index + 1) * 73.17 + (t * 8).floor() * 41.3) % 360;
      return HSVColor.fromAHSV(1.0, seed, 0.92, 1.0).toColor();
    }
    // Onda diagonal tecla a tecla ('key_wave')
    final double waveHue = ((t * 360) + (col * 36) + (row * 28)) % 360;
    return HSVColor.fromAHSV(1.0, waveHue, 0.90, 1.0).toColor();
  }

  Widget _buildSingleGlassDeckKey(int index, Map<String, dynamic> b, {bool isDraggingHover = false}) {
    final isMuteBtn = b['cmd'] == 'toggle_mute';
    final isOn = isMuteBtn ? widget.isMuted : (_activeContinuousStates[index] == true);
    final Color baseAccent = isMuteBtn
        ? (widget.isMuted ? Colors.redAccent : const Color(0xFF38BDF8))
        : Color((b['colorVal'] as int?) ?? 0xFF38BDF8);
    final Color rgbColor = _computeKeyRgbColor(index, baseAccent);

    final bool rgbOnBorders = _keyRgbMode != 'off' && (_keyRgbZone == 'borders' || _keyRgbZone == 'both');
    final bool rgbOnInside = _keyRgbMode != 'off' && (_keyRgbZone == 'inside' || _keyRgbZone == 'both');

    final Color activeGlow = isMuteBtn
        ? Colors.redAccent
        : Color((b['glowColor'] as int?) ?? 0xFF22C55E);

    final Color borderColor = isDraggingHover
        ? Colors.amberAccent
        : (isOn
            ? activeGlow
            : (rgbOnBorders ? rgbColor.withOpacity(0.88) : baseAccent.withOpacity(0.55)));

    final IconData iconData = isMuteBtn
        ? (widget.isMuted ? Icons.mic_off_rounded : Icons.mic_rounded)
        : (_iconCatalog[b['iconKey']] ?? Icons.bolt_rounded);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: borderColor,
          width: isDraggingHover ? 2.4 : (isOn ? 2.3 : (rgbOnBorders ? 1.8 : 1.3)),
        ),
        boxShadow: [
          if (isOn)
            BoxShadow(
              color: activeGlow.withOpacity(0.60),
              blurRadius: 20,
              spreadRadius: 1,
            )
          else if (rgbOnBorders)
            BoxShadow(
              color: rgbColor.withOpacity(0.35),
              blurRadius: 12,
              spreadRadius: 0.5,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.5),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4.5, sigmaY: 4.5),
          child: Container(
            // Vidro ultra-translúcido para deixar ver claramente a assinatura "Stream Deck HELL" atrás
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(isOn ? 0.16 : 0.08),
                  (rgbOnInside ? rgbColor : baseAccent).withOpacity(isOn ? 0.22 : (rgbOnInside ? 0.16 : 0.04)),
                  const Color(0xFF04091A).withOpacity(0.22),
                ],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  opacity: isOn ? 1.0 : 0.0,
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          activeGlow.withOpacity(0.90),
                          activeGlow.withOpacity(0.32),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 10,
                  right: 10,
                  child: Container(
                    height: 1.5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.transparent, Colors.white.withOpacity(0.60), Colors.transparent],
                      ),
                    ),
                  ),
                ),
                if (isOn)
                  Positioned(
                    top: 7,
                    right: 7,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: activeGlow,
                        boxShadow: [BoxShadow(color: activeGlow, blurRadius: 8)],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Icon(
                            iconData,
                            size: 30,
                            color: isOn ? Colors.white : (rgbOnInside ? rgbColor : baseAccent),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        isMuteBtn ? (widget.isMuted ? 'CORTADO' : 'SOM ATIVO') : (b['label'] ?? '').toString(),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 10.5,
                          letterSpacing: 0.3,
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
    );
  }

  BoxDecoration _buildDynamicDeckBackground(double animVal) {
    if (_bgThemeMode == 'dark') {
      return const BoxDecoration(color: Color(0xFF030612));
    }
    if (_bgThemeMode == 'gradient_blue') {
      return const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B1F4D), Color(0xFF04091A), Color(0xFF082F49)],
        ),
      );
    }
    if (_bgThemeMode == 'gradient_purple') {
      return const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2E1065), Color(0xFF050B1E), Color(0xFF4C0519)],
        ),
      );
    }
    if (_bgThemeMode == 'rgb_random') {
      final h1 = ((animVal * 360) + 45) % 360;
      final h2 = ((animVal * 360) + 190) % 360;
      final h3 = ((animVal * 360) + 300) % 360;
      return BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(sin(animVal * 2 * pi) * 0.4, cos(animVal * 2 * pi) * 0.4),
          radius: 1.25,
          colors: [
            HSVColor.fromAHSV(1.0, h1, 0.85, 0.26).toColor(),
            HSVColor.fromAHSV(1.0, h2, 0.85, 0.16).toColor(),
            HSVColor.fromAHSV(1.0, h3, 0.85, 0.10).toColor(),
          ],
        ),
      );
    }
    final hueA = (animVal * 360) % 360;
    final hueB = (hueA + 120) % 360;
    final hueC = (hueA + 240) % 360;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          HSVColor.fromAHSV(1.0, hueA, 0.82, 0.22).toColor(),
          const Color(0xFF04091A),
          HSVColor.fromAHSV(1.0, hueB, 0.82, 0.20).toColor(),
          HSVColor.fromAHSV(1.0, hueC, 0.82, 0.18).toColor(),
        ],
      ),
    );
  }

   @override
  Widget build(BuildContext context) {
    final totalPerPage = _cols * _rows;
    final pageCount = (_buttons.length / totalPerPage).ceil().clamp(1, 20);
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
            backgroundColor: const Color(0xFF030612),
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
                child: Stack(
                  children: [
                    if (_showWatermark)
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: _StreamDeckHellSignatureWatermark(),
                        ),
                      ),
                    Column(
                      children: [
                        if (!_borderlessFullMode)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            color: const Color(0xFF071029).withOpacity(0.85),
                            child: Row(
                              children: [
                                IconButton(
                                  tooltip: 'Voltar',
                                  icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: Color(0xFF38BDF8)),
                                  onPressed: widget.onMinimizeDeck,
                                ),
                                Expanded(
                                  child: Center(
                                    child: Text(
                                      'STREAM DECK HELL · ${_cols}x$_rows',
                                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1.0),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Grelha & RGB Teclas',
                                  icon: const Icon(Icons.dashboard_customize_rounded, color: Color(0xFF38BDF8), size: 20),
                                  onPressed: _openAppearanceAndGridDialog,
                                ),
                                IconButton(
                                  tooltip: 'Gravador de Episódios & Replay (0 MB)',
                                  icon: const Icon(Icons.video_library_rounded, color: Colors.redAccent, size: 20),
                                  onPressed: () => showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: const Color(0xFF050B1E),
                                    builder: (_) => Padding(
                                      padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
                                      child: SingleChildScrollView(
                                        child: HellEpisodeRecorderPanel(onSendDeckCommand: widget.onSendCommand),
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Editar Teclas',
                                  icon: Icon(_editMode ? Icons.check_circle_rounded : Icons.edit_rounded, color: Colors.amberAccent, size: 20),
                                  onPressed: () => setState(() => _editMode = !_editMode),
                                ),
                                IconButton(
                                  tooltip: 'Adicionar Tecla',
                                  icon: const Icon(Icons.add_box_outlined, color: Colors.greenAccent, size: 20),
                                  onPressed: () => _openProKeyEditorModal(null),
                                ),
                                IconButton(
                                  tooltip: 'Emparelhar 2.º Equipamento (QR Code)',
                                  icon: const Icon(Icons.qr_code_2_rounded, color: Color(0xFF38BDF8), size: 20),
                                  onPressed: _openPairDeviceDialog,
                                ),
                                IconButton(
                                  tooltip: 'Ajuda & Tutorial',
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
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              const double spacing = 10.0;
                              const double pad = 12.0;
                              final double availW = (constraints.maxWidth - (pad * 2) - (spacing * (_cols - 1))).clamp(80.0, 4000.0);
                              final double availH = (constraints.maxHeight - (pad * 2) - (spacing * (_rows - 1))).clamp(80.0, 4000.0);
                              final double cellW = availW / _cols;
                              final double cellH = availH / _rows;
                              final double exactAspectRatio = (cellW / cellH).clamp(0.45, 3.2);

                              return PageView.builder(
                                controller: _pageCtrl,
                                onPageChanged: (p) => setState(() => _currentPage = p),
                                itemCount: pageCount,
                                itemBuilder: (context, pageIndex) {
                                  final start = pageIndex * totalPerPage;
                                  final end = (start + totalPerPage).clamp(0, _buttons.length);
                                  final pageButtons = _buttons.sublist(start, end);

                                  return Padding(
                                    padding: const EdgeInsets.all(pad),
                                    child: GridView.builder(
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: pageButtons.length,
                                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: _cols,
                                        crossAxisSpacing: spacing,
                                        mainAxisSpacing: spacing,
                                        childAspectRatio: exactAspectRatio,
                                      ),
                                      itemBuilder: (ctx, idx) {
                                        final realIndex = start + idx;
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
                                                                                            onTap: () => _editMode ? _openProKeyEditorModal(realIndex) : _executeKeyAction(realIndex, b),
                                              child: _buildSingleGlassDeckKey(realIndex, b, isDraggingHover: candidateData.isNotEmpty),
                                            );

                                            return LongPressDraggable<int>(
                                              data: realIndex,
                                              delay: const Duration(milliseconds: 260),
                                              feedback: Material(
                                                color: Colors.transparent,
                                                child: SizedBox(
                                                  width: cellW.clamp(70.0, 180.0),
                                                  height: cellH.clamp(60.0, 150.0),
                                                  child: _buildSingleGlassDeckKey(realIndex, b, isDraggingHover: true),
                                                ),
                                              ),
                                              childWhenDragging: Opacity(opacity: 0.28, child: keyWidget),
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
                        if (!_borderlessFullMode)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6, top: 2),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(pageCount, (pIdx) {
                                final active = pIdx == _currentPage;
                                return GestureDetector(
                                  onTap: () => _pageCtrl.animateToPage(pIdx, duration: const Duration(milliseconds: 260), curve: Curves.easeOut),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    margin: const EdgeInsets.symmetric(horizontal: 4),
                                    width: active ? 20 : 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      color: active ? const Color(0xFF38BDF8) : Colors.white24,
                                      boxShadow: active ? [BoxShadow(color: const Color(0xFF38BDF8).withOpacity(0.8), blurRadius: 8)] : null,
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                      ],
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

class _StreamDeckHellSignatureWatermark extends StatelessWidget {

  const _StreamDeckHellSignatureWatermark();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double sigWidth = (constraints.maxWidth * 0.88).clamp(260.0, 740.0);
        return Center(
          child: Opacity(
            opacity: 0.34,
            child: SizedBox(
              width: sigWidth,
              height: sigWidth * 0.44,
              child: CustomPaint(
                painter: _MetallicSignaturePainter(),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MetallicSignaturePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final metallicShader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFFFFFFF),
        Color(0xFFCBD5E1),
        Color(0xFF38BDF8),
        Color(0xFFE2E8F0),
        Color(0xFF94A3B8),
      ],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    final line1Shadow = TextPainter(
      text: TextSpan(
        text: 'Stream Deck',
        style: TextStyle(
          fontFamily: 'serif',
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w600,
          fontSize: w * 0.125,
          letterSpacing: 1.8,
          color: Colors.black.withOpacity(0.80),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: w);

    final line1Offset = Offset(
      (w - line1Shadow.width) / 2,
      (h * 0.28) - (line1Shadow.height / 2),
    );
    line1Shadow.paint(canvas, line1Offset.translate(2, 3));

    final line1Main = TextPainter(
      text: TextSpan(
        text: 'Stream Deck',
        style: TextStyle(
          fontFamily: 'serif',
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w600,
          fontSize: w * 0.125,
          letterSpacing: 1.8,
          foreground: Paint()..shader = metallicShader,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: w);
    line1Main.paint(canvas, line1Offset);

    final line2Shadow = TextPainter(
      text: TextSpan(
        text: 'HELL',
        style: TextStyle(
          fontFamily: 'serif',
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w900,
          fontSize: w * 0.165,
          letterSpacing: 8.0,
          color: Colors.black.withOpacity(0.85),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: w);

    final line2Offset = Offset(
      (w - line2Shadow.width) / 2,
      (h * 0.62) - (line2Shadow.height / 2),
    );
    line2Shadow.paint(canvas, line2Offset.translate(2.5, 3.5));

    final line2Main = TextPainter(
      text: TextSpan(
        text: 'HELL',
        style: TextStyle(
          fontFamily: 'serif',
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w900,
          fontSize: w * 0.165,
          letterSpacing: 8.0,
          foreground: Paint()..shader = metallicShader,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: w);
    line2Main.paint(canvas, line2Offset);

    final swooshPath = Path()
      ..moveTo(w * 0.24, h * 0.85)
      ..quadraticBezierTo(w * 0.50, h * 0.74, w * 0.76, h * 0.82);

    final swooshShadow = Paint()
      ..color = Colors.black.withOpacity(0.70)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (h * 0.022).clamp(1.8, 4.0)
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(swooshPath.shift(const Offset(1.5, 2.5)), swooshShadow);

    final swooshPaint = Paint()
      ..shader = metallicShader
      ..style = PaintingStyle.stroke
      ..strokeWidth = (h * 0.020).clamp(1.6, 3.6)
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(swooshPath, swooshPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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

