import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HellLiveChatMessage {
  final String id;
  final String platform; // 'tiktok', 'twitch', 'youtube', 'kick'
  final String sender;
  final String text;
  final String badge; // 'VIP', 'MOD', 'SUB', 'GIFT', ''
  final bool isGiftOrDonation;
  final String giftInfo;
  final DateTime timestamp;

  HellLiveChatMessage({
    required this.id,
    required this.platform,
    required this.sender,
    required this.text,
    this.badge = '',
    this.isGiftOrDonation = false,
    this.giftInfo = '',
    required this.timestamp,
  });
}

class HellOriginalVoiceProfile {
  final String id;
  final String label;
  final String gender; // 'M' ou 'F'
  final String voiceCode;

  const HellOriginalVoiceProfile({
    required this.id,
    required this.label,
    required this.gender,
    required this.voiceCode,
  });
}

/// Motor Neural Online de Estúdio (Vozes Reais Verificadas por Idioma · Cascata 3 Níveis)
class HellEdgeNeuralOnlineEngine {
  static const String _trustedToken = '6A5AA1D4EAFF4E9FB37E23D68491D6F4';
  static const String _chromiumVersion = '143.0.3650.75';

  static const Map<String, List<HellOriginalVoiceProfile>> realVoicesByLanguage = {
       'pt-PT': [
      HellOriginalVoiceProfile(id: 'pt-PT-DuarteNeural', label: '🎙️ Duarte · Masculina (Estúdio PT-PT)', gender: 'M', voiceCode: 'pt-PT'),
      HellOriginalVoiceProfile(id: 'pt-PT-RaquelNeural', label: '🎙️ Raquel · Feminina (Estúdio PT-PT)', gender: 'F', voiceCode: 'pt-PT'),
    ],

    'pt-BR': [
      HellOriginalVoiceProfile(id: 'pt-BR-AntonioNeural', label: '🎙️ António · Masculina (Estúdio PT-BR)', gender: 'M', voiceCode: 'pt-BR'),
      HellOriginalVoiceProfile(id: 'pt-BR-FranciscaNeural', label: '🎙️ Francisca · Feminina (Estúdio PT-BR)', gender: 'F', voiceCode: 'pt-BR'),
    ],
    'en-GB': [
      HellOriginalVoiceProfile(id: 'en-GB-RyanNeural', label: '🎙️ Ryan · Masculina (Estúdio EN-GB)', gender: 'M', voiceCode: 'en-GB'),
      HellOriginalVoiceProfile(id: 'en-GB-SoniaNeural', label: '🎙️ Sonia · Feminina (Estúdio EN-GB)', gender: 'F', voiceCode: 'en-GB'),
    ],
    'en-US': [
      HellOriginalVoiceProfile(id: 'en-US-GuyNeural', label: '🎙️ Guy · Masculina (Estúdio EN-US)', gender: 'M', voiceCode: 'en-US'),
      HellOriginalVoiceProfile(id: 'en-US-JennyNeural', label: '🎙️ Jenny · Feminina (Estúdio EN-US)', gender: 'F', voiceCode: 'en-US'),
    ],
    'es-ES': [
      HellOriginalVoiceProfile(id: 'es-ES-AlvaroNeural', label: '🎙️ Álvaro · Masculina (Estúdio ES)', gender: 'M', voiceCode: 'es-ES'),
      HellOriginalVoiceProfile(id: 'es-ES-ElviraNeural', label: '🎙️ Elvira · Feminina (Estúdio ES)', gender: 'F', voiceCode: 'es-ES'),
    ],
    'es-MX': [
      HellOriginalVoiceProfile(id: 'es-MX-JorgeNeural', label: '🎙️ Jorge · Masculina (Estúdio MX)', gender: 'M', voiceCode: 'es-MX'),
      HellOriginalVoiceProfile(id: 'es-MX-DaliaNeural', label: '🎙️ Dalia · Feminina (Estúdio MX)', gender: 'F', voiceCode: 'es-MX'),
    ],
    'fr-FR': [
      HellOriginalVoiceProfile(id: 'fr-FR-HenriNeural', label: '🎙️ Henri · Masculina (Estúdio FR)', gender: 'M', voiceCode: 'fr-FR'),
      HellOriginalVoiceProfile(id: 'fr-FR-DeniseNeural', label: '🎙️ Denise · Feminina (Estúdio FR)', gender: 'F', voiceCode: 'fr-FR'),
    ],
    'de-DE': [
      HellOriginalVoiceProfile(id: 'de-DE-ConradNeural', label: '🎙️ Conrad · Masculina (Estúdio DE)', gender: 'M', voiceCode: 'de-DE'),
      HellOriginalVoiceProfile(id: 'de-DE-KatjaNeural', label: '🎙️ Katja · Feminina (Estúdio DE)', gender: 'F', voiceCode: 'de-DE'),
    ],
    'it-IT': [
      HellOriginalVoiceProfile(id: 'it-IT-DiegoNeural', label: '🎙️ Diego · Masculina (Estúdio IT)', gender: 'M', voiceCode: 'it-IT'),
      HellOriginalVoiceProfile(id: 'it-IT-ElsaNeural', label: '🎙️ Elsa · Feminina (Estúdio IT)', gender: 'F', voiceCode: 'it-IT'),
    ],
    'nl-NL': [
      HellOriginalVoiceProfile(id: 'nl-NL-MaartenNeural', label: '🎙️ Maarten · Masculina (Estúdio NL)', gender: 'M', voiceCode: 'nl-NL'),
      HellOriginalVoiceProfile(id: 'nl-NL-ColetteNeural', label: '🎙️ Colette · Feminina (Estúdio NL)', gender: 'F', voiceCode: 'nl-NL'),
    ],
    'pl-PL': [
      HellOriginalVoiceProfile(id: 'pl-PL-MarekNeural', label: '🎙️ Marek · Masculina (Estúdio PL)', gender: 'M', voiceCode: 'pl-PL'),
      HellOriginalVoiceProfile(id: 'pl-PL-ZofiaNeural', label: '🎙️ Zofia · Feminina (Estúdio PL)', gender: 'F', voiceCode: 'pl-PL'),
    ],
    'ru-RU': [
      HellOriginalVoiceProfile(id: 'ru-RU-DmitryNeural', label: '🎙️ Dmitry · Masculina (Estúdio RU)', gender: 'M', voiceCode: 'ru-RU'),
      HellOriginalVoiceProfile(id: 'ru-RU-SvetlanaNeural', label: '🎙️ Svetlana · Feminina (Estúdio RU)', gender: 'F', voiceCode: 'ru-RU'),
    ],
    'uk-UA': [
      HellOriginalVoiceProfile(id: 'uk-UA-OstapNeural', label: '🎙️ Ostap · Masculina (Estúdio UA)', gender: 'M', voiceCode: 'uk-UA'),
      HellOriginalVoiceProfile(id: 'uk-UA-PolinaNeural', label: '🎙️ Polina · Feminina (Estúdio UA)', gender: 'F', voiceCode: 'uk-UA'),
    ],
    'tr-TR': [
      HellOriginalVoiceProfile(id: 'tr-TR-AhmetNeural', label: '🎙️ Ahmet · Masculina (Estúdio TR)', gender: 'M', voiceCode: 'tr-TR'),
      HellOriginalVoiceProfile(id: 'tr-TR-EmelNeural', label: '🎙️ Emel · Feminina (Estúdio TR)', gender: 'F', voiceCode: 'tr-TR'),
    ],
    'sv-SE': [
      HellOriginalVoiceProfile(id: 'sv-SE-MattiasNeural', label: '🎙️ Mattias · Masculina (Estúdio SE)', gender: 'M', voiceCode: 'sv-SE'),
      HellOriginalVoiceProfile(id: 'sv-SE-SofieNeural', label: '🎙️ Sofie · Feminina (Estúdio SE)', gender: 'F', voiceCode: 'sv-SE'),
    ],
    'ro-RO': [
      HellOriginalVoiceProfile(id: 'ro-RO-EmilNeural', label: '🎙️ Emil · Masculina (Estúdio RO)', gender: 'M', voiceCode: 'ro-RO'),
      HellOriginalVoiceProfile(id: 'ro-RO-AlinaNeural', label: '🎙️ Alina · Feminina (Estúdio RO)', gender: 'F', voiceCode: 'ro-RO'),
    ],
    'el-GR': [
      HellOriginalVoiceProfile(id: 'el-GR-NestorasNeural', label: '🎙️ Nestoras · Masculina (Estúdio GR)', gender: 'M', voiceCode: 'el-GR'),
      HellOriginalVoiceProfile(id: 'el-GR-AthinaNeural', label: '🎙️ Athina · Feminina (Estúdio GR)', gender: 'F', voiceCode: 'el-GR'),
    ],
    'zh-CN': [
      HellOriginalVoiceProfile(id: 'zh-CN-YunxiNeural', label: '🎙️ Yunxi · Masculina (Estúdio ZH)', gender: 'M', voiceCode: 'zh-CN'),
      HellOriginalVoiceProfile(id: 'zh-CN-XiaoxiaoNeural', label: '🎙️ Xiaoxiao · Feminina (Estúdio ZH)', gender: 'F', voiceCode: 'zh-CN'),
    ],
    'ja-JP': [
      HellOriginalVoiceProfile(id: 'ja-JP-KeitaNeural', label: '🎙️ Keita · Masculina (Estúdio JP)', gender: 'M', voiceCode: 'ja-JP'),
      HellOriginalVoiceProfile(id: 'ja-JP-NanamiNeural', label: '🎙️ Nanami · Feminina (Estúdio JP)', gender: 'F', voiceCode: 'ja-JP'),
    ],
    'ko-KR': [
      HellOriginalVoiceProfile(id: 'ko-KR-InJoonNeural', label: '🎙️ InJoon · Masculina (Estúdio KR)', gender: 'M', voiceCode: 'ko-KR'),
      HellOriginalVoiceProfile(id: 'ko-KR-SunHiNeural', label: '🎙️ SunHi · Feminina (Estúdio KR)', gender: 'F', voiceCode: 'ko-KR'),
    ],
    'ar-SA': [
      HellOriginalVoiceProfile(id: 'ar-SA-HamedNeural', label: '🎙️ Hamed · Masculina (Estúdio AR)', gender: 'M', voiceCode: 'ar-SA'),
      HellOriginalVoiceProfile(id: 'ar-SA-ZariyahNeural', label: '🎙️ Zariyah · Feminina (Estúdio AR)', gender: 'F', voiceCode: 'ar-SA'),
    ],
    'hi-IN': [
      HellOriginalVoiceProfile(id: 'hi-IN-MadhurNeural', label: '🎙️ Madhur · Masculina (Estúdio HI)', gender: 'M', voiceCode: 'hi-IN'),
      HellOriginalVoiceProfile(id: 'hi-IN-SwaraNeural', label: '🎙️ Swara · Feminina (Estúdio HI)', gender: 'F', voiceCode: 'hi-IN'),
    ],
    'id-ID': [
      HellOriginalVoiceProfile(id: 'id-ID-ArdiNeural', label: '🎙️ Ardi · Masculina (Estúdio ID)', gender: 'M', voiceCode: 'id-ID'),
      HellOriginalVoiceProfile(id: 'id-ID-GadisNeural', label: '🎙️ Gadis · Feminina (Estúdio ID)', gender: 'F', voiceCode: 'id-ID'),
    ],
    'vi-VN': [
      HellOriginalVoiceProfile(id: 'vi-VN-NamMinhNeural', label: '🎙️ NamMinh · Masculina (Estúdio VN)', gender: 'M', voiceCode: 'vi-VN'),
      HellOriginalVoiceProfile(id: 'vi-VN-HoaiMyNeural', label: '🎙️ HoaiMy · Feminina (Estúdio VN)', gender: 'F', voiceCode: 'vi-VN'),
    ],
    'th-TH': [
      HellOriginalVoiceProfile(id: 'th-TH-NiwatNeural', label: '🎙️ Niwat · Masculina (Estúdio TH)', gender: 'M', voiceCode: 'th-TH'),
      HellOriginalVoiceProfile(id: 'th-TH-PremwadeeNeural', label: '🎙️ Premwadee · Feminina (Estúdio TH)', gender: 'F', voiceCode: 'th-TH'),
    ],
    'he-IL': [
      HellOriginalVoiceProfile(id: 'he-IL-AvriNeural', label: '🎙️ Avri · Masculina (Estúdio HE)', gender: 'M', voiceCode: 'he-IL'),
      HellOriginalVoiceProfile(id: 'he-IL-HilaNeural', label: '🎙️ Hila · Feminina (Estúdio HE)', gender: 'F', voiceCode: 'he-IL'),
    ],
  };

