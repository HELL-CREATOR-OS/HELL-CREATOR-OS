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
      border: Border.all(
        color: const Color(0xFF38BDF8).withOpacity(0.45),
        width: 1.3,
      ),
    );

class SponsorBannerManager {
  static final List<Map<String, String>> activeSponsors = [
    {
      'title': 'HELL CREATOR · Controlo Total das Tuas Lives',
      'url': 'mailto:hellcreatoros@gmail.com'
    },
    {
      'title':
          'Espaço Oficial Patrocinadores · Anuncie aqui: hellcreatoros@gmail.com',
      'url': 'mailto:hellcreatoros@gmail.com'
    },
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
        painter: _HellRobotPainter(
          skinId: skinId,
          primaryColor: primaryColor,
          eyeColor: eyeColor,
        ),
      ),
    );
  }
}

class _HellRobotPainter extends CustomPainter {
  final String skinId;
  final Color primaryColor;
  final Color eyeColor;

  _HellRobotPainter({
    required this.skinId,
    required this.primaryColor,
    required this.eyeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white,
          primaryColor.withOpacity(0.85),
          const Color(0xFF0A1433)
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final borderPaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.032;

    final visorPaint = Paint()..color = const Color(0xFF04091A);
    final eyeSolid = Paint()..color = eyeColor;

    if (skinId == 'cyber_guardian' || skinId == 'classic_bot') {
      canvas.drawLine(
          Offset(w * 0.5, h * 0.04), Offset(w * 0.5, h * 0.14), borderPaint);
      canvas.drawCircle(Offset(w * 0.5, h * 0.04), w * 0.045, eyeSolid);
    } else if (skinId == 'mecha_titan') {
      canvas.drawLine(
          Offset(w * 0.30, h * 0.05), Offset(w * 0.34, h * 0.16), borderPaint);
      canvas.drawLine(
          Offset(w * 0.70, h * 0.05), Offset(w * 0.66, h * 0.16), borderPaint);
    }

    final headRect = skinId == 'aero_orb'
        ? RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.22, h * 0.12, w * 0.56, h * 0.38),
            Radius.circular(w * 0.28))
        : RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.24, h * 0.14, w * 0.52, h * 0.36),
            Radius.circular(w * 0.12));
    canvas.drawRRect(headRect, bodyPaint);
    canvas.drawRRect(headRect, borderPaint);

    final visorRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.30, h * 0.22, w * 0.40, h * 0.18),
        Radius.circular(w * 0.08));
    canvas.drawRRect(visorRect, visorPaint);

    canvas.drawCircle(Offset(w * 0.41, h * 0.31), w * 0.034, eyeSolid);
    canvas.drawCircle(Offset(w * 0.59, h * 0.31), w * 0.034, eyeSolid);

    final torsoRect = skinId == 'mecha_titan'
        ? RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.18, h * 0.53, w * 0.64, h * 0.40),
            Radius.circular(w * 0.10))
        : RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.23, h * 0.53, w * 0.54, h * 0.39),
            Radius.circular(w * 0.16));
    canvas.drawRRect(torsoRect, bodyPaint);
    canvas.drawRRect(torsoRect, borderPaint);

    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.10, h * 0.56, w * 0.10, h * 0.28),
            Radius.circular(w * 0.05)),
        bodyPaint);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.80, h * 0.56, w * 0.10, h * 0.28),
            Radius.circular(w * 0.05)),
        bodyPaint);

    final badgeCenter = Offset(w * 0.62, h * 0.67);
    final badgeRadius = w * 0.095;
    canvas.drawCircle(
        badgeCenter, badgeRadius, Paint()..color = const Color(0xFF050B1E));
    canvas.drawCircle(
        badgeCenter,
        badgeRadius,
        Paint()
          ..color = const Color(0xFF38BDF8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.018);

    final tp = TextPainter(
      text: TextSpan(
          text: 'H',
          style: TextStyle(
              color: const Color(0xFF38BDF8),
              fontSize: w * 0.115,
              fontWeight: FontWeight.w900)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas,
        Offset(badgeCenter.dx - tp.width / 2, badgeCenter.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _HellRobotPainter oldDelegate) =>
      oldDelegate.skinId != skinId ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.eyeColor != eyeColor;
}

class HellVirtualFriendController {
  static final ValueNotifier<String> botName =
      ValueNotifier<String>('Amigo HELL IA');
  static final ValueNotifier<String> wakePhrase =
      ValueNotifier<String>('Olá Amigo HELL');
  static final ValueNotifier<String> skinId =
      ValueNotifier<String>('cyber_guardian');
  static final ValueNotifier<Color> primaryColor =
      ValueNotifier<Color>(const Color(0xFF38BDF8));
  static final ValueNotifier<Color> eyeColor =
      ValueNotifier<Color>(const Color(0xFF38BDF8));
  static final ValueNotifier<bool> floatingBubbleEnabled =
      ValueNotifier<bool>(true);
  static final ValueNotifier<bool> voiceWakeEnabled = ValueNotifier<bool>(true);
  static final List<Map<String, String>> alarms =
      List<Map<String, String>>.empty(growable: true);

  static Future<void> loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    botName.value = prefs.getString('hell_ai_bot_name') ?? 'Amigo HELL IA';
    wakePhrase.value =
        prefs.getString('hell_ai_wake_phrase') ?? 'Olá Amigo HELL';
    skinId.value = prefs.getString('hell_ai_skin') ?? 'cyber_guardian';
    primaryColor.value =
        Color(prefs.getInt('hell_ai_primary_color') ?? 0xFF38BDF8);
    eyeColor.value = Color(prefs.getInt('hell_ai_eye_color') ?? 0xFF38BDF8);
    floatingBubbleEnabled.value =
        prefs.getBool('hell_ai_floating_enabled') ?? true;
    voiceWakeEnabled.value = prefs.getBool('hell_ai_voice_wake') ?? true;
  }

  static Future<void> savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('hell_ai_bot_name', botName.value);
    await prefs.setString('hell_ai_wake_phrase', wakePhrase.value);
    await prefs.setString('hell_ai_skin', skinId.value);
    await prefs.setInt('hell_ai_primary_color', primaryColor.value.value);
    await prefs.setInt('hell_ai_eye_color', eyeColor.value.value);
    await prefs.setBool(
        'hell_ai_floating_enabled', floatingBubbleEnabled.value);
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

    if (q.contains('tocar') ||
        q.contains('música') ||
        q.contains('musica') ||
        q.contains('rádio') ||
        q.contains('radio')) {
      int targetIdx = 0;
      if (q.contains('rfm')) targetIdx = 1;
      if (q.contains('mega')) targetIdx = 2;
      if (q.contains('cidade')) targetIdx = 3;
      if (q.contains('m80')) targetIdx = 4;
      if (q.contains('lofi') || q.contains('lo-fi')) targetIdx = 10;
      await MusicDeckController.playIndex(targetIdx);
      final st = MusicDeckController.radioStations[targetIdx]['title'] ??
          'Rádio Online';
      final reply = 'A colocar $st a tocar em segundo plano para ti!';
      await HellNeuralVoiceEngine.speak(reply);
      return reply;
    }

    if (q.contains('parar música') ||
        q.contains('parar rádio') ||
        q.contains('silêncio')) {
      await MusicDeckController.stopImmediately();
      const reply = 'Áudio e rádio desligados de imediato.';
      await HellNeuralVoiceEngine.speak(reply);
      return reply;
    }

    if (q.contains('tempo') ||
        q.contains('meteorologia') ||
        q.contains('hora') ||
        q.contains('horas')) {
      final now = TimeOfDay.now();
      final hh = now.hour.toString().padLeft(2, '0');
      final mm = now.minute.toString().padLeft(2, '0');
      final reply =
          'São agora $hh:$mm. Céu limpo e condições ideais para fazeres uma transmissão épica!';
      await HellNeuralVoiceEngine.speak(reply);
      return reply;
    }

    if (q.contains('alarme') ||
        q.contains('avisa') ||
        q.contains('lembrete') ||
        q.contains('lembrar')) {
      final minsMatch = RegExp(r'(\d+)').firstMatch(q);
      final mins = int.tryParse(minsMatch?.group(1) ?? '15') ?? 15;
      alarms.insert(0, {
        'label': rawInput,
        'inMinutes': '$mins min',
        'created': TimeOfDay.now().toString()
      });
      Timer(Duration(minutes: mins), () {
        HellNeuralVoiceEngine.speak(
            'Atenção! O teu lembrete de $mins minutos chegou!');
      });
      final reply =
          'Alarme criado! Vou avisar-te por voz daqui a $mins minutos.';
      await HellNeuralVoiceEngine.speak(reply);
      return reply;
    }

    if (q.contains('dica') ||
        q.contains('crescer') ||
        q.contains('ajuda') ||
        q.contains('live')) {
      const tip =
          'Dica de crescimento: Nos primeiros 5 minutos de live, lança uma votação !1, !2, !3 ou !4 no chat para ativar o algoritmo de recomendação!';
      await HellNeuralVoiceEngine.speak(tip);
      return tip;
    }

    final generic =
        'Olá! Eu sou o $name. Posso contar uma piada, ligar qualquer rádio ou música em segundo plano, dizer-te as horas, dar dicas para a live ou criar alarmes por voz!';
    await HellNeuralVoiceEngine.speak(generic);
    return generic;
  }
}

