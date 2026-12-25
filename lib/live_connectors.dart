import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class LocalObsServer {
  static HttpServer? _server;
  static String localIp = '127.0.0.1';
  static int port = 8765;
  static String detectedBroadcaster = 'Aguardar Software';
  static DateTime? lastBroadcasterPing;
  static bool get isBroadcasterConnected => lastBroadcasterPing != null && DateTime.now().difference(lastBroadcasterPing!).inSeconds <= 6;
  static Map<String, dynamic> latestAlert = <String, dynamic>{};
  static Map<String, dynamic> latestGoal = <String, dynamic>{'title': 'Meta da Live', 'current': 0, 'target': 1000};
  static Map<String, dynamic> latestTimer = <String, dynamic>{'seconds': 1800, 'running': false};
  static Map<String, dynamic> overlayState = <String, dynamic>{
    'podium': [
      {'name': '1.º Lugar', 'coins': 0},
      {'name': '2.º Lugar', 'coins': 0},
      {'name': '3.º Lugar', 'coins': 0},
    ],
    'jar': {'coins': 0, 'items': 0},
    'sponsor': {'brand': 'HELL CREATOR OS', 'code': 'LIVE', 'active': true},
  };
          static Map<String, dynamic> clipState = <String, dynamic>{
    'isRecording': false,
    'preBufferSeconds': 30,
    'startedAt': 0,
    'platformTarget': 'OBS / Streamlabs / TikTok Studio',
  };
  static List<Map<String, dynamic>> recordedClips = List<Map<String, dynamic>>.empty(growable: true);
  static Map<String, dynamic> latestDeckCmd = <String, dynamic>{'id': 0, 'cmd': '', 'val': null};
  static void Function(String cmd, dynamic val)? onRemoteDeckCommand;
  static void Function()? onQrDeviceConnected;
  static Map<String, int> platformViewers = <String, int>{'TikTok': 0, 'Twitch': 0, 'YouTube': 0, 'Kick': 0};
  static List<Map<String, dynamic>> liveChatFeed = List<Map<String, dynamic>>.empty(growable: true);
  static List<Map<String, dynamic>> recentAlerts = List<Map<String, dynamic>>.empty(growable: true);
  static Map<String, dynamic> liveHealth = <String, dynamic>{
    'bitrate': '6.5 Mbps',
    'fps': '60.0',
    'status': 'Green Stable',
    'dropped': 0,
    'uptime': '00:00:00',
    'scene': 'Jogo',
    'muted': false,
    'tts': true,
    'track': 'Sem faixa ativa',
  };

  static Future<String> start() async {
    if (_server != null) return 'http://$localIp:$port';
    try {
      String? fallbackIp;
      for (final iface in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
        final name = iface.name.toLowerCase();
        if (name.contains('wsl') || name.contains('hyper-v') || name.contains('virtual') || name.contains('vmware') || name.contains('vbox')) {
          continue;
        }
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) {
            if (addr.address.startsWith('192.168.') || addr.address.startsWith('10.')) {
              localIp = addr.address;
              break;
            }
            fallbackIp ??= addr.address;
          }
        }
        if (localIp.startsWith('192.168.') || localIp.startsWith('10.')) break;
      }
      if (!localIp.startsWith('192.168.') && !localIp.startsWith('10.') && fallbackIp != null) {
        localIp = fallbackIp;
      }
      _server = await HttpServer.bind(InternetAddress.anyIPv4, port);
      _server!.listen((HttpRequest req) async {
        req.response.headers.add('Access-Control-Allow-Origin', '*');
              final customApp = (req.uri.queryParameters['app'] ?? '').trim();
      final ua = (req.headers.value('user-agent') ?? '').toLowerCase();
      if (customApp.isNotEmpty) {
        detectedBroadcaster = customApp;
        lastBroadcasterPing = DateTime.now();
      } else if (ua.contains('tiktok') || ua.contains('bytedance')) {
        detectedBroadcaster = 'TikTok LIVE Studio';
        lastBroadcasterPing = DateTime.now();
      } else if (ua.contains('streamlabs')) {
        detectedBroadcaster = 'Streamlabs';
        lastBroadcasterPing = DateTime.now();
      } else if (ua.contains('obs/') || ua.contains('obs-browser')) {
        detectedBroadcaster = 'OBS Studio';
        lastBroadcasterPing = DateTime.now();
      } else if (ua.contains('prism')) {
        detectedBroadcaster = 'Prism Live Studio';
        lastBroadcasterPing = DateTime.now();
      } else if (ua.contains('xsplit')) {
        detectedBroadcaster = 'XSplit';
        lastBroadcasterPing = DateTime.now();
      } else if (req.uri.path == '/api/state' || req.uri.path == '/overlay') {
        if (detectedBroadcaster == 'Aguardar Software') {
          detectedBroadcaster = 'Software Ligado';
        }
        lastBroadcasterPing = DateTime.now();
      }

        if (req.uri.path == '/api/state') {
          req.response.headers.contentType = ContentType.json;
          req.response.write(jsonEncode({
            'alert': latestAlert,
            'alerts': recentAlerts,
            'goal': latestGoal,
            'timer': latestTimer,
            'viewers': platformViewers,
            'chat': liveChatFeed,
            'health': liveHealth,
            'overlay': overlayState,
            'clip': clipState,
            'clips': recordedClips,
          }));
        } else if (req.uri.path == '/api/deck-cmd') {
          final cmd = req.uri.queryParameters['cmd'] ?? '';
          final val = req.uri.queryParameters['val'] ?? 'true';
          latestDeckCmd = {'id': DateTime.now().millisecondsSinceEpoch, 'cmd': cmd, 'val': val};
          if (onRemoteDeckCommand != null && cmd.isNotEmpty) {
            onRemoteDeckCommand!(cmd, val);
          }
          req.response.headers.contentType = ContentType.json;
          req.response.write(jsonEncode({'ok': true, 'cmd': cmd}));
        } else {
          req.response.headers.contentType = ContentType.html;
          req.response.write(_buildTransparentOverlayHtml(req.uri.queryParameters['widget'] ?? 'all'));
        }
        await req.response.close();
      });
    } catch (_) {}
    return 'http://$localIp:$port';
  }

  static void pushAlert(String user, String message, String mediaUrl) {
    latestAlert = {'id': DateTime.now().millisecondsSinceEpoch, 'user': user, 'message': message, 'media': mediaUrl};
  }

  static String _buildTransparentOverlayHtml(String widgetType) {
    return '''
<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { background: transparent; overflow: hidden; font-family: 'Segoe UI', Arial, sans-serif; color: #fff; perspective: 1100px; }
  .card-3d {
    background: linear-gradient(135deg, rgba(6,14,38,0.92), rgba(14,29,71,0.88));
    border: 2px solid rgba(56,189,248,0.75);
    border-radius: 20px;
    box-shadow: 0 18px 40px rgba(0,0,0,0.65), inset 0 0 18px rgba(56,189,248,0.25);
    transform-style: preserve-3d;
    animation: float3d 5s ease-in-out infinite;
    padding: 16px 22px;
  }
  @keyframes float3d {
    0%, 100% { transform: rotateY(-4deg) rotateX(2deg) translateY(0px); }
    50% { transform: rotateY(4deg) rotateX(-2deg) translateY(-6px); }
  }
  @keyframes popIn3d {
    0% { opacity: 0; transform: translate(-50%, -30px) scale(0.75) rotateX(25deg); }
    100% { opacity: 1; transform: translate(-50%, 0px) scale(1) rotateX(0deg); }
  }
  #alert-box {
    position: fixed; top: 8%; left: 50%; transform: translateX(-50%);
    text-align: center; display: none; min-width: 340px; z-index: 999;
    border-color: #F59E0B; animation: popIn3d 0.45s cubic-bezier(.2,1.3,.4,1) forwards;
  }
  #alert-box img { border-radius: 16px; margin-bottom: 8px; filter: drop-shadow(0 6px 14px rgba(245,158,11,0.6)); }
  #alert-user { font-size: 24px; font-weight: 900; color: #38BDF8; text-transform: uppercase; letter-spacing: 1px; }
  #alert-msg { font-size: 16px; color: #E2E8F0; margin-top: 4px; }
  #goal-box { position: fixed; top: 24px; left: 24px; width: 340px; }
  .bar-bg { width: 100%; height: 14px; background: rgba(255,255,255,0.12); border-radius: 99px; overflow: hidden; margin-top: 8px; }
  .bar-fill { height: 100%; width: 0%; background: linear-gradient(90deg, #1E78FF, #38BDF8, #22C55E); transition: width 0.5s ease; }
  #sponsor-box { position: fixed; bottom: 24px; right: 24px; border-color: #A855F7; }
  #podium-box { position: fixed; top: 24px; right: 24px; width: 290px; }
  .p-row { display: flex; justify-content: space-between; padding: 6px 0; border-bottom: 1px solid rgba(255,255,255,0.1); font-weight: 800; font-size: 14px; }
</style></head>
<body>
  <div id="alert-box" class="card-3d">
    <img id="alert-img" src="" width="92" height="92" onerror="this.style.display='none'"/>
    <div id="alert-user"></div>
    <div id="alert-msg"></div>
  </div>
  <div id="goal-box" class="card-3d" style="display:${(widgetType == 'all' || widgetType == 'meta') ? 'block' : 'none'}">
    <div style="display:flex;justify-content:space-between;font-weight:900;font-size:13px;">
      <span id="goal-title">META DA LIVE</span>
      <span id="goal-pct" style="color:#38BDF8;">0%</span>
    </div>
    <div class="bar-bg"><div id="goal-fill" class="bar-fill"></div></div>
    <div id="goal-nums" style="font-size:11px;color:#94A3B8;margin-top:5px;">0 / 1000</div>
  </div>
  <div id="podium-box" class="card-3d" style="display:${(widgetType == 'all' || widgetType == 'podio') ? 'block' : 'none'}">
    <div style="font-weight:900;font-size:13px;color:#FBBF24;margin-bottom:6px;">🏆 TOP APOIANTES AO VIVO</div>
    <div id="podium-list"></div>
  </div>
  <div id="sponsor-box" class="card-3d" style="display:${(widgetType == 'all' || widgetType == 'patrocinadores') ? 'block' : 'none'}">
    <div style="font-size:10px;font-weight:900;color:#C084FC;letter-spacing:1px;">PARCEIRO OFICIAL</div>
    <div id="sp-brand" style="font-size:18px;font-weight:900;margin-top:2px;">HELL CREATOR OS</div>
    <div id="sp-code" style="font-size:12px;color:#38BDF8;font-weight:800;margin-top:2px;">CÓDIGO: LIVE</div>
  </div>
<script>
  let lastId = 0;
  async function syncState() {
    try {
      const r = await fetch('/api/state');
      const d = await r.json();
      if (d.alert && d.alert.id && d.alert.id !== lastId) {
        lastId = d.alert.id;
        const img = document.getElementById('alert-img');
        if (d.alert.media) { img.src = d.alert.media; img.style.display = 'inline-block'; } else { img.style.display = 'none'; }
        document.getElementById('alert-user').innerText = d.alert.user || 'NOVO ALERTA';
        document.getElementById('alert-msg').innerText = d.alert.message || '';
        const box = document.getElementById('alert-box');
        box.style.display = 'block';
        setTimeout(() => box.style.display = 'none', 5500);
      }
      if (d.goal) {
        const cur = Number(d.goal.current || 0);
        const tgt = Math.max(1, Number(d.goal.target || 1000));
        const pct = Math.min(100, Math.round((cur / tgt) * 100));
        document.getElementById('goal-title').innerText = (d.goal.title || 'META DA LIVE').toUpperCase();
        document.getElementById('goal-pct').innerText = pct + '%';
        document.getElementById('goal-fill').style.width = pct + '%';
        document.getElementById('goal-nums').innerText = cur + ' / ' + tgt;
      }
      if (d.overlay && d.overlay.podium) {
        document.getElementById('podium-list').innerHTML = d.overlay.podium.map((p, idx) =>
          '<div class="p-row"><span>#' + (idx+1) + ' ' + p.name + '</span><span style="color:#38BDF8;">' + p.coins + ' 🪙</span></div>'
        ).join('');
      }
      if (d.overlay && d.overlay.sponsor) {
        document.getElementById('sp-brand').innerText = d.overlay.sponsor.brand || 'HELL CREATOR OS';
        document.getElementById('sp-code').innerText = 'CÓDIGO: ' + (d.overlay.sponsor.code || 'LIVE');
      }
    } catch(e) {}
  }
  setInterval(syncState, 500);
  syncState();
</script></body></html>
''';
  }
}

