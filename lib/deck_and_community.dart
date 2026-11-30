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
  String _keyRgbMode = 'off'; // 'off', 'ripple', 'pulse', 'starlight', 'wave', 'scanline', 'matrix'
  String _keyRgbZone = 'both'; // 'both', 'borders', 'inside'
  double _rgbBrightness = 0.65; // 0.0 a 1.0 (intensidade da luz RGB)
  bool _useGlobalKeyColor = true;
  int _globalKeyColorVal = 0xFFF8FAFC; // Branco Cristal Clean por defeito

  int? _rippleOriginIndex;
  DateTime? _rippleStartTime;

  late AnimationController _rgbCtrl;
  final PageController _pageCtrl = PageController();
  int _currentPage = 0;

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
    'rec': Icons.fiber_manual_record_rounded,
    'wheel': Icons.casino_rounded,
    'alert': Icons.notifications_active_rounded,
    'fire': Icons.local_fire_department_rounded,
    'star': Icons.star_rounded,
  };

  late List<Map<String, dynamic>> _buttons;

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
        {'label': 'CORTAR SOM', 'cmd': 'toggle_mute', 'val': '', 'iconKey': 'mic', 'colorVal': 0xFFEF4444, 'glowColor': 0xFFEF4444, 'isContinuous': true, 'sceneGroup': false, 'soundPath': 'sounds/tap_pulse.wav', 'scenePreview': '🔇 Microfone silenciado/reativado na transmissão.'},
        {'label': 'CENA LIVE', 'cmd': 'scene_game', 'val': 'game', 'iconKey': 'game', 'colorVal': 0xFFF8FAFC, 'glowColor': 0xFF22C55E, 'isContinuous': true, 'sceneGroup': true, 'soundPath': 'sounds/tap_cyber.wav', 'scenePreview': '🎮 Transição para a Cena Principal da Live!'},
        {'label': 'CÂMARA FULL', 'cmd': 'scene_cam', 'val': 'cam', 'iconKey': 'scene', 'colorVal': 0xFFF8FAFC, 'glowColor': 0xFF22C55E, 'isContinuous': true, 'sceneGroup': true, 'soundPath': 'sounds/tap_glass.wav', 'scenePreview': '📷 Câmara em Ecrã Inteiro destacada.'},
        {'label': 'PAUSA / BRB', 'cmd': 'scene_brb', 'val': 'brb', 'iconKey': 'pause', 'colorVal': 0xFFF59E0B, 'glowColor': 0xFF22C55E, 'isContinuous': true, 'sceneGroup': true, 'soundPath': 'sounds/tap_zerog.wav', 'scenePreview': '⏸️ Ecrã de Pausa (Volto Já) ativo.'},
        {'label': 'PLAY / PAUSE', 'cmd': 'music_toggle', 'val': '', 'iconKey': 'music', 'colorVal': 0xFFF8FAFC, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_glass.wav', 'scenePreview': '🎵 Música / Rádio de fundo alternada.'},
        {'label': 'PRÓXIMA FAIXA', 'cmd': 'music_next', 'val': '', 'iconKey': 'skip', 'colorVal': 0xFFF8FAFC, 'glowColor': 0xFF38BDF8, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_cyber.wav', 'scenePreview': '⏭️ Faixa seguinte a tocar no leitor.'},
        {'label': 'CRIAR CLIPE', 'cmd': 'save_clip', 'val': '', 'iconKey': 'clip', 'colorVal': 0xFFF43F5E, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_pulse.wav', 'scenePreview': '🎬 Últimos 30s guardados em formato Vertical 9:16!'},
        {'label': 'APLAUSOS', 'cmd': 'sound_clap', 'val': '', 'iconKey': 'clap', 'colorVal': 0xFFF8FAFC, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_cyber.wav', 'ttsText': 'Aplausos para o chat!', 'scenePreview': '👏 Efeito sonoro de Aplausos disparado!'},
        {'label': 'BUZINA MLG', 'cmd': 'sound_horn', 'val': '', 'iconKey': 'horn', 'colorVal': 0xFFF97316, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_zerog.wav', 'ttsText': 'Buzina de alerta!', 'scenePreview': '📯 Buzina épica disparada na live!'},
        {'label': 'GIRAR ROLETA', 'cmd': 'spin_wheel', 'val': '', 'iconKey': 'wheel', 'colorVal': 0xFFF8FAFC, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_cyber.wav', 'scenePreview': '🎡 Roleta 3D interativa a girar!'},
        {'label': 'ALERTA VIP', 'cmd': 'test_alert', 'val': '', 'iconKey': 'alert', 'colorVal': 0xFFEAB308, 'glowColor': 0xFF22C55E, 'isContinuous': false, 'sceneGroup': false, 'soundPath': 'sounds/tap_glass.wav', 'scenePreview': '🔔 Overlay de Alerta VIP exibido!'},
      ];

  Future<void> _loadDeckPrefs() async {
    final p = await SharedPreferences.getInstance();
    final rawBtns = p.getString('hell_streamdeck_buttons_v5');
    if (rawBtns != null && rawBtns.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawBtns) as List;
        _buttons = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _cols = p.getInt('hell_deck_cols_v5') ?? 4;
        _rows = p.getInt('hell_deck_rows_v5') ?? 3;
        _bgThemeMode = p.getString('hell_deck_bg_v5') ?? 'oled_black';
        _keyRgbMode = p.getString('hell_deck_key_rgb_v5') ?? 'off';
        _keyRgbZone = p.getString('hell_deck_key_zone_v5') ?? 'both';
        _rgbBrightness = p.getDouble('hell_deck_rgb_bright_v5') ?? 0.65;
        _useGlobalKeyColor = p.getBool('hell_deck_use_global_col_v5') ?? true;
        _globalKeyColorVal = p.getInt('hell_deck_global_col_v5') ?? 0xFFF8FAFC;
        _previewPopupEnabled = p.getBool('hell_deck_prev_v5') ?? true;
      });
    }
  }

  Future<void> _saveDeckPrefs() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('hell_streamdeck_buttons_v5', jsonEncode(_buttons));
    await p.setInt('hell_deck_cols_v5', _cols);
    await p.setInt('hell_deck_rows_v5', _rows);
    await p.setString('hell_deck_bg_v5', _bgThemeMode);
    await p.setString('hell_deck_key_rgb_v5', _keyRgbMode);
    await p.setString('hell_deck_key_zone_v5', _keyRgbZone);
    await p.setDouble('hell_deck_rgb_bright_v5', _rgbBrightness);
    await p.setBool('hell_deck_use_global_col_v5', _useGlobalKeyColor);
    await p.setInt('hell_deck_global_col_v5', _globalKeyColorVal);
    await p.setBool('hell_deck_prev_v5', _previewPopupEnabled);
  }
  Future<void> _checkAndShowDeckTutorial() async {
    final p = await SharedPreferences.getInstance();
    final hideTutorial = p.getBool('hell_deck_hide_tutorial_v2') ?? false;
    if (!hideTutorial && mounted) {
      _openDeckHelpTutorialDialog();
    }
  }

  void _openDeckHelpTutorialDialog() async {
    final p = await SharedPreferences.getInstance();
    bool dontShowAgain = p.getBool('hell_deck_hide_tutorial_v2') ?? false;
    if (!mounted) return;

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
              Icon(Icons.help_outline_rounded, color: Color(0xFF38BDF8)),
              SizedBox(width: 8),
              Expanded(
                child: Text('Guia · Stream Deck HELL Pro', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('📱 EMPARELHAR 2.º EQUIPAMENTO (TEMPO REAL):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.greenAccent)),
                const SizedBox(height: 4),
                const Text(
                  '1. Instala o HELL CREATOR OS no 2.º aparelho (Telemóvel, Tablet ou PC) e inicia sessão na tua conta.\n'
                  '2. No equipamento principal onde decorre a live, abre o Stream Deck e toca no ícone de Sincronizar (corrente/link) para copiar o teu Código.\n'
                  '3. No 2.º aparelho, toca no mesmo ícone, cola o Código e carrega em "Sincronizar Agora". Passas a controlar toda a app em simultâneo!',
                  style: TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.35),
                ),
                const Divider(height: 18),
                const Text('🎛️ GESTOS & PERSONALIZAÇÃO:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                const SizedBox(height: 4),
                const Text(
                  '• Pressionar sem arrastar numa tecla: Abre a personalização dessa tecla.\n'
                  '• Pressionar e arrastar: Move a tecla para qualquer posição.\n'
                  '• Afasta 2 dedos no ecrã para Ecrã Cheio (junta 2 dedos, usa retroceder ou F11/ESC no PC para sair).',
                  style: TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.35),
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  activeColor: const Color(0xFF38BDF8),
                  title: const Text('Não voltar a mostrar esta mensagem', style: TextStyle(fontSize: 11.5)),
                  value: dontShowAgain,
                  onChanged: (v) async {
                    final val = v ?? false;
                    setDlg(() => dontShowAgain = val);
                    await p.setBool('hell_deck_hide_tutorial_v2', val);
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

  void _openPairDeviceDialog() async {
    final p = await SharedPreferences.getInstance();
    final hidePairGuide = p.getBool('hell_deck_hide_pair_guide_v1') ?? false;
    bool dontShowPairGuide = hidePairGuide;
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
                            await p.setBool('hell_deck_hide_pair_guide_v1', val);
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
      {'id': 'pulse', 'label': '💓 Pulsar (Respiração Néon Suave)'},
      {'id': 'starlight', 'label': '✨ Céu Estrelado (Cintilação OLED QHD+)'},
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
      0xFFF8FAFC, // Branco Cristal Clean
      0xFF38BDF8, // Azul Gelo
      0xFF1E78FF, // Azul Royal
      0xFF22C55E, // Verde Néon
      0xFFEF4444, // Vermelho Rubi
      0xFFF59E0B, // Âmbar Ouro
      0xFFA855F7, // Roxo Cyber
      0xFFEC4899, // Rosa Néon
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
                    const Text('💡 Dica: Pressiona sem arrastar numa tecla para personalizá-la, ou arrasta para mudar de lugar.', style: TextStyle(fontSize: 11, color: Colors.white60)),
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
                          setState(() => _globalKeyColorVal = picked);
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
    final soundPath = (b['soundPath'] ?? 'sounds/tap_cyber.wav').toString();
    final ttsText = (b['ttsText'] ?? '').toString();
    final previewDesc = (b['scenePreview'] ?? 'Ação [$cmd] executada na live!').toString();

    HapticFeedback.mediumImpact();
    _playDeckAudioOrTts(audioPath: soundPath, ttsText: ttsText);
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

    if (cmd == 'toggle_mute') {
      widget.onToggleMute();
    } else {
      widget.onSendCommand(cmd, val);
    }

    try {
      widget.socket.emit('deck_command', {
        'room': widget.pairedRoom ?? widget.activeRoom,
        'index': index,
        'cmd': cmd,
        'val': val,
      });
    } catch (_) {}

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
                            color: sel ? Color(selectedColor).withOpacity(0.25) : const Color(0xFF030612),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: sel ? Colors.white : Colors.white12),
                          ),
                          child: Icon(e.value, size: 18, color: Color(selectedColor)),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Descrição na Pré-visualização', isDense: true)),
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

  ({Color color, double intensity}) _computeProKeyLighting(int index, Color baseAccent, int effectiveCols) {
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
        if (elapsedSec < 1.1) {
          final int oRow = _rippleOriginIndex! ~/ effectiveCols;
          final int oCol = _rippleOriginIndex! % effectiveCols;
          final double dist = sqrt(pow(row - oRow, 2) + pow(col - oCol, 2));
          final double waveRadius = elapsedSec * 5.2;
          final double diff = (dist - waveRadius).abs();
          if (diff < 1.15) {
            rippleBoost = (1.0 - (diff / 1.15)) * (1.0 - (elapsedSec / 1.1));
          }
        }
      }
      final double finalIntensity = (_rgbBrightness * 0.35 + rippleBoost * 0.95).clamp(0.0, 1.0);
      return (color: baseAccent, intensity: finalIntensity);
    }

    if (_keyRgbMode == 'pulse') {
      final double pulse = 0.45 + 0.55 * (0.5 + 0.5 * sin(t * 2 * pi));
      return (color: baseAccent, intensity: (_rgbBrightness * pulse).clamp(0.0, 1.0));
    }

    if (_keyRgbMode == 'starlight') {
      final double phase = (index * 1.6180339) * 2 * pi;
      final double twinkle = pow(0.5 + 0.5 * sin(t * 2 * pi * 2 + phase), 3).toDouble();
      return (color: baseAccent, intensity: (_rgbBrightness * (0.15 + 0.85 * twinkle)).clamp(0.0, 1.0));
    }

    if (_keyRgbMode == 'scanline') {
      final double scanPos = (t * (_rows + 1)) - 0.5;
      final double distRow = (row - scanPos).abs();
      final double factor = distRow < 1.0 ? (1.0 - distRow) : 0.15;
      return (color: baseAccent, intensity: (_rgbBrightness * factor).clamp(0.0, 1.0));
    }

    if (_keyRgbMode == 'matrix') {
      final double seed = ((index + 1) * 73.17 + (t * 8).floor() * 41.3) % 360;
      final Color matrixCol = _useGlobalKeyColor
          ? baseAccent
          : HSVColor.fromAHSV(1.0, seed, 0.92, 1.0).toColor();
      final double flicker = (((index * 19 + (t * 10).floor()) % 5) == 0) ? 1.0 : 0.28;
      return (color: matrixCol, intensity: (_rgbBrightness * flicker).clamp(0.0, 1.0));
    }

    // 'wave' (Onda Diagonal Arco-Íris)
    final double waveHue = ((t * 360) + (col * 36) + (row * 28)) % 360;
    final Color waveCol = HSVColor.fromAHSV(1.0, waveHue, 0.90, 1.0).toColor();
    return (color: waveCol, intensity: _rgbBrightness);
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
    required double iconSize,
    required double fontSize,
    bool isDraggingHover = false,
  }) {
    final isMuteBtn = b['cmd'] == 'toggle_mute';
    final isOn = isMuteBtn ? widget.isMuted : (_activeContinuousStates[index] == true);
    final Color baseAccent = isMuteBtn
        ? (widget.isMuted ? Colors.redAccent : const Color(0xFF38BDF8))
        : Color(_useGlobalKeyColor ? _globalKeyColorVal : ((b['colorVal'] as int?) ?? 0xFFF8FAFC));

    final lighting = _computeProKeyLighting(index, baseAccent, effectiveCols);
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
                ? lightCol.withOpacity((0.18 + 0.78 * intensity).clamp(0.0, 1.0))
                : Colors.white.withOpacity(0.18)));

    final IconData iconData = isMuteBtn
        ? (widget.isMuted ? Icons.mic_off_rounded : Icons.mic_rounded)
        : (_iconCatalog[b['iconKey']] ?? Icons.bolt_rounded);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 110),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: borderColor,
          width: isDraggingHover ? 2.4 : (isOn ? 2.3 : (lightBorders && intensity > 0.1 ? 1.7 : 1.15)),
        ),
        boxShadow: [
          if (isOn)
            BoxShadow(
              color: activeGlow.withOpacity(0.60),
              blurRadius: 20,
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
        borderRadius: BorderRadius.circular(18.5),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
          child: Container(
            // Vidro 4K QHD+ ultra-translúcido para deixar ver nitidamente a assinatura "Stream Deck HELL" atrás
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(isOn ? 0.16 : (0.05 + 0.06 * intensity)),
                  (lightInside ? lightCol : baseAccent).withOpacity(
                    isOn ? 0.22 : (lightInside ? (0.24 * intensity) : 0.02),
                  ),
                  const Color(0xFF02040A).withOpacity(0.20),
                ],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: isOn ? 1.0 : 0.0,
                  child: Container(
                    width: iconSize * 2.2,
                    height: iconSize * 2.2,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          activeGlow.withOpacity(0.88),
                          activeGlow.withOpacity(0.30),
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
                    height: 1.4,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.white.withOpacity((0.25 + 0.45 * intensity).clamp(0.0, 0.85)),
                          Colors.transparent,
                        ],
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
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Icon(
                            iconData,
                            size: iconSize,
                            color: isOn
                                ? Colors.white
                                : lightCol.withOpacity((0.55 + 0.45 * intensity).clamp(0.45, 1.0)),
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
                          color: isOn ? Colors.white : Colors.white.withOpacity(0.94),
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
    // Preto Profundo OLED (Padrão)
    return const BoxDecoration(color: Color(0xFF02040A));
  }
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bool isPortrait = size.height > size.width;
    // Adaptação automática Vertical <-> Horizontal para nunca cortar ícones ou texto no telemóvel
    final int effectiveCols = isPortrait ? _rows : _cols;
    final int effectiveRows = isPortrait ? _cols : _rows;
    final int totalPerPage = effectiveCols * effectiveRows;

    // Adiciona automaticamente o botão '+' no espaço logo após a última tecla enquanto houver espaço na página atual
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
                child: Stack(
                  children: [
                    // Assinatura "Stream Deck / HELL" sempre visível no fundo OLED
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
                            color: const Color(0xFF060C1F).withOpacity(0.88),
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
                                      'STREAM DECK HELL · ${effectiveCols}x$effectiveRows',
                                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1.0),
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
                        if (!_borderlessFullMode && pageCount > 1)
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
        final double sigWidth = (constraints.maxWidth * 0.88).clamp(240.0, 740.0);
        return Center(
          child: Opacity(
            opacity: 0.36,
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
        Color(0xFFE2E8F0),
        Color(0xFF94A3B8),
        Color(0xFFF8FAFC),
        Color(0xFFCBD5E1),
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
          color: Colors.black.withOpacity(0.85),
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
          color: Colors.black.withOpacity(0.90),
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
      ..color = Colors.black.withOpacity(0.75)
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