class FloatingHellFriendBubble extends StatefulWidget {
  const FloatingHellFriendBubble({super.key});

  @override
  State<FloatingHellFriendBubble> createState() =>
      _FloatingHellFriendBubbleState();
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
    _wakePhrase =
        (p.getString('hell_robot_wake_word') ?? 'ei hell').toLowerCase().trim();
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
            if (mounted &&
                _voiceWakeEnabled &&
                HellVirtualFriendController.floatingBubbleEnabled.value) {
              Future<void>.delayed(
                  const Duration(milliseconds: 500), _startWakeListener);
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
              final reply = await _askConfidantWorldAi(cmd.isEmpty
                  ? 'Olá, estou aqui contigo! O que queres saber ou conversar?'
                  : cmd);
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
        .replaceAll(
            RegExp(
                r'^(pesquisa|procura|quem foi|quem é|o que é|o que significa|curiosidade sobre|fala-me sobre|diz-me sobre)\s+',
                caseSensitive: false),
            '')
        .trim();
    if (cleanQuery.isEmpty) return '';
    try {
      final encoded = Uri.encodeComponent(cleanQuery);
      final wikiHost = ['pt.', 'wikipedia.', 'org'].join();
      final uri = Uri.https(wikiHost, '/api/rest_v1/page/summary/$encoded');
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 4);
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
    if (lower.contains('próxima música') ||
        lower.contains('proxima musica') ||
        lower.contains('muda de música')) {
      await MusicDeckController.nextTrack();
      return 'Mudei para a próxima música ou rádio.';
    }
    if (lower.contains('música anterior') ||
        lower.contains('musica anterior')) {
      await MusicDeckController.previousTrack();
      return 'Voltei à música ou rádio anterior.';
    }
    if (lower.contains('para a música') ||
        lower.contains('desliga a música')) {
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
        'text':
            'Olá! Sou o ${HellVirtualFriendController.botName.value}, o teu amigo confidente ligado ao mundo. Só tu me ouves (nunca saio na tua live).',
      },
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: const Color(0xFF0A1433),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
                color: HellVirtualFriendController.primaryColor.value,
                width: 1.5),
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
                  style: const TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.w900),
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
                                SnackBar(
                                    content: Text(
                                        'Palavra de ativação guardada: "$nw"')),
                              );
                            }
                          }
                        },
                        child: const Text('Guardar',
                            style: TextStyle(fontSize: 11.5)),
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
                            color: isBot
                                ? const Color(0xFF112252)
                                : const Color(0xFF04091A),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(m['text'] ?? '',
                              style: const TextStyle(
                                  fontSize: 12.5, color: Colors.white)),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Falar no Microfone Agora',
                        icon: Icon(
                          listeningOnce ? Icons.mic : Icons.mic_none_rounded,
                          color: listeningOnce
                              ? Colors.redAccent
                              : Colors.amberAccent,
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
                                  if (r.finalResult &&
                                      r.recognizedWords.trim().isNotEmpty) {
                                    final spoken = r.recognizedWords.trim();
                                    setModal(() => listeningOnce = false);
                                    final ans =
                                        await _askConfidantWorldAi(spoken);
                                    setModal(() {
                                      chat.add(<String, String>{
                                        'from': 'user',
                                        'text': spoken
                                      });
                                      chat.add(<String, String>{
                                        'from': 'bot',
                                        'text': ans
                                      });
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
                        icon: const Icon(Icons.send_rounded,
                            color: Color(0xFF38BDF8)),
                        onPressed: () async {
                          final q = inputCtrl.text.trim();
                          if (q.isEmpty) return;
                          inputCtrl.clear();
                          final ans = await _askConfidantWorldAi(q);
                          setModal(() {
                            chat.add(
                                <String, String>{'from': 'user', 'text': q});
                            chat.add(
                                <String, String>{'from': 'bot', 'text': ans});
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
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Fechar')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double clampedY =
        _topY.clamp(24.0, (size.height - 48.0).clamp(24.0, size.height));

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
                _topY = (_topY + d.delta.dy)
                    .clamp(24.0, (size.height - 48.0).clamp(24.0, size.height));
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
                      border:
                          Border.all(color: pColor.withOpacity(0.6), width: 1.2),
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
                      alignment: _onRightEdge
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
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
class LiveChatFeedScreen extends StatefulWidget {
  final List<Map<String, String>> chatFeed;
  final Map<String, bool> activePlatforms;
  final Function(String) onSendMessage;
  final VoidCallback onOpenPlatformSetup;

  const LiveChatFeedScreen({
    super.key,
    required this.chatFeed,
    required this.activePlatforms,
    required this.onSendMessage,
    required this.onOpenPlatformSetup,
  });

  @override
  State<LiveChatFeedScreen> createState() => _LiveChatFeedScreenState();
}

class _LiveChatFeedScreenState extends State<LiveChatFeedScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  String _platformFilter = 'all';

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Color _platformBadgeColor(String plat) {
    switch (plat.toLowerCase()) {
      case 'tiktok':
        return const Color(0xFFEC4899);
      case 'twitch':
        return const Color(0xFFA855F7);
      case 'youtube':
        return const Color(0xFFEF4444);
      case 'kick':
        return const Color(0xFF10B981);
      default:
        return const Color(0xFF38BDF8);
    }
  }

  void _submit() {
    final txt = _msgCtrl.text.trim();
    if (txt.isEmpty) return;
    widget.onSendMessage(txt);
    _msgCtrl.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _platformFilter == 'all'
        ? widget.chatFeed
        : widget.chatFeed
            .where((m) =>
                (m['platform'] ?? '').toLowerCase() ==
                _platformFilter.toLowerCase())
            .toList();

    final filters = [
      {'id': 'all', 'label': 'Todas (${widget.chatFeed.length})'},
      {'id': 'tiktok', 'label': 'TikTok'},
      {'id': 'twitch', 'label': 'Twitch'},
      {'id': 'youtube', 'label': 'YouTube'},
      {'id': 'kick', 'label': 'Kick'},
    ];

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: const BoxDecoration(
            color: Color(0xFF0B0E16),
            border: Border(bottom: BorderSide(color: Color(0xFF1E2536))),
          ),
          child: Row(
            children: [
              const Icon(Icons.chat_bubble_rounded,
                  size: 18, color: Color(0xFF38BDF8)),
              const SizedBox(width: 8),
              const Text(
                'CHAT AO VIVO UNIFICADO',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: filters.map((f) {
                      final id = f['id']!;
                      final selected = _platformFilter == id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            f['label']!,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: selected ? Colors.white : Colors.white70,
                            ),
                          ),
                          selected: selected,
                          selectedColor: const Color(0xFF0284C7),
                          backgroundColor: const Color(0xFF11151F),
                          onSelected: (_) =>
                              setState(() => _platformFilter = id),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF11151F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF1E2536)),
            ),
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.forum_outlined,
                            size: 40, color: Colors.white24),
                        const SizedBox(height: 10),
                        const Text(
                          'Nenhuma mensagem neste canal ainda.',
                          style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white70),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Liga uma plataforma na barra superior para receber o chat em direto.',
                          style:
                              TextStyle(fontSize: 11.5, color: Colors.white38),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.link_rounded, size: 16),
                          label: const Text('Configurar Plataformas'),
                          onPressed: widget.onOpenPlatformSetup,
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    reverse: true,
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 10, color: Color(0xFF181E2C)),
                    itemBuilder: (_, idx) {
                      final m = filtered[idx];
                      final plat = (m['platform'] ?? 'live').toUpperCase();
                      final badgeColor = _platformBadgeColor(plat);
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: badgeColor.withOpacity(0.16),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: badgeColor.withOpacity(0.55)),
                            ),
                            child: Text(
                              plat,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                color: badgeColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${m['user']}: ',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                  TextSpan(
                                    text: m['msg'] ?? '',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: Color(0xFFCBD5E1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _msgCtrl,
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText:
                        'Escrever no chat da live (ou testar voto !1, !2, !3, !4)...',
                    filled: true,
                    fillColor: const Color(0xFF11151F),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFF1E2536)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFF1E2536)),
                    ),
                  ),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Enviar'),
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Centro de Comando Cockpit (Pulso, Votações !1-!4, Alertas Rápidos e Música)
class ControlCenterScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  final Function(Map<String, dynamic>) onUserUpdated;
  final VoidCallback onLogout;
  final IO.Socket socket;
  final Map<String, String> platformHandles;
  final Map<String, bool> activePlatforms;
  final List<Map<String, String>> chatFeed;
  final String syncCode;
  final bool isSecondScreenPaired;
  final String engineHost;
  final Function(String) onEngineHostChanged;
  final Function(String, bool) onTogglePlatformLive;
  final Function(String) onValidateSyncCode;
  final Widget Function() buildOfficialAutomationsScreen;
  final Widget Function() buildOfficialVoiceScreen;
  final Widget Function() buildOfficialMusicScreen;

  const ControlCenterScreen({
    super.key,
    required this.user,
    required this.onUserUpdated,
    required this.onLogout,
    required this.socket,
    required this.platformHandles,
    required this.activePlatforms,
    required this.chatFeed,
    required this.syncCode,
    required this.isSecondScreenPaired,
    required this.engineHost,
    required this.onEngineHostChanged,
    required this.onTogglePlatformLive,
    required this.onValidateSyncCode,
    required this.buildOfficialAutomationsScreen,
    required this.buildOfficialVoiceScreen,
    required this.buildOfficialMusicScreen,
  });

  @override
  State<ControlCenterScreen> createState() => _ControlCenterScreenState();
}