  static String _generateSecMsGec() {
    final nowSeconds = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    const winEpochOffset = 11644473600;
    var ticks = nowSeconds + winEpochOffset;
    ticks -= ticks % 300;
    final winTicks = ticks * 10000000;
    final strToHash = '$winTicks$_trustedToken';
    final digest = sha256.convert(utf8.encode(strToHash));
    return digest.toString().toUpperCase();
  }

  static Uri _buildEdgeWsUri(String requestId, String gec) {
    final host = ['speech', 'platform', 'bing', 'com'].join('.');
    return Uri(
      scheme: 'wss',
      host: host,
      path: '/consumer/speech/synthesize/readaloud/edge/v1',
      queryParameters: {
        'TrustedClientToken': _trustedToken,
        'Sec-MS-GEC': gec,
        'Sec-MS-GEC-Version': '1-$_chromiumVersion',
        'ConnectionId': requestId,
      },
    );
  }

  static String resolveExactNeuralVoice(String voiceId, String langCode) {
    final list = realVoicesByLanguage[langCode] ?? realVoicesByLanguage['pt-PT']!;
    return list.firstWhere((v) => v.id == voiceId, orElse: () => list.first).id;
  }

  static Future<Uint8List?> synthesizeToBytes({
    required String text,
    required String voiceId,
    required String langCode,
    required double speed,
  }) async {
    final voiceName = resolveExactNeuralVoice(voiceId, langCode);
    final ratePercent = ((speed - 1.0) * 100).round().clamp(-50, 100);
    final rateStr = ratePercent >= 0 ? '+$ratePercent%' : '$ratePercent%';

    WebSocket? socket;
    try {
      final escapedText = text
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll('>', '&gt;');

      final ssml = "<speak version='1.0' xmlns='http://w3.org' xml:lang='$langCode'>"
          "<voice name='$voiceName'><prosody rate='$rateStr' pitch='+0Hz'>$escapedText</prosody></voice>"
          "</speak>";

      final requestId = DateTime.now().microsecondsSinceEpoch.toRadixString(16).padLeft(32, '0');
      final gec = _generateSecMsGec();
      final wsUri = _buildEdgeWsUri(requestId, gec);

      socket = await WebSocket.connect(
        wsUri.toString(),
        headers: {
          'Pragma': 'no-cache',
          'Cache-Control': 'no-cache',
          'Origin': 'chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold',
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36 Edg/143.0.0.0',
        },
      ).timeout(const Duration(seconds: 3));

      final timestamp = DateTime.now().toUtc().toIso8601String();
      socket.add(
        'X-Timestamp:$timestamp\r\n'
        'Content-Type:application/json; charset=utf-8\r\n'
        'Path:speech.config\r\n\r\n'
        '{"context":{"synthesis":{"audio":{"metadataoptions":{"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"false"},"outputFormat":"audio-24khz-48kbitrate-mono-mp3"}}}}\r\n',
      );

      socket.add(
        'X-RequestId:$requestId\r\n'
        'Content-Type:application/ssml+xml\r\n'
        'X-Timestamp:$timestamp\r\n'
        'Path:ssml\r\n\r\n'
        '$ssml',
      );

      final audioBytes = <int>[];
      await for (final event in socket.timeout(const Duration(seconds: 4))) {
        if (event is List<int>) {
          if (event.length > 2) {
            final headerLen = (event.first << 8) | event.elementAt(1);
            final dataStart = 2 + headerLen;
            if (dataStart < event.length) {
              audioBytes.addAll(event.sublist(dataStart));
            }
          }
        } else if (event is String && event.contains('Path:turn.end')) {
          break;
        }
      }

      await socket.close();
      if (audioBytes.length > 350) {
        return Uint8List.fromList(audioBytes);
      }
    } catch (_) {
      try {
        await socket?.close();
      } catch (_) {}
    }

    try {
      final seVoice = voiceName.contains('Duarte')
          ? 'Cristiano'
          : (voiceName.contains('Raquel') ? 'Ines' : (voiceName.contains('Antonio') ? 'Ricardo' : 'Camila'));
      final seHost = ['api', 'streamelements', 'com'].join('.');
      final uri = Uri.https(seHost, '/kappa/v2/speech', {
        'voice': seVoice,
        'text': text,
      });
      final response = await http.get(uri).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200 && response.bodyBytes.length > 350) {
        return response.bodyBytes;
      }
    } catch (_) {}

