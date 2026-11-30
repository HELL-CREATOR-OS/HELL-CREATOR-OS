import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'chat_tts_live_engine.dart';
import 'dart:async';
import 'dart:math';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_data.dart';
import 'platform_logos.dart';
import 'music_and_social.dart';
import 'live_connectors.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

BoxDecoration _neonBox() => BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF13275E), Color(0xFF0A1433), Color(0xFF050B1E)],
        stops: [0.0, 0.55, 1.0],
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.45), width: 1.3),
    );

class SponsorBannerManager {
  static final List<Map<String, String>> activeSponsors = [
    {'title': 'HELL CREATOR · Controlo Total das Tuas Lives', 'url': 'mailto:hellcreatoros@gmail.com'},
    {'title': 'Espaço Oficial Patrocinadores · Anuncie aqui: hellcreatoros@gmail.com', 'url': 'mailto:hellcreatoros@gmail.com'},
  ];
}

class HellFriendRobotAvatar extends StatelessWidget {
  final String skinId;
  final Color primaryColor;
  final Color eyeColor;
  final double size;

  const HellFriendRobotAvatar({
    super.key,
    required this.skinId,
    required this.primaryColor,
    required this.eyeColor,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _HellRobotPainter(skinId: skinId, primaryColor: primaryColor, eyeColor: eyeColor),
      ),
    );
  }
}

class _HellRobotPainter extends CustomPainter {
  final String skinId;
  final Color primaryColor;
  final Color eyeColor;

  _HellRobotPainter({required this.skinId, required this.primaryColor, required this.eyeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, primaryColor.withOpacity(0.85), const Color(0xFF0A1433)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final borderPaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.032;

    final visorPaint = Paint()..color = const Color(0xFF04091A);
    final eyeSolid = Paint()..color = eyeColor;

    if (skinId == 'cyber_guardian' || skinId == 'classic_bot') {
      canvas.drawLine(Offset(w * 0.5, h * 0.04), Offset(w * 0.5, h * 0.14), borderPaint);
      canvas.drawCircle(Offset(w * 0.5, h * 0.04), w * 0.045, eyeSolid);
    } else if (skinId == 'mecha_titan') {
      canvas.drawLine(Offset(w * 0.30, h * 0.05), Offset(w * 0.34, h * 0.16), borderPaint);
      canvas.drawLine(Offset(w * 0.70, h * 0.05), Offset(w * 0.66, h * 0.16), borderPaint);
    }

    final headRect = skinId == 'aero_orb'
        ? RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.22, h * 0.12, w * 0.56, h * 0.38), Radius.circular(w * 0.28))
        : RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.24, h * 0.14, w * 0.52, h * 0.36), Radius.circular(w * 0.12));
    canvas.drawRRect(headRect, bodyPaint);
    canvas.drawRRect(headRect, borderPaint);

    final visorRect = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.30, h * 0.22, w * 0.40, h * 0.18), Radius.circular(w * 0.08));
    canvas.drawRRect(visorRect, visorPaint);

    canvas.drawCircle(Offset(w * 0.41, h * 0.31), w * 0.034, eyeSolid);
    canvas.drawCircle(Offset(w * 0.59, h * 0.31), w * 0.034, eyeSolid);

    final torsoRect = skinId == 'mecha_titan'
        ? RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.18, h * 0.53, w * 0.64, h * 0.40), Radius.circular(w * 0.10))
        : RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.23, h * 0.53, w * 0.54, h * 0.39), Radius.circular(w * 0.16));
    canvas.drawRRect(torsoRect, bodyPaint);
    canvas.drawRRect(torsoRect, borderPaint);

    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.10, h * 0.56, w * 0.10, h * 0.28), Radius.circular(w * 0.05)), bodyPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.80, h * 0.56, w * 0.10, h * 0.28), Radius.circular(w * 0.05)), bodyPaint);

    // Emblema discreto HELL ("H") no peito esquerdo do robô
    final badgeCenter = Offset(w * 0.62, h * 0.67);
    final badgeRadius = w * 0.095;
    canvas.drawCircle(badgeCenter, badgeRadius, Paint()..color = const Color(0xFF050B1E));
    canvas.drawCircle(badgeCenter, badgeRadius, Paint()..color = const Color(0xFF38BDF8)..style = PaintingStyle.stroke..strokeWidth = w * 0.018);

    final tp = TextPainter(
      text: TextSpan(text: 'H', style: TextStyle(color: const Color(0xFF38BDF8), fontSize: w * 0.115, fontWeight: FontWeight.w900)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(badgeCenter.dx - tp.width / 2, badgeCenter.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _HellRobotPainter oldDelegate) =>
      oldDelegate.skinId != skinId || oldDelegate.primaryColor != primaryColor || oldDelegate.eyeColor != eyeColor;
}
class HellVirtualFriendController {
  static final ValueNotifier<String> botName = ValueNotifier<String>('Amigo HELL IA');
  static final ValueNotifier<String> wakePhrase = ValueNotifier<String>('Olá Amigo HELL');
  static final ValueNotifier<String> skinId = ValueNotifier<String>('cyber_guardian');
  static final ValueNotifier<Color> primaryColor = ValueNotifier<Color>(const Color(0xFF38BDF8));
  static final ValueNotifier<Color> eyeColor = ValueNotifier<Color>(const Color(0xFF38BDF8));
  static final ValueNotifier<bool> floatingBubbleEnabled = ValueNotifier<bool>(true);
  static final ValueNotifier<bool> voiceWakeEnabled = ValueNotifier<bool>(true);
  static final List<Map<String, String>> alarms = List<Map<String, String>>.empty(growable: true);

  static Future<void> loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    botName.value = prefs.getString('hell_ai_bot_name') ?? 'Amigo HELL IA';
    wakePhrase.value = prefs.getString('hell_ai_wake_phrase') ?? 'Olá Amigo HELL';
    skinId.value = prefs.getString('hell_ai_skin') ?? 'cyber_guardian';
    primaryColor.value = Color(prefs.getInt('hell_ai_primary_color') ?? 0xFF38BDF8);
    eyeColor.value = Color(prefs.getInt('hell_ai_eye_color') ?? 0xFF38BDF8);
    floatingBubbleEnabled.value = prefs.getBool('hell_ai_floating_enabled') ?? true;
    voiceWakeEnabled.value = prefs.getBool('hell_ai_voice_wake') ?? true;
  }

  static Future<void> savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('hell_ai_bot_name', botName.value);
    await prefs.setString('hell_ai_wake_phrase', wakePhrase.value);
    await prefs.setString('hell_ai_skin', skinId.value);
    await prefs.setInt('hell_ai_primary_color', primaryColor.value.value);
    await prefs.setInt('hell_ai_eye_color', eyeColor.value.value);
    await prefs.setBool('hell_ai_floating_enabled', floatingBubbleEnabled.value);
    await prefs.setBool('hell_ai_voice_wake', voiceWakeEnabled.value);
  }

  static Future<String> processPrompt(String rawInput) async {
    final q = rawInput.toLowerCase().trim();
    final name = botName.value;

    if (q.contains('piada') || q.contains('rir') || q.contains('anedota')) {
      const jokes = <String>[
        'Porque é que o streamer levou um guarda-chuva para o PC? Porque disseram que ia chover seguidores na live!',
        'O que diz um teclado para o rato? Não cliques tanto em mim que eu hoje estou sensível!',
        'Qual é o cúmulo de um gamer? Perder a partida e culpar o lag do micro-ondas!',
      ];
      final chosen = jokes[Random().nextInt(jokes.length)];
      await HellNeuralVoiceEngine.speak(chosen);
      return chosen;
    }

    if (q.contains('tocar') || q.contains('música') || q.contains('musica') || q.contains('rádio') || q.contains('radio')) {
      int targetIdx = 0;
      if (q.contains('rfm')) targetIdx = 1;
      if (q.contains('mega')) targetIdx = 2;
      if (q.contains('cidade')) targetIdx = 3;
      if (q.contains('m80')) targetIdx = 4;
      if (q.contains('lofi') || q.contains('lo-fi')) targetIdx = 10;
      await MusicDeckController.playIndex(targetIdx);
      final st = MusicDeckController.radioStations[targetIdx]['title'] ?? 'Rádio Online';
      final reply = 'A colocar $st a tocar em segundo plano para ti!';
      await HellNeuralVoiceEngine.speak(reply);
      return reply;
    }

    if (q.contains('parar música') || q.contains('parar rádio') || q.contains('silêncio')) {
      await MusicDeckController.stopImmediately();
      const reply = 'Áudio e rádio desligados de imediato.';
      await HellNeuralVoiceEngine.speak(reply);
      return reply;
    }

    if (q.contains('tempo') || q.contains('meteorologia') || q.contains('hora') || q.contains('horas')) {
      final now = TimeOfDay.now();
      final hh = now.hour.toString().padLeft(2, '0');
      final mm = now.minute.toString().padLeft(2, '0');
      final reply = 'São agora $hh:$mm. Céu limpo e condições ideais para fazeres uma transmissão épica!';
      await HellNeuralVoiceEngine.speak(reply);
      return reply;
    }

    if (q.contains('alarme') || q.contains('avisa') || q.contains('lembrete') || q.contains('lembrar')) {
      final minsMatch = RegExp(r'(\d+)').firstMatch(q);
      final mins = int.tryParse(minsMatch?.group(1) ?? '15') ?? 15;
      alarms.insert(0, {'label': rawInput, 'inMinutes': '$mins min', 'created': TimeOfDay.now().toString()});
      Timer(Duration(minutes: mins), () {
        HellNeuralVoiceEngine.speak('Atenção! O teu lembrete de $mins minutos chegou!');
      });
      final reply = 'Alarme criado! Vou avisar-te por voz daqui a $mins minutos.';
      await HellNeuralVoiceEngine.speak(reply);
      return reply;
    }

    if (q.contains('dica') || q.contains('crescer') || q.contains('ajuda') || q.contains('live')) {
      const tip = 'Dica de crescimento: Nos primeiros 5 minutos de live, lança uma votação 1a, 1b ou 1c no chat para ativar o algoritmo de recomendação!';
      await HellNeuralVoiceEngine.speak(tip);
      return tip;
    }

    final generic = 'Olá! Eu sou o $name. Posso contar uma piada, ligar qualquer rádio ou música em segundo plano, dizer-te as horas, dar dicas para a live ou criar alarmes por voz!';
    await HellNeuralVoiceEngine.speak(generic);
    return generic;
  }
}