class _ControlCenterScreenState extends State<ControlCenterScreen> {
  final TextEditingController _pollQuestionCtrl = TextEditingController(
    text: 'Qual o próximo desafio da live?',
  );
  final List<TextEditingController> _pollOptCtrls = <TextEditingController>[
    TextEditingController(text: 'Modo Hardcore'),
    TextEditingController(text: 'Jogar com Subscritores'),
    TextEditingController(text: ''),
    TextEditingController(text: ''),
  ];

  List<String> _cockpitOrder = <String>[
    'pulse',
    'polls',
    'alerts',
    'music',
  ];

  String? _expandedWindowId;
  bool _pollActive = true;
  final Map<String, String> _userVotes = <String, String>{};
  int _lastProcessedChatCount = 0;

  @override
  void initState() {
    super.initState();
    _loadCockpitPrefs();
    _syncPollToServer();
  }

  @override
  void didUpdateWidget(covariant ControlCenterScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ingestNewChatVotes();
  }

  @override
  void dispose() {
    _pollQuestionCtrl.dispose();
    for (final c in _pollOptCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadCockpitPrefs() async {
    final p = await SharedPreferences.getInstance();
    final saved = p.getStringList('hell_cockpit_window_order_v2');
    if (saved != null && saved.length >= 4 && mounted) {
      setState(() => _cockpitOrder = saved);
    }
  }

  Future<void> _saveCockpitOrder() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('hell_cockpit_window_order_v2', _cockpitOrder);
  }

  void _moveWindowOrder(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _cockpitOrder.length) return;
    setState(() {
      final item = _cockpitOrder.removeAt(index);
      _cockpitOrder.insert(target, item);
    });
    _saveCockpitOrder();
  }