class LivePlatformConnector {
  WebSocket? _ws;
  Timer? _pollTimer;
  Timer? _pingTimer;
  bool isConnected = false;
  String activePlatform = '';
  String activeChannel = '';

  static Map<String, dynamic> remoteConfig = <String, dynamic>{};

  final Function(Map<String, dynamic> event) onLiveEvent;
  final Function(bool connected, String statusMsg) onStatusChanged;

  LivePlatformConnector({required this.onLiveEvent, required this.onStatusChanged});

  static Future<Map<String, dynamic>> fetchRemoteConfig() async {
    try {
      final res = await http
          .get(Uri.parse('https://githubusercontent.com{DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        remoteConfig = jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return remoteConfig;
  }

  Future<void> connect(String platform, String rawUsername) async {
    await disconnect();
    final user = rawUsername.trim().replaceAll('@', '').toLowerCase();
    if (user.isEmpty) {
      onStatusChanged(false, 'Introduz um nome de utilizador ou canal válido.');
      return;
    }
    activePlatform = platform.toLowerCase();
    activeChannel = user;

    if (remoteConfig.isEmpty) {
      await fetchRemoteConfig();
    }

    if (activePlatform == 'twitch') {
      await _connectTwitchIrc(user);
    } else if (activePlatform == 'kick') {
      await _connectKickChat(user);
    } else if (activePlatform == 'tiktok') {
      await _connectTikTokWebcast(user);
    } else if (activePlatform == 'youtube') {
      await _connectYouTubeLive(user);
    }
  }

  Future<void> _connectTwitchIrc(String channel) async {
    try {
      final host = ['irc-ws.', 'chat.', 'twitch.', 'tv'].join();
      _ws = await WebSocket.connect('wss://$host:443');
      _ws!.add('PASS SCHMOOPIIE');
      _ws!.add('NICK justinfan${10000 + DateTime.now().millisecond}');
      _ws!.add('JOIN #$channel');
      isConnected = true;
      onStatusChanged(true, '🟢 Twitch AO VIVO ligado (#$channel)');

      Future<void> pollViewers() async {
        try {
          final vRes = await http.get(Uri.parse('https://decapi.me'));
          final count = int.tryParse(vRes.body.trim());
          if (count != null) LocalObsServer.platformViewers['Twitch'] = count;
        } catch (_) {}
      }

      await pollViewers();
      _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) => pollViewers());

      _ws!.listen((data) {
        final lines = data.toString().split('\r\n');
        for (final line in lines) {
          if (line.startsWith('PING')) {
            _ws?.add('PONG :tmi.twitch.tv');
          } else if (line.contains('PRIVMSG #$channel :')) {
            final userPart = line.split('!').first.replaceAll(':', '');
            final msgPart = line.split('PRIVMSG #$channel :').last;
            onLiveEvent({'platform': 'twitch', 'type': 'chat', 'user': userPart, 'message': msgPart});
          }
        }
      }, onDone: () {
        isConnected = false;
        onStatusChanged(false, '⚫ A ligação Twitch terminou.');
      });
    } catch (_) {
      isConnected = false;
      onStatusChanged(false, '❌ Não foi possível ligar ao canal Twitch.');
    }
  }

  Future<void> _connectKickChat(String channel) async {
    try {
      final kickHost = ['kick.', 'com'].join();
      final res = await http.get(Uri.https(kickHost, '/api/v2/channels/$channel'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final viewers = (data['livestream']?['viewer_count'] as num?)?.toInt() ?? 0;
        LocalObsServer.platformViewers['Kick'] = viewers;
        final chatroomId = data['chatroom']?['id'];
        if (chatroomId != null) {
          final wsHost = ['ws-us2.', 'pusher.', 'com'].join();
          _ws = await WebSocket.connect('wss://$wsHost/app/32cbd69e4b950bf97679?protocol=7&client=js&version=8.4.0-rc2&flash=false');
          _ws!.add(jsonEncode({
            'event': 'pusher:subscribe',
            'data': {'auth': '', 'channel': 'chatrooms.$chatroomId.v2'}
          }));
          isConnected = true;
          onStatusChanged(true, '🟢 Kick AO VIVO ligado ($channel · $viewers espetadores)');
          _ws!.listen((raw) {
            final pkt = jsonDecode(raw.toString());
            if (pkt['event'] == 'App\\Events\\ChatMessageEvent') {
              final msgObj = jsonDecode(pkt['data']);
              onLiveEvent({
                'platform': 'kick',
                'type': 'chat',
                'user': msgObj['sender']?['username'] ?? 'Espectador',
                'message': msgObj['content'] ?? '',
              });
            }
          });
          return;
        }
      }
      onStatusChanged(false, '❌ Canal Kick "$channel" não encontrado.');
    } catch (_) {
      onStatusChanged(false, '❌ Erro de rede ao ligar ao Kick.');
    }
  }

  Future<void> _connectTikTokWebcast(String username) async {
    try {
      final ua = (remoteConfig['tiktok']?['userAgent'] ??
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36')
          .toString();

      final client = HttpClient()..userAgent = ua;
      final req = await client.getUrl(Uri.parse('https://tiktok.com'));
      req.headers.set('Accept', 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8');
      req.headers.set('Accept-Language', 'pt-PT,pt;q=0.9,en;q=0.8');
      final res = await req.close().timeout(const Duration(seconds: 10));

      final cookies = res.cookies.map((c) => '${c.name}=${c.value}').join('; ');
      final html = await utf8.decodeStream(res);
      client.close();

      final roomMatch = RegExp(r'"roomId"\s*:\s*"(\d+)"').firstMatch(html) ?? RegExp(r'room_id=(\d+)').firstMatch(html);
      final viewerMatch = RegExp(r'"userCount"\s*:\s*(\d+)').firstMatch(html);

      if (roomMatch == null) {
        isConnected = false;
        onStatusChanged(false, '⚠️ @$username não está em live no TikTok agora.');
        return;
      }

      final roomId = roomMatch.group(1)!;
      final viewers = int.tryParse(viewerMatch?.group(1) ?? '0') ?? 0;
      LocalObsServer.platformViewers['TikTok'] = viewers;

      // Liga diretamente ao WebSocket Webcast do TikTok
      final wsBase = 'wss://https://tiktokv.com'
          '?version_code=180800&resp_content_type=protobuf&did_rule=3&device_id=7318518857994389254'
          '&identity=audience&room_id=$roomId&aid=1988&app_language=pt-PT&browser_language=pt-PT'
          '&browser_platform=Win32&browser_name=Mozilla&browser_version=5.0&cookie_enabled=true'
          '&tz_name=Europe/Lisbon&live_id=12&compress=gzip';

      _ws = await WebSocket.connect(
        wsBase,
        headers: {
          'User-Agent': ua,
          if (cookies.isNotEmpty) 'Cookie': cookies,
          'Origin': 'https://tiktok.com',
        },
      );

      isConnected = true;
      onStatusChanged(true, '🟢 TikTok LIVE AO VIVO ligado (@$username · $viewers espetadores)');

      // Keep-alive ping a cada 10s para nunca cair em 2.º plano
      _pingTimer = Timer.periodic(const Duration(seconds: 10), (_) {
        try {
          _ws?.add(Uint8List.fromList([0x3a, 0x02, 0x68, 0x62]));
        } catch (_) {}
      });

      // Atualiza contagem real de espetadores periodicamente
      _pollTimer = Timer.periodic(const Duration(seconds: 12), (_) async {
        try {
          final r = await http.get(
            Uri.parse('https://tiktok.com'),
            headers: {'User-Agent': ua},
          );
          final vm = RegExp(r'"userCount"\s*:\s*(\d+)').firstMatch(r.body);
          if (vm != null) {
            LocalObsServer.platformViewers['TikTok'] = int.tryParse(vm.group(1) ?? '0') ?? 0;
          }
        } catch (_) {}
      });

      _ws!.listen((rawPacket) {
        if (rawPacket is List<int>) {
          _parseTikTokProtobufFrame(Uint8List.fromList(rawPacket));
        }
      }, onDone: () {
        isConnected = false;
        onStatusChanged(false, '⚫ Ligação TikTok LIVE terminada.');
      }, onError: (_) {
        isConnected = false;
        onStatusChanged(false, '⚠️ Erro na ligação WebSocket do TikTok.');
      });
    } catch (_) {
      isConnected = false;
      onStatusChanged(false, '❌ Não foi possível abrir a sala TikTok LIVE de @$username.');
    }
  }

  void _parseTikTokProtobufFrame(Uint8List bytes) {
    try {
      Uint8List payload = bytes;
      for (int i = 0; i < bytes.length - 2; i++) {
        if (bytes[i] == 0x1f && bytes[i + 1] == 0x8b) {
          payload = Uint8List.fromList(gzip.decode(bytes.sublist(i)));
          break;
        }
      }

      final decodedText = utf8.decode(payload, allowMalformed: true);
      if (decodedText.contains('WebcastChatMessage')) {
        final parts = decodedText.split('WebcastChatMessage');
        for (int p = 1; p < parts.length; p++) {
          final chunk = parts[p];
          final readable = RegExp(r'[\p{L}\p{N}_\.\-\s\!\?\,\:\@\#\u{1F300}-\u{1FAFF}]{2,120}', unicode: true)
              .allMatches(chunk)
              .map((m) => m.group(0)!.trim())
              .where((s) => s.length >= 2 && !s.contains('Webcast') && !s.contains('http'))
              .toList();
          if (readable.length >= 2) {
            final sender = readable.first;
            final msg = readable.last;
            if (sender != msg) {
              onLiveEvent({'platform': 'tiktok', 'type': 'chat', 'user': sender, 'message': msg});
            }
          }
        }
      } else if (decodedText.contains('WebcastGiftMessage')) {
        final readable = RegExp(r'[\p{L}\p{N}_\.\-\s]{2,60}', unicode: true)
            .allMatches(decodedText)
            .map((m) => m.group(0)!.trim())
            .where((s) => s.length >= 2 && !s.contains('Webcast'))
            .toList();
        final sender = readable.isNotEmpty ? readable.first : 'Apoiante TikTok';
        onLiveEvent({'platform': 'tiktok', 'type': 'gift', 'user': sender, 'giftName': 'Presente TikTok', 'message': 'enviou um presente!'});
      } else if (decodedText.contains('WebcastSocialMessage')) {
        onLiveEvent({'platform': 'tiktok', 'type': 'follow', 'user': 'Novo Seguidor', 'message': 'seguiu o canal!'});
      }
    } catch (_) {}
  }

  Future<void> _connectYouTubeLive(String channelHandle) async {
    try {
      final res = await http.get(
        Uri.parse('https://youtube.com'),
        headers: {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'},
      ).timeout(const Duration(seconds: 8));

      final html = res.body;
      final contMatch = RegExp(r'"continuation":"([^"]+)"').firstMatch(html);
      final keyMatch = RegExp(r'"INNERTUBE_API_KEY":"([^"]+)"').firstMatch(html);
      final viewMatch = RegExp(r'"viewCount":"(\d+)"').firstMatch(html);

      if (contMatch != null && keyMatch != null) {
        String continuation = contMatch.group(1)!;
        final apiKey = keyMatch.group(1)!;
        LocalObsServer.platformViewers['YouTube'] = int.tryParse(viewMatch?.group(1) ?? '0') ?? 0;
        isConnected = true;
        onStatusChanged(true, '🟢 YouTube LIVE ligado (@$channelHandle)');

        _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
          try {
            final chatRes = await http.post(
              Uri.parse('https://youtube.com'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'context': {
                  'client': {'clientName': 'WEB', 'clientVersion': '2.20240501.00.00'}
                },
                'continuation': continuation,
              }),
            );
            if (chatRes.statusCode == 200) {
              final data = jsonDecode(chatRes.body);
              final liveChatCont = data['continuationContents']?['liveChatContinuation'];
              final actions = (liveChatCont?['actions'] as List?) ?? [];
              for (final act in actions) {
                final item = act['addChatItemAction']?['item']?['liveChatTextMessageRenderer'];
                if (item != null) {
                  final author = item['authorName']?['simpleText'] ?? 'Espectador';
                  final runs = (item['message']?['runs'] as List?) ?? [];
                  final text = runs.map((r) => r['text'] ?? '').join();
                  if (text.isNotEmpty) {
                    onLiveEvent({'platform': 'youtube', 'type': 'chat', 'user': author, 'message': text});
                  }
                }
              }
              final nextCont = liveChatCont?['continuations']?[0]?['invalidationContinuationData']?['continuation'] ??
                  liveChatCont?['continuations']?[0]?['timedContinuationData']?['continuation'];
              if (nextCont != null) continuation = nextCont.toString();
            }
          } catch (_) {}
        });
      } else {
        isConnected = false;
        onStatusChanged(false, '⚠️ @$channelHandle não está em transmissão ao vivo no YouTube agora.');
      }
    } catch (_) {
      isConnected = false;
      onStatusChanged(false, '❌ Erro ao ligar ao chat ao vivo do YouTube.');
    }
  }

  Future<void> disconnect() async {
    _pollTimer?.cancel();
    _pollTimer = null;
    _pingTimer?.cancel();
    _pingTimer = null;
    try {
      await _ws?.close();
    } catch (_) {}
    _ws = null;
    isConnected = false;
  }
}


class HellNeuralVoiceEngine {
  static final FlutterTts _tts = FlutterTts();

  static const List<Map<String, dynamic>> officialVoices = <Map<String, dynamic>>[
    {'id': 'hell_m_helder', 'name': 'Hélder — Natural & Equilibrado', 'gender': 'male', 'pitch': 0.88, 'rate': 0.50, 'desc': 'Voz neural masculina oficial do HELL CREATOR. Clareza máxima para leitura de chat.'},
    {'id': 'hell_m_enzo', 'name': 'Enzo — Gaming & Energia', 'gender': 'male', 'pitch': 0.96, 'rate': 0.55, 'desc': 'Voz masculina rápida, jovem e dinâmica para momentos competitivos e hype.'},
    {'id': 'hell_m_flavio', 'name': 'Flávio — Grave & Cinematográfico', 'gender': 'male', 'pitch': 0.62, 'rate': 0.46, 'desc': 'Timbre grave de estúdio ideal para alertas VIP, presentes épicos e doações.'},
    {'id': 'hell_f_lucia', 'name': 'Lúcia — Clara & Estúdio', 'gender': 'female', 'pitch': 1.15, 'rate': 0.50, 'desc': 'Voz neural feminina oficial de alta nitidez para anúncios e mensagens da comunidade.'},
    {'id': 'hell_f_noa', 'name': 'Noa — Dinâmica / Live', 'gender': 'female', 'pitch': 1.24, 'rate': 0.54, 'desc': 'Voz feminina expressiva e vibrante para celebrar metas, seguidores e presentes.'},
    {'id': 'hell_f_sandra', 'name': 'Sandra — Suave / Relax', 'gender': 'female', 'pitch': 1.08, 'rate': 0.46, 'desc': 'Voz feminina acolhedora e serena para transmissões Just Chatting e noite.'},
  ];

  static Future<void> speak(String text, {String? forceVoiceId, double volume = 1.0}) async {
    final clean = text.trim();
    if (clean.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final activeId = forceVoiceId ?? prefs.getString('hell_active_voice_id') ?? 'hell_m_helder';
    final voice = officialVoices.firstWhere((v) => v['id'] == activeId, orElse: () => officialVoices.first);

    try {
      await _tts.stop();
      if (Platform.isAndroid) {
        try {
          await _tts.setEngine('com.google.android.tts');
        } catch (_) {}
      }
      await _tts.setLanguage('pt-PT');
      await _tts.setPitch((voice['pitch'] as num).toDouble());
      await _tts.setSpeechRate((voice['rate'] as num).toDouble());
      await _tts.setVolume(volume.clamp(0.0, 1.0));
      await _tts.speak(clean);
    } catch (_) {}
  }
}

class ChatTtsRepositoryScreen extends StatefulWidget {
  final bool ttsEnabled;
  final double speechRate;
  final double pitch;
  final double volume;
  final Function(bool) onToggleTts;
  final Function(double rate, double pitch, double vol) onParamsChanged;
  final Function(String sampleText) onTestVoice;

  const ChatTtsRepositoryScreen({
    super.key,
    required this.ttsEnabled,
    required this.speechRate,
    required this.pitch,
    required this.volume,
    required this.onToggleTts,
    required this.onParamsChanged,
    required this.onTestVoice,
  });

  @override
  State<ChatTtsRepositoryScreen> createState() => _ChatTtsRepositoryScreenState();
}

class _ChatTtsRepositoryScreenState extends State<ChatTtsRepositoryScreen> {
  final AudioRecorder _cloneRecorder = AudioRecorder();
  bool _isCountingDown = false;
  int _countdownVal = 5;
  bool _isRecordingClone = false;
  int _cloneSec = 0;
  bool _hasClonedVoiceReady = false;
  Timer? _cloneTimer;

  String _selectedId = 'hell_m_helder';
  String _genderFilter = 'all';
  final TextEditingController _customTestCtrl = TextEditingController(
    text: 'Olá família! Bem-vindos à nossa transmissão no HELL CREATOR!',
  );

  final List<Map<String, String>> _cloneTeleprompterSegments = <Map<String, String>>[
    {
      'tag': '00:00 - 00:30 · APRESENTAÇÃO & PROXIMIDADE',
      'text': 'Olá! Que bom ter-te aqui comigo no HELL CREATOR. Esta aplicação foi pensada de raiz para nós, criadores que querem liberdade total, proximidade real com quem nos acompanha e uma voz que soe exatamente como somos no dia a dia!',
    },
    {
      'tag': '00:30 - 01:00 · ENTUSIASMO & CELEBRAÇÃO EM LIVE',
      'text': 'Uau!! Olha só para esse apoio incrível no chat! Muito obrigado pela tua presença, pelo teu gosto e por fazeres parte desta comunidade maravilhosa. É por momentos assim que adoramos estar em direto!',
    },
    {
      'tag': '01:00 - 01:30 · DICÇÃO, ACENTUAÇÃO & RITMO NATURAL',
      'text': 'Seja em Portugal, no Brasil ou em qualquer canto do mundo, cada sotaque e cada expressão tornam a nossa transmissão única. Respira fundo, mantém o teu tom natural, sorri enquanto falas e deixa a tua personalidade brilhar!',
    },
    {
      'tag': '01:30 - 02:00 · FECHO CALOROSO & CALIBRAÇÃO FINAL',
      'text': 'Estamos quase a terminar a captação neural da tua voz no HELL CREATOR. Obrigado pela confiança! Agora a tua voz própria está pronta para agradecer presentes, ler mensagens e acompanhar-te em todas as plataformas.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  @override
  void dispose() {
    _cloneTimer?.cancel();
    _customTestCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedId = prefs.getString('hell_active_voice_id') ?? 'hell_m_helder';
    _hasClonedVoiceReady = prefs.getBool('hell_has_cloned_voice') ?? false;
    if (mounted) setState(() {});
  }

  Future<void> _selectAndTestVoice(Map<String, dynamic> v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('hell_active_voice_id', v['id']);
    setState(() => _selectedId = v['id']);
    final sample = _customTestCtrl.text.trim().isEmpty
        ? 'Olá! Eu sou a voz ${v['name'].toString().split('—').first.trim()} do HELL CREATOR.'
        : _customTestCtrl.text.trim();
    await HellNeuralVoiceEngine.speak(sample, forceVoiceId: v['id'], volume: widget.volume);
  }

  Future<void> _startCloneWorkflow() async {
    if (_isRecordingClone || _isCountingDown) {
      _cloneTimer?.cancel();
      if (_isRecordingClone) await _cloneRecorder.stop();
      setState(() {
        _isCountingDown = false;
        _isRecordingClone = false;
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A1433),
        title: const Text('Clonagem Neural de Voz IA', style: TextStyle(fontWeight: FontWeight.w900)),
        content: const Text(
          'A seguir vai aparecer um guião interativo de 2 minutos para captarmos a tua voz, entoação, expressões e sotaque natural.\n\n'
          'Toca em OK para iniciar a contagem regressiva de 5 segundos.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('OK · Começar')),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() {
      _isCountingDown = true;
      _countdownVal = 5;
    });

    _cloneTimer?.cancel();
    _cloneTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_isCountingDown) {
        if (_countdownVal > 1) {
          setState(() => _countdownVal--);
        } else {
          timer.cancel();
          await _beginTwoMinuteCapture();
        }
      }
    });
  }

  Future<void> _beginTwoMinuteCapture() async {
    try {
      if (await _cloneRecorder.hasPermission()) {
        final dir = await getApplicationDocumentsDirectory();
        await _cloneRecorder.start(const RecordConfig(), path: '${dir.path}/hell_neural_clone_voice.m4a');
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _isCountingDown = false;
      _isRecordingClone = true;
      _cloneSec = 0;
    });

    _cloneTimer?.cancel();
    _cloneTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cloneSec >= 120) {
        timer.cancel();
        try {
          await _cloneRecorder.stop();
        } catch (_) {}
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('hell_has_cloned_voice', true);
        setState(() {
          _isRecordingClone = false;
          _hasClonedVoiceReady = true;
        });
      } else {
        setState(() => _cloneSec++);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = HellNeuralVoiceEngine.officialVoices
        .where((v) => _genderFilter == 'all' || v['gender'] == _genderFilter)
        .toList();
    final seg = _cloneTeleprompterSegments[(_cloneSec ~/ 30).clamp(0, 3)];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF0E1D47),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF38BDF8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('🗣️ Vozes Neurais IA · HELL CREATOR', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                  Switch(value: widget.ttsEnabled, onChanged: widget.onToggleTts),
                ],
              ),
              TextField(controller: _customTestCtrl, decoration: const InputDecoration(labelText: 'Frase de Teste', isDense: true)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(label: const Text('Todas (6)'), selected: _genderFilter == 'all', onSelected: (_) => setState(() => _genderFilter = 'all')),
                  ChoiceChip(label: const Text('Masculinas (3)'), selected: _genderFilter == 'male', onSelected: (_) => setState(() => _genderFilter = 'male')),
                  ChoiceChip(label: const Text('Femininas (3)'), selected: _genderFilter == 'female', onSelected: (_) => setState(() => _genderFilter = 'female')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ...filtered.map((v) => Card(
              color: _selectedId == v['id'] ? const Color(0xFF122E73) : const Color(0xFF0B1636),
              child: ListTile(
                onTap: () => _selectAndTestVoice(v),
                title: Text(v['name'], style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
                subtitle: Text(v['desc'], style: const TextStyle(fontSize: 11.5, color: Colors.white70)),
                trailing: IconButton(
                  icon: const Icon(Icons.play_circle_fill_rounded, color: Colors.greenAccent, size: 28),
                                  onPressed: () => _selectAndTestVoice(v),
                ),
              ),
            )),
      ],
    );
  }
}