class FloatingHellFriendBubble extends StatefulWidget {
  const FloatingHellFriendBubble({super.key});

  @override
  State<FloatingHellFriendBubble> createState() => _FloatingHellFriendBubbleState();
}

class _FloatingHellFriendBubbleState extends State<FloatingHellFriendBubble> {
  bool _onRightEdge = true;
  double _topY = 290.0;

  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _privateVoice = FlutterTts();
  bool _voiceWakeEnabled = true;
  bool _isListening = false;
  String _wakePhrase = 'ei hell';

  @override
  void initState() {
    super.initState();
    _initPrivateVoiceAndWake();
  }

  Future<void> _initPrivateVoiceAndWake() async {
    final p = await SharedPreferences.getInstance();
    _wakePhrase = (p.getString('hell_robot_wake_word') ?? 'ei hell').toLowerCase().trim();
    _voiceWakeEnabled = p.getBool('hell_robot_voice_wake') ?? true;
    try {
      await _privateVoice.setLanguage('pt-PT');
      await _privateVoice.setSpeechRate(0.50);
      await _privateVoice.setPitch(1.02);
    } catch (_) {}
    if (_voiceWakeEnabled) {
      _startWakeListener();
    }
  }

  Future<void> _speakPrivatelyNeverInLive(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    try {
      await _privateVoice.stop();
      await _privateVoice.setLanguage('pt-PT');
      await _privateVoice.speak(clean);
    } catch (_) {}
  }

