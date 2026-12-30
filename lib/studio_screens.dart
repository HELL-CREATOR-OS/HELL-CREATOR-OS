import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'chat_tts_live_engine.dart';
import 'live_connectors.dart';
import 'platform_logos.dart';
import 'music_and_social.dart';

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
            color: Color(0xFF060C1F),
            border: Border(bottom: BorderSide(color: Color(0xFF182A5A))),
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
                          selectedColor: const Color(0xFF1E78FF),
                          backgroundColor: const Color(0xFF0A1535),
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
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0E1D47), Color(0xFF060E24)],
              ),
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: const Color(0xFF1E78FF).withOpacity(0.4)),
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
                              fontWeight: FontWeight.w800,
                              color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Liga uma plataforma no topo para receber o chat em direto.',
                          style:
                              TextStyle(fontSize: 11.5, color: Colors.white60),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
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
                        const Divider(height: 10, color: Color(0xFF162859)),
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
                              color: badgeColor.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: badgeColor.withOpacity(0.6)),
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
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                  TextSpan(
                                    text: m['msg'] ?? '',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: Color(0xFFE2E8F0),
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
                        'Escrever no chat da live (ou votar !1, !2, !3, !4)...',
                    filled: true,
                    fillColor: const Color(0xFF0A1535),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF182A5A)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF182A5A)),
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

class ControlCenterScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  final Function(Map<String, dynamic>) onUserUpdated;
  final VoidCallback onLogout;
  final IO.Socket socket;
  final Map<String, String> platformHandles;
  final Map<String, bool> activePlatforms;
  final List<Map<String, String>> chatFeed;
  final List<Map<String, dynamic>> alertsFeed;
  final String syncCode;
  final bool isSecondScreenPaired;
  final String engineHost;
  final Function(String) onSendMessage;
  final VoidCallback onClearChat;
  final VoidCallback onToggleMute;
  final bool isMuted;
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
    required this.alertsFeed,
    required this.syncCode,
    required this.isSecondScreenPaired,
    required this.engineHost,
    required this.onSendMessage,
    required this.onClearChat,
    required this.onToggleMute,
    required this.isMuted,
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
  final TextEditingController _msgCtrl = TextEditingController();
  final TextEditingController _cockpitChatCtrl = TextEditingController();
  final TextEditingController _pollQuestionCtrl = TextEditingController(
    text: 'Qual o próximo desafio da live?',
  );
  final List<TextEditingController> _pollOptCtrls = <TextEditingController>[
    TextEditingController(text: 'Modo Hardcore'),
    TextEditingController(text: 'Jogar com Subscritores'),
    TextEditingController(text: ''),
    TextEditingController(text: ''),
  ];

  String _chatFilter = 'all';
  bool _autoDucking = true;
  double _ttsSpeed = 1.0;
  String? _expandedPanelId;
  int _mobileTabIndex = 0;

  bool _pollActive = true;
  final Map<String, String> _userVotes = <String, String>{};
  int _lastProcessedChatCount = 0;

  @override
  void initState() {
    super.initState();
    _syncPollToServer();
  }

  @override
  void didUpdateWidget(covariant ControlCenterScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ingestNewChatVotes();
  }

  @override
  void dispose() {
    _cockpitChatCtrl.dispose();
    _pollQuestionCtrl.dispose();
    for (final c in _pollOptCtrls) {
      c.dispose();
    }
    super.dispose();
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
    if (changed) _syncPollToServer();
  }

  int _countVotesForCmd(String cmd) =>
      _userVotes.values.where((v) => v == cmd).length;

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
  void _openPollModal() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: const Color(0xFF0A1535),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF38BDF8)),
          ),
          title: const Text('Votação ao Vivo (!1 - !4)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _pollQuestionCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Pergunta da Votação', isDense: true),
                  onChanged: (_) => setModal(_syncPollToServer),
                ),
                const SizedBox(height: 10),
                ...List.generate(4, (i) {
                  final cmd = '!${i + 1}';
                  final votes = _countVotesForCmd(cmd);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Text(cmd,
                            style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF38BDF8))),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _pollOptCtrls[i],
                            decoration: InputDecoration(
                                hintText: 'Opção ${i + 1}', isDense: true),
                            onChanged: (_) => setModal(_syncPollToServer),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('$votes v.',
                            style: const TextStyle(
                                fontSize: 11.5, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() {
                  _userVotes.clear();
                  _pollActive = true;
                  _syncPollToServer();
                });
                setModal(() {});
              },
              child: const Text('Nova / Zerar Votos',
                  style: TextStyle(color: Colors.amberAccent)),
            ),
            ElevatedButton(
              onPressed: () {
                setState(_syncPollToServer);
                Navigator.pop(ctx);
              },
              child: const Text('Concluir'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cockpitCard({
    required String id,
    required String title,
    required IconData icon,
    required Color accent,
    Widget? headerExtra,
    required Widget child,
  }) {
    final isExpanded = _expandedPanelId == id;
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E1D47), Color(0xFF060E24)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isExpanded
              ? accent.withOpacity(0.85)
              : const Color(0xFF1E78FF).withOpacity(0.35),
          width: isExpanded ? 1.5 : 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.25),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(13)),
              border: const Border(
                bottom: BorderSide(color: Color(0xFF182A5A)),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, color: accent, size: 15),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.7,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (headerExtra != null) ...[
                  headerExtra,
                  const SizedBox(width: 6),
                ],
                InkWell(
                  onTap: () => setState(
                      () => _expandedPanelId = isExpanded ? null : id),
                  borderRadius: BorderRadius.circular(7),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF102559),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                          color: const Color(0xFF38BDF8).withOpacity(0.45)),
                    ),
                    child: Text(
                      isExpanded ? 'Voltar ao Cockpit' : 'Expandir',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF38BDF8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatGeralPanel() {
    final filtered = _chatFilter == 'all'
        ? widget.chatFeed
        : widget.chatFeed
            .where((m) =>
                (m['platform'] ?? '').toLowerCase() ==
                _chatFilter.toLowerCase())
            .toList();

    return _cockpitCard(
      id: 'chat',
      title: 'CHAT GERAL',
      icon: Icons.chat_bubble_rounded,
      accent: const Color(0xFF38BDF8),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['all', 'tiktok', 'twitch', 'youtube', 'kick'].map((p) {
                final sel = _chatFilter == p;
                final label =
                    p == 'all' ? 'Todas' : p[0].toUpperCase() + p.substring(1);
                return Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: ChoiceChip(
                    label: Text(label,
                        style: const TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w800)),
                    selected: sel,
                    selectedColor: const Color(0xFF1E78FF),
                    backgroundColor: const Color(0xFF0A1535),
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _chatFilter = p),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'Aguardar mensagens do chat ao vivo...',
                      style: TextStyle(fontSize: 11.5, color: Colors.white54),
                    ),
                  )
                : ListView.builder(
                    reverse: true,
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final m = filtered[i];
                      final plat = (m['platform'] ?? 'live').toUpperCase();
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: '[$plat] ',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF38BDF8),
                                ),
                              ),
                              TextSpan(
                                text: '${m['user']}: ',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              TextSpan(
                                text: m['msg'] ?? '',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cockpitChatCtrl,
                  style: const TextStyle(fontSize: 11.5),
                  decoration: const InputDecoration(
                    hintText: 'Enviar mensagem ou !1, !2...',
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) {
                    final t = _cockpitChatCtrl.text.trim();
                    if (t.isNotEmpty) {
                      widget.onSendMessage(t);
                      _cockpitChatCtrl.clear();
                    }
                  },
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF1E78FF),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.send_rounded, size: 15),
                onPressed: () {
                  final t = _cockpitChatCtrl.text.trim();
                  if (t.isNotEmpty) {
                    widget.onSendMessage(t);
                    _cockpitChatCtrl.clear();
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAlertsLivePanel() {
    return _cockpitCard(
      id: 'alerts',
      title: 'ALERTAS EM DIRETO',
      icon: Icons.notifications_active_rounded,
      accent: const Color(0xFFF59E0B),
      child: widget.alertsFeed.isEmpty
          ? const Center(
              child: Text(
                'Sem alertas recentes. Usa "Testar Alerta" nos atalhos para simular.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: Colors.white54),
              ),
            )
          : ListView.separated(
              itemCount: widget.alertsFeed.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 8, color: Color(0xFF182A5A)),
              itemBuilder: (_, i) {
                final a = widget.alertsFeed[i];
                final user = (a['user'] ?? 'Apoiante').toString();
                final detail = (a['detail'] ?? '').toString();
                return Row(
                  children: [
                    const Icon(Icons.bolt_rounded,
                        color: Color(0xFFF59E0B), size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$user $detail',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 11.5, fontWeight: FontWeight.w800),
                          ),
                          const Text(
                            'TTS Ativo',
                            style: TextStyle(
                                fontSize: 9.5, color: Color(0xFF38BDF8)),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        LocalObsServer.pushAlert(user, detail, '');
                        HellNeuralVoiceEngine.speak('$user $detail');
                      },
                      child: const Text('Repetir',
                          style: TextStyle(
                              fontSize: 10.5, color: Color(0xFF38BDF8))),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildPulsePanel() {
    final totalViewers = LocalObsServer.platformViewers.values
        .fold<int>(0, (acc, v) => acc + v);

    return _cockpitCard(
      id: 'pulse',
      title: 'GRÁFICOS & PULSO',
      icon: Icons.bar_chart_rounded,
      accent: const Color(0xFF10B981),
      headerExtra: Text(
        '$totalViewers ao vivo',
        style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: Color(0xFF10B981)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: LocalObsServer.platformViewers.entries.map((e) {
          final pct =
              totalViewers > 0 ? (e.value / totalViewers).clamp(0.0, 1.0) : 0.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(e.key,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w800)),
                    Text('${e.value}',
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF38BDF8))),
                  ],
                ),
                const SizedBox(height: 3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 5,
                    backgroundColor: const Color(0xFF102559),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
  Widget _buildMusicPanel() {
    return _cockpitCard(
      id: 'music',
      title: 'MÚSICA & AUTO-DUCKING',
      icon: Icons.music_note_rounded,
      accent: const Color(0xFFA855F7),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: MusicDeckController.isPlayingNotifier,
                builder: (_, playing, __) => ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E78FF),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  icon: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 16),
                  label: Text(playing ? 'Pausar' : 'Tocar',
                      style: const TextStyle(fontSize: 11)),
                  onPressed: () async {
                    await MusicDeckController.togglePlayPause();
                    if (mounted) setState(() {});
                  },
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(Icons.skip_next_rounded,
                    color: Colors.white, size: 20),
                onPressed: () async {
                  await MusicDeckController.nextTrack();
                  if (mounted) setState(() {});
                },
              ),
              const SizedBox(width: 4),
              Expanded(
                child: ValueListenableBuilder<String>(
                  valueListenable: MusicDeckController.currentTitleNotifier,
                  builder: (_, title, __) => Text(
                    title.isEmpty ? 'Stream-Safe Pronta' : title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Auto-Ducking (Baixa música na voz)',
                  style: TextStyle(fontSize: 10.5, color: Colors.white70)),
              Switch(
                value: _autoDucking,
                activeColor: const Color(0xFF38BDF8),
                onChanged: (v) => setState(() => _autoDucking = v),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVoicePanel() {
    return _cockpitCard(
      id: 'voice',
      title: 'MOTOR DE VOZ & TTS',
      icon: Icons.record_voice_over_rounded,
      accent: const Color(0xFF38BDF8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Text('Velocidade:',
                  style: TextStyle(fontSize: 11, color: Colors.white70)),
              Expanded(
                child: Slider(
                  value: _ttsSpeed,
                  min: 0.6,
                  max: 1.5,
                  activeColor: const Color(0xFF38BDF8),
                  onChanged: (v) => setState(() => _ttsSpeed = v),
                ),
              ),
              Text('${_ttsSpeed.toStringAsFixed(1)}x',
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w900)),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.isMuted
                        ? Colors.redAccent
                        : const Color(0xFF102559),
                  ),
                  icon: Icon(
                      widget.isMuted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      size: 15),
                  label: Text(widget.isMuted ? 'TTS Mutado' : 'TTS Ativo',
                      style: const TextStyle(fontSize: 11)),
                  onPressed: widget.onToggleMute,
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar:
                            AppBar(title: const Text('Vozes Neurais & TTS')),
                        body: widget.buildOfficialVoiceScreen(),
                      ),
                    ),
                  );
                },
                child: const Text('Configurar', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShortcutsPanel() {
    return _cockpitCard(
      id: 'shortcuts',
      title: 'ATALHOS RÁPIDOS',
      icon: Icons.flash_on_rounded,
      accent: const Color(0xFFF59E0B),
      child: GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 2.9,
        children: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF102559),
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            icon: const Icon(Icons.notifications_active_rounded,
                size: 14, color: Color(0xFFF59E0B)),
            label: const Text('Testar Alerta',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800)),
            onPressed: () {
              LocalObsServer.pushAlert(
                  'Apoiante_VIP', 'Enviou um presente na live!', '');
              HellNeuralVoiceEngine.speak('Obrigado pelo apoio na live!');
            },
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF102559),
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            icon: Icon(
                widget.isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
                size: 14,
                color: Colors.redAccent),
            label: Text(widget.isMuted ? 'Ativar Som' : 'Mutar Som',
                style:
                    const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800)),
            onPressed: widget.onToggleMute,
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF102559),
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            icon: const Icon(Icons.cleaning_services_rounded,
                size: 14, color: Color(0xFF38BDF8)),
            label: const Text('Limpar Chat',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800)),
            onPressed: widget.onClearChat,
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF102559),
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            icon: const Icon(Icons.bar_chart_rounded,
                size: 14, color: Color(0xFF10B981)),
            label: Text('Votação (${_userVotes.length})',
                style:
                    const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800)),
            onPressed: _openPollModal,
          ),
        ],
      ),
    );
  }

  @override
    Widget _buildUnifiedCockpitView() {
    final totalViewers = LocalObsServer.platformViewers.values
        .fold<int>(0, (acc, v) => acc + v);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      children: [
        // 1. ESTADO REAL DA LIVE
        ValueListenableBuilder<String>(
          valueListenable: LivePlatformConnector.globalLiveStatusNotifier,
          builder: (_, liveStatus, __) {
            final isLive = LivePlatformConnector.globalIsLiveNotifier.value;
            final isWaiting =
                LivePlatformConnector.globalIsWaitingNotifier.value;
            final accent = isLive
                ? const Color(0xFF10B981)
                : (isWaiting
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFF38BDF8));
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF102559), Color(0xFF060E24)],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent.withOpacity(0.75)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isLive
                            ? Icons.sensors_rounded
                            : Icons.hourglass_top_rounded,
                        color: accent,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isLive
                              ? 'TRANSMISSÃO AO VIVO DETETADA'
                              : (isWaiting
                                  ? 'A AGUARDAR QUE INICIES LIVE'
                                  : 'ESTADO REAL DA LIVE'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    liveStatus,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        // 2. TELEMETRIA REAL DA SESSÃO
        Row(
          children: [
            Expanded(
              child: _mobileMetricBox(
                'Espectadores',
                '$totalViewers',
                Icons.visibility_rounded,
                const Color(0xFF38BDF8),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _mobileMetricBox(
                'Alertas',
                '${widget.alertsFeed.length}',
                Icons.notifications_active_rounded,
                const Color(0xFFF59E0B),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _mobileMetricBox(
                'Mensagens',
                '${widget.chatFeed.length}',
                Icons.forum_rounded,
                const Color(0xFF10B981),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // 3. CHAT GERAL INTEGRADO COM ÍCONES & CORES OFICIAIS
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF0A1535),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF182A5A)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.forum_rounded,
                      color: Color(0xFF38BDF8), size: 17),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'CHAT GERAL MULTIPLATAFORMA',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: Color(0xFF38BDF8),
                      ),
                    ),
                  ),
                  Text(
                    '${widget.chatFeed.length} msgs',
                    style:
                        const TextStyle(fontSize: 10.5, color: Colors.white54),
                  ),
                ],
              ),
              const Divider(height: 14, color: Colors.white12),
              if (widget.chatFeed.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'Assim que iniciares a tua live, as mensagens do TikTok, Twitch, YouTube e Kick aparecem aqui com os ícones oficiais.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, color: Colors.white54),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: widget.chatFeed.length.clamp(0, 40),
                    itemBuilder: (_, idx) {
                      final m = widget.chatFeed[idx];
                      final platRaw =
                          (m['platform'] ?? 'tiktok').toString().toLowerCase();
                      final platColor = _platformBrandColor(platRaw);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            PlatformBrandLogo(
                                platform: platRaw, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '${m['user'] ?? 'Fã'}: ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12.5,
                                        color: platColor,
                                      ),
                                    ),
                                    TextSpan(
                                      text: '${m['message'] ?? ''}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: Colors.white,
                                      ),
                                    ),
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
                    child: TextField(
                      controller: _msgCtrl,
                      style: const TextStyle(fontSize: 12.5),
                      decoration: InputDecoration(
                        hintText: 'Responder no chat geral...',
                        isDense: true,
                        filled: true,
                        fillColor: const Color(0xFF060C1F),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              const BorderSide(color: Color(0xFF182A5A)),
                        ),
                      ),
                      onSubmitted: (val) {
                        if (val.trim().isEmpty) return;
                        widget.onSendMessage(val.trim());
                        _msgCtrl.clear();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF1E78FF),
                    ),
                    icon: const Icon(Icons.send_rounded,
                        color: Colors.white, size: 18),
                    onPressed: () {
                      final val = _msgCtrl.text.trim();
                      if (val.isEmpty) return;
                      widget.onSendMessage(val);
                      _msgCtrl.clear();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 4. ALERTAS & ATALHOS RÁPIDOS DE ESTÚDIO
        SizedBox(height: 190, child: _buildAlertsLivePanel()),
        const SizedBox(height: 12),
        SizedBox(height: 190, child: _buildShortcutsPanel()),
      ],
    );
  }

  Color _platformBrandColor(String platform) {
    if (platform.contains('twitch')) return const Color(0xFFA855F7);
    if (platform.contains('youtube')) return const Color(0xFFEF4444);
    if (platform.contains('kick')) return const Color(0xFF22C55E);
    return const Color(0xFF38BDF8);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 980;
    if (isWide) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(flex: 3, child: _buildUnifiedCockpitView()),
            const SizedBox(width: 12),
            Expanded(flex: 2, child: _buildAlertsLivePanel()),
          ],
        ),
      );
    }
    return _buildUnifiedCockpitView();
  }

  Widget _mobileMetricBox(
      String label, String val, IconData icon, Color accent) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1535),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: accent),
          const SizedBox(height: 4),
          Text(val,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Colors.white)),
          Text(label,
              style: const TextStyle(fontSize: 10, color: Colors.white60)),
        ],
      ),
    );
  }
}