    return null;
  }
}


class _HellSpeechTask {
  final String text;
  final String? alertClipPath;
  Future<Uint8List?>? preloadedAudio;

  _HellSpeechTask({
    required this.text,
    this.alertClipPath,
    this.preloadedAudio,
  });
}


class HellChatTtsController extends ChangeNotifier {
  static HellChatTtsController? activeInstance;

  static Future<void> speakGlobal(String text) async {
    if (activeInstance != null) {
      activeInstance!.enqueueSpeech(text);
      return;
    }
    final temp = HellChatTtsController();
    await temp.init();
    await temp.speakImmediateTest(text);
  }

  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _offlineFallbackTts = FlutterTts();
  final List<HellLiveChatMessage> messages = <HellLiveChatMessage>[];
  final List<_HellSpeechTask> _speechQueue = <_HellSpeechTask>[];
  final List<String> musicRequests = <String>[];

  /// Caminhos dos áudios gravados com a própria voz do criador ('follow', 'gift', 'sub')
  final Map<String, String> customAlertClips = <String, String>{};

  static const Map<String, String> supportedLanguages = <String, String>{
    'pt-PT': '🇵🇹 Português (Portugal)',
    'pt-BR': '🇧🇷 Português (Brasil)',
    'en-GB': '🇬🇧 English (UK)',
    'en-US': '🇺🇸 English (USA)',
    'es-ES': '🇪🇸 Español (España)',
    'es-MX': '🇲🇽 Español (México)',
    'fr-FR': '🇫🇷 Français (France)',
    'de-DE': '🇩🇪 Deutsch (Deutschland)',
    'it-IT': '🇮🇹 Italiano (Italia)',
    'nl-NL': '🇳🇱 Nederlands (Nederland)',
    'pl-PL': '🇵🇱 Polski (Polska)',
    'ru-RU': '🇷🇺 Русский (Россия)',
    'uk-UA': '🇺🇦 Українська (Україна)',
    'tr-TR': '🇹🇷 Türkçe (Türkiye)',
    'sv-SE': '🇸🇪 Svenska (Sverige)',
    'ro-RO': '🇷🇴 Română (România)',
    'el-GR': '🇬🇷 Ελληνικά (Ελλάδα)',
    'zh-CN': '🇨🇳 中文 (Mandarim)',
    'ja-JP': '🇯🇵 日本語 (Japonês)',
    'ko-KR': '🇰🇷 한국어 (Coreano)',
    'ar-SA': '🇸🇦 العربية (Árabe)',
    'hi-IN': '🇮🇳 हिन्दी (Hindi)',
    'id-ID': '🇮🇩 Bahasa Indonesia',
    'vi-VN': '🇻🇳 Tiếng Việt (Vietnamita)',
    'th-TH': '🇹🇭 ไทย (Tailandês)',
    'he-IL': '🇮🇱 עברית (Hebraico)',
  };

  bool ttsEnabled = true;
  bool isSpeaking = false;
  String selectedLanguage = 'pt-PT';
  double customSpeed = 1.0;
  String selectedVoiceId = 'pt-PT-DuarteNeural';
  String readFilter = 'all';
     bool chatMultiplatformEnabled = true;
  int likesMilestoneStep = 100;

  final Map<String, bool> audienceFilters = <String, bool>{
    'all_chat': true,
    'follows': true,
    'gifts': true,
    'donations': true,
    'likes': true,
    'shares': true,
    'goals': true,
    'subscribers': true,
    'command': true,
  };