  Future<void> _startWakeListener() async {
    if (!_voiceWakeEnabled || _isListening) return;
    try {
      final ok = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _isListening = false;
            if (mounted && _voiceWakeEnabled && HellVirtualFriendController.floatingBubbleEnabled.value) {
              Future<void>.delayed(const Duration(milliseconds: 500), _startWakeListener);
            }
          }
        },
        onError: (_) => _isListening = false,
      );
      if (ok && mounted) {
        _isListening = true;
        await _speech.listen(
          localeId: 'pt_PT',
          listenMode: stt.ListenMode.dictation,
          partialResults: false,
          onResult: (res) async {
            final heard = res.recognizedWords.trim();
            if (heard.isEmpty) return;
            final lower = heard.toLowerCase();
            final wake = _wakePhrase.isEmpty ? 'ei hell' : _wakePhrase;
            if (lower.contains(wake)) {
              final idx = lower.indexOf(wake);
              final cmd = heard.substring(idx + wake.length).trim();
              final reply = await _askConfidantWorldAi(cmd.isEmpty ? 'Olá, estou aqui contigo! O que queres saber ou conversar?' : cmd);
              await _speakPrivatelyNeverInLive(reply);
            }
          },
        );
      }
    } catch (_) {
      _isListening = false;
    }
  }

  Future<String> _searchWorldKnowledge(String query) async {
    final cleanQuery = query
        .replaceAll(RegExp(r'^(pesquisa|procura|quem foi|quem é|o que é|o que significa|curiosidade sobre|fala-me sobre|diz-me sobre)\s+', caseSensitive: false), '')
        .trim();
    if (cleanQuery.isEmpty) return '';
    try {
      final encoded = Uri.encodeComponent(cleanQuery);
      final uri = Uri.parse('https://wikipedia.org');
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
      final req = await client.getUrl(uri);
      req.headers.set('User-Agent', 'HellCreatorCompanion/1.0');
      final res = await req.close();
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        client.close();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final extract = (data['extract'] ?? '').toString().trim();
        if (extract.isNotEmpty) return extract;
      }
      client.close();
    } catch (_) {}
    return '';
  }

  Future<String> _askConfidantWorldAi(String prompt) async {
    final lower = prompt.toLowerCase().trim();
    if (lower.contains('próxima música') || lower.contains('proxima musica') || lower.contains('muda de música')) {
      await MusicDeckController.nextTrack();
      return 'Mudei para a próxima música ou rádio.';
    }
    if (lower.contains('música anterior') || lower.contains('musica anterior')) {
      await MusicDeckController.previousTrack();
      return 'Voltei à música ou rádio anterior.';
    }
    if (lower.contains('para a música') || lower.contains('desliga a música')) {
      await MusicDeckController.stopImmediately();
      return 'Desliguei a música.';
    }
    if (lower.contains('que horas') || lower.contains('horas são')) {
      final now = DateTime.now();
      return 'São ${now.hour} horas e ${now.minute.toString().padLeft(2, '0')} minutos.';
    }

    final webFact = await _searchWorldKnowledge(prompt);
    if (webFact.isNotEmpty) {
      return webFact;
    }

    final baseReply = await HellVirtualFriendController.processPrompt(prompt);
    if (baseReply.contains('Posso contar uma piada')) {
      return 'Estou aqui contigo como teu amigo e confidente, sem filtros nem julgamentos. Podes falar comigo sobre qualquer assunto, pedir-me para pesquisar qualquer tema do mundo ou desabafar à vontade!';
    }
    return baseReply;
  }

  @override
  void dispose() {
    _speech.stop();
    _privateVoice.stop();
    super.dispose();
  }
  void _openAssistantModal(BuildContext context) {
    final inputCtrl = TextEditingController();
    final wakeCtrl = TextEditingController(text: _wakePhrase);
    bool listeningOnce = false;
    final List<Map<String, String>> chat = <Map<String, String>>[
      <String, String>{
        'from': 'bot',
        'text': 'Olá! Sou o ${HellVirtualFriendController.botName.value}, o teu amigo confidente ligado ao mundo. Podes falar ou escrever sobre qualquer assunto sem restrições — só tu me ouves (nunca saio na tua live).',
      },
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: const Color(0xFF0A1433),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: HellVirtualFriendController.primaryColor.value, width: 1.5),
          ),
          title: Row(
            children: <Widget>[
              HellFriendRobotAvatar(
                skinId: HellVirtualFriendController.skinId.value,
                primaryColor: HellVirtualFriendController.primaryColor.value,
                eyeColor: HellVirtualFriendController.eyeColor.value,
                size: 30,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${HellVirtualFriendController.botName.value} · PRIVADO',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900),
                ),
              ),
              Switch(
                value: _voiceWakeEnabled,
                activeColor: const Color(0xFF38BDF8),
                onChanged: (v) async {
                  setState(() => _voiceWakeEnabled = v);
                  setModal(() {});
                  final p = await SharedPreferences.getInstance();
                  await p.setBool('hell_robot_voice_wake', v);
                  if (v) {
                    _startWakeListener();
                  } else {
                    await _speech.stop();
                    _isListening = false;
                  }
                },
              ),
            ],
          ),
          content: SizedBox(
            width: 390,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: wakeCtrl,
                          style: const TextStyle(fontSize: 12),
                          decoration: const InputDecoration(
                            labelText: 'Ativação por Voz (ex: ei hell)',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ElevatedButton(
                        onPressed: () async {
                          final nw = wakeCtrl.text.trim().toLowerCase();
                          if (nw.isNotEmpty) {
                            setState(() => _wakePhrase = nw);
                            final p = await SharedPreferences.getInstance();
                            await p.setString('hell_robot_wake_word', nw);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Palavra de ativação guardada: "$nw"')),
                              );
                            }
                          }
                        },
                        child: const Text('Guardar', style: TextStyle(fontSize: 11.5)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 185,
                    child: ListView.builder(
                      itemCount: chat.length,
                      itemBuilder: (_, idx) {
                        final m = chat[idx];
                        final isBot = m['from'] == 'bot';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isBot ? const Color(0xFF112252) : const Color(0xFF04091A),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(m['text'] ?? '', style: const TextStyle(fontSize: 12.5, color: Colors.white)),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      IconButton(
                        tooltip: 'Falar no Microfone Agora',
                        icon: Icon(
                          listeningOnce ? Icons.mic : Icons.mic_none_rounded,
                          color: listeningOnce ? Colors.redAccent : Colors.amberAccent,
                        ),
                        onPressed: () async {
                          try {
                            await _speech.stop();
                            _isListening = false;
                            final ok = await _speech.initialize();
                            if (ok) {
                              setModal(() => listeningOnce = true);
                              await _speech.listen(
                                localeId: 'pt_PT',
                                onResult: (r) async {
                                  if (r.finalResult && r.recognizedWords.trim().isNotEmpty) {
                                    final spoken = r.recognizedWords.trim();
                                    setModal(() => listeningOnce = false);
                                    final ans = await _askConfidantWorldAi(spoken);
                                    setModal(() {
                                      chat.add(<String, String>{'from': 'user', 'text': spoken});
                                      chat.add(<String, String>{'from': 'bot', 'text': ans});
                                    });
                                    await _speakPrivatelyNeverInLive(ans);
                                  }
                                },
                              );
                            }
                          } catch (_) {
                            setModal(() => listeningOnce = false);
                          }
                        },
                      ),
                      Expanded(
                        child: TextField(
                          controller: inputCtrl,
                          style: const TextStyle(fontSize: 12),
                          decoration: const InputDecoration(
                            hintText: 'Pergunta ou desabafa livremente...',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.send_rounded, color: Color(0xFF38BDF8)),
                        onPressed: () async {
                          final q = inputCtrl.text.trim();
                          if (q.isEmpty) return;
                          inputCtrl.clear();
                          final ans = await _askConfidantWorldAi(q);
                          setModal(() {
                            chat.add(<String, String>{'from': 'user', 'text': q});
                            chat.add(<String, String>{'from': 'bot', 'text': ans});
                          });
                          await _speakPrivatelyNeverInLive(ans);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double clampedY = _topY.clamp(24.0, (size.height - 48.0).clamp(24.0, size.height));

    return ValueListenableBuilder<bool>(
      valueListenable: HellVirtualFriendController.floatingBubbleEnabled,
      builder: (context, enabled, _) {
        if (!enabled) return const SizedBox.shrink();
        return Positioned(
          left: _onRightEdge ? null : 0,
          right: _onRightEdge ? 0 : null,
          top: clampedY,
          child: GestureDetector(
            onPanUpdate: (d) {
              setState(() {
                _topY = (_topY + d.delta.dy).clamp(24.0, (size.height - 48.0).clamp(24.0, size.height));
                if (d.globalPosition.dx < size.width * 0.45) {
                  _onRightEdge = false;
                } else if (d.globalPosition.dx > size.width * 0.55) {
                  _onRightEdge = true;
                }
              });
            },
            onTap: () => _openAssistantModal(context),
            child: Opacity(
              opacity: 0.72,
              child: ValueListenableBuilder<Color>(
                valueListenable: HellVirtualFriendController.primaryColor,
                builder: (_, pColor, __) {
                  final miniAvatar = Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A1433).withOpacity(0.85),
                      shape: BoxShape.circle,
                      border: Border.all(color: pColor.withOpacity(0.6), width: 1.2),
                    ),
                    child: HellFriendRobotAvatar(
                      skinId: HellVirtualFriendController.skinId.value,
                      primaryColor: pColor,
                      eyeColor: HellVirtualFriendController.eyeColor.value,
                      size: 24,
                    ),
                  );
                  return ClipRect(
                    child: Align(
                      alignment: _onRightEdge ? Alignment.centerLeft : Alignment.centerRight,
                      widthFactor: 0.50,
                      child: miniAvatar,
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}



class ControlCenterScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  final Function(Map<String, dynamic>) onUserUpdated;
  final VoidCallback onLogout;
  final IO.Socket? socket;
  final Map<String, String> platformHandles;
  final Map<String, bool> activePlatforms;
  final List<Map<String, String>> chatFeed;
  final String syncCode;
  final bool isSecondScreenPaired;
  final String engineHost;
  final Function(String newHost)? onEngineHostChanged;
  final Function(String platformId, bool newState)? onTogglePlatformLive;
  final Function(String) onValidateSyncCode;
  final Widget Function()? buildOfficialAutomationsScreen;
  final Widget Function()? buildOfficialVoiceScreen;
  final Widget Function()? buildOfficialMusicScreen;

  const ControlCenterScreen({
    super.key,
    required this.user,
    required this.onUserUpdated,
    required this.onLogout,
    this.socket,
    this.platformHandles = const <String, String>{},
    required this.activePlatforms,
    required this.chatFeed,
    required this.syncCode,
    required this.isSecondScreenPaired,
    this.engineHost = '127.0.0.1',
    this.onEngineHostChanged,
    this.onTogglePlatformLive,
    required this.onValidateSyncCode,
    this.buildOfficialAutomationsScreen,
    this.buildOfficialVoiceScreen,
    this.buildOfficialMusicScreen,
  });

  @override
  State<ControlCenterScreen> createState() => _ControlCenterScreenState();
}

class _ControlCenterScreenState extends State<ControlCenterScreen> with TickerProviderStateMixin {
  final AudioPlayer _sfxPlayer = AudioPlayer();
  final TextEditingController _chatInputCtrl = TextEditingController();
  final TextEditingController _notesCtrl = TextEditingController();
  final TextEditingController _pollQuestionCtrl = TextEditingController(text: 'Próxima partida?');
  final TextEditingController _pollOpt1Ctrl = TextEditingController(text: '!sim');
  final TextEditingController _pollOpt2Ctrl = TextEditingController(text: '!nao');

  late AnimationController _pulseAnimCtrl;
  Timer? _telemetryTimer;

  bool _panicMuted = false;
  String? _expandedInlineTitle;
  Widget? _expandedInlineWidget;

  List<String> _activeWindows = <String>[
    'chat_geral',
    'alertas',
    'live_analytics',
    'musica_ducking',
  ];

  Color _chatBgColor = const Color(0xFF04091A);
  Color _chatTextColor = Colors.white;
  double _chatFontSize = 13.0;
  String _chatFontFamily = 'Default';
  bool _showPlatformIcons = true;
  bool _chatTtsEnabled = true;
  String _chatPlatformFilter = 'all';

  final Map<String, bool> _alertFilterTypes = <String, bool>{
    'gift': true,
    'follow': true,
    'sub': true,
    'donation': true,
  };
  final List<Map<String, dynamic>> _realSessionAlerts = <Map<String, dynamic>>[];

  final List<FlSpot> _chatActivitySpots = List<FlSpot>.generate(12, (i) => FlSpot(i.toDouble(), 0));
  final Map<String, int> _platformMsgCounters = <String, int>{
    'twitch': 0,
    'tiktok': 0,
    'youtube': 0,
    'kick': 0,
  };
  final Map<String, DateTime> _platformLastActivity = <String, DateTime>{};
  int _lastKnownMessageCount = 0;
  int _tickCounter = 12;

  double _musicBaseVolume = 0.80;
  bool _autoDuckingEnabled = true;
  bool _isDuckedNow = false;

  bool _pollActive = false;
  int _pollVotes1 = 0;
  int _pollVotes2 = 0;

   static const Map<String, Map<String, dynamic>> _windowCatalog = <String, Map<String, dynamic>>{
    'chat_geral': {'title': 'Chat Geral', 'icon': Icons.forum_rounded, 'accent': Color(0xFF38BDF8)},
    'alertas': {'title': 'Alertas', 'icon': Icons.notifications_active_rounded, 'accent': Color(0xFFA855F7)},
    'live_analytics': {'title': 'Gráficos & Pulso Ao Vivo', 'icon': Icons.show_chart_rounded, 'accent': Color(0xFF22D3EE)},
    'musica_ducking': {'title': 'Música & Auto-Ducking', 'icon': Icons.music_note_rounded, 'accent': Color(0xFF10B981)},
    'pedidos_musica': {'title': 'Pedidos de Música (!pedir)', 'icon': Icons.queue_music_rounded, 'accent': Color(0xFFF59E0B)},
    'cenas_overlay': {'title': 'Cenas OBS & Votação Real', 'icon': Icons.layers_rounded, 'accent': Color(0xFF6366F1)},
    'soundboard': {'title': 'Soundboard Rápido', 'icon': Icons.graphic_eq_rounded, 'accent': Color(0xFFEC4899)},
    'stream_deck': {'title': 'Stream Deck HELL (Atalhos)', 'icon': Icons.grid_view_rounded, 'accent': Color(0xFF38BDF8)},
    'fabrica_conteudos': {'title': 'Fábrica de Conteúdos & Clipes', 'icon': Icons.movie_creation_rounded, 'accent': Color(0xFFF43F5E)},
    'gestao_ia': {'title': 'Gestão IA & Copiloto', 'icon': Icons.auto_awesome_rounded, 'accent': Color(0xFFC084FC)},
    'comunidade_market': {'title': 'Comunidade & Marketplace', 'icon': Icons.storefront_rounded, 'accent': Color(0xFF34D399)},
    'notas': {'title': 'Notas & Guião', 'icon': Icons.sticky_note_2_rounded, 'accent': Color(0xFF94A3B8)},
  };


  @override
  void initState() {
    super.initState();
    _pulseAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _bindSocketTelemetry();
    _loadPreferences();
    _startRealTimeTelemetryLoop();
  }

  void _bindSocketTelemetry() {
    final s = widget.socket;
    if (s == null) return;
    s.on('poll_update', (data) {
      if (!mounted || data is! Map) return;
      setState(() {
        _pollActive = data['active'] == true;
        _pollVotes1 = (data['votes1'] as num?)?.toInt() ?? 0;
        _pollVotes2 = (data['votes2'] as num?)?.toInt() ?? 0;
      });
    });
  }

  Future<void> _loadPreferences() async {
    final p = await SharedPreferences.getInstance();
    final savedWindows = p.getStringList('hell_cc_windows_v3');
    if (savedWindows != null && savedWindows.isNotEmpty) {
      _activeWindows = savedWindows;
    }
    _chatBgColor = Color(p.getInt('hell_cc_chat_bg') ?? 0xFF04091A);
    _chatTextColor = Color(p.getInt('hell_cc_chat_txt') ?? 0xFFFFFFFF);
    _chatFontSize = p.getDouble('hell_cc_chat_size') ?? 13.0;
    _chatFontFamily = p.getString('hell_cc_chat_font') ?? 'Default';
    _showPlatformIcons = p.getBool('hell_cc_chat_icons') ?? true;
    _notesCtrl.text = p.getString('hell_cc_notes') ?? '';
    if (mounted) setState(() {});
  }

  Future<void> _savePreferences() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('hell_cc_windows_v3', _activeWindows);
    await p.setInt('hell_cc_chat_bg', _chatBgColor.value);
    await p.setInt('hell_cc_chat_txt', _chatTextColor.value);
    await p.setDouble('hell_cc_chat_size', _chatFontSize);
    await p.setString('hell_cc_chat_font', _chatFontFamily);
    await p.setBool('hell_cc_chat_icons', _showPlatformIcons);
    await p.setString('hell_cc_notes', _notesCtrl.text);
  }

  void _startRealTimeTelemetryLoop() {
    _telemetryTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted) return;
      final ttsCtrl = HellChatTtsController.activeInstance;
      final realMsgs = ttsCtrl?.messages ?? <HellLiveChatMessage>[];

      final currentCount = realMsgs.length;
      final delta = (currentCount - _lastKnownMessageCount).clamp(0, 60);
      _lastKnownMessageCount = currentCount;

      if (delta > 0 && realMsgs.isNotEmpty) {
        for (int i = 0; i < delta && i < realMsgs.length; i++) {
          final m = realMsgs[i];
          final pKey = m.platform.toLowerCase();
          _platformMsgCounters[pKey] = (_platformMsgCounters[pKey] ?? 0) + 1;
          _platformLastActivity[pKey] = m.timestamp;

          if (m.isGiftOrDonation || m.badge == 'SUB' || m.badge == 'FOLLOW') {
            final exists = _realSessionAlerts.any((a) => a['id'] == m.id);
            if (!exists) {
              final typeKey = m.isGiftOrDonation ? 'gift' : (m.badge == 'SUB' ? 'sub' : 'follow');
              _realSessionAlerts.insert(0, <String, dynamic>{
                'id': m.id,
                'type': typeKey,
                'platform': m.platform,
                'user': m.sender,
                'detail': m.giftInfo.isNotEmpty ? '${m.giftInfo} · ${m.text}' : m.text,
                'time': TimeOfDay.fromDateTime(m.timestamp).format(context),
              });
            }
          }
        }
      }

      _chatActivitySpots.removeAt(0);
      _chatActivitySpots.add(FlSpot(_tickCounter.toDouble(), delta.toDouble()));
      _tickCounter++;

      if (_autoDuckingEnabled && !_panicMuted) {
        final speaking = ttsCtrl?.isSpeaking ?? false;
        if (speaking && !_isDuckedNow) {
          _isDuckedNow = true;
          try {
            await MusicDeckController.sharedPlayer?.setVolume((_musicBaseVolume * 0.20).clamp(0.05, 1.0));
          } catch (_) {}
        } else if (!speaking && _isDuckedNow) {
          _isDuckedNow = false;
          try {
            await MusicDeckController.sharedPlayer?.setVolume(_musicBaseVolume);
          } catch (_) {}
        }
      }

      setState(() {});
    });
  }

  @override
  void dispose() {
    _telemetryTimer?.cancel();
    _pulseAnimCtrl.dispose();
    _chatInputCtrl.dispose();
    _notesCtrl.dispose();
    _pollQuestionCtrl.dispose();
    _pollOpt1Ctrl.dispose();
    _pollOpt2Ctrl.dispose();
    _sfxPlayer.dispose();
    super.dispose();
  }

  Future<void> _togglePanicMute() async {
    setState(() => _panicMuted = !_panicMuted);
    if (_panicMuted) {
      await _sfxPlayer.stop();
      await MusicDeckController.stopImmediately();
      await HellChatTtsController.activeInstance?.stopAndClearQueue();
    }
  }

  Future<void> _replayRealAlert(Map<String, dynamic> alert) async {
    if (_panicMuted) return;
    final typeKey = (alert['type'] ?? 'gift').toString();
    final user = (alert['user'] ?? '').toString();
    final detail = (alert['detail'] ?? '').toString();
    final ttsCtrl = HellChatTtsController.activeInstance;
    final recordedClip = ttsCtrl?.customAlertClips[typeKey];

    LocalObsServer.pushAlert(user, detail, '');
    try {
      widget.socket?.emit('trigger_overlay_alert', {
        'room': _activeRoomName(),
        'alertData': {'user': user, 'message': detail, 'duration': 5},
      });
    } catch (_) {}

    if (ttsCtrl != null) {
      ttsCtrl.enqueueSpeech('$user: $detail', alertClipPath: recordedClip, highPriority: true);
    } else {
      await HellChatTtsController.speakGlobal('$user: $detail');
    }

        if (!mounted) return;
    LiveActionSimulator.showSimulatedOverlay(
      context,
      category: 'REPETIÇÃO DE ALERTA',
      title: user,
      subtitle: detail,
      accent: const Color(0xFFA855F7),
      soundPathOrUrl: 'sounds/tap_glass.wav',
      audioPlayer: _sfxPlayer,
    );
  }

  String _activeRoomName() {
    for (final entry in widget.platformHandles.entries) {
      if (widget.activePlatforms[entry.key] == true && entry.value.trim().isNotEmpty) {
        return entry.value.replaceAll('@', '').trim().toLowerCase();
      }
    }
    return 'default';
  }

  Color _platColor(String plat) {
    switch (plat.toLowerCase()) {
      case 'twitch':
        return const Color(0xFF9146FF);
      case 'tiktok':
        return const Color(0xFF25F4EE);
      case 'youtube':
        return const Color(0xFFFF0033);
      case 'kick':
      default:
        return const Color(0xFF53FC18);
    }
  }

  void _openExpandedWindow(String title, Widget content) {
    setState(() {
      _expandedInlineTitle = title;
      _expandedInlineWidget = content;
    });
  }

  void _closeExpandedWindow() {
    setState(() {
      _expandedInlineTitle = null;
      _expandedInlineWidget = null;
    });
  }

  void _openEngineIpDialog() {
    final ipCtrl = TextEditingController(text: widget.engineHost);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0B1636),
        title: const Text('IP do Servidor Motor (PC / Rede)', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 15, fontWeight: FontWeight.w900)),
        content: TextField(
          controller: ipCtrl,
          decoration: const InputDecoration(labelText: 'IP do PC na rede Wi-Fi (ex: 192.168.1.50)', isDense: true),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              final clean = ipCtrl.text.trim();
              if (clean.isNotEmpty) {
                widget.onEngineHostChanged?.call(clean);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Ligar'),
          ),
        ],
      ),
    );
  }

   Widget _buildFixedTopCommandBar() {
    final platforms = <Map<String, String>>[
      {'id': 'twitch', 'name': 'Twitch', 'key': 'Twitch'},
      {'id': 'tiktok', 'name': 'TikTok', 'key': 'TikTok'},
      {'id': 'youtube', 'name': 'YouTube', 'key': 'YouTube'},
      {'id': 'kick', 'name': 'Kick', 'key': 'Kick'},
    ];

    final int realTotalViewers = platforms.fold(0, (sum, p) {
      if (widget.activePlatforms[p['id']] != true) return sum;
      return sum + (LocalObsServer.platformViewers[p['key']] ?? 0);
    });
    final bool serverOnline = widget.socket?.connected == true;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF071029),
        border: Border(bottom: BorderSide(color: const Color(0xFF38BDF8).withOpacity(0.45), width: 1.4)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.6), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Linha 1: Multiplataformas a ocupar de ponta a ponta (100% da largura)
          Row(
            children: List.generate(platforms.length, (index) {
              final p = platforms[index];
              final id = p['id']!;
              final name = p['name']!;
              final isOn = widget.activePlatforms[id] == true;
              final accent = _platColor(id);
              final viewers = LocalObsServer.platformViewers[p['key']!] ?? 0;
              final lastMsgTime = _platformLastActivity[id];
              final hasPulse = lastMsgTime != null && DateTime.now().difference(lastMsgTime).inSeconds <= 3;

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: index < platforms.length - 1 ? 6 : 0),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      if (widget.onTogglePlatformLive != null) {
                        widget.onTogglePlatformLive!(id, !isOn);
                      } else {
                        setState(() => widget.activePlatforms[id] = !isOn);
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                      decoration: BoxDecoration(
                        color: isOn ? accent.withOpacity(0.24) : const Color(0xFF04091A),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: hasPulse ? Colors.amberAccent : (isOn ? Colors.greenAccent : Colors.white12),
                          width: hasPulse ? 2.0 : (isOn ? 1.5 : 1.0),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          PlatformBrandLogo(platform: id, size: 16),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: isOn ? Colors.white : Colors.white60,
                              ),
                            ),
                          ),
                          if (isOn) ...[
                            const SizedBox(width: 4),
                            Text(
                              '$viewers',
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.greenAccent),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 7),
          // Linha 2: Estado Ao Vivo + Adicionar Janelas + Silenciar Tudo
          Row(
            children: [
              InkWell(
                onTap: _openEngineIpDialog,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _pulseAnimCtrl,
                      builder: (_, __) => Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (serverOnline ? Colors.greenAccent : Colors.amberAccent).withOpacity(0.45 + (_pulseAnimCtrl.value * 0.55)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'AUDIÊNCIA: $realTotalViewers · ${serverOnline ? "SYNC" : "IP"}',
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF38BDF8)),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (_expandedInlineWidget != null)
                TextButton.icon(
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                  onPressed: _closeExpandedWindow,
                  icon: const Icon(Icons.close_fullscreen_rounded, size: 15, color: Colors.amberAccent),
                  label: const Text('Grelha', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.amberAccent)),
                )
              else
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    side: const BorderSide(color: Color(0xFF38BDF8)),
                  ),
                  onPressed: _openAddRemoveWindowsDialog,
                  icon: const Icon(Icons.add_box_rounded, size: 15, color: Color(0xFF38BDF8)),
                  label: const Text('+ Janelas', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
                ),
              const SizedBox(width: 6),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _panicMuted ? Colors.redAccent : const Color(0xFFB91C1C),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
                onPressed: _togglePanicMute,
                icon: Icon(_panicMuted ? Icons.volume_off_rounded : Icons.notifications_off_rounded, size: 15),
                label: Text(_panicMuted ? 'SILENCIADO' : 'SILENCIAR', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openChatCustomizationDialog() {
    final bgColors = [
      const Color(0xFF04091A),
      const Color(0xFF000000),
      const Color(0xFF0F172A),
      const Color(0xFF1E1B4B),
      const Color(0xFF064E3B),
      const Color(0xFF3B0764),
    ];
    final textColors = [
      Colors.white,
      const Color(0xFF38BDF8),
      const Color(0xFF4ADE80),
      const Color(0xFFFACC15),
      const Color(0xFFF472B6),
      const Color(0xFFE2E8F0),
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: const Color(0xFF0B1636),
          title: const Text('Personalizar 100% o Chat Geral', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 15, fontWeight: FontWeight.w900)),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: const Color(0xFF38BDF8),
                    title: const Text('Ícone da Plataforma antes do Nome', style: TextStyle(fontSize: 12)),
                    value: _showPlatformIcons,
                    onChanged: (v) {
                      setState(() => _showPlatformIcons = v);
                      setModal(() {});
                      _savePreferences();
                    },
                  ),
                  const SizedBox(height: 8),
                  const Text('Cor de Fundo:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: bgColors.map((c) => GestureDetector(
                          onTap: () {
                            setState(() => _chatBgColor = c);
                            setModal(() {});
                            _savePreferences();
                          },
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: c,
                            child: _chatBgColor == c ? const Icon(Icons.check, size: 14, color: Colors.amberAccent) : null,
                          ),
                        )).toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text('Cor da Letra:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: textColors.map((c) => GestureDetector(
                          onTap: () {
                            setState(() => _chatTextColor = c);
                            setModal(() {});
                            _savePreferences();
                          },
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: c,
                            child: _chatTextColor == c ? const Icon(Icons.check, size: 14, color: Colors.black) : null,
                          ),
                        )).toList(),
                  ),
                  const SizedBox(height: 12),
                  Text('Tamanho da Letra: ${_chatFontSize.toStringAsFixed(0)} px', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  Slider(
                    value: _chatFontSize,
                    min: 10,
                    max: 22,
                    divisions: 12,
                    activeColor: const Color(0xFF38BDF8),
                    onChanged: (v) {
                      setState(() => _chatFontSize = v);
                      setModal(() {});
                      _savePreferences();
                    },
                  ),
                  DropdownButtonFormField<String>(
                    value: _chatFontFamily,
                    dropdownColor: const Color(0xFF04091A),
                    decoration: const InputDecoration(labelText: 'Tipo de Letra', isDense: true),
                    items: const [
                      DropdownMenuItem(value: 'Default', child: Text('Moderna (Padrão)')),
                      DropdownMenuItem(value: 'monospace', child: Text('Monospace / Gamer')),
                      DropdownMenuItem(value: 'serif', child: Text('Clássica (Serif)')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => _chatFontFamily = v);
                        setModal(() {});
                        _savePreferences();
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Concluir')),
          ],
        ),
      ),
    );
  }

  Widget _buildChatGeralWindow() {
    final ttsCtrl = HellChatTtsController.activeInstance;
    final engineMsgs = ttsCtrl?.messages ?? <HellLiveChatMessage>[];

    final filteredMsgs = engineMsgs.where((m) {
      if (_chatPlatformFilter == 'all') return true;
      return m.platform.toLowerCase() == _chatPlatformFilter;
    }).toList();

    return _buildWindowShell(
      windowId: 'chat_geral',
      title: 'CHAT GERAL',
      icon: Icons.forum_rounded,
      accent: const Color(0xFF38BDF8),
      badge: '${filteredMsgs.length} AO VIVO',
      onExpandPage: widget.buildOfficialVoiceScreen != null
          ? () => _openExpandedWindow('Chat Geral & Voz Neural', widget.buildOfficialVoiceScreen!())
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                  onPressed: _openChatCustomizationDialog,
                  icon: const Icon(Icons.palette_rounded, size: 14, color: Color(0xFF38BDF8)),
                  label: const Text('Personalizar', style: TextStyle(fontSize: 10.5)),
                ),
                const SizedBox(width: 6),
                ...['all', 'twitch', 'tiktok', 'youtube', 'kick'].map((f) {
                  final sel = _chatPlatformFilter == f;
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: ChoiceChip(
                      label: Text(f == 'all' ? 'Todas' : f.toUpperCase(), style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800)),
                      selected: sel,
                      selectedColor: const Color(0xFF1E78FF),
                      onSelected: (_) => setState(() => _chatPlatformFilter = f),
                    ),
                  );
                }),
                IconButton(
                  tooltip: 'Ativar/Desativar Leitura TTS',
                  icon: Icon(
                    _chatTtsEnabled ? Icons.record_voice_over_rounded : Icons.voice_over_off_rounded,
                    color: _chatTtsEnabled ? Colors.greenAccent : Colors.white38,
                    size: 19,
                  ),
                  onPressed: () {
                    setState(() => _chatTtsEnabled = !_chatTtsEnabled);
                    ttsCtrl?.toggleTts(_chatTtsEnabled);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 215,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _chatBgColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.35)),
            ),
            child: filteredMsgs.isEmpty
                ? const Center(
                    child: Text(
                      'A aguardar mensagens reais das plataformas ligadas...\nToca numa mensagem quando chegar para a fixar no overlay OBS.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, color: Colors.white54),
                    ),
                  )
                : ListView.separated(
                    itemCount: filteredMsgs.length.clamp(0, 50),
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (_, i) {
                      final m = filteredMsgs[i];
                      final accent = _platColor(m.platform);
                      return InkWell(
                        onTap: () {
                          try {
                            widget.socket?.emit('pin_chat_message', {
                              'room': _activeRoomName(),
                              'user': m.sender,
                              'message': m.text,
                            });
                          } catch (_) {}
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('📌 Mensagem de ${m.sender} fixada no Overlay OBS!')),
                          );
                        },
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_showPlatformIcons)
                              Padding(
                                padding: const EdgeInsets.only(top: 1, right: 7),
                                child: PlatformBrandLogo(platform: m.platform, size: 14),
                            ),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontSize: _chatFontSize,
                                    fontFamily: _chatFontFamily == 'Default' ? null : _chatFontFamily,
                                    color: _chatTextColor,
                                    height: 1.3,
                                  ),
                                  children: [
                                    if (m.badge.isNotEmpty)
                                      TextSpan(
                                        text: '[${m.badge}] ',
                                        style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.amberAccent),
                                      ),
                                    TextSpan(
                                      text: '${m.sender}: ',
                                      style: TextStyle(fontWeight: FontWeight.w900, color: accent),
                                    ),
                                    TextSpan(text: m.text),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: TextField(
                    controller: _chatInputCtrl,
                    style: const TextStyle(fontSize: 12),
                    decoration: InputDecoration(
                      hintText: 'Enviar mensagem ou comando (!pedir ...)',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                      filled: true,
                      fillColor: const Color(0xFF04091A),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onSubmitted: (_) => _sendRealMessage(),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.send_rounded, color: Color(0xFF38BDF8)),
                onPressed: _sendRealMessage,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _sendRealMessage() {
    final txt = _chatInputCtrl.text.trim();
    if (txt.isEmpty) return;
    _chatInputCtrl.clear();

    final senderName = (widget.user['nickname'] ?? 'Streamer').toString();
    final msgObj = HellLiveChatMessage(
      id: 'host_${DateTime.now().microsecondsSinceEpoch}',
      platform: 'twitch',
      sender: senderName,
      text: txt,
      badge: 'HOST',
      timestamp: DateTime.now(),
    );

    if (HellChatTtsController.activeInstance != null) {
      HellChatTtsController.activeInstance!.ingestIncomingMessage(msgObj);
    } else if (_chatTtsEnabled && !_panicMuted) {
      HellChatTtsController.speakGlobal(txt);
    }

    try {
      widget.socket?.emit('pin_chat_message', {
        'room': _activeRoomName(),
        'user': senderName,
        'message': txt,
      });
    } catch (_) {}
    setState(() {});
  }

  Widget _buildAlertasWindow() {
    final visibleAlerts = _realSessionAlerts.where((a) => _alertFilterTypes[a['type']] == true).toList();

    return _buildWindowShell(
      windowId: 'alertas',
      title: 'ALERTAS',
      icon: Icons.notifications_active_rounded,
      accent: const Color(0xFFA855F7),
      badge: '${visibleAlerts.length} REAIS',
      onExpandPage: widget.buildOfficialAutomationsScreen != null
          ? () => _openExpandedWindow('Estúdio de Alertas & Automações', widget.buildOfficialAutomationsScreen!())
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _alertFilterChip('gift', 'Presentes', Colors.amberAccent),
                _alertFilterChip('follow', 'Seguidores', const Color(0xFF38BDF8)),
                _alertFilterChip('sub', 'Subs', Colors.purpleAccent),
                _alertFilterChip('donation', 'Doações', Colors.greenAccent),
                if (visibleAlerts.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFA855F7),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    ),
                    onPressed: () => _replayRealAlert(visibleAlerts.first),
                    icon: const Icon(Icons.replay_rounded, size: 14),
                    label: const Text('Repetir Último', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (visibleAlerts.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFF04091A), borderRadius: BorderRadius.circular(12)),
              child: const Text(
                'Nenhum alerta real recebido ainda com os filtros ativos.\nAssim que entrarem presentes, seguidores ou subscrições, aparecerão aqui com botão de Repetir.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: Colors.white54),
              ),
            )
          else
            ...visibleAlerts.take(10).map((a) {
              final plat = (a['platform'] ?? 'tiktok').toString();
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFF04091A),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFA855F7).withOpacity(0.45)),
                ),
                child: Row(
                  children: [
                    PlatformBrandLogo(platform: plat, size: 15),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${a['user']} · ${a['time']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, color: Colors.amberAccent)),
                          Text(a['detail'].toString(), style: const TextStyle(fontSize: 11, color: Colors.white)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Repetir Alerta (Som + Voz Gravada/TTS)',
                      icon: const Icon(Icons.replay_circle_filled_rounded, color: Color(0xFF38BDF8), size: 22),
                      onPressed: () => _replayRealAlert(a),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _alertFilterChip(String key, String label, Color color) {
    final active = _alertFilterTypes[key] == true;
    return Padding(
      padding: const EdgeInsets.only(right: 5),
      child: FilterChip(
        label: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: active ? Colors.black : Colors.white70)),
        selected: active,
        selectedColor: color,
        backgroundColor: const Color(0xFF04091A),
        onSelected: (v) => setState(() => _alertFilterTypes[key] = v),
      ),
    );
  }
  Widget _buildLiveAnalyticsWindow() {
    final currentRate = _chatActivitySpots.isNotEmpty ? _chatActivitySpots.last.y.toInt() : 0;
    final isSpeaking = HellChatTtsController.activeInstance?.isSpeaking ?? false;
    final totalMsgs = _platformMsgCounters.values.fold(0, (a, b) => a + b);

    return _buildWindowShell(
      windowId: 'live_analytics',
      title: 'GRÁFICOS & PULSO EM TEMPO REAL',
      icon: Icons.show_chart_rounded,
      accent: const Color(0xFF22D3EE),
      badge: '$currentRate MSG/S',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 110,
            child: LineChart(
              LineChartData(
                minY: 0,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(color: Colors.white10, strokeWidth: 1),
                ),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: _chatActivitySpots,
                    isCurved: true,
                    color: const Color(0xFF22D3EE),
                    barWidth: 3,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(show: true, color: const Color(0xFF22D3EE).withOpacity(0.18)),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 280),
            ),
          ),
          const SizedBox(height: 10),
          ...['twitch', 'tiktok', 'youtube', 'kick'].map((plat) {
            final count = _platformMsgCounters[plat] ?? 0;
            final ratio = totalMsgs == 0 ? 0.0 : (count / totalMsgs).clamp(0.0, 1.0);
            final accent = _platColor(plat);
            return Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  PlatformBrandLogo(platform: plat, size: 13),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 54,
                    child: Text(plat.toUpperCase(), style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800)),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: ratio),
                        duration: const Duration(milliseconds: 350),
                        builder: (_, val, __) => LinearProgressIndicator(
                          value: val,
                          minHeight: 7,
                          backgroundColor: Colors.white10,
                          valueColor: AlwaysStoppedAnimation(accent),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('$count', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: accent)),
                ],
              ),
            );
          }),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                isSpeaking ? Icons.graphic_eq_rounded : Icons.hearing_rounded,
                size: 16,
                color: isSpeaking ? Colors.greenAccent : Colors.white54,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isSpeaking ? 'Motor Neural TTS ativo (Auto-Ducking ligado)' : 'Motor de Voz em escuta ativa',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isSpeaking ? Colors.greenAccent : Colors.white70),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMusicaDuckingWindow() {
    return _buildWindowShell(
      windowId: 'musica_ducking',
      title: 'MÚSICA & AUTO-DUCKING',
      icon: Icons.music_note_rounded,
      accent: const Color(0xFF10B981),
      badge: _isDuckedNow ? 'AUTO-DUCKING' : (_autoDuckingEnabled ? 'DUCK ON' : 'MANUAL'),
      onExpandPage: widget.buildOfficialMusicScreen != null
          ? () => _openExpandedWindow('Estúdio de Música & Rádios', widget.buildOfficialMusicScreen!())
          : null,
      child: ValueListenableBuilder<bool>(
        valueListenable: MusicDeckController.isPlayingNotifier,
        builder: (_, isPlaying, __) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ValueListenableBuilder<String>(
                valueListenable: MusicDeckController.currentTitleNotifier,
                builder: (_, title, __) => Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(icon: const Icon(Icons.skip_previous_rounded, color: Color(0xFF38BDF8)), onPressed: () => MusicDeckController.previousTrack()),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
                    onPressed: () {
                      if (_panicMuted) return;
                      MusicDeckController.togglePlayPause();
                    },
                    icon: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    label: Text(isPlaying ? 'Pausar' : 'Tocar'),
                  ),
                  IconButton(icon: const Icon(Icons.skip_next_rounded, color: Color(0xFF38BDF8)), onPressed: () => MusicDeckController.nextTrack()),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.volume_up_rounded, size: 16),
                  Expanded(
                    child: Slider(
                      value: _musicBaseVolume,
                      activeColor: const Color(0xFF10B981),
                      onChanged: (v) async {
                        setState(() => _musicBaseVolume = v);
                        if (!_isDuckedNow) {
                          await MusicDeckController.sharedPlayer?.setVolume(v);
                        }
                      },
                    ),
                  ),
                  Text('${(_musicBaseVolume * 100).round()}%', style: const TextStyle(fontSize: 11)),
                ],
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                activeColor: const Color(0xFF10B981),
                title: const Text('Auto-Ducking Automático', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                subtitle: const Text('Baixa automaticamente a música para 20% sempre que entra voz TTS ou alerta.', style: TextStyle(fontSize: 10)),
                value: _autoDuckingEnabled,
                onChanged: (v) => setState(() => _autoDuckingEnabled = v),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPedidosMusicaWindow() {
    final realRequests = HellChatTtsController.activeInstance?.musicRequests ?? <String>[];
    return _buildWindowShell(
      windowId: 'pedidos_musica',
      title: 'PEDIDOS DE MÚSICA (!PEDIR)',
      icon: Icons.queue_music_rounded,
      accent: const Color(0xFFF59E0B),
      badge: '${realRequests.length} REAIS',
      child: realRequests.isEmpty
          ? const Text('Nenhum pedido na fila. Quando alguém escrever "!pedir nome da música" no chat, aparecerá aqui.', style: TextStyle(fontSize: 11.5, color: Colors.white60))
          : Column(
              children: realRequests.map((req) {
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.music_video_rounded, color: Color(0xFFF59E0B), size: 18),
                  title: Text(req, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  trailing: IconButton(
                    icon: const Icon(Icons.check_circle_outline, color: Colors.greenAccent, size: 19),
                    onPressed: () => setState(() => realRequests.remove(req)),
                  ),
                );
              }).toList(),
            ),
    );
  }
  Widget _buildCenasEVotacaoRealWindow() {
    final totalVotes = (_pollVotes1 + _pollVotes2) == 0 ? 1 : (_pollVotes1 + _pollVotes2);
    final pct1 = _pollVotes1 / totalVotes;
    final pct2 = _pollVotes2 / totalVotes;

    return _buildWindowShell(
      windowId: 'cenas_overlay',
      title: 'CENAS OBS & VOTAÇÃO REAL NO CHAT',
      icon: Icons.layers_rounded,
      accent: const Color(0xFF6366F1),
      badge: _pollActive ? 'VOTAÇÃO ATIVA' : 'OVERLAY SYNC',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _sceneBtn('Live', 'live', Colors.greenAccent),
              _sceneBtn('A Começar', 'starting', const Color(0xFF38BDF8)),
              _sceneBtn('Pausa / BRB', 'brb', Colors.amberAccent),
              _sceneBtn('Câmara', 'cam_frame', Colors.purpleAccent),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                onPressed: () {
                  try {
                    widget.socket?.emit('remote_command', {'room': _activeRoomName(), 'command': 'wheel'});
                  } catch (_) {}
                },
                icon: const Icon(Icons.casino_rounded, size: 15),
                label: const Text('Girar Roleta OBS', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
          const Divider(height: 18, color: Colors.white12),
          TextField(controller: _pollQuestionCtrl, style: const TextStyle(fontSize: 12), decoration: const InputDecoration(labelText: 'Pergunta da Votação Ao Vivo', isDense: true)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: TextField(controller: _pollOpt1Ctrl, style: const TextStyle(fontSize: 11.5), decoration: const InputDecoration(labelText: 'Comando 1', isDense: true))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _pollOpt2Ctrl, style: const TextStyle(fontSize: 11.5), decoration: const InputDecoration(labelText: 'Comando 2', isDense: true))),
            ],
          ),
          const SizedBox(height: 8),
          if (_pollActive) ...[
            Text('${_pollOpt1Ctrl.text}: $_pollVotes1 votos', style: const TextStyle(fontSize: 10.5, color: Color(0xFF38BDF8))),
            LinearProgressIndicator(value: pct1, backgroundColor: Colors.white12, color: const Color(0xFF38BDF8)),
            const SizedBox(height: 4),
            Text('${_pollOpt2Ctrl.text}: $_pollVotes2 votos', style: const TextStyle(fontSize: 10.5, color: Colors.amberAccent)),
            LinearProgressIndicator(value: pct2, backgroundColor: Colors.white12, color: Colors.amberAccent),
            const SizedBox(height: 6),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _pollActive ? Colors.redAccent : const Color(0xFF1E78FF)),
              onPressed: () {
                setState(() {
                  _pollActive = !_pollActive;
                  _pollVotes1 = 0;
                  _pollVotes2 = 0;
                });
                try {
                  widget.socket?.emit('update_poll', {
                    'room': _activeRoomName(),
                    'poll': {
                      'active': _pollActive,
                      'question': _pollQuestionCtrl.text.trim(),
                      'opt1Label': _pollOpt1Ctrl.text.trim(),
                      'opt2Label': _pollOpt2Ctrl.text.trim(),
                      'opt1Key': _pollOpt1Ctrl.text.trim(),
                      'opt2Key': _pollOpt2Ctrl.text.trim(),
                    },
                  });
                } catch (_) {}
              },
              child: Text(_pollActive ? 'Encerrar Votação no Overlay' : 'Lançar Votação Real no Chat & OBS', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sceneBtn(String label, String sceneId, Color color) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(side: BorderSide(color: color.withOpacity(0.7)), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
      onPressed: () {
        try {
          widget.socket?.emit('remote_command', {'room': _activeRoomName(), 'command': 'scene', 'payload': sceneId});
        } catch (_) {}
      },
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
    );
  }

  Widget _buildSoundboardWindow() {
    final sounds = DefaultMediaLibrary.builtInSounds.take(6).toList();
    return _buildWindowShell(
      windowId: 'soundboard',
      title: 'SOUNDBOARD',
      icon: Icons.graphic_eq_rounded,
      accent: const Color(0xFFEC4899),
      badge: 'INSTANTÂNEO',
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: sounds.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, mainAxisExtent: 44),
        itemBuilder: (_, i) {
          final s = sounds[i];
          return ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E1B4B), padding: const EdgeInsets.symmetric(horizontal: 6)),
            onPressed: () async {
              if (_panicMuted) return;
              await _sfxPlayer.stop();
              await _sfxPlayer.play(UrlSource(s['url']!));
            },
            child: Text(s['name']!, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
          );
        },
      ),
    );
  }

  Widget _buildNotasWindow() {
    return _buildWindowShell(
      windowId: 'notas',
      title: 'NOTAS & GUIÃO',
      icon: Icons.sticky_note_2_rounded,
      accent: const Color(0xFF94A3B8),
      child: TextField(
        controller: _notesCtrl,
        maxLines: 4,
        onChanged: (_) => _savePreferences(),
        style: const TextStyle(fontSize: 12),
        decoration: InputDecoration(
          hintText: 'Notas rápidas da tua transmissão...',
          filled: true,
          fillColor: const Color(0xFF04091A),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

   Widget _buildExternalModulesWidgets(String id) {
    if (id == 'stream_deck') {
      final quickButtons = [
        {'label': 'Cena Live', 'cmd': 'scene', 'payload': 'live', 'color': Colors.greenAccent},
        {'label': 'Pausa BRB', 'cmd': 'scene', 'payload': 'brb', 'color': Colors.amberAccent},
        {'label': 'Girar Roleta', 'cmd': 'wheel', 'payload': '', 'color': const Color(0xFF38BDF8)},
        {'label': 'Limpar Fila TTS', 'cmd': 'tts_stop', 'payload': '', 'color': Colors.redAccent},
      ];
      return _buildWindowShell(
        windowId: id,
        title: 'STREAM DECK HELL',
        icon: Icons.grid_view_rounded,
        accent: const Color(0xFF38BDF8),
        badge: 'ATALHOS',
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: quickButtons.map((b) {
            final c = b['color'] as Color;
            return ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF04091A),
                side: BorderSide(color: c.withOpacity(0.75)),
              ),
              onPressed: () async {
                final cmd = b['cmd'].toString();
                if (cmd == 'tts_stop') {
                  await HellChatTtsController.activeInstance?.stopAndClearQueue();
                } else {
                  try {
                    widget.socket?.emit('remote_command', {
                      'room': _activeRoomName(),
                      'command': cmd,
                      'payload': b['payload'],
                    });
                  } catch (_) {}
                }
              },
              child: Text(b['label'].toString(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: c)),
            );
          }).toList(),
        ),
      );
    }

    if (id == 'fabrica_conteudos') {
      return _buildWindowShell(
        windowId: id,
        title: 'FÁBRICA DE CONTEÚDOS',
        icon: Icons.movie_creation_rounded,
        accent: const Color(0xFFF43F5E),
        badge: 'CLIPES 9:16',
        onExpandPage: () => _openExpandedWindow('Fábrica de Conteúdos', const ContentFactoryScreen()),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF43F5E)),
                onPressed: () {
                  LocalObsServer.pushAlert('MARCADOR DE CLIPE', 'Momento épico guardado na timeline!', '');
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('🎬 Marcador de Clipe registado na sessão!')),
                  );
                },
                icon: const Icon(Icons.cut_rounded, size: 16),
                label: const Text('Marcar Clipe Agora', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900)),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => _openExpandedWindow('Fábrica de Conteúdos', const ContentFactoryScreen()),
              child: const Text('Abrir Estúdio', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
      );
    }

    if (id == 'gestao_ia') {
      return _buildWindowShell(
        windowId: id,
        title: 'GESTÃO IA & COPILOTO',
        icon: Icons.auto_awesome_rounded,
        accent: const Color(0xFFC084FC),
        badge: 'IA ATIVA',
        onExpandPage: () => _openExpandedWindow('Gestão IA', AiManagerScreen(activePlatforms: widget.activePlatforms, chatFeed: widget.chatFeed)),
        child: Row(
          children: [
            const Expanded(
              child: Text('Resumo automático do chat, ideias de títulos e análise de retenção em tempo real.', style: TextStyle(fontSize: 11.5, color: Colors.white70)),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7E22CE)),
              onPressed: () => _openExpandedWindow('Gestão IA', AiManagerScreen(activePlatforms: widget.activePlatforms, chatFeed: widget.chatFeed)),
              child: const Text('Abrir IA', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      );
    }

    return _buildWindowShell(
      windowId: id,
      title: 'COMUNIDADE & MARKETPLACE',
      icon: Icons.storefront_rounded,
      accent: const Color(0xFF34D399),
      badge: 'EXTRAS',
      child: Row(
        children: [
          const Expanded(
            child: Text('Packs de overlays, vozes e recursos da comunidade HELL CREATOR.', style: TextStyle(fontSize: 11.5, color: Colors.white70)),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _openAddRemoveWindowsDialog,
            child: const Text('Gerir', style: TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _buildWindowShell({
    required String windowId,
    required String title,
    required IconData icon,
    required Color accent,
    required Widget child,
    String? badge,
    VoidCallback? onExpandPage,
  }) {
    final cardContent = Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF12255B), Color(0xFF091330), Color(0xFF04091A)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withOpacity(0.55), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Pega para arrastar livremente para qualquer posição no ecrã
              Draggable<String>(
                data: windowId,
                feedback: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B1636),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.amberAccent, width: 2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, color: accent, size: 18),
                        const SizedBox(width: 8),
                        Text('Mover: $title', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
                childWhenDragging: Icon(Icons.open_with_rounded, color: Colors.amberAccent, size: 18),
                child: Tooltip(
                  message: 'Arrasta para mudar a ordem desta janela',
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(Icons.drag_indicator_rounded, color: Colors.white54, size: 19),
                  ),
                ),
              ),
              Icon(icon, color: accent, size: 18),
              const SizedBox(width: 7),
              Expanded(
                child: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Colors.white), overflow: TextOverflow.ellipsis),
              ),
              if (badge != null)
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(color: accent.withOpacity(0.18), borderRadius: BorderRadius.circular(999)),
                  child: Text(badge, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: accent)),
                ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: 'Expandir janela completa aqui',
                icon: const Icon(Icons.open_in_full_rounded, size: 16, color: Color(0xFF38BDF8)),
                onPressed: onExpandPage ?? () => _openExpandedWindow(title, SingleChildScrollView(padding: const EdgeInsets.all(16), child: child)),
              ),
              const SizedBox(width: 6),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: 'Remover janela',
                icon: const Icon(Icons.close_rounded, size: 17, color: Colors.redAccent),
                onPressed: () {
                  setState(() => _activeWindows.remove(windowId));
                  _savePreferences();
                },
              ),
            ],
          ),
          const Divider(height: 12, color: Colors.white12),
          child,
        ],
      ),
    );

    return DragTarget<String>(
      onWillAcceptWithDetails: (details) => details.data != windowId,
      onAcceptWithDetails: (details) {
        final draggedId = details.data;
        final fromIdx = _activeWindows.indexOf(draggedId);
        final toIdx = _activeWindows.indexOf(windowId);
        if (fromIdx != -1 && toIdx != -1) {
          setState(() {
            final item = _activeWindows.removeAt(fromIdx);
            _activeWindows.insert(toIdx, item);
          });
          _savePreferences();
        }
      },
      builder: (context, candidateData, rejectedData) {
        final isHovered = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: isHovered
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.amberAccent, width: 2.2),
                )
              : null,
          child: cardContent,
        );
      },
    );
  }

  void _openAddRemoveWindowsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: const Color(0xFF0B1636),
          title: const Text('Personalizar Janelas do Centro de Comando', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 15, fontWeight: FontWeight.w900)),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _windowCatalog.entries.map((entry) {
                  final id = entry.key;
                  final meta = entry.value;
                  final isAdded = _activeWindows.contains(id);

                  return SwitchListTile(
                    dense: true,
                    activeColor: const Color(0xFF38BDF8),
                    secondary: Icon(meta['icon'] as IconData, color: meta['accent'] as Color, size: 20),
                    title: Text(meta['title'].toString(), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                    value: isAdded,
                    onChanged: (v) {
                      setState(() {
                        if (v && !_activeWindows.contains(id)) {
                          _activeWindows.add(id);
                        } else if (!v) {
                          _activeWindows.remove(id);
                        }
                      });
                      setModal(() {});
                      _savePreferences();
                    },
                  );
                }).toList(),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Concluir')),
          ],
        ),
      ),
    );
  }

  Widget _buildWindowById(String id) {
    switch (id) {
      case 'chat_geral':
        return _buildChatGeralWindow();
      case 'alertas':
        return _buildAlertasWindow();
      case 'live_analytics':
        return _buildLiveAnalyticsWindow();
      case 'musica_ducking':
        return _buildMusicaDuckingWindow();
      case 'pedidos_musica':
        return _buildPedidosMusicaWindow();
      case 'cenas_overlay':
        return _buildCenasEVotacaoRealWindow();
      case 'soundboard':
        return _buildSoundboardWindow();
      case 'notas':
        return _buildNotasWindow();
      case 'stream_deck':
      case 'fabrica_conteudos':
      case 'gestao_ia':
      case 'comunidade_market':
        return _buildExternalModulesWidgets(id);
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildFixedTopCommandBar(),
        Expanded(
          child: _expandedInlineWidget != null
              ? Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      color: const Color(0xFF0B1636),
                      child: Row(
                        children: [
                          const Icon(Icons.fullscreen_rounded, color: Color(0xFF38BDF8), size: 18),
                          const SizedBox(width: 8),
                          Expanded(child: Text(_expandedInlineTitle ?? '', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF38BDF8)))),
                          IconButton(icon: const Icon(Icons.close_rounded, color: Colors.amberAccent), onPressed: _closeExpandedWindow),
                        ],
                      ),
                    ),
                    Expanded(child: _expandedInlineWidget!),
                  ],
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    if (_activeWindows.isEmpty) {
                      return Center(
                        child: ElevatedButton.icon(
                          onPressed: _openAddRemoveWindowsDialog,
                          icon: const Icon(Icons.add_circle_outline),
                          label: const Text('Adicionar Janelas ao Centro de Comando'),
                        ),
                      );
                    }

                    final int colCount = constraints.maxWidth >= 1150
                        ? 3
                        : (constraints.maxWidth >= 680 ? 2 : 1);

                    if (colCount == 1) {
                      return ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: _activeWindows.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, idx) => _buildWindowById(_activeWindows[idx]),
                      );
                    }

                    final List<List<Widget>> columns = List<List<Widget>>.generate(colCount, (_) => <Widget>[]);
                    for (int i = 0; i < _activeWindows.length; i++) {
                      columns[i % colCount].add(
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _buildWindowById(_activeWindows[i]),
                        ),
                      );
                    }

                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1680),
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (int c = 0; c < colCount; c++) ...[
                                  if (c > 0) const SizedBox(width: 14),
                                  Expanded(child: Column(children: columns[c])),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}


