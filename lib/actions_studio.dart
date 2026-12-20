import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'app_data.dart';
import 'deck_media_search.dart';

class ActionsStudioTab extends StatefulWidget {
  final List<Map<String, dynamic>> alertsList;
  final List<Map<String, dynamic>> goalsList;
  final List<Map<String, String>> sounds;
  final AudioPlayer sfxPlayer;
  final AudioRecorder voiceRecorder;
  final bool allGiftsEnabled;
  final Function(bool) onToggleAllGifts;
  final Function(String) onSpeakVoice;
  final VoidCallback onStateChanged;

  const ActionsStudioTab({
    super.key,
    required this.alertsList,
    required this.goalsList,
    required this.sounds,
    required this.sfxPlayer,
    required this.voiceRecorder,
    required this.allGiftsEnabled,
    required this.onToggleAllGifts,
    required this.onSpeakVoice,
    required this.onStateChanged,
  });

  @override
  State<ActionsStudioTab> createState() => _ActionsStudioTabState();
}

class _ActionsStudioTabState extends State<ActionsStudioTab> {
  // Presentes Padrão & Individuais (sem 'null' e ligados ao DeckMediaHub)
  bool _defaultGiftsVoice = true;
  String _defaultGiftSound = 'sounds/tap_pulse.wav';
  final TextEditingController _defaultGiftMsgCtrl = TextEditingController(
    text: 'Muito obrigado {user} pelo presente {presente}!',
  );

  final List<Map<String, dynamic>> _individualGifts = [
    {
      'id': 'g1',
      'emoji': '🌹',
      'iconUrl': '',
      'name': 'Rosa',
      'coins': 1,
      'custom': false,
      'sound': 'sounds/tap_glass.wav',
      'soundLabel': 'Cristal HD',
      'msg': 'Obrigado {user} pela Rosa!',
    },
    {
      'id': 'g2',
      'emoji': '💖',
      'iconUrl': '',
      'name': 'Coração Neon',
      'coins': 10,
      'custom': false,
      'sound': 'sounds/tap_cyber.wav',
      'soundLabel': 'Cyber Mech',
      'msg': 'Valeu {user} pelo Coração!',
    },
    {
      'id': 'g3',
      'emoji': '🌌',
      'iconUrl': '',
      'name': 'Galáxia',
      'coins': 1000,
      'custom': true,
      'sound': 'sounds/hell_startup.wav',
      'soundLabel': 'Fanfarra HELL',
      'msg': 'Incrível {user}! Enviou uma Galáxia!',
    },
    {
      'id': 'g4',
      'emoji': '🦁',
      'iconUrl': '',
      'name': 'Leão Rei VIP',
      'coins': 29999,
      'custom': true,
      'sound': 'sounds/hell_startup.wav',
      'soundLabel': 'Fanfarra HELL',
      'msg': 'LENDÁRIO {user}! Leão Rei na arena!',
    },
  ];

  // Alertas & Regras (SE -> ENTÃO)
  bool _defaultAlertsEnabled = true;
  String _defaultAlertSound = 'sounds/tap_glass.wav';
  final TextEditingController _defaultAlertMsgCtrl = TextEditingController(
    text: 'Bem-vindo à família {user}! Obrigado pelo apoio!',
  );

  final List<Map<String, dynamic>> _automationRules = [
    {'when': 'Novo Seguidor', 'then': 'Anunciar nome por voz TTS + Som Cristalino', 'active': true},
    {'when': 'Presente Especial (>= 500 coins)', 'then': 'Alerta Prioritário + Voz VIP', 'active': true},
    {'when': 'Comando Chat: !apoio / !kofi', 'then': 'Mostrar cartão de apoio na live', 'active': true},
    {'when': 'Apoio / Doação Recebida', 'then': 'Efeito Dourado + Agradecimento TTS', 'active': true},
  ];

  // Histórico Real da Sessão (começa vazio até ocorrer evento real)
  final List<String> _executionHistory = <String>[];