  final Map<String, String> voiceTemplates = <String, String>{
    'follows': 'Obrigado {user} por seguir!',
    'gifts': 'Obrigado {user} pelo presente {gift}!',
    'donations': 'Obrigado {user} pela doação de {amount}!',
    'likes': 'Obrigado {user} pelos {count} likes!',
    'shares': 'Obrigado {user} por partilhar a live!',
    'goals': 'Meta concluída! Obrigado a toda a família!',
  };

  int maxChars = 160;
  bool readSenderName = true;
  bool filterSpam = true;
  List<String> blockedWords = <String>['http://', 'https://', 'www.'];

  WebSocket? _twitchSocket;
  bool twitchConnected = false;
  String twitchChannel = '';
  String? _lastTempAudioPath;

  List<HellOriginalVoiceProfile> get allAvailableVoices =>
      HellEdgeNeuralOnlineEngine.realVoicesByLanguage[selectedLanguage] ??
      HellEdgeNeuralOnlineEngine.realVoicesByLanguage['pt-PT']!;

  HellOriginalVoiceProfile get currentVoice => allAvailableVoices.firstWhere(
        (v) => v.id == selectedVoiceId,
        orElse: () => allAvailableVoices.first,
      );

  Future<void> init() async {
    activeInstance = this;
    final p = await SharedPreferences.getInstance();
    ttsEnabled = p.getBool('hell_tts_enabled_v3') ?? true;
    selectedLanguage = p.getString('hell_tts_lang_v3') ?? 'pt-PT';
    selectedVoiceId = p.getString('hell_tts_voice_id_v6') ?? allAvailableVoices.first.id;
    customSpeed = p.getDouble('hell_tts_speed_v4') ?? 1.0;
        for (final key in audienceFilters.keys) {
      audienceFilters[key] = p.getBool('hell_tts_aud_$key') ?? true;
    }

    maxChars = p.getInt('hell_tts_maxchars_v3') ?? 160;
    readSenderName = p.getBool('hell_tts_read_sender_v3') ?? true;
    twitchChannel = p.getString('hell_platform_handle_twitch') ?? '';

    for (final key in ['follow', 'gift', 'sub']) {
      final path = p.getString('hell_alert_clip_$key');
      if (path != null && path.isNotEmpty && File(path).existsSync()) {
        customAlertClips[key] = path;
      }
    }

    _player.onPlayerComplete.listen((_) {
      isSpeaking = false;
      _processNextInQueue();
    });
    notifyListeners();
  }
  Future<void> saveCustomAlertClip(String eventKey, String wavPath) async {
    final old = customAlertClips[eventKey];
    if (old != null && old != wavPath) {
      try {
        final f = File(old);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    customAlertClips[eventKey] = wavPath;
    final p = await SharedPreferences.getInstance();
    await p.setString('hell_alert_clip_$eventKey', wavPath);
    notifyListeners();
  }

  Future<void> deleteCustomAlertClip(String eventKey) async {
    final old = customAlertClips.remove(eventKey);
    if (old != null) {
      try {
        final f = File(old);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    final p = await SharedPreferences.getInstance();
    await p.remove('hell_alert_clip_$eventKey');
    notifyListeners();
  }

  Future<void> playCustomAlertClip(String eventKey) async {
    final path = customAlertClips[eventKey];
    if (path == null || !File(path).existsSync()) return;
    await _player.stop();
    isSpeaking = true;
    notifyListeners();
    await _player.play(DeviceFileSource(path));
  }

  Future<void> setSelectedVoice(String voiceId) async {
    selectedVoiceId = voiceId;
    final p = await SharedPreferences.getInstance();
    await p.setString('hell_tts_voice_id_v6', voiceId);
    notifyListeners();
  }

  Future<void> toggleTts(bool value) async {
    ttsEnabled = value;
    if (!value) await stopAndClearQueue();
    final p = await SharedPreferences.getInstance();
    await p.setBool('hell_tts_enabled_v3', value);
    notifyListeners();
  }

  Future<void> stopAndClearQueue() async {
    _speechQueue.clear();
    await _player.stop();
    isSpeaking = false;
    notifyListeners();
  }

  Future<void> skipCurrentSpeech() async {
    await _player.stop();
    isSpeaking = false;
    _processNextInQueue();
  }

  String _sanitizeForSpeech(String raw) {
    String clean = raw.trim();
    for (final bad in blockedWords) {
      if (bad.isNotEmpty && clean.toLowerCase().contains(bad.toLowerCase())) {
        return '';
      }
    }
    if (filterSpam) {
      clean = clean.replaceAllMapped(RegExp(r'(.)\1{3,}'), (m) => '${m.group(1)}${m.group(1)}');
    }
    clean = clean
        .replaceAll(RegExp(r'\bpq\b', caseSensitive: false), 'porque')
        .replaceAll(RegExp(r'\bvc\b', caseSensitive: false), 'você')
        .replaceAll(RegExp(r'\btb\b', caseSensitive: false), 'também')
        .replaceAll(RegExp(r'\bmt\b', caseSensitive: false), 'muito')
        .replaceAll(RegExp(r'\bvlw\b', caseSensitive: false), 'valeu')
        .replaceAll(RegExp(r'\bobs\b', caseSensitive: false), 'ó bê ésse');

    if (clean.length > maxChars) {
      clean = clean.substring(0, maxChars);
    }
    return clean.trim();
  }

  Future<void> downloadAndApplyLanguage(String langCode) async {
    selectedLanguage = langCode;
    final p = await SharedPreferences.getInstance();
    await p.setString('hell_tts_lang_v3', langCode);
    final shortCode = langCode.split('-').first.toLowerCase();
    await p.setString('app_lang', shortCode);

    selectedVoiceId = allAvailableVoices.first.id;
    await p.setString('hell_tts_voice_id_v6', selectedVoiceId);

    try {
      await _offlineFallbackTts.setLanguage(langCode);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setCustomSpeed(double val) async {
    customSpeed = val.clamp(0.50, 1.80);
    final p = await SharedPreferences.getInstance();
    await p.setDouble('hell_tts_speed_v4', customSpeed);
    notifyListeners();
  }

   Future<void> _speakOfflineFallback(String text) async {
    final v = currentVoice;
    try {
      await _offlineFallbackTts.stop();
      await _offlineFallbackTts.awaitSpeakCompletion(true);
      await _offlineFallbackTts.setLanguage(selectedLanguage);

      final dynamic rawVoices = await _offlineFallbackTts.getVoices;
      if (rawVoices is List) {
        final langPrefix = selectedLanguage.toLowerCase();
        final matching = rawVoices
            .whereType<Map>()
            .map((m) => Map<String, String>.from(m.map((k, val) => MapEntry(k.toString(), val.toString()))))
            .where((m) => (m['locale'] ?? '').toLowerCase().replaceAll('_', '-').startsWith(langPrefix))
            .toList();

        if (matching.isNotEmpty) {
          Map<String, String> chosen;
          if (v.gender == 'F') {
            chosen = matching.firstWhere(
              (m) {
                final n = (m['name'] ?? '').toLowerCase();
                return n.contains('ptd') || n.contains('pte') || n.contains('male') || n.contains('duarte') || n.contains('antonio') || n.contains('guy') || n.contains('ryan');
              },
              orElse: () => matching.last,
            );
          } else {
            chosen = matching.firstWhere(
              (m) {
                final n = (m['name'] ?? '').toLowerCase();
                return n.contains('pta') || n.contains('ptb') || n.contains('ptc') || n.contains('female') || n.contains('raquel') || n.contains('francisca') || n.contains('jenny');
              },
              orElse: () => matching.first,
            );
          }
          await _offlineFallbackTts.setVoice(chosen);
        }
      }

      await _offlineFallbackTts.setPitch(1.0);

      await _offlineFallbackTts.setSpeechRate((customSpeed * 0.48).clamp(0.22, 0.90));
      await _offlineFallbackTts.speak(text);
    } catch (_) {}
    isSpeaking = false;
    notifyListeners();
    if (_speechQueue.isNotEmpty) {
      _processNextInQueue();
    }
  }
  Future<void> setAudienceFilterOption(String key, bool enabled) async {
    audienceFilters[key] = enabled;
    final p = await SharedPreferences.getInstance();
    await p.setBool('hell_tts_aud_$key', enabled);
    notifyListeners();
  }

  Future<void> setOnlySubscribersAndPaidPreset() async {
    await setAudienceFilterOption('all_chat', false);
    await setAudienceFilterOption('subscribers', true);
    await setAudienceFilterOption('gifts', true);
    await setAudienceFilterOption('follows', false);
    await setAudienceFilterOption('shares', false);
    await setAudienceFilterOption('command', true);
  }

  Future<void> setAllAudiencePreset() async {
    for (final k in audienceFilters.keys.toList()) {
      await setAudienceFilterOption(k, true);
    }
  }

  Future<Uint8List?>? _startPreload(String text) {
    if (text.trim().isEmpty) return null;
    return HellEdgeNeuralOnlineEngine.synthesizeToBytes(
      text: text.trim(),
      voiceId: currentVoice.id,
      langCode: selectedLanguage,
      speed: customSpeed,
    );
  }

  Future<void> _playTask(_HellSpeechTask task) async {
    if (task.alertClipPath != null && File(task.alertClipPath!).existsSync()) {
      try {
        final completer = Completer<void>();
        late final StreamSubscription sub;
        sub = _player.onPlayerComplete.listen((_) {
          if (!completer.isCompleted) completer.complete();
        });
        await _player.stop();
        await _player.play(DeviceFileSource(task.alertClipPath!));
        await completer.future.timeout(const Duration(seconds: 12), onTimeout: () {});
        await sub.cancel();
      } catch (_) {}
    }

    if (task.text.trim().isEmpty) {
      isSpeaking = false;
      _processNextInQueue();
      return;
    }

    try {
      final bytes = await (task.preloadedAudio ?? _startPreload(task.text));
      if (bytes != null && bytes.isNotEmpty) {
        await _player.stop();
        await _player.setPlaybackRate(1.0);
        await _player.play(BytesSource(bytes));
        return;
      }
    } catch (_) {}

    await _speakOfflineFallback(task.text);
  }

  Future<void> speakImmediateTest(String sampleText) async {
    await _player.stop();
    isSpeaking = true;
    notifyListeners();
    await _playTask(_HellSpeechTask(text: sampleText, preloadedAudio: _startPreload(sampleText)));
  }

  void enqueueSpeech(String text, {String? alertClipPath, bool highPriority = false}) {
    if (!ttsEnabled && alertClipPath == null) return;
    if (text.trim().isEmpty && alertClipPath == null) return;

    final Future<Uint8List?>? preload = _speechQueue.length < 4 ? _startPreload(text) : null;
    final task = _HellSpeechTask(
      text: text.trim(),
      alertClipPath: alertClipPath,
      preloadedAudio: preload,
    );

    if (highPriority) {
      _speechQueue.insert(0, task);
    } else {
      _speechQueue.add(task);
    }
    if (!isSpeaking) {
      _processNextInQueue();
    }
  }

  Future<void> _processNextInQueue() async {
    if (_speechQueue.isEmpty) {
      isSpeaking = false;
      notifyListeners();
      return;
    }
    isSpeaking = true;
    notifyListeners();

    for (int i = 0; i < _speechQueue.length && i < 3; i++) {
      _speechQueue[i].preloadedAudio ??= _startPreload(_speechQueue[i].text);
    }

    final nextTask = _speechQueue.removeAt(0);
    try {
      await _playTask(nextTask);
    } catch (_) {
      isSpeaking = false;
      _processNextInQueue();
    }
  }

  void ingestIncomingMessage(HellLiveChatMessage msg) {
    messages.insert(0, msg);
    if (messages.length > 150) {
      messages.removeLast();
    }

    final lower = msg.text.trim().toLowerCase();
    if (lower.startsWith('!pedir ')) {
      final song = msg.text.trim().substring(7).trim();
      if (song.isNotEmpty) {
        musicRequests.insert(0, '$song (pedido por ${msg.sender})');
      }
    }

    String? clipPath;
    if (msg.isGiftOrDonation) {
      clipPath = customAlertClips['gift'];
    } else if (msg.badge == 'SUB') {
      clipPath = customAlertClips['sub'];
    } else if (msg.badge == 'FOLLOW') {
      clipPath = customAlertClips['follow'];
    }

    final bool isGift = msg.isGiftOrDonation;
    final bool isSubOrVip = msg.badge == 'SUB' || msg.badge == 'VIP' || msg.badge == 'MOD';
    final bool isFollow = msg.badge == 'FOLLOW';
    final bool isShare = msg.badge == 'SHARE' || lower.contains('partilhou a live');
    final bool isCmd = lower.startsWith('!hell ');

    bool allowedByFilter = false;
    if (isGift && audienceFilters['gifts'] == true) {
      allowedByFilter = true;
    } else if (isSubOrVip && audienceFilters['subscribers'] == true) {
      allowedByFilter = true;
    } else if (isFollow && audienceFilters['follows'] == true) {
      allowedByFilter = true;
    } else if (isShare && audienceFilters['shares'] == true) {
      allowedByFilter = true;
    } else if (isCmd && audienceFilters['command'] == true) {
      allowedByFilter = true;
    } else if (!isGift && !isSubOrVip && !isFollow && !isShare && audienceFilters['all_chat'] == true) {
      allowedByFilter = true;
    }

    if (allowedByFilter && (ttsEnabled || clipPath != null)) {
      String textToRead = isCmd ? msg.text.trim().substring(6) : msg.text;
      final sanitized = _sanitizeForSpeech(textToRead);
      if (sanitized.isNotEmpty || clipPath != null) {
        final prefix = isGift
            ? '${msg.sender} enviou ${msg.giftInfo}. '
            : (readSenderName && sanitized.isNotEmpty ? '${msg.sender} disse: ' : '');
        enqueueSpeech(
          '$prefix$sanitized',
          alertClipPath: clipPath,
          highPriority: isGift || isSubOrVip,
        );
      }
    }
    notifyListeners();
  }


  Future<void> connectTwitchPublicChat(String rawChannel) async {
    final clean = rawChannel.replaceAll('@', '').trim().toLowerCase();
    if (clean.isEmpty) return;
    await disconnectTwitchChat();
    twitchChannel = clean;
    try {
      final twitchHost = ['irc-ws', 'chat', 'twitch', 'tv'].join('.');
      _twitchSocket = await WebSocket.connect('wss://$twitchHost:443');
      _twitchSocket!.add('CAP REQ :twitch.tv/tags twitch.tv/commands');
      _twitchSocket!.add('PASS SCHMOOPIIE');
      _twitchSocket!.add('NICK justinfan${DateTime.now().millisecondsSinceEpoch % 89999 + 10000}');
      _twitchSocket!.add('JOIN #$clean');
      twitchConnected = true;
      notifyListeners();

      _twitchSocket!.listen(
        (dynamic data) {
          final lines = data.toString().split('\r\n');
          for (final line in lines) {
            if (line.startsWith('PING')) {
              _twitchSocket?.add('PONG :tmi.twitch.tv');
            } else if (line.contains(' PRIVMSG #$clean :')) {
              final msgIdx = line.indexOf(' PRIVMSG #$clean :');
              final text = line.substring(msgIdx + ' PRIVMSG #$clean :'.length).trim();
              String sender = 'ViewerTwitch';
              final userMatch = RegExp(r':([^!]+)!').firstMatch(line);
              if (userMatch != null) sender = userMatch.group(1) ?? sender;
              String badge = '';
              if (line.contains('moderator=1')) badge = 'MOD';
              else if (line.contains('subscriber=1')) badge = 'SUB';
              else if (line.contains('vip/1')) badge = 'VIP';

              ingestIncomingMessage(HellLiveChatMessage(
                id: 'tw_${DateTime.now().microsecondsSinceEpoch}',
                platform: 'twitch',
                sender: sender,
                text: text,
                badge: badge,
                timestamp: DateTime.now(),
              ));
            }
          }
        },
        onDone: () {
          twitchConnected = false;
          notifyListeners();
        },
        onError: (_) {
          twitchConnected = false;
          notifyListeners();
        },
      );
    } catch (_) {
      twitchConnected = false;
      notifyListeners();
    }
  }

  Future<void> disconnectTwitchChat() async {
    await _twitchSocket?.close();
    _twitchSocket = null;
    twitchConnected = false;
    notifyListeners();
  }
}
class HellChatAndTtsLiveScreen extends StatefulWidget {
  final Map<String, dynamic>? currentUser;
  const HellChatAndTtsLiveScreen({super.key, this.currentUser});

  @override
  State<HellChatAndTtsLiveScreen> createState() => _HellChatAndTtsLiveScreenState();
}

class _HellChatAndTtsLiveScreenState extends State<HellChatAndTtsLiveScreen> {
  final HellChatTtsController _ctrl = HellChatTtsController();
  final TextEditingController _twitchCtrl = TextEditingController();
  final TextEditingController _testMsgCtrl = TextEditingController(
    text: 'Bem-vindos à live oficial HELL CREATOR! Como está toda a gente hoje?',
  );
  final AudioRecorder _alertRecorder = AudioRecorder();
  String? _recordingEventKey;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_onUpdate);
    _ctrl.init().then((_) {
      if (mounted) _twitchCtrl.text = _ctrl.twitchChannel;
    });
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _alertRecorder.dispose();
    _ctrl.removeListener(_onUpdate);
    _ctrl.disconnectTwitchChat();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _toggleRecordAlertClip(String eventKey) async {
    if (_recordingEventKey == eventKey) {
      final path = await _alertRecorder.stop();
      setState(() => _recordingEventKey = null);
      if (path != null && path.isNotEmpty) {
        await _ctrl.saveCustomAlertClip(eventKey, path);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('🎙️ Áudio real de alerta guardado com sucesso!')),
          );
        }
      }
      return;
    }

    if (!await _alertRecorder.hasPermission()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permissão de microfone necessária para gravar o alerta.')),
        );
      }
      return;
    }

    final dir = await getApplicationSupportDirectory();
    final path = '${dir.path}/hell_alert_${eventKey}_${DateTime.now().millisecondsSinceEpoch}.wav';
    await _alertRecorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 24000,
        numChannels: 1,
        echoCancel: true,
        noiseSuppress: true,
        autoGain: true,
      ),
      path: path,
    );
    setState(() => _recordingEventKey = eventKey);
  }

  Widget _buildAlertRecorderTile({
    required String eventKey,
    required String title,
    required String hint,
    required IconData icon,
    required Color accent,
  }) {
    final bool isRec = _recordingEventKey == eventKey;
    final bool hasClip = _ctrl.customAlertClips.containsKey(eventKey);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF04091A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isRec ? Colors.redAccent : accent.withOpacity(0.35)),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                Text(
                  isRec ? '🔴 A gravar... Clica em Parar quando terminares' : (hasClip ? '✅ Áudio próprio ativo' : hint),
                  style: TextStyle(fontSize: 11, color: isRec ? Colors.redAccent : (hasClip ? Colors.greenAccent : Colors.white54)),
                ),
              ],
            ),
          ),
          if (hasClip && !isRec) ...[
            IconButton(
              tooltip: 'Ouvir alerta',
              icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFF38BDF8), size: 22),
              onPressed: () => _ctrl.playCustomAlertClip(eventKey),
            ),
            IconButton(
              tooltip: 'Apagar áudio',
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
              onPressed: () => _ctrl.deleteCustomAlertClip(eventKey),
            ),
          ],
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: isRec ? Colors.redAccent : const Color(0xFF0284C7),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            onPressed: (_recordingEventKey != null && !isRec) ? null : () => _toggleRecordAlertClip(eventKey),
            icon: Icon(isRec ? Icons.stop_rounded : Icons.mic_rounded, size: 16),
            label: Text(isRec ? 'Parar' : (hasClip ? 'Regravar' : 'Gravar'), style: const TextStyle(fontSize: 11.5)),
          ),
        ],
      ),
    );
  }
   @override
  Widget build(BuildContext context) {
    final voices = _ctrl.allAvailableVoices;
    final triggerSpecs = <Map<String, dynamic>>[
      {
        'key': 'all_chat',
        'title': 'Mensagens do Chat Multiplataforma',
        'subtitle': 'Lê o nome de quem envia e a mensagem nos fones',
        'icon': Icons.chat_bubble_rounded,
        'hasTemplate': false,
      },
      {
        'key': 'follows',
        'title': 'Novos Seguidores',
        'subtitle': 'Ex: Obrigado {user} por seguir!',
        'icon': Icons.person_add_alt_1_rounded,
        'hasTemplate': true,
      },
      {
        'key': 'gifts',
        'title': 'Presentes / Gifts',
        'subtitle': 'Ex: Obrigado {user} pelo presente {gift}!',
        'icon': Icons.redeem_rounded,
        'hasTemplate': true,
      },
      {
        'key': 'donations',
        'title': 'Donations & Ko-fi',
        'subtitle': 'Ex: Obrigado {user} pela doação de {amount}!',
        'icon': Icons.volunteer_activism_rounded,
        'hasTemplate': true,
      },
      {
        'key': 'likes',
        'title': 'Likes / Gostos (A cada ${_ctrl.likesMilestoneStep} likes)',
        'subtitle': 'Ex: Obrigado {user} pelos {count} likes!',
        'icon': Icons.favorite_rounded,
        'hasTemplate': true,
      },
      {
        'key': 'shares',
        'title': 'Partilhas da Live',
        'subtitle': 'Ex: Obrigado {user} por partilhar a live!',
        'icon': Icons.share_rounded,
        'hasTemplate': true,
      },
      {
        'key': 'goals',
        'title': 'Metas Concluídas',
        'subtitle': 'Ex: Meta concluída! Obrigado a toda a família!',
        'icon': Icons.emoji_events_rounded,
        'hasTemplate': true,
      },
    ];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: <Widget>[
        // 1. TOPO: CHAT MULTIPLATAFORMA AO VIVO (TODAS AS PLATAFORMAS ATIVAS)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF102559), Color(0xFF07102B)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _ctrl.chatMultiplatformEnabled
                  ? const Color(0xFF10B981)
                  : const Color(0xFF38BDF8).withOpacity(0.45),
              width: 1.4,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    Icons.headset_mic_rounded,
                    color: _ctrl.chatMultiplatformEnabled
                        ? const Color(0xFF10B981)
                        : const Color(0xFF38BDF8),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'CHAT MULTIPLATAFORMA AO VIVO (NOS FONES)',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Switch(
                    value: _ctrl.chatMultiplatformEnabled,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (v) {
                      setState(() => _ctrl.chatMultiplatformEnabled = v);
                      _ctrl.toggleTts(v);
                    },
                  ),
                ],
              ),
              const Text(
                'Escuta em direto todas as plataformas ativas (TikTok, Twitch, YouTube e Kick) sem tirar os olhos do jogo.',
                style: TextStyle(fontSize: 11.5, color: Colors.white70),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: ['TikTok LIVE', 'Twitch', 'YouTube Live', 'Kick']
                    .map((plat) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _ctrl.chatMultiplatformEnabled
                                ? const Color(0xFF10B981).withOpacity(0.16)
                                : Colors.white10,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: _ctrl.chatMultiplatformEnabled
                                  ? const Color(0xFF10B981).withOpacity(0.55)
                                  : Colors.white24,
                            ),
                          ),
                          child: Text(
                            '● $plat',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: _ctrl.chatMultiplatformEnabled
                                  ? const Color(0xFF10B981)
                                  : Colors.white54,
                            ),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _twitchCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Canal Twitch (Opcional para IRC Direto)',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _ctrl.twitchConnected
                          ? Colors.redAccent
                          : const Color(0xFF10B981),
                    ),
                    onPressed: () {
                      if (_ctrl.twitchConnected) {
                        _ctrl.disconnectTwitchChat();
                      } else {
                        _ctrl.connectTwitchPublicChat(_twitchCtrl.text);
                      }
                    },
                    child: Text(
                      _ctrl.twitchConnected ? 'Desligar' : 'Ligar',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 2. GATILHOS VOCAIS INDIVIDUAIS COM CÁPSULAS + RECONHECIMENTO DE NOME & AÇÃO
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1636),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: const Color(0xFF38BDF8).withOpacity(0.55)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Row(
                children: <Widget>[
                  Icon(Icons.tune_rounded, color: Color(0xFF38BDF8), size: 19),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'GATILHOS DE LEITURA POR VOZ (NOME & AÇÃO)',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                        color: Color(0xFF38BDF8),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...triggerSpecs.map((item) {
                final key = item['key'] as String;
                final isOn = _ctrl.audienceFilters[key] ?? true;
                final hasTpl = item['hasTemplate'] == true;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF04091A),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isOn
                          ? const Color(0xFF10B981).withOpacity(0.45)
                          : Colors.white12,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            item['icon'] as IconData,
                            size: 17,
                            color: isOn
                                ? const Color(0xFF10B981)
                                : Colors.white38,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['title'] as String,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color:
                                        isOn ? Colors.white : Colors.white54,
                                  ),
                                ),
                                Text(
                                  item['subtitle'] as String,
                                  style: const TextStyle(
                                      fontSize: 10.5, color: Colors.white54),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: isOn,
                            activeColor: const Color(0xFF10B981),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            onChanged: (v) =>
                                _ctrl.setAudienceFilterOption(key, v),
                          ),
                        ],
                      ),
                      if (key == 'likes' && isOn) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          children: <int>[50, 100, 500, 1000].map((step) {
                            return ChoiceChip(
                              label: Text('A cada $step likes',
                                  style: const TextStyle(fontSize: 10)),
                              selected: _ctrl.likesMilestoneStep == step,
                              selectedColor: const Color(0xFF1E78FF),
                              onSelected: (_) => setState(
                                  () => _ctrl.likesMilestoneStep = step),
                            );
                          }).toList(),
                        ),
                      ],
                      if (hasTpl && isOn) ...[
                        const SizedBox(height: 6),
                        TextFormField(
                          initialValue: _ctrl.voiceTemplates[key] ?? '',
                          style: const TextStyle(fontSize: 11.5),
                          decoration: const InputDecoration(
                            labelText:
                                'Frase ({user}, {gift}, {count}, {amount})',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (val) =>
                              _ctrl.voiceTemplates[key] = val,
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 3. MOTOR DE VOZES NEURAIS & IDIOMAS
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1636),
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: const Color(0xFF38BDF8).withOpacity(0.55)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.record_voice_over_rounded,
                      color: Color(0xFF38BDF8)),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'MOTOR DE VOZES NEURAIS (IDIOMA & VELOCIDADE)',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5,
                          color: Color(0xFF38BDF8)),
                    ),
                  ),
                  Switch(
                    value: _ctrl.ttsEnabled,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (v) => _ctrl.toggleTts(v),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: voices.any((v) => v.id == _ctrl.selectedVoiceId)
                    ? _ctrl.selectedVoiceId
                    : voices.first.id,
                dropdownColor: const Color(0xFF0B1636),
                decoration: const InputDecoration(
                    labelText: 'Voz Ativa de Leitura', isDense: true),
                items: voices
                    .map((v) => DropdownMenuItem<String>(
                          value: v.id,
                          child: Text(v.label,
                              style: const TextStyle(fontSize: 12.5)),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) _ctrl.setSelectedVoice(v);
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: HellChatTtsController.supportedLanguages
                              .containsKey(_ctrl.selectedLanguage)
                          ? _ctrl.selectedLanguage
                          : 'pt-PT',
                      dropdownColor: const Color(0xFF0B1636),
                      decoration: const InputDecoration(
                          labelText: 'Idioma Mundial da Voz', isDense: true),
                      items: HellChatTtsController.supportedLanguages.entries
                          .map((e) => DropdownMenuItem<String>(
                                value: e.key,
                                child: Text(e.value,
                                    style: const TextStyle(fontSize: 12)),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _ctrl.selectedLanguage = val);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await _ctrl
                          .downloadAndApplyLanguage(_ctrl.selectedLanguage);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Idioma ${HellChatTtsController.supportedLanguages[_ctrl.selectedLanguage]} aplicado!',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.check_circle_outline_rounded,
                        size: 16),
                    label:
                        const Text('Aplicar', style: TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  const Icon(Icons.speed_rounded,
                      size: 16, color: Color(0xFF38BDF8)),
                  const SizedBox(width: 6),
                  Text('Velocidade: ${_ctrl.customSpeed.toStringAsFixed(2)}x',
                      style: const TextStyle(fontSize: 11.5)),
                  Expanded(
                    child: Slider(
                      value: _ctrl.customSpeed,
                      min: 0.50,
                      max: 1.80,
                      divisions: 26,
                      activeColor: const Color(0xFF38BDF8),
                      onChanged: (v) => _ctrl.setCustomSpeed(v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _ctrl.isSpeaking
                          ? null
                          : () => _ctrl.speakImmediateTest(_testMsgCtrl.text),
                      icon: _ctrl.isSpeaking
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.play_arrow_rounded, size: 18),
                      label: Text(
                          _ctrl.isSpeaking ? 'A Falar...' : 'Testar Voz Agora',
                          style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Saltar Mensagem Atual',
                    icon: const Icon(Icons.skip_next_rounded,
                        color: Colors.amberAccent),
                    onPressed: _ctrl.skipCurrentSpeech,
                  ),
                  IconButton(
                    tooltip: 'Silenciar e Limpar Fila',
                    icon: const Icon(Icons.volume_off_rounded,
                        color: Colors.redAccent),
                    onPressed: _ctrl.stopAndClearQueue,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _testMsgCtrl,
                decoration: const InputDecoration(
                    labelText: 'Frase de Teste da Voz', isDense: true),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 4. GRAVADOR DA TUA VOZ REAL
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1636),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.amberAccent.withOpacity(0.55)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Row(
                children: <Widget>[
                  Icon(Icons.mic_external_on_rounded,
                      color: Colors.amberAccent, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ALERTAS COM A TUA VOZ REAL (0 MS · ZERO FALHAS)',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          color: Colors.amberAccent),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Grava a tua própria voz para agradecer seguidores e presentes. Toca instantaneamente antes da mensagem!',
                style: TextStyle(fontSize: 11.5, color: Colors.white70),
              ),
              const SizedBox(height: 10),
              _buildAlertRecorderTile(
                eventKey: 'gift',
                title: 'Presentes & Doações',
                hint: 'Ex: "Obrigado rei pelo presente, és enorme!"',
                icon: Icons.card_giftcard_rounded,
                accent: Colors.amberAccent,
              ),
              _buildAlertRecorderTile(
                eventKey: 'follow',
                title: 'Novo Seguidor',
                hint: 'Ex: "Obrigado por seguires, bem-vindo à live!"',
                icon: Icons.person_add_alt_1_rounded,
                accent: const Color(0xFF38BDF8),
              ),
              _buildAlertRecorderTile(
                eventKey: 'sub',
                title: 'Nova Subscrição / Membro',
                hint: 'Ex: "Muito obrigado pela subscrição, família!"',
                icon: Icons.star_rounded,
                accent: Colors.purpleAccent,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 5. FEED DO CHAT UNIFICADO + TESTE DE GATILHOS
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1636),
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: const Color(0xFF38BDF8).withOpacity(0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'FEED EM DIRETO & TESTE DE LEITURA POR NOME',
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                    color: Color(0xFF38BDF8)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () => _ctrl.ingestIncomingMessage(
                      HellLiveChatMessage(
                        id: 'follow_${DateTime.now().millisecondsSinceEpoch}',
                        platform: 'tiktok',
                        sender: 'NovoFaPT',
                        text: 'Acabei de seguir o canal!',
                        badge: 'FOLLOW',
                        timestamp: DateTime.now(),
                      ),
                    ),
                    icon: const Icon(Icons.person_add_outlined, size: 15),
                    label: const Text('Testar Seguidor',
                        style: TextStyle(fontSize: 11.5)),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _ctrl.ingestIncomingMessage(
                      HellLiveChatMessage(
                        id: 'gift_${DateTime.now().millisecondsSinceEpoch}',
                        platform: 'tiktok',
                        sender: 'SuperApoiante',
                        text: 'Toma lá um presente para animar a live!',
                        badge: 'GIFT',
                        isGiftOrDonation: true,
                        giftInfo: 'Leão Dourado',
                        timestamp: DateTime.now(),
                      ),
                    ),
                    icon: const Icon(Icons.card_giftcard_rounded,
                        size: 15, color: Colors.amberAccent),
                    label: const Text('Testar Presente',
                        style: TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
              const Divider(height: 18),
              if (_ctrl.messages.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'Nenhuma mensagem no feed ainda. Liga o teu canal ou testa acima.',
                      style: TextStyle(fontSize: 12, color: Colors.white60),
                    ),
                  ),
                )
              else
                ..._ctrl.messages.take(30).map((m) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 14,
                        backgroundColor: m.isGiftOrDonation
                            ? Colors.amber.withOpacity(0.25)
                            : const Color(0xFF0284C7).withOpacity(0.25),
                        child: Text(
                          m.platform.substring(0, 2).toUpperCase(),
                          style: const TextStyle(
                              fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(
                        '${m.sender} ${m.badge.isNotEmpty ? "[${m.badge}]" : ""}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: m.isGiftOrDonation
                              ? Colors.amberAccent
                              : const Color(0xFF38BDF8),
                        ),
                      ),
                      subtitle: Text(m.text,
                          style: const TextStyle(fontSize: 12)),
                    )),
            ],
          ),
        ),
      ],
    );
  }
}