class ContentFactoryScreen extends StatefulWidget {
  const ContentFactoryScreen({super.key});

  @override
  State<ContentFactoryScreen> createState() => _ContentFactoryScreenState();
}

class _ContentFactoryScreenState extends State<ContentFactoryScreen> {
  String _selectedAspect = '9:16';
  String _selectedFilter = 'HDR Cyber';
  double _playheadPos = 0.35;
  double _trimStart = 0.10;
  double _trimEnd = 0.90;
  bool _autoCaptions = true;
  Timer? _expiryTicker;
  final TextEditingController _overlayTextCtrl = TextEditingController(text: 'CLUTCH ÉPICO AO VIVO! 🔥');

  final List<Map<String, dynamic>> _capturedClips = <Map<String, dynamic>>[
    {'id': 'c1', 'title': 'Clipe Auto #1 · Pico de Chat', 'duration': '00:28', 'expiresAt': DateTime.now().add(const Duration(hours: 23, minutes: 42)), 'savedForever': false},
    {'id': 'c2', 'title': 'Clipe Manual #2 · Vitória Final', 'duration': '00:45', 'expiresAt': DateTime.now().add(const Duration(hours: 18, minutes: 15)), 'savedForever': false},
  ];

  @override
  void initState() {
    super.initState();
    _purgeExpiredClips();
    _expiryTicker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _purgeExpiredClips());
    });
  }

  void _purgeExpiredClips() {
    final now = DateTime.now();
    _capturedClips.removeWhere((c) => c['savedForever'] != true && (c['expiresAt'] as DateTime).isBefore(now));
  }

  String _remaining24hLabel(Map<String, dynamic> clip) {
    if (clip['savedForever'] == true) return 'Guardado na Galeria ✓';
    final diff = (clip['expiresAt'] as DateTime).difference(DateTime.now());
    if (diff.isNegative) return 'Expirado';
    return 'Expira em ${diff.inHours}h ${(diff.inMinutes % 60)}m';
  }

  @override
  void dispose() {
    _expiryTicker?.cancel();
    _overlayTextCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _neonBox(),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('🎬 ESTÚDIO DE EDIÇÃO · CAPCUT PRO', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF38BDF8))),
                  Chip(label: Text('Proporção $_selectedAspect', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900)), backgroundColor: const Color(0xFF1E78FF)),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF0F296E), Color(0xFF04091A), Color(0xFF4C1D95)]),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF38BDF8), width: 1.5),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.play_circle_filled_rounded, size: 44, color: Colors.white),
                    const SizedBox(height: 6),
                    Text(_overlayTextCtrl.text, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.amberAccent)),
                    if (_autoCaptions) const Text('[Legendas IA PT-PT Ativas]', style: TextStyle(fontSize: 10.5, color: Color(0xFF7DD3FC))),
                  ],
                ),
              ),
              Slider(value: _playheadPos, activeColor: Colors.white, onChanged: (v) => setState(() => _playheadPos = v)),
              RangeSlider(
                values: RangeValues(_trimStart, _trimEnd),
                activeColor: const Color(0xFFF43F5E),
                onChanged: (r) => setState(() {
                  _trimStart = r.start;
                  _trimEnd = r.end;
                }),
              ),
              Wrap(
                spacing: 6,
                children: <String>['9:16', '16:9', '1:1']
                    .map((ratio) => ChoiceChip(
                          label: Text(ratio),
                          selected: _selectedAspect == ratio,
                          onSelected: (_) => setState(() => _selectedAspect = ratio),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _overlayTextCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Texto / Título no Vídeo', isDense: true, border: OutlineInputBorder()),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Legendas Automáticas IA', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                value: _autoCaptions,
                onChanged: (v) => setState(() => _autoCaptions = v),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E78FF)),
                onPressed: () {
                  setState(() {
                    _capturedClips.insert(0, {
                      'id': 'c_${DateTime.now().millisecondsSinceEpoch}',
                      'title': 'Clipe Novo · ${_overlayTextCtrl.text}',
                      'duration': '00:30',
                      'expiresAt': DateTime.now().add(const Duration(hours: 24)),
                      'savedForever': false,
                    });
                  });
                },
                icon: const Icon(Icons.fiber_manual_record, color: Colors.redAccent, size: 16),
                label: const Text('Capturar Momento (Expira 24h)'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        HellCockpitWindow(
          title: 'CLIPES CAPTADOS (EXPIRAÇÃO 24H)',
          icon: Icons.auto_delete_outlined,
          accent: const Color(0xFFF43F5E),
          child: Column(
            children: _capturedClips.map((clip) {
              final saved = clip['savedForever'] == true;
              return ListTile(
                dense: true,
                title: Text(clip['title'].toString()),
                subtitle: Text('${clip['duration']} · ${_remaining24hLabel(clip)}'),
                trailing: TextButton(
                  onPressed: () => setState(() => clip['savedForever'] = true),
                  child: Text(saved ? 'Guardado ✓' : 'Manter'),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class SmartBrainScreen extends StatefulWidget {
  const SmartBrainScreen({super.key});

  @override
  State<SmartBrainScreen> createState() => _SmartBrainScreenState();
}

class _SmartBrainScreenState extends State<SmartBrainScreen> {
  final TextEditingController _promptCtrl = TextEditingController();
  final List<Map<String, String>> _insights = <Map<String, String>>[
    {'tag': 'MELHOR HORÁRIO DETETADO', 'msg': 'Entre as 21h15 e as 23h45 a tua retenção sobe +41% em Portugal e Brasil.'},
    {'tag': 'AÇÃO RECOMENDADA AGORA', 'msg': 'Lança uma votação rápida (1a / 1b / 1c) nos primeiros 8 minutos para duplicar os comentários.'},
  ];

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        HellCockpitWindow(
          title: 'GESTÃO IA EM TEMPO REAL · ESTRATÉGIA & RESULTADOS',
          icon: Icons.psychology_rounded,
          accent: const Color(0xFF8B5CF6),
          badge: 'ANÁLISE ATIVA',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ..._insights.map((item) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFF04091A), borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item['tag'] ?? '', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                        Text(item['msg'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.white)),
                      ],
                    ),
                  )),
              Row(
                children: [
                  Expanded(child: TextField(controller: _promptCtrl, decoration: const InputDecoration(hintText: 'Pedir estratégia IA...', isDense: true))),
                  IconButton(
                    icon: const Icon(Icons.send_rounded, color: Color(0xFF38BDF8)),
                    onPressed: () {
                      final q = _promptCtrl.text.trim();
                      if (q.isEmpty) return;
                      setState(() {
                        _insights.insert(0, {'tag': 'ESTRATÉGIA IA', 'msg': 'Para "$q": usa meta visível + votação 1a/1b/1c + clipes 9:16.'});
                        _promptCtrl.clear();
                      });
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class GrowthAnalyticsScreen extends StatelessWidget {
  const GrowthAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _neonBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('📈 Evolução de Audiência', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF38BDF8))),
          const SizedBox(height: 16),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    isCurved: true,
                    color: const Color(0xFF38BDF8),
                    barWidth: 3.5,
                    spots: const <FlSpot>[FlSpot(1, 120), FlSpot(2, 240), FlSpot(3, 420), FlSpot(4, 645)],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CreatorBusinessScreen extends StatefulWidget {
  final bool isOwner;
  const CreatorBusinessScreen({super.key, this.isOwner = false});

  @override
  State<CreatorBusinessScreen> createState() => _CreatorBusinessScreenState();
}

class _CreatorBusinessScreenState extends State<CreatorBusinessScreen> {
  final List<Map<String, dynamic>> _transactions = <Map<String, dynamic>>[
    {'desc': 'Presentes & Apoios Diretos', 'amount': 145.50, 'type': 'Receita'},
    {'desc': 'Parceria Patrocinador Gaming', 'amount': 250.00, 'type': 'Receita'},
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _neonBox(),
      child: ListView(
        children: [
          const Text('💰 Finanças do Criador', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF38BDF8))),
          ..._transactions.map((t) => ListTile(
                dense: true,
                title: Text(t['desc']),
                trailing: Text('+${(t['amount'] as num).toStringAsFixed(2)} €', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
              )),
        ],
      ),
    );
  }
}

class HellInfoHubScreen extends StatefulWidget {
  const HellInfoHubScreen({super.key});

  @override
  State<HellInfoHubScreen> createState() => _HellInfoHubScreenState();
}

class _HellInfoHubScreenState extends State<HellInfoHubScreen> {
  final TextEditingController _botNameCtrl = TextEditingController();
  final TextEditingController _wakePhraseCtrl = TextEditingController();
  final TextEditingController _chatCtrl = TextEditingController();
  final List<Map<String, String>> _aiConversation = <Map<String, String>>[
    {'role': 'ai', 'text': 'Olá! Sou o teu Amigo HELL IA. Personaliza o meu nome, skin e cor de robô (com o H no peito esquerdo), ativa o botão flutuante ou chama-me por voz!'},
  ];

  @override
  void initState() {
    super.initState();
    _botNameCtrl.text = HellVirtualFriendController.botName.value;
    _wakePhraseCtrl.text = HellVirtualFriendController.wakePhrase.value;
  }

  @override
  void dispose() {
    _botNameCtrl.dispose();
    _wakePhraseCtrl.dispose();
    _chatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final skins = <Map<String, String>>[
      {'id': 'cyber_guardian', 'name': 'Cyber Guardian'},
      {'id': 'aero_orb', 'name': 'Aero Orb'},
      {'id': 'mecha_titan', 'name': 'Mecha Titan'},
      {'id': 'classic_bot', 'name': 'Bot Clássico'},
    ];
    final colors = <Color>[const Color(0xFF38BDF8), const Color(0xFF10B981), const Color(0xFFA855F7), const Color(0xFFF59E0B), const Color(0xFFF43F5E)];

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            indicatorColor: Color(0xFF38BDF8),
            labelColor: Color(0xFF38BDF8),
            tabs: [Tab(text: '🤖 Amigo HELL IA'), Tab(text: '🎨 Skin & Voz IA'), Tab(text: '📄 Documentos Oficiais')],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: _neonBox(),
                      child: Column(
                        children: [
                          HellFriendRobotAvatar(
                            skinId: HellVirtualFriendController.skinId.value,
                            primaryColor: HellVirtualFriendController.primaryColor.value,
                            eyeColor: HellVirtualFriendController.eyeColor.value,
                            size: 84,
                          ),
                          const SizedBox(height: 8),
                          Text(HellVirtualFriendController.botName.value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF38BDF8))),
                          const SizedBox(height: 8),
                          ..._aiConversation.map((m) => ListTile(dense: true, title: Text(m['text'] ?? '', style: const TextStyle(fontSize: 12.5)))),
                          Row(
                            children: [
                              Expanded(child: TextField(controller: _chatCtrl, decoration: const InputDecoration(hintText: 'Pede piada, rádio, tempo ou alarme...', isDense: true))),
                              IconButton(
                                icon: const Icon(Icons.send_rounded, color: Color(0xFF38BDF8)),
                                onPressed: () async {
                                  final q = _chatCtrl.text.trim();
                                  if (q.isEmpty) return;
                                  _chatCtrl.clear();
                                  final ans = await HellVirtualFriendController.processPrompt(q);
                                  setState(() {
                                    _aiConversation.add({'role': 'user', 'text': q});
                                    _aiConversation.add({'role': 'ai', 'text': ans});
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _neonBox(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _botNameCtrl,
                            decoration: const InputDecoration(labelText: 'Nome do Amigo IA', isDense: true),
                            onChanged: (v) async {
                              HellVirtualFriendController.botName.value = v.trim().isEmpty ? 'Amigo HELL IA' : v.trim();
                              await HellVirtualFriendController.savePrefs();
                              setState(() {});
                            },
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _wakePhraseCtrl,
                            decoration: const InputDecoration(labelText: 'Frase de Ativação por Voz', isDense: true),
                            onChanged: (v) async {
                              HellVirtualFriendController.wakePhrase.value = v.trim().isEmpty ? 'Olá Amigo HELL' : v.trim();
                              await HellVirtualFriendController.savePrefs();
                              setState(() {});
                            },
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            children: skins
                                .map((s) => ChoiceChip(
                                      label: Text(s['name']!),
                                      selected: HellVirtualFriendController.skinId.value == s['id'],
                                      onSelected: (_) async {
                                        HellVirtualFriendController.skinId.value = s['id']!;
                                        await HellVirtualFriendController.savePrefs();
                                        setState(() {});
                                      },
                                    ))
                                .toList(),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            children: colors
                                .map((c) => GestureDetector(
                                      onTap: () async {
                                        HellVirtualFriendController.primaryColor.value = c;
                                        HellVirtualFriendController.eyeColor.value = c;
                                        await HellVirtualFriendController.savePrefs();
                                        setState(() {});
                                      },
                                      child: CircleAvatar(radius: 14, backgroundColor: c),
                                    ))
                                .toList(),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Botão Flutuante num canto da tela'),
                            value: HellVirtualFriendController.floatingBubbleEnabled.value,
                            onChanged: (v) async {
                              HellVirtualFriendController.floatingBubbleEnabled.value = v;
                              await HellVirtualFriendController.savePrefs();
                              setState(() {});
                            },
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Ativação por Voz (Frase / Nome)'),
                            value: HellVirtualFriendController.voiceWakeEnabled.value,
                            onChanged: (v) async {
                              HellVirtualFriendController.voiceWakeEnabled.value = v;
                              await HellVirtualFriendController.savePrefs();
                              setState(() {});
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _neonBox(),
                      child: const Text(
                        'HELL CREATOR OS — DOCUMENTO OFICIAL & TERMOS\n\n'
                        'O sistema operativo HELL CREATOR OS (apresentado na app como HELL CREATOR) garante acesso gratuito às ferramentas base de transmissão. Assinantes VIP têm acesso ao estúdio comercial (com retenção de 30% pela plataforma nas vendas digitais) e loja pessoal de merchandising.',
                        style: TextStyle(fontSize: 12.5, color: Colors.white70, height: 1.5),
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

