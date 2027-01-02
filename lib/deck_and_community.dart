import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'deck_media_search.dart';
import 'live_connectors.dart';
import 'main.dart';
import 'music_and_social.dart';
import 'actions_studio.dart';

class StreamDeckScreen extends StatefulWidget {
  final io.Socket socket;
  final String activeRoom;
  final String? pairedRoom;
  final String generatedCode;
  final bool isMuted;
  final VoidCallback? onToggleMute;
  final VoidCallback? onGenerateCode;
  final Function(String)? onJoinWithCode;
  final VoidCallback onMinimizeDeck;
  final Function(String, String) onSendCommand;
  final Function(String)? onPairWithCode;

  const StreamDeckScreen({
    super.key,
    required this.socket,
    required this.activeRoom,
    this.pairedRoom,
    required this.generatedCode,
    this.isMuted = false,
    this.onToggleMute,
    this.onGenerateCode,
    this.onJoinWithCode,
    required this.onMinimizeDeck,
    required this.onSendCommand,
    this.onPairWithCode,
  });

  @override
  State<StreamDeckScreen> createState() => _StreamDeckScreenState();
}

class _StreamDeckScreenState extends State<StreamDeckScreen>
    with SingleTickerProviderStateMixin {
  final AudioPlayer _deckAudioPlayer = AudioPlayer();
  final AudioRecorder _deckRecorder = AudioRecorder();
  final FlutterTts _deckTts = FlutterTts();
  final PageController _pageCtrl = PageController();
  late final AnimationController _rgbCtrl;

  int _rows = 4;
  int _cols = 3;
  int _currentPage = 0;
  bool _borderlessFullMode = false;
  bool _showSideChat = false;
  String _sideChatPosition = 'right';
  String _rgbKeyMode = 'rainbow_wave';
  double _rgbBrightness = 0.85;
  int _globalKeyColor = 0xFF1E78FF;
  bool _useGlobalKeyColor = false;
  bool _previewPopupEnabled = true;

  int? _rippleOriginIndex;
  DateTime? _rippleStartTime;

  static const Map<String, IconData> _logoCatalog = {
    'mic': Icons.mic_rounded,
    'mic_off': Icons.mic_off_rounded,
    'cam': Icons.videocam_rounded,
    'cam_off': Icons.videocam_off_rounded,
    'scene': Icons.layers_rounded,
    'clap': Icons.celebration_rounded,
    'horn': Icons.campaign_rounded,
    'laugh': Icons.sentiment_very_satisfied_rounded,
    'siren': Icons.warning_amber_rounded,
    'fire': Icons.local_fire_department_rounded,
    'heart': Icons.favorite_rounded,
    'trophy': Icons.emoji_events_rounded,
    'music': Icons.music_note_rounded,
    'clip': Icons.movie_creation_rounded,
    'wheel': Icons.casino_rounded,
    'counter': Icons.exposure_plus_1_rounded,
    'chat': Icons.forum_rounded,
    'star': Icons.star_rounded,
    'bolt': Icons.bolt_rounded,
    'shield': Icons.shield_rounded,
  };

  List<Map<String, dynamic>> _buttons = [
    {
      'label': 'Mutar Mic',
      'cmd': 'mic_toggle',
      'icon': 'mic_off',
      'color': 0xFFEF4444,
      'audio': '',
      'audioTitle': '',
      'imagePath': '',
    },
    {
      'label': 'Cena Jogo',
      'cmd': 'scene_game',
      'icon': 'scene',
      'color': 0xFF38BDF8,
      'audio': '',
      'audioTitle': '',
      'imagePath': '',
    },
    {
      'label': 'Just Chatting',
      'cmd': 'scene_chat',
      'icon': 'chat',
      'color': 0xFF8B5CF6,
      'audio': '',
      'audioTitle': '',
      'imagePath': '',
    },
    {
      'label': 'Aplausos',
      'cmd': 'sfx_applause',
      'icon': 'clap',
      'color': 0xFF10B981,
      'audio': 'synth:applause',
      'audioTitle': 'Aplausos Estúdio',
      'imagePath': '',
    },
    {
      'label': 'Buzina DJ',
      'cmd': 'sfx_horn',
      'icon': 'horn',
      'color': 0xFFF59E0B,
      'audio': 'synth:airhorn',
      'audioTitle': 'Buzina DJ Airhorn',
      'imagePath': '',
    },
    {
      'label': 'Sirene Alerta',
      'cmd': 'sfx_siren',
      'icon': 'siren',
      'color': 0xFFDC2626,
      'audio': 'synth:siren',
      'audioTitle': 'Sirene Emergência',
      'imagePath': '',
    },
    {
      'label': 'Gravar Clipe',
      'cmd': 'clip_rec',
      'icon': 'clip',
      'color': 0xFFEC4899,
      'audio': '',
      'audioTitle': '',
      'imagePath': '',
    },
    {
      'label': 'Roleta 3D',
      'cmd': 'wheel_spin',
      'icon': 'wheel',
      'color': 0xFF6366F1,
      'audio': 'synth:drumroll',
      'audioTitle': 'Tambor Suspense',
      'imagePath': '',
    },
    {
      'label': 'Contador +1',
      'cmd': 'counter_inc',
      'icon': 'counter',
      'color': 0xFF14B8A6,
      'audio': 'synth:coin',
      'audioTitle': 'Moeda Win',
      'imagePath': '',
      'counterVal': 0,
    },
    {
      'label': 'Hype Fire',
      'cmd': 'sfx_hype',
      'icon': 'fire',
      'color': 0xFFF97316,
      'audio': 'synth:laser',
      'audioTitle': 'Laser Synth',
      'imagePath': '',
    },
    {
      'label': 'Vitória MVP',
      'cmd': 'sfx_win',
      'icon': 'trophy',
      'color': 0xFFEAB308,
      'audio': 'synth:fanfare',
      'audioTitle': 'Fanfarra Vitória',
      'imagePath': '',
    },
    {
      'label': 'Pause / BRB',
      'cmd': 'scene_brb',
      'icon': 'cam_off',
      'color': 0xFF64748B,
      'audio': '',
      'audioTitle': '',
      'imagePath': '',
    },
  ];

  @override
  void initState() {
    super.initState();
    _rgbCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _loadDeckPrefs();
    _bindRealtimeSync();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowDeckTutorial();
    });
  }

  Future<void> _loadDeckPrefs() async {
    final p = await SharedPreferences.getInstance();
    final savedBtns = p.getString('hell_deck_buttons_v4');
    if (!mounted) return;
    setState(() {
      _rows = p.getInt('hell_deck_rows_v4') ?? 4;
      _cols = p.getInt('hell_deck_cols_v4') ?? 3;
      _rgbKeyMode = p.getString('hell_deck_rgb_mode_v4') ?? 'rainbow_wave';
      _rgbBrightness = p.getDouble('hell_deck_rgb_bright_v4') ?? 0.85;
      _globalKeyColor = p.getInt('hell_deck_global_color_v4') ?? 0xFF1E78FF;
      _useGlobalKeyColor = p.getBool('hell_deck_use_global_v4') ?? false;
      _showSideChat = p.getBool('hell_deck_side_chat_v4') ?? false;
      _sideChatPosition = p.getString('hell_deck_chat_pos_v4') ?? 'right';
      _previewPopupEnabled = p.getBool('hell_deck_preview_popup_v4') ?? true;
      if (savedBtns != null && savedBtns.isNotEmpty) {
        try {
          final list = jsonDecode(savedBtns) as List;
          _buttons =
              list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        } catch (_) {}
      }
    });
  }

  Future<void> _saveDeckPrefs() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('hell_deck_rows_v4', _rows);
    await p.setInt('hell_deck_cols_v4', _cols);
    await p.setString('hell_deck_rgb_mode_v4', _rgbKeyMode);
    await p.setDouble('hell_deck_rgb_bright_v4', _rgbBrightness);
    await p.setInt('hell_deck_global_color_v4', _globalKeyColor);
    await p.setBool('hell_deck_use_global_v4', _useGlobalKeyColor);
    await p.setBool('hell_deck_side_chat_v4', _showSideChat);
    await p.setString('hell_deck_chat_pos_v4', _sideChatPosition);
    await p.setBool('hell_deck_preview_popup_v4', _previewPopupEnabled);
    await p.setString('hell_deck_buttons_v4', jsonEncode(_buttons));
  }

  Future<void> _checkAndShowDeckTutorial() async {
    final p = await SharedPreferences.getInstance();
    final hideIntro = p.getBool('hell_deck_hide_intro_v4') ?? false;
    final hideGestures = p.getBool('hell_deck_hide_gestures_v4') ?? false;
    if (!mounted) return;
    if (!hideIntro) {
      await _openBrandOnboardingTutorial(showGesturesAfter: !hideGestures);
    } else if (!hideGestures) {
      _openGesturesQuickModal();
    }
  }

  Future<void> _openBrandOnboardingTutorial(
      {bool showGesturesAfter = false}) async {
    final p = await SharedPreferences.getInstance();
    int step = 0;
    const steps = <Map<String, dynamic>>[
      {
        'icon': Icons.grid_view_rounded,
        'title': '1. Grelha Tátil 3D & Ações ao Vivo',
        'desc':
            'Toca numa tecla para disparar cenas, sons, alertas, roleta 3D ou contadores.\nFaz duplo toque numa tecla para personalizar ícone, GIF, cor ou som.',
      },
      {
        'icon': Icons.tune_rounded,
        'title': '2. Barra Superior & Iluminação RGB',
        'desc':
            'Usa a barra no topo para rodar o ecrã, ativar o Chat Lateral ao vivo, personalizar o efeito RGB (4x3, 5x4, Aurora, Radar) ou emparelhar um 2.º telemóvel.',
      },
      {
        'icon': Icons.fullscreen_rounded,
        'title': '3. Modo Consola em Ecrã Completo',
        'desc':
            'Ativa o Ecrã Completo para esconder todas as barras e transformar o telemóvel ou tablet numa mesa de controlo profissional.',
      },
    ];

    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final current = steps[step];
          final isLast = step == steps.length - 1;
          return AlertDialog(
            backgroundColor: const Color(0xFF060C1F),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: Color(0xFF38BDF8), width: 1.5),
            ),
            title: Row(
              children: [
                Icon(current['icon'] as IconData,
                    color: const Color(0xFF38BDF8)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    current['title'].toString(),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                ),
                Text(
                  '${step + 1}/${steps.length}',
                  style: const TextStyle(
                      fontSize: 11,
                      color: Colors.white54,
                      fontWeight: FontWeight.w800),
                ),
              ],
            ),
            content: Text(
              current['desc'].toString(),
              style: const TextStyle(
                  fontSize: 12.5, color: Colors.white70, height: 1.45),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await p.setBool('hell_deck_hide_intro_v4', true);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Saltar',
                    style: TextStyle(color: Colors.white54)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E78FF)),
                onPressed: () async {
                  if (!isLast) {
                    setDlg(() => step++);
                  } else {
                    await p.setBool('hell_deck_hide_intro_v4', true);
                    if (ctx.mounted) Navigator.pop(ctx);
                  }
                },
                child: Text(isLast ? 'Concluir' : 'Seguinte →'),
              ),
            ],
          );
        },
      ),
    );

    if (showGesturesAfter && mounted) {
      _openGesturesQuickModal();
    }
  }

  void _openGesturesQuickModal() async {
    final p = await SharedPreferences.getInstance();
    bool dontShowGestures = p.getBool('hell_deck_hide_gestures_v4') ?? false;
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF060C1F),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF10B981), width: 1.4),
          ),
          title: const Row(
            children: [
              Icon(Icons.touch_app_rounded, color: Color(0xFF10B981)),
              SizedBox(width: 8),
              Expanded(
                child: Text('Gestos Rápidos & Atalhos',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '• Afasta 2 dedos no ecrã: Entra em Ecrã Completo limpo.\n'
                '• Junta 2 dedos (pinça) ou botão Voltar: Sai do Ecrã Completo.\n'
                '• Duplo toque na tecla: Personaliza ícone, cor e som.\n'
                '• Pressionar e arrastar tecla: Muda a tecla de posição.\n'
                '• Deslizar para o lado: Muda de página da Stream Deck.',
                style: TextStyle(
                    fontSize: 12, color: Colors.white70, height: 1.45),
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                activeColor: const Color(0xFF10B981),
                title: const Text('Não mostrar esta janela novamente',
                    style: TextStyle(fontSize: 11.5)),
                value: dontShowGestures,
                onChanged: (v) async {
                  final val = v ?? false;
                  setDlg(() => dontShowGestures = val);
                  await p.setBool('hell_deck_hide_gestures_v4', val);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _openBrandOnboardingTutorial(showGesturesAfter: false);
              },
              child: const Text('Rever Tutorial'),
            ),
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
    widget.socket.off('deck_command');
    widget.socket.on('deck_command', (data) {
      if (data is Map && mounted) {
        final cmd = data['cmd']?.toString() ?? '';
        final idx = int.tryParse(data['index']?.toString() ?? '');
        if (idx != null && idx >= 0 && idx < _buttons.length) {
          _syncButtonVisualState(idx, cmd, data['val']?.toString());
        }
      }
    });
  }

  void _syncButtonVisualState(int idx, String cmd, String? val) {
    setState(() {
      if (cmd == 'counter_inc' && val != null) {
        _buttons[idx]['counterVal'] =
            int.tryParse(val) ?? ((_buttons[idx]['counterVal'] ?? 0) + 1);
      }
    });
  }

  Future<void> _setTrueBorderlessFullScreen(bool enable) async {
    setState(() => _borderlessFullMode = enable);
    HellImmersiveController.isFullScreen.value = enable;
    if (enable) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  Future<void> _toggleDeckOrientation() async {
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;
    if (isPortrait) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        SystemChrome.setPreferredOrientations(DeviceOrientation.values);
      }
    });
  }

  @override
  void dispose() {
    HellImmersiveController.isFullScreen.value = false;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _rgbCtrl.dispose();
    _pageCtrl.dispose();
    _deckAudioPlayer.dispose();
    _deckRecorder.dispose();
    _deckTts.stop();
    super.dispose();
  }
    static const Map<String, String> _offlineSynthCatalog = {
    'synth:applause': 'Aplausos Plateia Real',
    'synth:airhorn': 'Buzina DJ Airhorn Real',
    'synth:siren': 'Sirene Alerta Real',
    'synth:drumroll': 'Tambor Suspense Real',
    'synth:coin': 'Moeda Arcade Win',
    'synth:laser': 'Laser Sci-Fi',
    'synth:fanfare': 'Fanfarra Vitória',
    'synth:bell': 'Sino Ringue / Notificação',
  };

  Future<Uint8List> _buildStudioWavBytes(String synthKey) async {
    const int sampleRate = 22050;
    final rng = Random(42);
    double durationSec = 0.85;
    if (synthKey == 'synth:applause' || synthKey == 'synth:drumroll') {
      durationSec = 1.65;
    } else if (synthKey == 'synth:siren' || synthKey == 'synth:fanfare') {
      durationSec = 1.25;
    } else if (synthKey == 'synth:coin') {
      durationSec = 0.45;
    }

    final int numSamples = (sampleRate * durationSec).round();
    final samples = Int16List(numSamples);

    for (int i = 0; i < numSamples; i++) {
      final double t = i / sampleRate;
      final double progress = i / numSamples;
      double val = 0.0;

      switch (synthKey) {
        case 'synth:airhorn':
          final double env = progress < 0.05
              ? progress / 0.05
              : (progress > 0.85 ? (1.0 - progress) / 0.15 : 1.0);
          final double f1 = 440.0 + sin(t * 28.0) * 6.0;
          final double f2 = 554.37;
          final double f3 = 659.25;
          val = (sin(2 * pi * f1 * t) +
                  0.8 * sin(2 * pi * f2 * t) +
                  0.7 * sin(2 * pi * f3 * t) +
                  0.4 * sin(2 * pi * f1 * 2 * t)) *
              0.24 *
              env;
          break;

        case 'synth:siren':
          final double freq = 620.0 + 340.0 * sin(2 * pi * 2.4 * t);
          val = (sin(2 * pi * freq * t) + 0.3 * sin(2 * pi * freq * 2 * t)) *
              0.42 *
              (1.0 - progress * 0.25);
          break;

        case 'synth:coin':
          final double freq = t < 0.11 ? 987.77 : 1318.51;
          final double env = exp(-t * 6.5);
          val = sin(2 * pi * freq * t) * 0.55 * env;
          break;

        case 'synth:laser':
          final double freq = 1450.0 * exp(-t * 3.8) + 120.0;
          final double env = exp(-t * 2.6);
          val = (sin(2 * pi * freq * t) + 0.35 * sin(4 * pi * freq * t)) *
              0.45 *
              env;
          break;

        case 'synth:fanfare':
          double freq = 523.25;
          if (t > 0.20 && t <= 0.40) freq = 659.25;
          if (t > 0.40 && t <= 0.60) freq = 783.99;
          if (t > 0.60) freq = 1046.50;
          final double env = progress > 0.82 ? (1.0 - progress) / 0.18 : 1.0;
          val = (sin(2 * pi * freq * t) +
                  0.45 * sin(4 * pi * freq * t) +
                  0.25 * sin(6 * pi * freq * t)) *
              0.34 *
              env;
          break;

        case 'synth:bell':
          final double env = exp(-t * 3.4);
          val = (sin(2 * pi * 880.0 * t) +
                  0.5 * sin(2 * pi * 1760.0 * t) +
                  0.25 * sin(2 * pi * 2637.0 * t)) *
              0.40 *
              env;
          break;

        case 'synth:drumroll':
          final double hit = (sin(2 * pi * 14.0 * t)).abs();
          final double noise = (rng.nextDouble() * 2.0 - 1.0);
          final double body = sin(2 * pi * 145.0 * t);
          val = (noise * 0.65 + body * 0.35) * hit * (0.3 + 0.7 * progress) * 0.5;
          break;

        case 'synth:applause':
        default:
          final double clapBurst =
              pow((sin(2 * pi * 9.5 * t)).abs(), 2).toDouble();
          final double crowdNoise = (rng.nextDouble() * 2.0 - 1.0);
          final double env = progress < 0.12
              ? progress / 0.12
              : (progress > 0.75 ? (1.0 - progress) / 0.25 : 1.0);
          val = crowdNoise * (0.45 + 0.55 * clapBurst) * 0.48 * env;
          break;
      }

      samples[i] = (val.clamp(-0.98, 0.98) * 32767).round();
    }

    final int dataSize = numSamples * 2;
    final header = ByteData(44);
    void writeAscii(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        header.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    header.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, 1, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, sampleRate * 2, Endian.little);
    header.setUint16(32, 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    header.setUint32(40, dataSize, Endian.little);

    final out = BytesBuilder(copy: false);
    out.add(header.buffer.asUint8List());
    out.add(samples.buffer.asUint8List());
    return out.toBytes();
  }

  Future<void> _playDeckAudioOrTts(String audioSpec, String fallbackLabel) async {
    if (audioSpec.isEmpty) return;
    try {
      await _deckAudioPlayer.stop();
      if (audioSpec.startsWith('synth:')) {
        final wavBytes = await _buildStudioWavBytes(audioSpec);
        await _deckAudioPlayer.play(BytesSource(wavBytes));
      } else if (audioSpec.startsWith('tts:')) {
        await _deckTts.setLanguage('pt-PT');
        await _deckTts.speak(audioSpec.substring(4));
      } else if (audioSpec.startsWith('http')) {
        await _deckAudioPlayer.play(UrlSource(audioSpec));
      } else if (File(audioSpec).existsSync()) {
        await _deckAudioPlayer.play(DeviceFileSource(audioSpec));
      }
    } catch (_) {}
  }


  Future<void> _executeKeyAction(int index) async {
    if (index < 0 || index >= _buttons.length) return;
    HapticFeedback.mediumImpact();
    final b = _buttons[index];
    final cmd = b['cmd']?.toString() ?? '';
    final label = b['label']?.toString() ?? 'Ação';
    final audio = b['audio']?.toString() ?? '';
    final color = Color((b['color'] as int?) ?? 0xFF1E78FF);

    setState(() {
      _rippleOriginIndex = index;
      _rippleStartTime = DateTime.now();
    });

    if (audio.isNotEmpty) {
      _playDeckAudioOrTts(audio, label);
    }

    String previewDesc = 'Comando enviado: $cmd';
    String val = '1';

    if (cmd == 'counter_inc') {
      final nextVal = ((b['counterVal'] as int?) ?? 0) + 1;
      setState(() => _buttons[index]['counterVal'] = nextVal);
      val = nextVal.toString();
      previewDesc = 'Contador atualizado: $nextVal';
      _saveDeckPrefs();
      widget.onSendCommand(cmd, val);
    } else if (cmd == 'clip_rec') {
      final isRec = LocalObsServer.clipState['isRecording'] == true;
      if (!isRec) {
        LocalObsServer.clipState['isRecording'] = true;
        LocalObsServer.clipState['startedAt'] =
            DateTime.now().millisecondsSinceEpoch;
        previewDesc = 'Clipe iniciado (-30s anteriores guardados)';
        widget.onSendCommand('clip_start', '30');
      } else {
        final startMs = (LocalObsServer.clipState['startedAt'] as int?) ??
            DateTime.now().millisecondsSinceEpoch;
        final durSec = 30 +
            ((DateTime.now().millisecondsSinceEpoch - startMs) ~/ 1000);
        LocalObsServer.clipState['isRecording'] = false;
        LocalObsServer.clipState['startedAt'] = 0;
        LocalObsServer.recordedClips.insert(0, {
          'id': 'clip_${DateTime.now().millisecondsSinceEpoch}',
          'title': 'Clipe Stream Deck (-30s + ${durSec}s)',
          'duration':
              '${(durSec ~/ 60).toString().padLeft(2, '0')}:${(durSec % 60).toString().padLeft(2, '0')}',
          'aspect': '9:16',
          'source': 'OBS / Streamlabs / TikTok Studio',
        });
        previewDesc = 'Clipe guardado (${durSec}s) na Fábrica de Conteúdos!';
        widget.onSendCommand('clip_stop', durSec.toString());
      }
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
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 900),
          backgroundColor: color.withOpacity(0.9),
          content: Text('⚡ $label · $previewDesc',
              style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      );
    }
  }
  void _openPairDeviceDialog() {
    final codeCtrl = TextEditingController(text: widget.pairedRoom ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A1535),
        title: const Text('Emparelhar 2.º Telemóvel / PC',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('O teu Código desta Sessão: ${widget.generatedCode}',
                style: const TextStyle(
                    fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
            const SizedBox(height: 10),
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(
                labelText: 'Código do Outro Aparelho',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              if (codeCtrl.text.trim().isNotEmpty) {
           (widget.onPairWithCode ?? widget.onJoinWithCode)?.call(codeCtrl.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: const Text('Sincronizar Agora'),
          ),
        ],
      ),
    );
  }

  void _openDeckSettingsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0A1535),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Personalizar Stream Deck & RGB',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF38BDF8))),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text('Grelha: ',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    ChoiceChip(
                      label: const Text('4 x 3'),
                      selected: _rows == 4 && _cols == 3,
                      onSelected: (_) {
                        setState(() {
                          _rows = 4;
                          _cols = 3;
                        });
                        setM(() {});
                        _saveDeckPrefs();
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('5 x 4'),
                      selected: _rows == 5 && _cols == 4,
                      onSelected: (_) {
                        setState(() {
                          _rows = 5;
                          _cols = 4;
                        });
                        setM(() {});
                        _saveDeckPrefs();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _rgbKeyMode,
                  dropdownColor: const Color(0xFF0A1535),
                  decoration: const InputDecoration(
                    labelText: 'Efeito de Iluminação RGB',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'rainbow_wave', child: Text('Onda Arco-Íris')),
                    DropdownMenuItem(
                        value: 'aurora', child: Text('Aurora Boreal')),
                    DropdownMenuItem(
                        value: 'ripple', child: Text('Onda ao Toque')),
                    DropdownMenuItem(
                        value: 'static', child: Text('Cor Fixa')),
                    DropdownMenuItem(value: 'off', child: Text('Desligado')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _rgbKeyMode = v);
                      setM(() {});
                      _saveDeckPrefs();
                    }
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Notificação Visual ao Carregar na Tecla'),
                  value: _previewPopupEnabled,
                  onChanged: (v) {
                    setState(() => _previewPopupEnabled = v);
                    setM(() {});
                    _saveDeckPrefs();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSideChatConfigModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0A1535),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Mostrar Chat Geral ao Vivo na Stream Deck'),
                value: _showSideChat,
                onChanged: (v) {
                  setState(() => _showSideChat = v);
                  setM(() {});
                  _saveDeckPrefs();
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ChoiceChip(
                    label: const Text('Esquerda'),
                    selected: _sideChatPosition == 'left',
                    onSelected: (val) {
                      setState(() => _sideChatPosition = 'left');
                      setM(() {});
                      _saveDeckPrefs();
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Direita'),
                    selected: _sideChatPosition == 'right',
                    onSelected: (val) {
                      setState(() => _sideChatPosition = 'right');
                      setM(() {});
                      _saveDeckPrefs();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openProKeyEditorModal(int? editIndex) async {
    final isEditing = editIndex != null;
    final res = await ElgatoKeyInspectorDialog.show(
      context: context,
      existing: isEditing ? _buttons[editIndex] : null,
      deckAudioPlayer: _deckAudioPlayer,
      deckRecorder: _deckRecorder,
      logoCatalog: _logoCatalog,
      offlineSynthCatalog: _offlineSynthCatalog,
      onPreviewAudio: _playDeckAudioOrTts,
    );
    if (res == null || !mounted) return;
    setState(() {
      if (res['_delete'] == true && isEditing) {
        _buttons.removeAt(editIndex);
      } else if (isEditing) {
        _buttons[editIndex] = res;
        _useGlobalKeyColor = false;
      } else {
        _buttons.add(res);
        _useGlobalKeyColor = false;
      }
    });
    _saveDeckPrefs();
  }

  (Color, double) _computeProKeyLighting(
      int index, Color baseAccent, int effectiveCols, int effectiveRows) {
    final double t = _rgbCtrl.value;
    final int row = index ~/ effectiveCols;
    final int col = index % effectiveCols;

    if (_rgbKeyMode == 'off') {
      return (baseAccent, _rgbBrightness);
    }

    if (_rgbKeyMode == 'ripple') {
      double rippleBoost = 0.0;
      if (_rippleOriginIndex != null && _rippleStartTime != null) {
        final double elapsedSec =
            DateTime.now().difference(_rippleStartTime!).inMilliseconds / 1000.0;
        if (elapsedSec < 1.15) {
          final int oRow = _rippleOriginIndex! ~/ effectiveCols;
          final int oCol = _rippleOriginIndex! % effectiveCols;
          final double dist =
              sqrt(pow(row - oRow, 2) + pow(col - oCol, 2));
          final double waveFront = elapsedSec * 5.2;
          final double diff = (dist - waveFront).abs();
          if (diff < 1.15) {
            rippleBoost = (1.0 - (diff / 1.15)) * (1.0 - (elapsedSec / 1.15));
          }
        }
      }
      final double hue = ((t * 360) + (rippleBoost * 140)) % 360;
      final Color c = rippleBoost > 0.05
          ? HSVColor.fromAHSV(1.0, hue, 0.9, 1.0).toColor()
          : baseAccent;
      return (c, (_rgbBrightness + rippleBoost * 0.45).clamp(0.4, 1.3));
    }

    if (_rgbKeyMode == 'aurora') {
      final double wave = sin((t * 2 * pi) + (col * 0.65) + (row * 0.45));
      final double hue = 155 + (wave * 65);
      return (
        HSVColor.fromAHSV(1.0, hue.clamp(110, 260), 0.85, 0.95).toColor(),
        _rgbBrightness
      );
    }

    if (_rgbKeyMode == 'rainbow_wave') {
      final double hue =
          ((t * 360) + (col * 28.0) + (row * 22.0)) % 360.0;
      return (
        HSVColor.fromAHSV(1.0, hue, 0.86, 0.96).toColor(),
        _rgbBrightness
      );
    }

    return (baseAccent, _rgbBrightness);
  }

  Widget _buildProKeyTile(
      int index, int effectiveCols, int effectiveRows, double tileHeight) {
    final b = _buttons[index];
    final label = b['label']?.toString() ?? '';
    final cmd = b['cmd']?.toString() ?? '';
    final iconKey = b['icon']?.toString() ?? 'bolt';
    final imgPath = b['imagePath']?.toString() ?? '';
    final rawAccent = _useGlobalKeyColor
        ? Color(_globalKeyColor)
        : Color((b['color'] as int?) ?? 0xFF1E78FF);

    final (litColor, intensity) =
        _computeProKeyLighting(index, rawAccent, effectiveCols, effectiveRows);
    final isCompact = tileHeight < 74;

       final tileCard = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            litColor.withOpacity((0.26 * intensity).clamp(0.1, 0.55)),
            const Color(0xFF0A1229),
          ],
        ),
        border: Border.all(
          color: litColor.withOpacity((0.75 * intensity).clamp(0.35, 1.0)),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: litColor.withOpacity((0.25 * intensity).clamp(0.05, 0.45)),
            blurRadius: 10,
            spreadRadius: -2,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (imgPath.isNotEmpty)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14.5),
                child: imgPath.startsWith('http')
                    ? Image.network(imgPath,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink())
                    : (File(imgPath).existsSync()
                        ? Image.file(File(imgPath), fit: BoxFit.cover)
                        : const SizedBox.shrink()),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (imgPath.isEmpty)
                  Icon(
                    _logoCatalog[iconKey] ?? Icons.bolt_rounded,
                    color: Colors.white,
                    size: isCompact ? 20 : 26,
                  ),
                SizedBox(height: isCompact ? 2 : 5),
                Text(
                  cmd == 'counter_inc'
                      ? '$label (${b['counterVal'] ?? 0})'
                      : label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isCompact ? 9.5 : 11,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    shadows: const [
                      Shadow(color: Colors.black, blurRadius: 6),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    bool wasDragged = false;
    return DragTarget<int>(
      onWillAcceptWithDetails: (details) => details.data != index,
      onAcceptWithDetails: (details) {
        setState(() {
          final moved = _buttons.removeAt(details.data);
          _buttons.insert(index, moved);
        });
        _saveDeckPrefs();
      },
      builder: (context, candidateData, rejectedData) {
        return LongPressDraggable<int>(
          data: index,
          delay: const Duration(milliseconds: 450),
          onDragStarted: () {
            wasDragged = false;
            HapticFeedback.selectionClick();
          },
          onDragUpdate: (d) {
            if (d.delta.distance > 2.5) wasDragged = true;
          },
          onDragEnd: (_) {
            if (!wasDragged) {
              _openProKeyEditorModal(index);
            }
          },
          feedback: Material(
            color: Colors.transparent,
            child: SizedBox(width: 96, height: 96, child: tileCard),
          ),
          childWhenDragging: Opacity(opacity: 0.35, child: tileCard),
          child: GestureDetector(
            onTap: () => _executeKeyAction(index),
            onDoubleTap: () => _openProKeyEditorModal(index),
            child: tileCard,
          ),
        );
      },
    );
  }
 

  Widget _buildSideChatPanel(bool isPortrait) {
    return Container(
      width: isPortrait ? double.infinity : 230,
      height: isPortrait ? 130 : double.infinity,
      margin: EdgeInsets.only(
        left: (!isPortrait && _sideChatPosition == 'right') ? 8 : 0,
        right: (!isPortrait && _sideChatPosition == 'left') ? 8 : 0,
        top: isPortrait ? 6 : 0,
      ),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF060C1F).withOpacity(0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CHAT AO VIVO',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
              color: Color(0xFF38BDF8),
            ),
          ),
          const SizedBox(height: 4),
                    Expanded(
            child: Builder(
              builder: (context) {
                final msgs = LocalObsServer.recentAlerts;
                if (msgs.isEmpty) {
                  return const Center(
                    child: Text('A aguardar mensagens...',
                        style: TextStyle(fontSize: 10.5, color: Colors.white54)),
                  );
                }
                return ListView.builder(
                  reverse: true,
                  itemCount: msgs.length.clamp(0, 20),
                  itemBuilder: (context, idx) {
                    final m = msgs[idx];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        '${m['user'] ?? 'User'}: ${m['text'] ?? m['msg'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 10.5, color: Colors.white),
                      ),
                    );
                  },
                );
              },
            ),
          ),

        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;
    final int effectiveCols = isPortrait ? _cols : max(_rows, _cols);
    final int effectiveRows = isPortrait ? _rows : min(_rows, _cols);
    final int perPage = max(1, effectiveCols * effectiveRows);
    final int totalItems = _buttons.length + 1;
    final int pageCount = max(1, (totalItems / perPage).ceil());

    return PopScope(
      canPop: !_borderlessFullMode,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _borderlessFullMode) {
          _setTrueBorderlessFullScreen(false);
        }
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
          backgroundColor: const Color(0xFF040814),
          body: SafeArea(
            top: true,
            bottom: true,
            left: true,
            right: true,
            child: Column(
              children: [
                if (!_borderlessFullMode)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    color: const Color(0xFF060C1F).withOpacity(0.92),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Abrir Menu Lateral',
                          icon: const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 18, color: Color(0xFF38BDF8)),
                          onPressed: () =>
                              Scaffold.maybeOf(context)?.openDrawer(),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: isPortrait
                              ? 'Rodar para Horizontal (Paisagem)'
                              : 'Rodar para Vertical (Retrato)',
                          icon: Icon(
                              isPortrait
                                  ? Icons.stay_current_landscape_rounded
                                  : Icons.stay_current_portrait_rounded,
                              color: const Color(0xFF38BDF8),
                              size: 20),
                          onPressed: _toggleDeckOrientation,
                        ),
                        IconButton(
                          tooltip: 'Chat Geral Lateral & Posição',
                          icon: Icon(Icons.forum_rounded,
                              color: _showSideChat
                                  ? Colors.greenAccent
                                  : Colors.white70,
                              size: 20),
                          onPressed: _openSideChatConfigModal,
                        ),
                        IconButton(
                          tooltip: 'Personalizar Grelha & RGB',
                          icon: const Icon(Icons.tune_rounded,
                              color: Colors.amberAccent, size: 20),
                          onPressed: _openDeckSettingsSheet,
                        ),
                        IconButton(
                          tooltip: 'Emparelhar 2.º Equipamento',
                          icon: const Icon(Icons.cast_connected_rounded,
                              color: Color(0xFF38BDF8), size: 20),
                          onPressed: _openPairDeviceDialog,
                        ),
                        IconButton(
                          tooltip: 'Gestos & Tutorial',
                          icon: const Icon(Icons.help_outline_rounded,
                              color: Color(0xFF10B981), size: 20),
                          onPressed: _openGesturesQuickModal,
                        ),
                        IconButton(
                          tooltip: 'Ecrã Completo (Ou afasta 2 dedos)',
                          icon: const Icon(Icons.fullscreen_rounded,
                              color: Colors.white, size: 22),
                          onPressed: () => _setTrueBorderlessFullScreen(true),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Fechar Stream Deck (Início)',
                          icon: const Icon(Icons.close_rounded,
                              size: 22, color: Colors.white70),
                          onPressed: () {
                            SystemChrome.setPreferredOrientations(
                                DeviceOrientation.values);
                            widget.onMinimizeDeck();
                          },
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      _borderlessFullMode ? 8.0 : 10.0,
                      _borderlessFullMode ? 6.0 : 8.0,
                      _borderlessFullMode ? 8.0 : 10.0,
                      _borderlessFullMode ? 10.0 : 6.0,
                    ),
                    child: isPortrait
                        ? Column(
                            children: [
                              Expanded(
                                child: _buildDeckGridArea(
                                  effectiveCols,
                                  effectiveRows,
                                  perPage,
                                  totalItems,
                                  pageCount,
                                ),
                              ),
                              if (_showSideChat) _buildSideChatPanel(true),
                            ],
                          )
                        : Row(
                            children: [
                              if (_showSideChat && _sideChatPosition == 'left')
                                _buildSideChatPanel(false),
                              Expanded(
                                child: _buildDeckGridArea(
                                  effectiveCols,
                                  effectiveRows,
                                  perPage,
                                  totalItems,
                                  pageCount,
                                ),
                              ),
                              if (_showSideChat &&
                                  _sideChatPosition == 'right')
                                _buildSideChatPanel(false),
                            ],
                          ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4, top: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (pageCount > 1) ...[
                        ...List.generate(
                          pageCount,
                          (pIdx) => Container(
                            width: _currentPage == pIdx ? 14 : 6,
                            height: 5,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: _currentPage == pIdx
                                  ? const Color(0xFF38BDF8)
                                  : Colors.white24,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      const Icon(Icons.bolt_rounded,
                          size: 12, color: Color(0xFF38BDF8)),
                      const SizedBox(width: 3),
                      const Text(
                        'HELL CREATOR',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          color: Colors.white54,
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
  Widget _buildDeckGridArea(int effectiveCols, int effectiveRows, int perPage,
      int totalItems, int pageCount) {
    return AnimatedBuilder(
      animation: _rgbCtrl,
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, box) {
            const double spacing = 8.0;
            final double availW =
                max(60.0, box.maxWidth - (spacing * (effectiveCols - 1)));
            final double availH =
                max(60.0, box.maxHeight - (spacing * (effectiveRows - 1)));
            final double tileW = availW / effectiveCols;
            final double tileH = availH / effectiveRows;
            final double childAspect = (tileW / tileH).clamp(0.45, 2.4);

            return PageView.builder(
              controller: _pageCtrl,
              itemCount: pageCount,
              onPageChanged: (p) => setState(() => _currentPage = p),
              itemBuilder: (context, pageIdx) {
                final start = pageIdx * perPage;
                final end = min(start + perPage, totalItems);
                final countOnPage = end - start;

                return GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: effectiveCols,
                    crossAxisSpacing: spacing,
                    mainAxisSpacing: spacing,
                    childAspectRatio: childAspect,
                  ),
                  itemCount: countOnPage,
                  itemBuilder: (context, localIdx) {
                    final globalIdx = start + localIdx;
                    if (globalIdx == _buttons.length) {
                      return GestureDetector(
                        onTap: () => _openProKeyEditorModal(null),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: const Color(0xFF0A1535).withOpacity(0.65),
                            border: Border.all(
                              color: const Color(0xFF38BDF8).withOpacity(0.45),
                              width: 1.4,
                            ),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_circle_outline_rounded,
                                  color: Color(0xFF38BDF8), size: 26),
                              SizedBox(height: 4),
                              Text(
                                'Adicionar',
                                style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return _buildProKeyTile(
                        globalIdx, effectiveCols, effectiveRows, tileH);
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class ElgatoKeyInspectorDialog extends StatefulWidget {
  final Map<String, dynamic>? existing;
  final AudioPlayer deckAudioPlayer;
  final AudioRecorder deckRecorder;
  final Map<String, IconData> logoCatalog;
  final Map<String, String> offlineSynthCatalog;
  final Future<void> Function(String, String) onPreviewAudio;

  const ElgatoKeyInspectorDialog({
    super.key,
    this.existing,
    required this.deckAudioPlayer,
    required this.deckRecorder,
    required this.logoCatalog,
    required this.offlineSynthCatalog,
    required this.onPreviewAudio,
  });

  static Future<Map<String, dynamic>?> show({
    required BuildContext context,
    Map<String, dynamic>? existing,
    required AudioPlayer deckAudioPlayer,
    required AudioRecorder deckRecorder,
    required Map<String, IconData> logoCatalog,
    required Map<String, String> offlineSynthCatalog,
    required Future<void> Function(String, String) onPreviewAudio,
  }) {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => ElgatoKeyInspectorDialog(
        existing: existing,
        deckAudioPlayer: deckAudioPlayer,
        deckRecorder: deckRecorder,
        logoCatalog: logoCatalog,
        offlineSynthCatalog: offlineSynthCatalog,
        onPreviewAudio: onPreviewAudio,
      ),
    );
  }

  @override
  State<ElgatoKeyInspectorDialog> createState() =>
      _ElgatoKeyInspectorDialogState();
}

class _ElgatoKeyInspectorDialogState extends State<ElgatoKeyInspectorDialog> {
  late TextEditingController _labelCtrl;
  late TextEditingController _cmdCtrl;
  late String _selectedIcon;
  late int _selectedColor;
  late String _audioSpec;
  late String _imagePath;

  static const List<int> _palette = [
    0xFF1E78FF,
    0xFF10B981,
    0xFFEF4444,
    0xFFF59E0B,
    0xFF8B5CF6,
    0xFFEC4899,
    0xFF06B6D4,
    0xFF64748B,
  ];

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _labelCtrl = TextEditingController(
        text: ex?['label']?.toString() ?? 'Nova Tecla');
    _cmdCtrl = TextEditingController(
        text: ex?['cmd']?.toString() ?? 'custom_action');
    _selectedIcon = ex?['icon']?.toString() ?? 'bolt';
    _selectedColor = (ex?['color'] as int?) ?? 0xFF1E78FF;
    _audioSpec = ex?['audio']?.toString() ?? '';
    _imagePath = ex?['imagePath']?.toString() ?? '';
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _cmdCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    return AlertDialog(
      backgroundColor: const Color(0xFF0A1535),
      title: Text(isEditing ? 'Editar Tecla' : 'Nova Tecla',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _labelCtrl,
                decoration: const InputDecoration(
                    labelText: 'Nome da Tecla', isDense: true),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _cmdCtrl,
                decoration: const InputDecoration(
                    labelText: 'Comando OBS / Live', isDense: true),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _palette.map((c) {
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = c),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: Color(c),
                      child: _selectedColor == c
                          ? const Icon(Icons.check,
                              size: 16, color: Colors.white)
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: widget.logoCatalog.entries.map((e) {
                  final sel = _selectedIcon == e.key;
                  return ChoiceChip(
                    label: Icon(e.value, size: 18),
                    selected: sel,
                    onSelected: (val) => setState(() {
                      _selectedIcon = e.key;
                      _imagePath = '';
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.image_search_rounded, size: 16),
                label: const Text('Escolher Ícone / GIF Online ou Galeria'),
                onPressed: () async {
                  final picked = await DeckMediaHub.openMediaPickerSheet(
                    context,
                    initialType: 'icon',
                  );
                  if (picked != null && mounted) {
                    setState(() => _imagePath = picked.localPath ?? '');
                  }
                },
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                icon: const Icon(Icons.audiotrack_rounded, size: 16),
                label: const Text('Escolher Som / Efeito'),
                onPressed: () async {
                  final picked = await DeckMediaHub.openMediaPickerSheet(
                    context,
                    initialType: 'sound',
                  );
                  if (picked != null && mounted) {
                    setState(() => _audioSpec = picked.localPath ?? '');
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (isEditing)
          TextButton(
            onPressed: () => Navigator.pop(context, {'_delete': true}),
            child:
                const Text('Eliminar', style: TextStyle(color: Colors.redAccent)),
          ),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar')),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, {
              'label': _labelCtrl.text.trim(),
              'cmd': _cmdCtrl.text.trim(),
              'icon': _selectedIcon,
              'color': _selectedColor,
              'audio': _audioSpec,
              'audioTitle': _audioSpec,
              'imagePath': _imagePath,
              'counterVal': widget.existing?['counterVal'] ?? 0,
            });
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