  // Métodos de Apoio & Doação (100% Personalizáveis, Privados por Defeito & Zero Dados Falsos)
  final List<Map<String, dynamic>> _supportMethods = [
    {
      'id': 'kofi',
      'platform': 'Ko-fi (Internacional · 0% Comissão)',
      'labelCtrl': TextEditingController(text: 'Pagar um Café no Ko-fi'),
      'valueCtrl': TextEditingController(),
      'hint': 'Ex: https://ko-fi.com',
      'iconUrl': '',
      'fallbackIcon': Icons.coffee_rounded,
      'isPublic': true,
    },
    {
      'id': 'paypal',
      'platform': 'PayPal.me',
      'labelCtrl': TextEditingController(text: 'Apoio Direto PayPal'),
      'valueCtrl': TextEditingController(),
      'hint': 'Ex: paypal.me/oteunome',
      'iconUrl': '',
      'fallbackIcon': Icons.account_balance_wallet_rounded,
      'isPublic': false,
    },
    {
      'id': 'mbway',
      'platform': 'MB WAY (Portugal)',
      'labelCtrl': TextEditingController(text: 'Apoio Rápido MB WAY'),
      'valueCtrl': TextEditingController(),
      'hint': 'Número de telemóvel (mantém Privado se preferires)',
      'iconUrl': '',
      'fallbackIcon': Icons.phone_android_rounded,
      'isPublic': false,
    },
    {
      'id': 'revolut',
      'platform': 'Revolut',
      'labelCtrl': TextEditingController(text: 'Apoio Revolut'),
      'valueCtrl': TextEditingController(),
      'hint': 'Ex: revolut.me/oteunome',
      'iconUrl': '',
      'fallbackIcon': Icons.currency_exchange_rounded,
      'isPublic': false,
    },
    {
      'id': 'pix',
      'platform': 'PIX (Brasil)',
      'labelCtrl': TextEditingController(text: 'Apoio Instantâneo PIX'),
      'valueCtrl': TextEditingController(),
      'hint': 'Chave aleatória ou e-mail PIX',
      'iconUrl': '',
      'fallbackIcon': Icons.qr_code_2_rounded,
      'isPublic': false,
    },
  ];

  @override
  void dispose() {
    _defaultGiftMsgCtrl.dispose();
    _defaultAlertMsgCtrl.dispose();
    for (final m in _supportMethods) {
      (m['labelCtrl'] as TextEditingController).dispose();
      (m['valueCtrl'] as TextEditingController).dispose();
    }
    super.dispose();
  }

  Future<void> _playSoundSource(String source) async {
    try {
      await widget.sfxPlayer.stop();
      if (source.startsWith('http')) {
        await widget.sfxPlayer.play(UrlSource(source));
      } else if (source.startsWith('/') || source.contains(':\\')) {
        await widget.sfxPlayer.play(DeviceFileSource(source));
      } else {
        await widget.sfxPlayer.play(AssetSource(source));
      }
    } catch (_) {}
  }

