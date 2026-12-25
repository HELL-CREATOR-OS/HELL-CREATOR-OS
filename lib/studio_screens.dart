import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'chat_tts_live_engine.dart';
import 'dart:async';
import 'dart:math';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  void _showBroadcasterLinkDialog() {
    final baseUrl = 'http://${LocalObsServer.localIp}:${LocalObsServer.port}/overlay';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A1224),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFF38BDF8))),
        title: const Text('Ligar Software de Transmissão', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Cola este link como Fonte de Navegador (Browser Source) transparente no OBS Studio, Streamlabs, TikTok LIVE Studio, Prism Live ou qualquer outro programa:',
              style: TextStyle(fontSize: 12, color: Colors.white70, height: 1.35),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFF050811), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white12)),
              child: SelectableText(baseUrl, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.greenAccent)),
            ),
            const SizedBox(height: 8),
            const Text(
              '💡 Dica: Se usares outro programa diferente do OBS/Streamlabs/TikTok Studio, adiciona ?app=NomeDoPrograma no fim do link para aparecer o nome dele aqui no topo.',
              style: TextStyle(fontSize: 10.5, color: Colors.white54),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: baseUrl));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ Link universal copiado: $baseUrl')));
            },
            icon: const Icon(Icons.copy_rounded, size: 15),
            label: const Text('Copiar Link'),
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

    final bool broadcasterOnline = LocalObsServer.isBroadcasterConnected;
    final String broadcasterLabel = broadcasterOnline
        ? '${LocalObsServer.detectedBroadcaster.toUpperCase()} · ${LocalObsServer.localIp}:${LocalObsServer.port}'
        : 'LIGAR SOFTWARE · ${LocalObsServer.localIp}:${LocalObsServer.port}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF070B14),
        border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.08), width: 1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E172A),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.55)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sensors_rounded, size: 13, color: Color(0xFF38BDF8)),
                    const SizedBox(width: 5),
                    Text(
                      'ESPECTADORES: $realTotalViewers',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _showBroadcasterLinkDialog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B1918),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: broadcasterOnline ? Colors.greenAccent.withOpacity(0.6) : Colors.white12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: broadcasterOnline ? Colors.greenAccent : Colors.amberAccent,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            broadcasterLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              color: broadcasterOnline ? Colors.greenAccent : Colors.white70,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (_expandedInlineWidget != null)
                IconButton(
                  tooltip: 'Voltar ao Cockpit',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.grid_view_rounded, size: 20, color: Colors.amberAccent),
                  onPressed: _closeExpandedWindow,
                ),
              IconButton(
                tooltip: 'Configurar Cockpit',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.settings_rounded, color: Color(0xFF38BDF8), size: 21),
                onPressed: _openAddRemoveWindowsDialog,
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: List.generate(platforms.length, (index) {
              final p = platforms[index];
              final id = p['id']!;
              final name = p['name']!;
              final isOn = widget.activePlatforms[id] == true;
              final accent = _platColor(id);

                           return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: index < platforms.length - 1 ? 6 : 0),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      if (widget.onTogglePlatformLive != null) {
                        widget.onTogglePlatformLive!(id, !isOn);
                      } else {
                        setState(() => widget.activePlatforms[id] = !isOn);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      decoration: BoxDecoration(
                        color: isOn ? const Color(0xFF111A2E) : const Color(0xFF0A0E1A),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: isOn ? accent.withOpacity(0.65) : Colors.white10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          PlatformBrandLogo(platform: id, size: 14),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: isOn ? Colors.white : Colors.white60),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: isOn ? Colors.greenAccent.withOpacity(0.18) : Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              isOn ? 'ON' : 'OFF',
                              style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: isOn ? Colors.greenAccent : Colors.white38),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }


  void _openAddRemoveWindowsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A1224),
        title: const Text('Opções do Centro de Comando', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 15, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              dense: true,
              activeColor: const Color(0xFF38BDF8),
              title: const Text('Leitura Automática do Chat (TTS)', style: TextStyle(fontSize: 12.5)),
              value: _chatTtsEnabled,
              onChanged: (v) {
                setState(() => _chatTtsEnabled = v);
                HellChatTtsController.activeInstance?.toggleTts(v);
                Navigator.pop(ctx);
              },
            ),
            SwitchListTile(
              dense: true,
              activeColor: const Color(0xFF10B981),
              title: const Text('Auto-Ducking da Música (20% na voz)', style: TextStyle(fontSize: 12.5)),
              value: _autoDuckingEnabled,
              onChanged: (v) {
                setState(() => _autoDuckingEnabled = v);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.sensors_rounded, color: Color(0xFF38BDF8)),
              title: const Text('Ver Link Universal OBS / Streamlabs / TikTok', style: TextStyle(fontSize: 12.5)),
              onTap: () {
                Navigator.pop(ctx);
                _showBroadcasterLinkDialog();
              },
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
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
      widget.socket?.emit('pin_chat_message', {'room': _activeRoomName(), 'user': senderName, 'message': txt});
    } catch (_) {}
    setState(() {});
  }

  Widget _cockpitBox({
    required String title,
    required IconData icon,
    required Color accent,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0C1220),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.4, color: Colors.white)),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 6),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _buildCockpitChatPanel() {
    final ttsCtrl = HellChatTtsController.activeInstance;
    final engineMsgs = ttsCtrl?.messages ?? <HellLiveChatMessage>[];
    final filteredMsgs = engineMsgs.where((m) => _chatPlatformFilter == 'all' || m.platform.toLowerCase() == _chatPlatformFilter).toList();

    return _cockpitBox(
      title: 'CHAT GERAL',
      icon: Icons.forum_rounded,
      accent: const Color(0xFF38BDF8),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(color: const Color(0xFF38BDF8).withOpacity(0.15), borderRadius: BorderRadius.circular(999)),
            child: const Text('AO VIVO', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
          ),
          if (widget.buildOfficialVoiceScreen != null) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: () => _openExpandedWindow('Chat & Voz TTS', widget.buildOfficialVoiceScreen!()),
              child: const Icon(Icons.open_in_full_rounded, size: 14, color: Colors.white54),
            ),
          ],
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            height: 24,
            child: Row(
              children: ['all', 'twitch', 'tiktok', 'youtube', 'kick'].map((f) {
                final sel = _chatPlatformFilter == f;
                final label = f == 'all' ? 'Todas' : (f == 'tiktok' ? 'TikTok' : (f == 'youtube' ? 'YouTube' : '${f[0].toUpperCase()}${f.substring(1)}'));
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: f == 'kick' ? 0 : 4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(7),
                      onTap: () => setState(() => _chatPlatformFilter = f),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: sel ? const Color(0xFF2563EB) : const Color(0xFF131B2E),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: sel ? Colors.white : Colors.white60)),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(color: const Color(0xFF070B14), borderRadius: BorderRadius.circular(10)),
              child: filteredMsgs.isEmpty
                  ? const Center(child: Text('A aguardar mensagens das plataformas ativas...', style: TextStyle(fontSize: 10.5, color: Colors.white38)))
                  : ListView.builder(
                      itemCount: filteredMsgs.length.clamp(0, 40),
                      itemBuilder: (_, i) {
                        final m = filteredMsgs[i];
                        final accent = _platColor(m.platform);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              PlatformBrandLogo(platform: m.platform, size: 12),
                              const SizedBox(width: 6),
                              Expanded(
                                child: RichText(
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  text: TextSpan(
                                    style: const TextStyle(fontSize: 11, color: Colors.white),
                                    children: [
                                      TextSpan(text: '@${m.sender}: ', style: TextStyle(fontWeight: FontWeight.w900, color: accent)),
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
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 30,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatInputCtrl,
                    style: const TextStyle(fontSize: 11),
                    decoration: InputDecoration(
                      hintText: 'Enviar mensagem ou comando (!pedir ...)',
                      hintStyle: const TextStyle(fontSize: 10.5, color: Colors.white38),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                      filled: true,
                      fillColor: const Color(0xFF070B14),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                    ),
                    onSubmitted: (_) => _sendRealMessage(),
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: _sendRealMessage,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.send_rounded, size: 14, color: Color(0xFF38BDF8)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCockpitAlertsPanel() {
    final visibleAlerts = _realSessionAlerts.where((a) => _alertFilterTypes[a['type']] == true).toList();
    return _cockpitBox(
      title: 'ALERTAS & TTS',
      icon: Icons.notifications_active_rounded,
      accent: const Color(0xFFA855F7),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: const Color(0xFFA855F7).withOpacity(0.18), borderRadius: BorderRadius.circular(999)),
        child: Text('${visibleAlerts.length} NOVOS', style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Color(0xFFC084FC))),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _miniTag('Presentes', 'gift', const Color(0xFFFACC15)),
              const SizedBox(width: 3),
              _miniTag('Seguidores', 'follow', const Color(0xFF38BDF8)),
              const SizedBox(width: 3),
              _miniTag('Subs', 'sub', const Color(0xFFC084FC)),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: const Color(0xFF070B14), borderRadius: BorderRadius.circular(10)),
              child: visibleAlerts.isEmpty
                  ? const Center(child: Text('Sem alertas recentes', style: TextStyle(fontSize: 10, color: Colors.white38)))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '@${visibleAlerts.first['user']} · ${visibleAlerts.first['detail']}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                        InkWell(
                          onTap: () => _replayRealAlert(visibleAlerts.first),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(6)),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.replay_rounded, size: 11, color: Colors.white70),
                                SizedBox(width: 4),
                                Text('Repetir', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white70)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniTag(String label, String key, Color color) {
    final active = _alertFilterTypes[key] == true;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _alertFilterTypes[key] = !active),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color : const Color(0xFF131B2E),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: active ? Colors.black : Colors.white60),
          ),
        ),
      ),
    );
  }

  Widget _buildCockpitPulsePanel() {
    final currentRate = _chatActivitySpots.isNotEmpty ? _chatActivitySpots.last.y.toInt() : 0;
    final totalMsgs = _platformMsgCounters.values.fold(0, (a, b) => a + b);

    return _cockpitBox(
      title: 'PULSO & MÉT...',
      icon: Icons.show_chart_rounded,
      accent: const Color(0xFF22D3EE),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: const Color(0xFF22D3EE).withOpacity(0.15), borderRadius: BorderRadius.circular(999)),
        child: Text('$currentRate MSG/S', style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Color(0xFF22D3EE))),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 36,
            child: LineChart(
              LineChartData(
                minY: 0,
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: _chatActivitySpots,
                    isCurved: true,
                    color: const Color(0xFFA855F7),
                    barWidth: 2.2,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(show: true, color: const Color(0xFF38BDF8).withOpacity(0.15)),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          ...['twitch', 'tiktok', 'youtube', 'kick'].map((plat) {
            final count = _platformMsgCounters[plat] ?? 0;
            final ratio = totalMsgs == 0 ? 0.05 : (count / totalMsgs).clamp(0.05, 1.0);
            final accent = _platColor(plat);
            return Padding(
              padding: const EdgeInsets.only(bottom: 2.5),
              child: Row(
                children: [
                  PlatformBrandLogo(platform: plat, size: 10),
                  const SizedBox(width: 4),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: ratio, minHeight: 4, backgroundColor: Colors.white10, valueColor: AlwaysStoppedAnimation(accent)),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text('$count', style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Colors.white70)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCockpitMusicPanel() {
    return _cockpitBox(
      title: 'MÚSICA & AUTO-DUCKING',
      icon: Icons.music_note_rounded,
      accent: const Color(0xFF38BDF8),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: Colors.greenAccent.withOpacity(0.15), borderRadius: BorderRadius.circular(999)),
            child: Text(_autoDuckingEnabled ? 'DUCK ON' : 'DUCK OFF', style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: Colors.greenAccent)),
          ),
          if (widget.buildOfficialMusicScreen != null) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: () => _openExpandedWindow('Música & Rádios', widget.buildOfficialMusicScreen!()),
              child: const Icon(Icons.open_in_full_rounded, size: 14, color: Colors.white54),
            ),
          ],
        ],
      ),
      child: ValueListenableBuilder<bool>(
        valueListenable: MusicDeckController.isPlayingNotifier,
        builder: (_, isPlaying, __) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ValueListenableBuilder<String>(
                      valueListenable: MusicDeckController.currentTitleNotifier,
                      builder: (_, title, __) => Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.skip_previous_rounded, size: 19, color: Colors.white70),
                    onPressed: () => MusicDeckController.previousTrack(),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      if (!_panicMuted) MusicDeckController.togglePlayPause();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(color: const Color(0xFF22C55E), borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 15, color: Colors.white),
                          const SizedBox(width: 3),
                          Text(isPlaying ? 'Pausar' : 'Tocar', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.skip_next_rounded, size: 19, color: Colors.white70),
                    onPressed: () => MusicDeckController.nextTrack(),
                  ),
                ],
              ),
              SizedBox(
                height: 22,
                child: Row(
                  children: [
                    const Icon(Icons.volume_up_rounded, size: 14, color: Colors.white70),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(trackHeight: 2.5, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6)),
                        child: Slider(
                          value: _musicBaseVolume,
                          activeColor: const Color(0xFF38BDF8),
                          onChanged: (v) async {
                            setState(() => _musicBaseVolume = v);
                            if (!_isDuckedNow) {
                              await MusicDeckController.sharedPlayer?.setVolume(v);
                            }
                          },
                        ),
                      ),
                    ),
                    Text('${(_musicBaseVolume * 100).round()}%', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white70)),
                  ],
                ),
              ),
              Row(
                children: [
                  const Expanded(
                    child: Text('Auto-Ducking (baixa música para 20% na voz TTS)', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: Colors.white60)),
                  ),
                  SizedBox(
                    height: 24,
                    child: Switch(
                      value: _autoDuckingEnabled,
                      activeColor: const Color(0xFF22C55E),
                      onChanged: (v) => setState(() => _autoDuckingEnabled = v),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBottomActionDock() {
    final bool isClipping = LocalObsServer.clipState['isRecording'] == true;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      child: Row(
        children: [
          _dockKey(
            icon: isClipping ? Icons.stop_circle_rounded : Icons.movie_creation_rounded,
            label: isClipping ? 'PARAR CLIPE' : 'CRIAR CLIPE',
            accent: const Color(0xFFF43F5E),
            bg: const Color(0xFF231018),
            onTap: () {
              setState(() {
                if (!isClipping) {
                  LocalObsServer.clipState['isRecording'] = true;
                  LocalObsServer.clipState['startedAt'] = DateTime.now().millisecondsSinceEpoch;
                } else {
                  final startMs = (LocalObsServer.clipState['startedAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch;
                  final durSec = 30 + ((DateTime.now().millisecondsSinceEpoch - startMs) ~/ 1000);
                  LocalObsServer.clipState['isRecording'] = false;
                  LocalObsServer.clipState['startedAt'] = 0;
                  LocalObsServer.recordedClips.insert(0, {
                    'id': 'clip_${DateTime.now().millisecondsSinceEpoch}',
                    'title': 'Clipe Live (-30s + ${durSec - 30}s)',
                    'duration': '${(durSec ~/ 60).toString().padLeft(2, '0')}:${(durSec % 60).toString().padLeft(2, '0')}',
                    'aspect': '9:16',
                    'source': LocalObsServer.detectedBroadcaster,
                  });
                }
              });
            },
          ),
          const SizedBox(width: 7),
          _dockKey(
            icon: _panicMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
            label: _panicMuted ? 'SOM MUDO' : 'MUTAR SOM',
            accent: const Color(0xFFF59E0B),
            bg: const Color(0xFF241B0F),
            onTap: _togglePanicMute,
          ),
          const SizedBox(width: 7),
          _dockKey(
            icon: Icons.warning_amber_rounded,
            label: 'ALERTA',
            accent: const Color(0xFFA855F7),
            bg: const Color(0xFF1D132B),
            onTap: () {
              LocalObsServer.pushAlert('ALERTA AO VIVO', 'Obrigado pelo apoio à transmissão!', '');
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('⚡ Alerta disparado no overlay!'), duration: Duration(seconds: 1)));
            },
          ),
          const SizedBox(width: 7),
          _dockKey(
            icon: Icons.videocam_rounded,
            label: 'CENA LIVE',
            accent: const Color(0xFF22C55E),
            bg: const Color(0xFF0E2219),
            onTap: () {
              try {
                widget.socket?.emit('remote_command', {'room': _activeRoomName(), 'command': 'scene', 'payload': 'live'});
              } catch (_) {}
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🎬 Cena LIVE ativada!'), duration: Duration(seconds: 1)));
            },
          ),
        ],
      ),
    );
  }

  Widget _dockKey({
    required IconData icon,
    required String label,
    required Color accent,
    required Color bg,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withOpacity(0.55), width: 1.2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(height: 3),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070B14),
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          _buildFixedTopCommandBar(),
          Expanded(
            child: _expandedInlineWidget != null
                ? _expandedInlineWidget!
                : Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: Column(
                      children: [
                        Expanded(flex: 4, child: _buildCockpitChatPanel()),
                        const SizedBox(height: 8),
                        Expanded(
                          flex: 3,
                          child: Row(
                            children: [
                              Expanded(child: _buildCockpitAlertsPanel()),
                              const SizedBox(width: 8),
                              Expanded(child: _buildCockpitPulsePanel()),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(flex: 3, child: _buildCockpitMusicPanel()),
                      ],
                    ),
                  ),
          ),
          _buildBottomActionDock(),
        ],
      ),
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
  final TextEditingController _overlayTextCtrl = TextEditingController(text: 'MELHOR MOMENTO DA LIVE 🔥');
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    _syncTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _overlayTextCtrl.dispose();
    super.dispose();
  }

  void _toggleClipRecording() {
    final isRec = LocalObsServer.clipState['isRecording'] == true;
    setState(() {
      if (!isRec) {
        LocalObsServer.clipState['isRecording'] = true;
        LocalObsServer.clipState['startedAt'] = DateTime.now().millisecondsSinceEpoch;
      } else {
        final startMs = (LocalObsServer.clipState['startedAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch;
        final durSec = 30 + ((DateTime.now().millisecondsSinceEpoch - startMs) ~/ 1000);
        LocalObsServer.clipState['isRecording'] = false;
        LocalObsServer.clipState['startedAt'] = 0;
        LocalObsServer.recordedClips.insert(0, {
          'id': 'clip_${DateTime.now().millisecondsSinceEpoch}',
          'title': _overlayTextCtrl.text.trim().isEmpty
              ? 'Clipe Live (-30s + ${durSec - 30}s)'
              : '${_overlayTextCtrl.text.trim()} (-30s + ${durSec - 30}s)',
          'duration': '${(durSec ~/ 60).toString().padLeft(2, '0')}:${(durSec % 60).toString().padLeft(2, '0')}',
          'aspect': _selectedAspect,
          'source': 'OBS / Streamlabs / TikTok Studio',
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isRec = LocalObsServer.clipState['isRecording'] == true;
    final startMs = (LocalObsServer.clipState['startedAt'] as int?) ?? 0;
    final elapsedSec = isRec && startMs > 0 ? 30 + ((DateTime.now().millisecondsSinceEpoch - startMs) ~/ 1000) : 30;
    final clips = LocalObsServer.recordedClips;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _neonBox(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('🎬 GRAVADOR DE CLIPES · -30s ATÉ PARAR', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF38BDF8))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isRec ? Colors.redAccent.withOpacity(0.25) : const Color(0xFF1E78FF).withOpacity(0.25),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isRec ? Colors.redAccent : const Color(0xFF38BDF8)),
                    ),
                    child: Text(isRec ? '🔴 A GRAVAR (${elapsedSec}s)' : 'PRÉ-BUFFER 30s PRONTO', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Captura automaticamente os 30 segundos anteriores ao toque e continua a gravar no OBS Studio, Streamlabs ou TikTok LIVE Studio até tocares novamente para parar.',
                style: TextStyle(fontSize: 11.5, color: Colors.white70, height: 1.35),
              ),
              const SizedBox(height: 12),
              Row(
                children: ['9:16', '16:9', '1:1'].map((fmt) {
                  final sel = _selectedAspect == fmt;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(fmt == '9:16' ? '9:16 TikTok/Reels' : (fmt == '16:9' ? '16:9 YouTube' : '1:1 Feed'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      selected: sel,
                      selectedColor: const Color(0xFF1E78FF),
                      onSelected: (_) => setState(() => _selectedAspect = fmt),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _overlayTextCtrl,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                decoration: const InputDecoration(
                  labelText: 'Título / Legenda do Clipe',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isRec ? Colors.redAccent : const Color(0xFF1E78FF),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _toggleClipRecording,
                  icon: Icon(isRec ? Icons.stop_circle_rounded : Icons.fiber_manual_record_rounded),
                  label: Text(
                    isRec ? 'PARAR E GUARDAR CLIPE (${elapsedSec}s)' : 'CLIPAR AGORA (-30s ANTES + CONTÍNUO)',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _neonBox(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('📂 CLIPES GRAVADOS NESTA SESSÃO (${clips.length})', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF38BDF8))),
              const SizedBox(height: 10),
              if (clips.isEmpty)
                const Text(
                  'Nenhum clipe gravado ainda nesta sessão. Usa a tecla "Gravar Clipe" no Stream Deck HELL ou o botão acima durante a live.',
                  style: TextStyle(fontSize: 11.5, color: Colors.white54, height: 1.4),
                )
              else
                ...clips.map((c) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF04091A),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.45)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.movie_creation_rounded, color: Color(0xFF38BDF8)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                                Text('Duração: ${c['duration']} · ${c['source']}', style: const TextStyle(fontSize: 10.5, color: Colors.white60)),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copiar Detalhes / Partilhar',
                            icon: const Icon(Icons.share_rounded, color: Colors.greenAccent, size: 20),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: '${c['title']} (${c['duration']}) · Gravado com HELL CREATOR OS'));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('✅ Detalhes do clipe copiados para partilhar no TikTok / Shorts / Reels!')),
                              );
                            },
                          ),
                        ],
                      ),
                    )),
            ],
          ),
        ),
      ],
    );
  }
}