  void _ingestNewChatVotes() {
    if (!_pollActive) return;
    if (widget.chatFeed.length == _lastProcessedChatCount) return;
    _lastProcessedChatCount = widget.chatFeed.length;

    bool changed = false;
    for (final msg in widget.chatFeed.reversed) {
      final rawText = (msg['msg'] ?? '').trim().toLowerCase();
      final user = (msg['user'] ?? '').trim().toLowerCase();
      if (user.isEmpty) continue;

      if (rawText == '!1' ||
          rawText == '!2' ||
          rawText == '!3' ||
          rawText == '!4') {
        final optIdx = int.parse(rawText.substring(1)) - 1;
        if (optIdx >= 0 &&
            optIdx < _pollOptCtrls.length &&
            _pollOptCtrls[optIdx].text.trim().isNotEmpty) {
          if (_userVotes[user] != rawText) {
            _userVotes[user] = rawText;
            changed = true;
          }
        }
      }
    }

    if (changed) {
      _syncPollToServer();
    }
  }

  int _countVotesForCmd(String cmd) {
    return _userVotes.values.where((v) => v == cmd).length;
  }

  void _syncPollToServer() {
    final List<Map<String, dynamic>> opts = <Map<String, dynamic>>[];
    for (int i = 0; i < _pollOptCtrls.length; i++) {
      final label = _pollOptCtrls[i].text.trim();
      if (label.isNotEmpty) {
        final cmd = '!${i + 1}';
        opts.add(<String, dynamic>{
          'cmd': cmd,
          'label': label,
          'votes': _countVotesForCmd(cmd),
        });
      }
    }

    LocalObsServer.activePoll = <String, dynamic>{
      'active': _pollActive,
      'question': _pollQuestionCtrl.text.trim().isEmpty
          ? 'Votação ao Vivo'
          : _pollQuestionCtrl.text.trim(),
      'options': opts,
    };
  }