  Future<void> _testAutomation({
    required String title,
    required String soundSource,
    required String spokenText,
  }) async {
    await _playSoundSource(soundSource);
    if (_defaultGiftsVoice && spokenText.trim().isNotEmpty) {
      widget.onSpeakVoice(spokenText);
    }
    if (!mounted) return;
    setState(() {
      _executionHistory.insert(0, '${TimeOfDay.now().format(context)} · "$title" executado.');
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('▶ Executado: $title'),
        backgroundColor: const Color(0xFF1E78FF),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
  Widget _buildGiftsTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        HellCockpitWindow(
          title: 'PRESENTES PADRÃO · REGRA GLOBAL',
          icon: Icons.card_giftcard_rounded,
          accent: const Color(0xFFF43F5E),
          badge: widget.allGiftsEnabled ? 'ATIVO' : 'DESLIGADO',
          onTestPressed: () => _testAutomation(
            title: 'Presente Padrão (Rosa)',
            soundSource: _defaultGiftSound,
            spokenText: _defaultGiftMsgCtrl.text.replaceAll('{user}', 'AlexPro').replaceAll('{presente}', 'Rosa'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: const Color(0xFFF43F5E),
                title: const Text('Ativar Presentes Padrão', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Colors.white)),
                subtitle: const Text('Aplica som e agradecimento vocal automático a todos os presentes sem regra individual.', style: TextStyle(fontSize: 11, color: Colors.white70)),
                value: widget.allGiftsEnabled,
                onChanged: widget.onToggleAllGifts,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: const Color(0xFF38BDF8),
                title: const Text('Ler Agradecimento por Voz TTS', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                value: _defaultGiftsVoice,
                onChanged: (v) => setState(() => _defaultGiftsVoice = v),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _defaultGiftSound,
                decoration: const InputDecoration(labelText: 'Som de Alerta Padrão', border: OutlineInputBorder(), isDense: true),
                items: const [
                  DropdownMenuItem(value: 'sounds/tap_pulse.wav', child: Text('Pulso Néon (Estéreo)')),
                  DropdownMenuItem(value: 'sounds/tap_glass.wav', child: Text('Cristal HD (Estéreo)')),
                  DropdownMenuItem(value: 'sounds/tap_cyber.wav', child: Text('Cyber Mech (Estéreo)')),
                  DropdownMenuItem(value: 'sounds/hell_startup.wav', child: Text('Fanfarra HELL 4K')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _defaultGiftSound = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _defaultGiftMsgCtrl,
                style: const TextStyle(fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'Mensagem de Voz ({user} e {presente})',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ..._individualGifts.map((g) {
          final iconUrl = (g['iconUrl'] ?? '').toString();
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: HellCockpitWindow(
              title: '${g['emoji']} ${g['name'].toString().toUpperCase()} · ${g['coins']} MOEDAS',
              icon: Icons.auto_awesome_rounded,
              accent: const Color(0xFFA855F7),
              badge: g['custom'] == true ? 'PERSONALIZADO' : 'USA PADRÃO',
              onTestPressed: () => _testAutomation(
                title: g['name'].toString(),
                soundSource: g['sound'].toString(),
                spokenText: g['msg'].toString().replaceAll('{user}', 'SofiaLive').replaceAll('{presente}', g['name'].toString()),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (iconUrl.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Image.network(iconUrl, width: 32, height: 32, errorBuilder: (_, __, ___) => Text(g['emoji'].toString(), style: const TextStyle(fontSize: 24))),
                        ),
                      Expanded(
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeColor: const Color(0xFFA855F7),
                          title: const Text('Personalizar este presente', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                          value: g['custom'] == true,
                          onChanged: (v) => setState(() => g['custom'] = v),
                        ),
                      ),
                    ],
                  ),
                  TextFormField(
                    initialValue: g['msg'].toString(),
                    style: const TextStyle(fontSize: 12),
                    decoration: const InputDecoration(labelText: 'Agradecimento Vocal Individual', border: OutlineInputBorder(), isDense: true),
                    onChanged: (v) => g['msg'] = v,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await DeckMediaHub.openMediaPickerSheet(context, initialType: 'icon');
                            if (picked != null && mounted) {
                              setState(() {
                                g['iconUrl'] = picked.remoteUrl;
                                g['custom'] = true;
                              });
                            }
                          },
                          icon: const Icon(Icons.search_rounded, size: 15),
                          label: const Text('Ícone Online', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E78FF)),
                          onPressed: () async {
                            final picked = await DeckMediaHub.openMediaPickerSheet(
                              context,
                              initialType: 'sound',
                              previewPlayer: widget.sfxPlayer,
                            );
                            if (picked != null && mounted) {
                              setState(() {
                                g['sound'] = picked.localPath ?? picked.remoteUrl;
                                g['soundLabel'] = picked.title;
                                g['custom'] = true;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('✅ Som "${picked.title}" aplicado a ${g['name']}!')),
                              );
                            }
                          },
                          icon: const Icon(Icons.library_music_rounded, size: 15),
                          label: Text('Som: ${g['soundLabel']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAlertsAndRulesTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        HellCockpitWindow(
          title: 'ALERTAS PADRÃO · SEGUIDORES & GOSTOS',
          icon: Icons.notifications_active_rounded,
          accent: const Color(0xFF38BDF8),
          badge: _defaultAlertsEnabled ? 'ATIVO' : 'PAUSADO',
          onTestPressed: () => _testAutomation(
            title: 'Novo Seguidor',
            soundSource: _defaultAlertSound,
            spokenText: _defaultAlertMsgCtrl.text.replaceAll('{user}', 'CarlosPT'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: const Color(0xFF38BDF8),
                title: const Text('Ativar Alertas Padrão', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
                subtitle: const Text('Configuração mestre para seguidores, subscritores e partilhas.', style: TextStyle(fontSize: 11, color: Colors.white70)),
                value: _defaultAlertsEnabled,
                onChanged: (v) => setState(() => _defaultAlertsEnabled = v),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _defaultAlertSound,
                decoration: const InputDecoration(labelText: 'Som de Alerta Padrão', border: OutlineInputBorder(), isDense: true),
                items: const [
                  DropdownMenuItem(value: 'sounds/tap_glass.wav', child: Text('Cristal HD (Estéreo)')),
                  DropdownMenuItem(value: 'sounds/tap_pulse.wav', child: Text('Pulso Néon (Estéreo)')),
                  DropdownMenuItem(value: 'sounds/tap_zerog.wav', child: Text('Zero-G Synth (Estéreo)')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _defaultAlertSound = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _defaultAlertMsgCtrl,
                style: const TextStyle(fontSize: 12),
                decoration: const InputDecoration(labelText: 'Mensagem de Voz Padrão ({user})', border: OutlineInputBorder(), isDense: true),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        HellCockpitWindow(
          title: 'REGRAS AUTOMÁTICAS · QUANDO X -> FAZ Y',
          icon: Icons.account_tree_rounded,
          accent: const Color(0xFFA855F7),
          badge: '${_automationRules.length} REGRAS',
          onTestPressed: () => _testAutomation(
            title: 'Motor de Regras Ao Vivo',
            soundSource: 'sounds/tap_cyber.wav',
            spokenText: 'Regras automáticas ativas na transmissão!',
          ),
          child: Column(
            children: _automationRules.map((r) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF04091A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFA855F7).withOpacity(0.45)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('QUANDO: ${r['when']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, color: Color(0xFF38BDF8))),
                          Text('FAZ: ${r['then']}', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                        ],
                      ),
                    ),
                    Switch(
                      activeColor: const Color(0xFFA855F7),
                      value: r['active'] == true,
                      onChanged: (v) => setState(() => r['active'] = v),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        HellCockpitWindow(
          title: 'HISTÓRICO DA SESSÃO ATUAL',
          icon: Icons.history_rounded,
          accent: const Color(0xFF38BDF8),
          badge: 'TEMPO REAL',
          child: _executionHistory.isEmpty
              ? const Text('Nenhuma automação disparada nesta sessão ainda.', style: TextStyle(fontSize: 11.5, color: Colors.white54))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _executionHistory.take(10).map((h) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('• $h', style: const TextStyle(fontSize: 11.5, color: Colors.white70)),
                  )).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildDonationsTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withOpacity(0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF10B981).withOpacity(0.55)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_user_rounded, color: Color(0xFF10B981), size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'PRIVACIDADE & CONTROLO TOTAL: Todos os dados ficam guardados apenas no teu aparelho. Cada método começa PRIVADO por defeito — ativa "Público no Overlay" apenas nos links que quiseres exibir na live (recomendado: Ko-fi). O HELL CREATOR OS não processa pagamentos nem cobra comissões.',
                  style: TextStyle(fontSize: 11, color: Colors.white70, height: 1.35),
                ),
              ),
            ],
          ),
        ),
        ..._supportMethods.map((m) {
          final isPublic = m['isPublic'] == true;
          final iconUrl = (m['iconUrl'] ?? '').toString();
          final labelCtrl = m['labelCtrl'] as TextEditingController;
          final valueCtrl = m['valueCtrl'] as TextEditingController;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: HellCockpitWindow(
              title: m['platform'].toString().toUpperCase(),
              icon: m['fallbackIcon'] as IconData,
              accent: isPublic ? const Color(0xFF10B981) : Colors.blueGrey,
              badge: isPublic ? 'PÚBLICO NO OVERLAY' : 'PRIVADO (OCULTO)',
              onTestPressed: () {
                final val = valueCtrl.text.trim();
                _testAutomation(
                  title: 'Apoio · ${labelCtrl.text}',
                  soundSource: 'sounds/hell_startup.wav',
                  spokenText: val.isEmpty
                      ? 'Obrigado pelo apoio ao canal através de ${labelCtrl.text}!'
                      : 'Obrigado pelo apoio! Link ativo: ${labelCtrl.text}.',
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () async {
                          final picked = await DeckMediaHub.openMediaPickerSheet(context, initialType: 'icon');
                          if (picked != null && mounted) {
                            setState(() => m['iconUrl'] = picked.remoteUrl);
                          }
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFF04091A),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.5)),
                          ),
                          child: iconUrl.isNotEmpty
                              ? Padding(padding: const EdgeInsets.all(6), child: Image.network(iconUrl, fit: BoxFit.contain))
                              : Icon(m['fallbackIcon'] as IconData, color: const Color(0xFF38BDF8)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: labelCtrl,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          decoration: const InputDecoration(
                            labelText: 'Texto Personalizado (Anti-Restrição)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: valueCtrl,
                    obscureText: !isPublic,
                    style: const TextStyle(fontSize: 12),
                    decoration: InputDecoration(
                      labelText: m['hint'].toString(),
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: IconButton(
                        tooltip: 'Escolher Ícone Online',
                        icon: const Icon(Icons.search_rounded, size: 18, color: Color(0xFF38BDF8)),
                        onPressed: () async {
                          final picked = await DeckMediaHub.openMediaPickerSheet(context, initialType: 'icon');
                          if (picked != null && mounted) {
                            setState(() => m['iconUrl'] = picked.remoteUrl);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: const Color(0xFF10B981),
                    title: Text(
                      isPublic ? 'Visível no Overlay da Live (Público)' : 'Manter Privado (Oculto da Live)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: isPublic ? const Color(0xFF10B981) : Colors.white70),
                    ),
                    value: isPublic,
                    onChanged: (v) => setState(() => m['isPublic'] = v),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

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
              labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5),
              tabs: const [
                Tab(text: '🎁 Presentes'),
                Tab(text: '🔔 Alertas & Regras'),
                Tab(text: '💶 Apoios & Ko-fi'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildGiftsTab(),
                _buildAlertsAndRulesTab(),
                _buildDonationsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