class HellInfoHubScreen extends StatelessWidget {
  const HellInfoHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: const Color(0xFF08122E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.45)),
            ),
            child: TabBar(
              indicator: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF1E78FF), Color(0xFF38BDF8)]),
                borderRadius: BorderRadius.circular(11),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
              tabs: const [
                Tab(text: '🔥 Quem Somos'),
                Tab(text: '📖 Guia OBS'),
                Tab(text: '🛡️ Privacidade'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: _neonBox(),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.bolt_rounded, color: Color(0xFF38BDF8), size: 24),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'MANIFESTO OFICIAL · FAMÍLIA HELL CREATORS',
                                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF38BDF8)),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 14),
                          Text(
                            'Surgimos para atender toda a gente — desde o criador mais equipado ao menos equipado, do streamer já experiente a quem está a dar os primeiros passos hoje.',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white, height: 1.45),
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Acreditamos que todos merecem ferramentas profissionais para fazer uma live de alta qualidade sem barreiras, sem planos pagos obrigatórios e sem contratempos.',
                            style: TextStyle(fontSize: 12.5, color: Colors.white70, height: 1.45),
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Queremos construir uma comunidade verdadeira onde ninguém se sinta mais ou menos que ninguém — aqui somos todos iguais. Não és tratado como apenas mais um número: fazes parte do nosso projeto e da nossa família HELL CREATORS.\n\nObrigado por estares connosco e por seres mais um HELL!',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF38BDF8), height: 1.45),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _neonBox(),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('COMO LIGAR AO OBS, TIKTOK LIVE STUDIO & STREAMLABS', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF38BDF8))),
                          SizedBox(height: 12),
                          Text('1. Liga as tuas Plataformas: Ativa TikTok, Twitch, YouTube ou Kick no topo do Centro de Comando para receberes chat e eventos em tempo real.', style: TextStyle(fontSize: 12, color: Colors.white70, height: 1.4)),
                          SizedBox(height: 8),
                          Text('2. Copia o Link Browser Source: Entra em Overlays Studio, copia o link local (http://IP:8765/overlay) e cola-o como Fonte de Navegador transparente no OBS Studio, TikTok LIVE Studio ou Streamlabs.', style: TextStyle(fontSize: 12, color: Colors.white70, height: 1.4)),
                          SizedBox(height: 8),
                          Text('3. Clipes & Stream Deck: Usa o Stream Deck HELL para disparar sons, voz TTS, patrocinadores ou gravar clipes (-30s antes do clique até parar).', style: TextStyle(fontSize: 12, color: Colors.white70, height: 1.4)),
                        ],
                      ),
                    ),
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _neonBox(),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('TERMOS DE USO, PRIVACIDADE (RGPD) & RESPONSABILIDADE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF10B981))),
                          SizedBox(height: 12),
                          Text('• Acesso Gratuito & Ilimitado: O HELL CREATOR OS é gratuito para toda a comunidade.', style: TextStyle(fontSize: 12, color: Colors.white70, height: 1.4)),
                          SizedBox(height: 8),
                          Text('• Armazenamento 100% Local: Todos os perfis, teclas, gravações e links ficam guardados apenas no teu aparelho.', style: TextStyle(fontSize: 12, color: Colors.white70, height: 1.4)),
                          SizedBox(height: 8),
                          Text('• Apoios Externos (Ko-fi, PayPal, MB WAY, Revolut, PIX): O HELL CREATOR OS não processa transações nem cobra comissões. A exibição pública na live é opcional (Privado por defeito) e da exclusiva responsabilidade do criador.', style: TextStyle(fontSize: 12, color: Colors.white70, height: 1.4)),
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