  void _resetAndStartPoll() {
    setState(() {
      _userVotes.clear();
      _pollActive = true;
      _syncPollToServer();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'Votação iniciada! O chat já pode votar com !1, !2, !3 ou !4.'),
        duration: Duration(seconds: 2),
      ),
    );
  }
  Map<String, dynamic> _windowMeta(String id) {
    switch (id) {
      case 'pulse':
        return {
          'title': 'PULSO & TELEMETRIA AO VIVO',
          'icon': Icons.sensors_rounded,
          'color': const Color(0xFF38BDF8),
        };
      case 'polls':
        return {
          'title': 'VOTAÇÕES INTERATIVAS (!1 - !4)',
          'icon': Icons.bar_chart_rounded,
          'color': const Color(0xFF10B981),
        };
      case 'alerts':
        return {
          'title': 'CONSOLA RÁPIDA DE ALERTAS',
          'icon': Icons.notifications_active_rounded,
          'color': const Color(0xFFF59E0B),
        };
      case 'music':
      default:
        return {
          'title': 'ÁUDIO & AUTO-DUCKING',
          'icon': Icons.music_note_rounded,
          'color': const Color(0xFFA855F7),
        };
    }
  }

  Widget _buildWindowCard(String id, int orderIndex, {required bool isExpanded}) {
    final meta = _windowMeta(id);
    final Color accent = meta['color'] as Color;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF11151F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isExpanded
              ? accent.withOpacity(0.75)
              : const Color(0xFF1E2536),
          width: isExpanded ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFF0D111A),
              borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
              border: Border(bottom: BorderSide(color: Color(0xFF1E2536))),
            ),
            child: Row(
              children: [
                Icon(meta['icon'] as IconData, color: accent, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    meta['title'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (!isExpanded) ...[
                  if (orderIndex > 0)
                    IconButton(
                      tooltip: 'Mover janela antes',
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 26, minHeight: 26),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          size: 12, color: Colors.white60),
                      onPressed: () => _moveWindowOrder(orderIndex, -1),
                    ),
                  if (orderIndex < _cockpitOrder.length - 1)
                    IconButton(
                      tooltip: 'Mover janela depois',
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 26, minHeight: 26),
                      icon: const Icon(Icons.arrow_forward_ios_rounded,
                          size: 12, color: Colors.white60),
                      onPressed: () => _moveWindowOrder(orderIndex, 1),
                    ),
                  const SizedBox(width: 4),
                ],
                InkWell(
                  onTap: () {
                    setState(() {
                      _expandedWindowId = isExpanded ? null : id;
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF182032),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: accent.withOpacity(0.45)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isExpanded
                              ? Icons.fullscreen_exit_rounded
                              : Icons.open_in_full_rounded,
                          size: 12.5,
                          color: accent,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isExpanded ? 'Voltar ao Cockpit' : 'Expandir',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _buildWindowBody(id, isExpanded: isExpanded),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWindowBody(String id, {required bool isExpanded}) {
    switch (id) {
      case 'pulse':
        return _buildPulseWindowBody(isExpanded: isExpanded);
      case 'polls':
        return _buildPollsWindowBody(isExpanded: isExpanded);
      case 'alerts':
        return _buildAlertsWindowBody(isExpanded: isExpanded);
      case 'music':
      default:
        return _buildMusicWindowBody(isExpanded: isExpanded);
    }
  }

  Widget _buildPulseWindowBody({required bool isExpanded}) {
    final totalViewers = LocalObsServer.platformViewers.values
        .fold<int>(0, (acc, v) => acc + v);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B0E16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF1E2536)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ESPETADORES TOTAIS',
                        style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white54)),
                    const SizedBox(height: 2),
                    Text('$totalViewers',
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF38BDF8))),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B0E16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF1E2536)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('PONTE TRANSMISSÃO',
                        style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white54)),
                    const SizedBox(height: 4),
                    Text(
                      LocalObsServer.detectedBroadcaster,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: LocalObsServer.isBroadcasterConnected
                            ? const Color(0xFF10B981)
                            : Colors.amberAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: GridView.count(
            crossAxisCount: isExpanded ? 4 : 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: isExpanded ? 2.4 : 2.8,
            children: LocalObsServer.platformViewers.entries.map((e) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B0E16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF1E2536)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(e.key,
                        style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white70)),
                    Text('${e.value}',
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white)),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildPollsWindowBody({required bool isExpanded}) {
    final totalVotes = _userVotes.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _pollQuestionCtrl,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                decoration: const InputDecoration(
                  labelText: 'Pergunta da Votação',
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(_syncPollToServer),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 15),
              label: const Text('Nova',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
              onPressed: _resetAndStartPoll,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: isExpanded ? 4 : 2,
            itemBuilder: (_, idx) {
              final cmd = '!${idx + 1}';
              final votes = _countVotesForCmd(cmd);
              final pct =
                  totalVotes > 0 ? ((votes / totalVotes) * 100).round() : 0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withOpacity(0.18),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: const Color(0xFF10B981), width: 1),
                          ),
                          child: Text(
                            cmd,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF34D399),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _pollOptCtrls[idx],
                            style: const TextStyle(fontSize: 11.5),
                            decoration: InputDecoration(
                              hintText: 'Opção ${idx + 1}',
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 6),
                              border: const OutlineInputBorder(),
                            ),
                            onChanged: (_) => setState(_syncPollToServer),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$pct% ($votes)',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF34D399),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: totalVotes > 0 ? votes / totalVotes : 0.0,
                        minHeight: 5,
                        backgroundColor: const Color(0xFF1E2536),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF10B981)),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
  Widget _buildAlertsWindowBody({required bool isExpanded}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF182236),
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFF283248)),
              ),
              icon: const Icon(Icons.person_add_rounded,
                  size: 15, color: Color(0xFF38BDF8)),
              label: const Text('Disparar Follow',
                  style: TextStyle(fontSize: 11.5)),
              onPressed: () {
                LocalObsServer.pushAlert(
                    'Novo Seguidor', 'Acabou de seguir o canal!', '');
                HellNeuralVoiceEngine.speak('Obrigado pelo follow!');
              },
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF182236),
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFF283248)),
              ),
              icon: const Icon(Icons.card_giftcard_rounded,
                  size: 15, color: Color(0xFFF59E0B)),
              label: const Text('Disparar Presente',
                  style: TextStyle(fontSize: 11.5)),
              onPressed: () {
                LocalObsServer.pushAlert(
                    'Apoiante VIP', 'Enviou um super presente!', '');
                HellNeuralVoiceEngine.speak('Muito obrigado pelo presente!');
              },
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF182236),
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFF283248)),
              ),
              icon: const Icon(Icons.star_rounded,
                  size: 15, color: Color(0xFFA855F7)),
              label: const Text('Disparar Subscritor',
                  style: TextStyle(fontSize: 11.5)),
              onPressed: () {
                LocalObsServer.pushAlert(
                    'Novo Subscritor', 'Subscreveu o canal!', '');
                HellNeuralVoiceEngine.speak('Bem-vindo aos subscritores!');
              },
            ),
          ],
        ),
        const Spacer(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Envia diretamente para /overlay/alerts',
              style: TextStyle(fontSize: 10.5, color: Colors.white38),
            ),
            TextButton.icon(
              icon: const Icon(Icons.tune_rounded, size: 15),
              label: const Text('Configurar Regras',
                  style: TextStyle(fontSize: 11)),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('Automações & Presentes')),
                      body: widget.buildOfficialAutomationsScreen(),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMusicWindowBody({required bool isExpanded}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.skip_previous_rounded,
                  color: Colors.white, size: 22),
              onPressed: () async {
                await MusicDeckController.previousTrack();
                if (mounted) setState(() {});
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: MusicDeckController.isPlayingNotifier,
              builder: (_, isPlaying, __) => IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF182236),
                ),
                icon: Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: const Color(0xFF38BDF8),
                  size: 24,
                ),
                onPressed: () async {
                  await MusicDeckController.togglePlayPause();
                  if (mounted) setState(() {});
                },
              ),
            ),
            IconButton(
              icon: const Icon(Icons.skip_next_rounded,
                  color: Colors.white, size: 22),
              onPressed: () async {
                await MusicDeckController.nextTrack();
                if (mounted) setState(() {});
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ValueListenableBuilder<String>(
                    valueListenable: MusicDeckController.currentTitleNotifier,
                    builder: (_, title, __) => Text(
                      title.isEmpty ? 'Estação DMCA-Free Pronta' : title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const Text(
                    'Auto-Ducking ativo durante voz TTS',
                    style: TextStyle(fontSize: 10.5, color: Colors.white54),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (isExpanded) ...[
          const SizedBox(height: 8),
          Expanded(child: widget.buildOfficialMusicScreen()),
        ] else
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.library_music_rounded, size: 15),
              label: const Text('Abrir Estações',
                  style: TextStyle(fontSize: 11)),
              onPressed: () => setState(() => _expandedWindowId = 'music'),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 780;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: _expandedWindowId != null
          ? _buildWindowCard(
              _expandedWindowId!,
              _cockpitOrder.indexOf(_expandedWindowId!),
              isExpanded: true,
            )
          : isWide
              ? Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildWindowCard(
                                _cockpitOrder.elementAt(0), 0,
                                isExpanded: false),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildWindowCard(
                                _cockpitOrder.elementAt(1), 1,
                                isExpanded: false),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildWindowCard(
                                _cockpitOrder.elementAt(2), 2,
                                isExpanded: false),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildWindowCard(
                                _cockpitOrder.elementAt(3), 3,
                                isExpanded: false),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    Expanded(
                      child: _buildWindowCard(_cockpitOrder.elementAt(0), 0,
                          isExpanded: false),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: _buildWindowCard(_cockpitOrder.elementAt(1), 1,
                          isExpanded: false),
                    ),
                  ],
                ),
    );
  }
}

