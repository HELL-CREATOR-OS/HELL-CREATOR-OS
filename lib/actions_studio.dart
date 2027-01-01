import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'app_data.dart';
import 'deck_media_search.dart';
import 'live_connectors.dart';

class _StudioActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final String? badge;
  final VoidCallback? onTestPressed;
  final VoidCallback? onDeletePressed;
  final Widget child;

  const _StudioActionCard({
    required this.title,
    required this.icon,
    required this.accent,
    this.badge,
    this.onTestPressed,
    this.onDeletePressed,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF11151F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1E2536)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                Icon(icon, color: accent, size: 17),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (badge != null) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: accent.withOpacity(0.45)),
                    ),
                    child: Text(
                      badge!,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                if (onTestPressed != null)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      minimumSize: const Size(0, 28),
                      side: BorderSide(color: accent.withOpacity(0.5)),
                    ),
                    icon: Icon(Icons.play_arrow_rounded, size: 15, color: accent),
                    label: const Text(
                      'Testar',
                      style:
                          TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
                    ),
                    onPressed: onTestPressed,
                  ),
                if (onDeletePressed != null) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Eliminar este item',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: Colors.redAccent, size: 19),
                    onPressed: onDeletePressed,
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: child,
          ),
        ],
      ),
    );
  }
}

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
  static const Map<String, List<Map<String, dynamic>>>
      _officialPlatformCatalog = {
    'TikTok': [
      {'name': 'Rosa', 'coins': 1, 'unit': 'moeda'},
      {'name': 'GG', 'coins': 1, 'unit': 'moeda'},
      {'name': 'Coração com Dedos', 'coins': 5, 'unit': 'moedas'},
      {'name': 'Perfume', 'coins': 20, 'unit': 'moedas'},
      {'name': 'Donut', 'coins': 30, 'unit': 'moedas'},
      {'name': 'Coração de Mãos', 'coins': 100, 'unit': 'moedas'},
      {'name': 'Óculos de Sol', 'coins': 199, 'unit': 'moedas'},
      {'name': 'Galáxia', 'coins': 1000, 'unit': 'moedas'},
      {'name': 'Baleia', 'coins': 2150, 'unit': 'moedas'},
      {'name': 'Leão', 'coins': 29999, 'unit': 'moedas'},
      {'name': 'Universo TikTok', 'coins': 44999, 'unit': 'moedas'},
    ],
    'Twitch': [
      {'name': 'Cheer 1 Bit', 'coins': 1, 'unit': 'Bit'},
      {'name': 'Cheer 100 Bits', 'coins': 100, 'unit': 'Bits'},
      {'name': 'Cheer 500 Bits', 'coins': 500, 'unit': 'Bits'},
      {'name': 'Sub Tier 1', 'coins': 500, 'unit': 'Sub'},
      {'name': 'Gift Sub', 'coins': 500, 'unit': 'Sub'},
    ],
    'YouTube': [
      {'name': 'Super Chat Azul / Verde', 'coins': 2, 'unit': 'EUR'},
      {'name': 'Super Chat Amarelo', 'coins': 10, 'unit': 'EUR'},
      {'name': 'Super Chat Vermelho', 'coins': 50, 'unit': 'EUR'},
      {'name': 'Novo Membro', 'coins': 1, 'unit': 'Membro'},
    ],
    'Kick': [
      {'name': 'Subscrição Kick', 'coins': 1, 'unit': 'Sub'},
      {'name': 'Gifted Sub Kick', 'coins': 1, 'unit': 'Sub'},
      {'name': 'Kick Tip', 'coins': 5, 'unit': 'EUR'},
    ],
  };

  static const List<Map<String, dynamic>> _valueGroupPresets = [
    {'name': 'Grupo 1 a 10 Moedas / Bits', 'coins': 10, 'unit': 'até 10'},
    {'name': 'Grupo 11 a 100 Moedas / Bits', 'coins': 100, 'unit': '11–100'},
    {'name': 'Grupo 101 a 1.000 Moedas / Bits', 'coins': 1000, 'unit': '101–1000'},
    {'name': 'Grupo VIP +1.000 Moedas / Bits', 'coins': 5000, 'unit': '1000+'},
  ];

  final Map<String, bool> _platformGiftsEnabled = <String, bool>{
    'TikTok': true,
    'Twitch': true,
    'YouTube': true,
    'Kick': true,
  };

  bool _ttsSpeakPlatformPrefix = true;
  String _activeGiftFilterTab = 'TikTok';
  String _selectedCatalogPlatform = 'TikTok';
  String _defaultGiftSound = 'sounds/tap_pulse.wav';
  String _defaultGiftSoundLabel = 'Pulso Studio';
  String _defaultGiftMediaMode = 'platform_real';
  String _defaultGiftCustomMedia = '';
  String _defaultGiftVisualStyle = 'TikFinity Neon Glow';
  final TextEditingController _defaultGiftMsgCtrl = TextEditingController(
    text: 'Obrigado {user} por {presente}, bem-vindo à HELL FAMILY!',
  );

  final List<Map<String, dynamic>> _configuredGifts = [
    {
      'platform': 'TikTok',
      'iconUrl': '',
      'name': 'Rosa',
      'coins': 1,
      'unit': 'moeda',
      'enabled': true,
      'sound': 'sounds/tap_glass.wav',
      'soundLabel': 'Cristal HD',
      'msg': 'Obrigado {user} pela Rosa!',
    },
  ];

  final List<Map<String, dynamic>> _customGoals = [
    {
      'title': 'Meta da Live',
      'type': 'Seguidores',
      'style': 'TikFinity Neon Glow',
      'librarySource': 'Biblioteca Oficial HELL (Livre de Direitos)',
      'localOverlayPath': '',
      'target': 100,
      'current': 0,
      'enabled': true,
      'iconUrl': '',
      'sound': 'sounds/hell_startup.wav',
      'soundLabel': 'Fanfarra HELL',
    },
  ];

  static const List<Map<String, String>> _copyrightFreeGoalLibraries = [
    {
      'name': 'TikFinity Style · Barra Neon 3D',
      'author': 'HELL Open Overlay Pack (CC0 Livre)',
    },
    {
      'name': 'StreamElements Style · Barra Minimalista',
      'author': 'Open Creator Assets (CC0 Livre)',
    },
    {
      'name': 'Coração TikTok Pulsante · Contador Live',
      'author': 'HELL Open Overlay Pack (CC0 Livre)',
    },
    {
      'name': 'Termómetro Gamer RGB · Metas Diárias',
      'author': 'Open Creator Assets (CC0 Livre)',
    },
    {
      'name': 'Cápsula Dourada VIP · Subscritores',
      'author': 'HELL Open Overlay Pack (CC0 Livre)',
    },
  ];

  final List<Map<String, dynamic>> _eventAlerts = [
    {
      'id': 'follow',
      'icon': Icons.person_add_alt_1_rounded,
      'title': 'Novo Seguidor',
      'enabled': true,
      'iconUrl': '',
      'sound': 'sounds/tap_glass.wav',
      'soundLabel': 'Cristal HD',
      'msg': 'Obrigado por seguires {user}, bem-vindo à HELL FAMILY!'
    },
  ];

  String _donationCurrency = 'EUR';
  double _donationTestAmount = 5.00;
  String _donationSound = 'sounds/hell_startup.wav';
  String _donationSoundLabel = 'Fanfarra HELL';
  String _donationMediaUrl = '';
  String _donationOverlayStyle = 'Tabela Leaderboard + Alerta 3D';
  final TextEditingController _donationMsgCtrl = TextEditingController(
    text: 'Muito obrigado {user} pela doação de {valor}!',
  );

  final List<Map<String, dynamic>> _topDonorsLeaderboard = [
    {'user': '@SofiaLive', 'amount': 25.00, 'currency': 'EUR'},
    {'user': '@MartimPT', 'amount': 10.00, 'currency': 'EUR'},
    {'user': '@CarlosBR', 'amount': 5.00, 'currency': 'EUR'},
  ];

  static const List<Map<String, dynamic>> _availableDonationTemplates = [
    {
      'id': 'kofi',
      'platform': 'Ko-fi (Internacional · 0% Comissão)',
      'defaultLabel': 'Apoiar no Ko-fi',
      'hint': 'Ex: https://ko-fi.com',
      'icon': Icons.coffee_rounded,
    },
    {
      'id': 'paypal',
      'platform': 'PayPal.me',
      'defaultLabel': 'Apoio Direto PayPal',
      'hint': 'Ex: paypal.me/oteunome',
      'icon': Icons.account_balance_wallet_rounded,
    },
    {
      'id': 'mbway',
      'platform': 'MB WAY (Portugal)',
      'defaultLabel': 'Apoio Rápido MB WAY',
      'hint': 'Número de telemóvel (mantém Privado se preferires)',
      'icon': Icons.phone_android_rounded,
    },
    {
      'id': 'revolut',
      'platform': 'Revolut',
      'defaultLabel': 'Apoio Revolut',
      'hint': 'Ex: revolut.me/oteunome',
      'icon': Icons.currency_exchange_rounded,
    },
    {
      'id': 'pix',
      'platform': 'PIX (Brasil)',
      'defaultLabel': 'Apoio Instantâneo PIX',
      'hint': 'Chave aleatória ou e-mail PIX',
      'icon': Icons.qr_code_2_rounded,
    },
  ];

  final List<Map<String, dynamic>> _activeSupportMethods = [
    {
      'id': 'kofi',
      'platform': 'Ko-fi (Internacional · 0% Comissão)',
      'labelCtrl': TextEditingController(text: 'Apoiar no Ko-fi'),
      'valueCtrl': TextEditingController(),
      'hint': 'Ex: https://ko-fi.com',
      'iconUrl': '',
      'fallbackIcon': Icons.coffee_rounded,
      'isPublic': true,
    },
  ];

  @override
  void dispose() {
    _defaultGiftMsgCtrl.dispose();
    _donationMsgCtrl.dispose();
    for (final m in _activeSupportMethods) {
      (m['labelCtrl'] as TextEditingController).dispose();
      (m['valueCtrl'] as TextEditingController).dispose();
    }
    super.dispose();
  }

  String _formatSpokenCurrency(double amount, String currency) {
    final int whole = amount.floor();
    final int cents = ((amount - whole) * 100).round();
    String unitSingular = 'euro';
    String unitPlural = 'euros';
    String subSingular = 'cêntimo';
    String subPlural = 'cêntimos';

    if (currency == 'BRL') {
      unitSingular = 'real';
      unitPlural = 'reais';
      subSingular = 'centavo';
      subPlural = 'centavos';
    } else if (currency == 'USD') {
      unitSingular = 'dólar';
      unitPlural = 'dólares';
      subSingular = 'cêntimo';
      subPlural = 'cêntimos';
    } else if (currency == 'GBP') {
      unitSingular = 'libra';
      unitPlural = 'libras';
      subSingular = 'pence';
      subPlural = 'pence';
    }

    if (whole == 0 && cents > 0) {
      return '$cents ${cents == 1 ? subSingular : subPlural} de $unitSingular';
    }
    final mainPart = '$whole ${whole == 1 ? unitSingular : unitPlural}';
    if (cents == 0) return mainPart;
    return '$mainPart e $cents ${cents == 1 ? subSingular : subPlural}';
  }

  String _buildSpokenWithPlatform(String platform, String message) {
    final cleanMsg = message.trim();
    if (!_ttsSpeakPlatformPrefix || platform.trim().isEmpty) return cleanMsg;
    return '$platform, $cleanMsg';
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

  Future<void> _triggerPreview({
    required String title,
    required String sound,
    required String voice,
  }) async {
    await _playSoundSource(sound);
    if (voice.trim().isNotEmpty) {
      widget.onSpeakVoice(voice);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pré-visualização: $title'),
        backgroundColor: const Color(0xFF0284C7),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openAddGiftOrGroupModal(String platform) {
    _selectedCatalogPlatform = platform;
    bool byValueGroup = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF11151F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final items = byValueGroup
              ? _valueGroupPresets
              : (_officialPlatformCatalog[_selectedCatalogPlatform] ?? []);
          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.72,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancelar')),
                      Text(
                        'Personalizar $_selectedCatalogPlatform',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 14.5),
                      ),
                      const SizedBox(width: 60),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ChoiceChip(
                      label: const Text('Presente Individual',
                          style: TextStyle(fontSize: 11.5)),
                      selected: !byValueGroup,
                      selectedColor: const Color(0xFF1E78FF),
                      onSelected: (_) =>
                          setModalState(() => byValueGroup = false),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Por Grupo de Valor',
                          style: TextStyle(fontSize: 11.5)),
                      selected: byValueGroup,
                      selectedColor: const Color(0xFF10B981),
                      onSelected: (_) =>
                          setModalState(() => byValueGroup = true),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.separated(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    itemCount: items.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: Color(0xFF1E2536)),
                    itemBuilder: (_, idx) {
                      final it = items[idx];
                      return ListTile(
                        leading: Icon(
                          byValueGroup
                              ? Icons.layers_rounded
                              : Icons.redeem_rounded,
                          color: const Color(0xFF38BDF8),
                        ),
                        title: Text(it['name'].toString(),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 13.5)),
                        trailing: Text('${it['coins']} ${it['unit']}',
                            style: const TextStyle(
                                color: Color(0xFF38BDF8),
                                fontWeight: FontWeight.w800,
                                fontSize: 12)),
                        onTap: () {
                          setState(() {
                            _configuredGifts.insert(0, {
                              'platform': _selectedCatalogPlatform,
                              'iconUrl': '',
                              'name': it['name'],
                              'coins': it['coins'],
                              'unit': it['unit'],
                              'enabled': true,
                              'sound': 'sounds/tap_glass.wav',
                              'soundLabel': 'Cristal HD',
                              'msg': byValueGroup
                                  ? 'Obrigado {user} pelo presente ({presente})!'
                                  : 'Obrigado {user} por ${it['name']}!',
                            });
                            _activeGiftFilterTab = _selectedCatalogPlatform;
                          });
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openAddOrEditGoalModal({Map<String, dynamic>? existingGoal}) {
    final titleCtrl =
        TextEditingController(text: existingGoal?['title'] ?? 'Nova Meta');
    final targetCtrl = TextEditingController(
        text: (existingGoal?['target'] ?? 100).toString());
    String selectedType = existingGoal?['type'] ?? 'Seguidores';
    String selectedStyle =
        existingGoal?['style'] ?? 'TikFinity Neon Glow';
    String librarySource = existingGoal?['librarySource'] ??
        'Biblioteca Oficial HELL (Livre de Direitos)';
    String localOverlayPath = existingGoal?['localOverlayPath'] ?? '';
    String iconUrl = existingGoal?['iconUrl'] ?? '';
    String sound = existingGoal?['sound'] ?? 'sounds/hell_startup.wav';
    String soundLabel = existingGoal?['soundLabel'] ?? 'Fanfarra HELL';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF11151F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 14, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancelar')),
                    Text(
                        existingGoal == null
                            ? 'Criar Nova Meta'
                            : 'Personalizar Meta',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 15)),
                    TextButton(
                      onPressed: () {
                        final parsed =
                            int.tryParse(targetCtrl.text.trim()) ?? 100;
                        final newObj = {
                          'title': titleCtrl.text.trim().isEmpty
                              ? 'Meta da Live'
                              : titleCtrl.text.trim(),
                          'type': selectedType,
                          'style': selectedStyle,
                          'librarySource': librarySource,
                          'localOverlayPath': localOverlayPath,
                          'target': parsed > 0 ? parsed : 100,
                          'current': existingGoal?['current'] ?? 0,
                          'enabled': true,
                          'iconUrl': iconUrl,
                          'sound': sound,
                          'soundLabel': soundLabel,
                        };
                        setState(() {
                          if (existingGoal != null) {
                            existingGoal.addAll(newObj);
                          } else {
                            _customGoals.add(newObj);
                          }
                          LocalObsServer.latestGoal = {
                            'title': '${newObj['title']} (${newObj['type']})',
                            'style': newObj['style'],
                            'current': newObj['current'],
                            'target': newObj['target'],
                          };
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Guardar',
                          style: TextStyle(
                              color: Color(0xFF38BDF8),
                              fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Título da Meta',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Bibliotecas Online Sem Direitos Autorais (Tipo TikFinity):',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF38BDF8)),
                ),
                const SizedBox(height: 6),
                ..._copyrightFreeGoalLibraries.map((lib) {
                  final name = lib['name']!;
                  final sel = selectedStyle == name;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      sel
                          ? Icons.check_circle_rounded
                          : Icons.cloud_download_rounded,
                      color: sel
                          ? const Color(0xFF10B981)
                          : const Color(0xFF38BDF8),
                    ),
                    title: Text(name,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800)),
                    subtitle: Text(lib['author']!,
                        style: const TextStyle(
                            fontSize: 10.5, color: Colors.white54)),
                    onTap: () => setModalState(() {
                      selectedStyle = name;
                      librarySource = lib['author']!;
                      localOverlayPath = '';
                    }),
                  );
                }),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.upload_file_rounded, size: 17),
                  label: Text(
                    localOverlayPath.isEmpty
                        ? 'Carregar Overlay Baixado no Aparelho (PNG/GIF/HTML)'
                        : 'Overlay Carregado: ${localOverlayPath.split('/').last}',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  onPressed: () async {
                    final res = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowExtensions: ['png', 'gif', 'webp', 'html', 'json'],
                    );
                    final p = res?.files.single.path;
                    if (p != null && p.isNotEmpty) {
                      setModalState(() {
                        localOverlayPath = p;
                        selectedStyle = 'Overlay Local Personalizado';
                        librarySource = 'Ficheiro Local do Utilizador';
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    'Seguidores',
                    'Gostos / Likes',
                    'Partilhas',
                    'Moedas / Bits',
                    'Subscritores',
                    'Personalizada'
                  ].map((t) {
                    return ChoiceChip(
                      label: Text(t, style: const TextStyle(fontSize: 11)),
                      selected: selectedType == t,
                      selectedColor: const Color(0xFF0284C7),
                      onSelected: (val) =>
                          setModalState(() => selectedType = t),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: targetCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Valor Objetivo',
                      border: OutlineInputBorder(),
                      isDense: true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openAddEventDialog() {
    final presets = [
      {
        'id': 'follow',
        'icon': Icons.person_add_alt_1_rounded,
        'title': 'Novo Seguidor',
        'sound': 'sounds/tap_glass.wav',
        'soundLabel': 'Cristal HD',
        'msg': 'Obrigado por seguires {user}, bem-vindo à HELL FAMILY!',
      },
      {
        'id': 'like',
        'icon': Icons.favorite_rounded,
        'title': 'Gostos / Likes em Massa',
        'sound': 'sounds/tap_pulse.wav',
        'soundLabel': 'Pulso Studio',
        'msg': 'Obrigado pelos gostos {user}!',
      },
      {
        'id': 'share',
        'icon': Icons.share_rounded,
        'title': 'Partilha da Live',
        'sound': 'sounds/tap_cyber.wav',
        'soundLabel': 'Sinal Cyber',
        'msg': 'Valeu pela partilha {user}!',
      },
      {
        'id': 'sub',
        'icon': Icons.star_rounded,
        'title': 'Subscritor / Membro Oficial',
        'sound': 'sounds/hell_startup.wav',
        'soundLabel': 'Fanfarra HELL',
        'msg': 'Novo membro na família: {user}!',
      },
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF11151F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Adicionar Evento de Live',
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: Color(0xFF38BDF8))),
            const SizedBox(height: 10),
            ...presets.map((p) => ListTile(
                  leading: Icon(p['icon'] as IconData,
                      color: const Color(0xFF38BDF8)),
                  title: Text(p['title'].toString(),
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  onTap: () {
                    setState(() {
                      _eventAlerts.add({
                        ...p,
                        'enabled': true,
                        'iconUrl': '',
                      });
                    });
                    Navigator.pop(ctx);
                  },
                )),
          ],
        ),
      ),
    );
  }

  void _openAddDonationMethodDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF11151F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Adicionar Método de Donation / Apoio',
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: Color(0xFF10B981))),
            const SizedBox(height: 10),
            ..._availableDonationTemplates.map((tpl) => ListTile(
                  leading: Icon(tpl['icon'] as IconData,
                      color: const Color(0xFF10B981)),
                  title: Text(tpl['platform'].toString(),
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  onTap: () {
                    setState(() {
                      _activeSupportMethods.add({
                        'id': tpl['id'],
                        'platform': tpl['platform'],
                        'labelCtrl': TextEditingController(
                            text: tpl['defaultLabel'].toString()),
                        'valueCtrl': TextEditingController(),
                        'hint': tpl['hint'],
                        'iconUrl': '',
                        'fallbackIcon': tpl['icon'],
                        'isPublic': true,
                      });
                    });
                    Navigator.pop(ctx);
                  },
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildGiftsTab() {
    final alertsUrl =
        'http://${LocalObsServer.localIp}:${LocalObsServer.port}/overlay/alerts';
    final filteredGifts = _configuredGifts
        .where((g) => (g['platform'] ?? '') == _activeGiftFilterTab)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _StudioActionCard(
          title: 'PRESENTES GERAIS & PERSONALIZAÇÃO GLOBAL',
          icon: Icons.card_giftcard_rounded,
          accent: const Color(0xFFF43F5E),
          badge: widget.allGiftsEnabled ? 'ATIVO' : 'DESLIGADO',
          onTestPressed: () {
            final baseMsg = _defaultGiftMsgCtrl.text
                .replaceAll('{user}', 'João')
                .replaceAll('{presente}', 'Rosa');
            _triggerPreview(
              title: 'Presente Geral ($_activeGiftFilterTab)',
              sound: _defaultGiftSound,
              voice: _buildSpokenWithPlatform(_activeGiftFilterTab, baseMsg),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: const Color(0xFF10B981),
                title: const Text('Motor Geral de Presentes na Live',
                    style:
                        TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
                value: widget.allGiftsEnabled,
                onChanged: widget.onToggleAllGifts,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: const Color(0xFF38BDF8),
                title: const Text('Anunciar Plataforma na Voz TTS',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                subtitle: const Text(
                    'Ex: "TikTok, obrigado por seguires João, bem-vindo à HELL FAMILY!"',
                    style: TextStyle(fontSize: 11, color: Colors.white60)),
                value: _ttsSpeakPlatformPrefix,
                onChanged: (v) => setState(() => _ttsSpeakPlatformPrefix = v),
              ),
              const Divider(height: 14, color: Colors.white12),
              const Text(
                'Imagem / GIF & Estilo dos Presentes Gerais:',
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF38BDF8)),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Imagens Reais da Plataforma',
                        style: TextStyle(fontSize: 11)),
                    selected: _defaultGiftMediaMode == 'platform_real',
                    selectedColor: const Color(0xFF10B981),
                    onSelected: (_) => setState(() {
                      _defaultGiftMediaMode = 'platform_real';
                      _defaultGiftCustomMedia = '';
                    }),
                  ),
                  ChoiceChip(
                    label: const Text('GIF / Imagem Personalizada',
                        style: TextStyle(fontSize: 11)),
                    selected: _defaultGiftMediaMode == 'custom_media',
                    selectedColor: const Color(0xFF1E78FF),
                    onSelected: (_) async {
                      final picked = await DeckMediaHub.openMediaPickerSheet(
                          context,
                          initialType: 'icon');
                      if (picked != null && mounted) {
                        setState(() {
                          _defaultGiftMediaMode = 'custom_media';
                          _defaultGiftCustomMedia =
                              picked.localPath ?? picked.remoteUrl;
                        });
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _defaultGiftVisualStyle,
                dropdownColor: const Color(0xFF11151F),
                decoration: const InputDecoration(
                  labelText: 'Estilo Visual do Alerta Geral',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'TikFinity Neon Glow',
                      child: Text('TikFinity Neon Glow',
                          style: TextStyle(fontSize: 12))),
                  DropdownMenuItem(
                      value: 'Dourado VIP 3D',
                      child: Text('Dourado VIP 3D',
                          style: TextStyle(fontSize: 12))),
                  DropdownMenuItem(
                      value: 'Cyberpunk Holograma',
                      child: Text('Cyberpunk Holograma',
                          style: TextStyle(fontSize: 12))),
                  DropdownMenuItem(
                      value: 'Minimalista Limpo',
                      child: Text('Minimalista Limpo',
                          style: TextStyle(fontSize: 12))),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _defaultGiftVisualStyle = v);
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _defaultGiftMsgCtrl,
                style: const TextStyle(fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'Mensagem Geral ({user}, {presente})',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.music_note_rounded, size: 15),
                      label: Text('Som Geral: $_defaultGiftSoundLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11)),
                      onPressed: () async {
                        final picked =
                            await DeckMediaHub.openMediaPickerSheet(context,
                                initialType: 'sound',
                                previewPlayer: widget.sfxPlayer);
                        if (picked != null && mounted) {
                          setState(() {
                            _defaultGiftSound =
                                picked.localPath ?? picked.remoteUrl;
                            _defaultGiftSoundLabel = picked.title;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.copy_rounded, size: 15),
                    label: const Text('URL Overlay',
                        style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: alertsUrl));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('URL copiado: $alertsUrl')),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'PERSONALIZAR INDIVIDUALMENTE POR PLATAFORMA',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.7,
            color: Color(0xFF38BDF8),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _activeGiftFilterTab,
                dropdownColor: const Color(0xFF11151F),
                icon: const Icon(Icons.keyboard_arrow_down_rounded,
                    color: Color(0xFF38BDF8)),
                decoration: const InputDecoration(
                  labelText: 'Selecionar Plataforma',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: ['TikTok', 'Twitch', 'YouTube', 'Kick']
                    .map((plat) => DropdownMenuItem(
                          value: plat,
                          child: Text(plat,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w900, fontSize: 13)),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _activeGiftFilterTab = v);
                },
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => _openAddGiftOrGroupModal(_activeGiftFilterTab),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Adicionar',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (filteredGifts.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: Text(
                'Nenhuma regra específica nesta plataforma. Clica em "+ Adicionar" para configurar por presente ou grupo de valor.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: Colors.white54),
              ),
            ),
          )
        else
          ...filteredGifts.map((g) {
            final enabled = g['enabled'] == true;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _StudioActionCard(
                title: '${g['name']} · ${g['coins']} ${g['unit']}',
                icon: Icons.redeem_rounded,
                accent: enabled ? const Color(0xFFA855F7) : Colors.blueGrey,
                badge: enabled ? 'ATIVO' : 'PAUSADO',
                onDeletePressed: () =>
                    setState(() => _configuredGifts.remove(g)),
                onTestPressed: () {
                  final raw = g['msg']
                      .toString()
                      .replaceAll('{user}', 'Sofia')
                      .replaceAll('{presente}', g['name'].toString());
                  _triggerPreview(
                    title: g['name'].toString(),
                    sound: g['sound'].toString(),
                    voice: _buildSpokenWithPlatform(_activeGiftFilterTab, raw),
                  );
                },
                child: Column(
                  children: [
                    TextFormField(
                      initialValue: g['msg'].toString(),
                      style: const TextStyle(fontSize: 12),
                      decoration: const InputDecoration(
                          labelText: 'Mensagem ({user}, {presente})',
                          border: OutlineInputBorder(),
                          isDense: true),
                      onChanged: (v) => g['msg'] = v,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked =
                                await DeckMediaHub.openMediaPickerSheet(context,
                                    initialType: 'icon');
                            if (picked != null && mounted) {
                              setState(() => g['iconUrl'] =
                                  picked.localPath ?? picked.remoteUrl);
                            }
                          },
                          icon: const Icon(Icons.image_search_rounded, size: 15),
                          label: const Text('GIF / Ícone',
                              style: TextStyle(fontSize: 11)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final picked =
                                  await DeckMediaHub.openMediaPickerSheet(
                                      context,
                                      initialType: 'sound',
                                      previewPlayer: widget.sfxPlayer);
                              if (picked != null && mounted) {
                                setState(() {
                                  g['sound'] =
                                      picked.localPath ?? picked.remoteUrl;
                                  g['soundLabel'] = picked.title;
                                });
                              }
                            },
                            icon:
                                const Icon(Icons.music_note_rounded, size: 15),
                            label: Text('Som: ${g['soundLabel']}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11)),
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

  Widget _buildGoalsAndEventsTab() {
    final goalsUrl =
        'http://${LocalObsServer.localIp}:${LocalObsServer.port}/overlay/goals';
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _openAddOrEditGoalModal(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nova Meta',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _openAddEventDialog,
                icon: const Icon(Icons.add_alert_rounded, size: 17),
                label: const Text('Novo Evento',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Copiar URL Metas',
              icon: const Icon(Icons.copy_rounded,
                  color: Color(0xFF38BDF8), size: 20),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: goalsUrl));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('URL copiado: $goalsUrl')),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._customGoals.map((goal) {
          final isOn = goal['enabled'] == true;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _StudioActionCard(
              title: '${goal['title']} (${goal['current']} / ${goal['target']})',
              icon: Icons.track_changes_rounded,
              accent: const Color(0xFFF59E0B),
              badge: isOn ? 'ATIVA' : 'OCULTA',
              onDeletePressed: () => setState(() => _customGoals.remove(goal)),
              onTestPressed: () => _triggerPreview(
                title: goal['title'].toString(),
                sound: goal['sound'].toString(),
                voice:
                    'Meta atualizada: ${goal['title']}! ${goal['current']} de ${goal['target']}!',
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Estilo: ${goal['style']}',
                      style:
                          const TextStyle(fontSize: 11.5, color: Colors.white)),
                  Text('Fonte: ${goal['librarySource'] ?? 'Biblioteca Oficial'}',
                      style: const TextStyle(
                          fontSize: 10.5, color: Color(0xFF10B981))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            _openAddOrEditGoalModal(existingGoal: goal),
                        icon: const Icon(Icons.tune_rounded, size: 15),
                        label: const Text('Bibliotecas / Upload',
                            style: TextStyle(fontSize: 11.5)),
                      ),
                      const Spacer(),
                      Switch(
                        value: isOn,
                        activeColor: const Color(0xFF10B981),
                        onChanged: (v) => setState(() => goal['enabled'] = v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
        ..._eventAlerts.map((ev) {
          final enabled = ev['enabled'] == true;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _StudioActionCard(
              title: ev['title'].toString(),
              icon: ev['icon'] as IconData,
              accent: enabled ? const Color(0xFF38BDF8) : Colors.blueGrey,
              badge: enabled ? 'ATIVO' : 'PAUSADO',
              onDeletePressed: () => setState(() => _eventAlerts.remove(ev)),
              onTestPressed: () {
                final raw = ev['msg'].toString().replaceAll('{user}', 'Daniel');
                _triggerPreview(
                  title: ev['title'].toString(),
                  sound: ev['sound'].toString(),
                  voice: _buildSpokenWithPlatform('TikTok', raw),
                );
              },
              child: Row(
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.music_note_rounded, size: 15),
                    label: Text('Som: ${ev['soundLabel']}',
                        style: const TextStyle(fontSize: 11)),
                    onPressed: () async {
                      final picked = await DeckMediaHub.openMediaPickerSheet(
                          context,
                          initialType: 'sound',
                          previewPlayer: widget.sfxPlayer);
                      if (picked != null && mounted) {
                        setState(() {
                          ev['sound'] = picked.localPath ?? picked.remoteUrl;
                          ev['soundLabel'] = picked.title;
                        });
                      }
                    },
                  ),
                  const Spacer(),
                  Switch(
                    value: enabled,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (v) => setState(() => ev['enabled'] = v),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDonationsTab() {
    final alertsUrl =
        'http://${LocalObsServer.localIp}:${LocalObsServer.port}/overlay/alerts';
    final spokenExample =
        _formatSpokenCurrency(_donationTestAmount, _donationCurrency);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _StudioActionCard(
          title: 'DONATIONS, OVERLAYS & TABELA TOP APOIANTES',
          icon: Icons.volunteer_activism_rounded,
          accent: const Color(0xFF10B981),
          badge: '$_donationCurrency ATIVO',
          onTestPressed: () {
            final spoken =
                _formatSpokenCurrency(_donationTestAmount, _donationCurrency);
            final voiceText = _donationMsgCtrl.text
                .replaceAll('{user}', 'Martim')
                .replaceAll('{valor}', spoken);
            LocalObsServer.pushAlert('Martim', 'Doação ($spoken)', '');
            _triggerPreview(
              title: 'Donation ($spoken)',
              sound: _donationSound,
              voice: voiceText,
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                children: [
                  {'code': 'EUR', 'label': 'Euro (€)'},
                  {'code': 'BRL', 'label': 'Real (R\$)'},
                  {'code': 'USD', 'label': 'Dólar (\$)'},
                  {'code': 'GBP', 'label': 'Libra (£)'},
                ].map((c) {
                  return ChoiceChip(
                    label: Text(c['label']!,
                        style: const TextStyle(fontSize: 11)),
                    selected: _donationCurrency == c['code'],
                    selectedColor: const Color(0xFF10B981),
                    onSelected: (val) =>
                        setState(() => _donationCurrency = c['code']!),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _donationOverlayStyle,
                dropdownColor: const Color(0xFF11151F),
                decoration: const InputDecoration(
                  labelText: 'Estilo de Overlay & Tabela na Live',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'Tabela Leaderboard + Alerta 3D',
                      child: Text('Tabela Leaderboard + Alerta 3D',
                          style: TextStyle(fontSize: 12))),
                  DropdownMenuItem(
                      value: 'Pódio Top 3 Apoiantes Ouro',
                      child: Text('Pódio Top 3 Apoiantes Ouro',
                          style: TextStyle(fontSize: 12))),
                  DropdownMenuItem(
                      value: 'Ticker Deslizante Últimas Doações',
                      child: Text('Ticker Deslizante Últimas Doações',
                          style: TextStyle(fontSize: 12))),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _donationOverlayStyle = v);
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.gif_box_rounded, size: 16),
                    label: Text(
                        _donationMediaUrl.isEmpty
                            ? 'GIF / Imagem Alerta'
                            : 'GIF Selecionado ✓',
                        style: const TextStyle(fontSize: 11)),
                    onPressed: () async {
                      final picked = await DeckMediaHub.openMediaPickerSheet(
                          context,
                          initialType: 'icon');
                      if (picked != null && mounted) {
                        setState(() => _donationMediaUrl =
                            picked.localPath ?? picked.remoteUrl);
                      }
                    },
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.music_note_rounded, size: 15),
                    label: Text('Som: $_donationSoundLabel',
                        style: const TextStyle(fontSize: 11)),
                    onPressed: () async {
                      final picked = await DeckMediaHub.openMediaPickerSheet(
                          context,
                          initialType: 'sound',
                          previewPlayer: widget.sfxPlayer);
                      if (picked != null && mounted) {
                        setState(() {
                          _donationSound =
                              picked.localPath ?? picked.remoteUrl;
                          _donationSoundLabel = picked.title;
                        });
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text('Leitura automática: "$spokenExample"',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF38BDF8))),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _openAddDonationMethodDialog,
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('Adicionar Método',
                          style: TextStyle(fontSize: 11.5)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: alertsUrl));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('URL copiado: $alertsUrl')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 15),
                    label: const Text('URL Overlay',
                        style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _StudioActionCard(
          title: 'TABELA DE APOIANTES (LEADERBOARD AO VIVO)',
          icon: Icons.emoji_events_rounded,
          accent: Colors.amberAccent,
          badge: '${_topDonorsLeaderboard.length} APOIANTES',
          onTestPressed: () {
            setState(() {
              _topDonorsLeaderboard.insert(0, {
                'user': '@NovoApoiante',
                'amount': _donationTestAmount,
                'currency': _donationCurrency,
              });
            });
          },
          child: Column(
            children: _topDonorsLeaderboard.asMap().entries.map((entry) {
              final rank = entry.key + 1;
              final d = entry.value;
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 13,
                  backgroundColor: rank == 1
                      ? Colors.amberAccent
                      : const Color(0xFF1E78FF),
                  child: Text('#$rank',
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: Colors.black)),
                ),
                title: Text(d['user'].toString(),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 12.5)),
                trailing: Text(
                  '${(d['amount'] as double).toStringAsFixed(2)} ${d['currency']}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF10B981),
                      fontSize: 12),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        ..._activeSupportMethods.map((m) {
          final isPublic = m['isPublic'] == true;
          final labelCtrl = m['labelCtrl'] as TextEditingController;
          final valueCtrl = m['valueCtrl'] as TextEditingController;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _StudioActionCard(
              title: m['platform'].toString().toUpperCase(),
              icon: m['fallbackIcon'] as IconData,
              accent: isPublic ? const Color(0xFF10B981) : Colors.blueGrey,
              badge: isPublic ? 'ATIVO' : 'OCULTO',
              onDeletePressed: () =>
                  setState(() => _activeSupportMethods.remove(m)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: labelCtrl,
                    style: const TextStyle(fontSize: 12),
                    decoration: const InputDecoration(
                        labelText: 'Nome do Botão',
                        border: OutlineInputBorder(),
                        isDense: true),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: valueCtrl,
                    style: const TextStyle(fontSize: 12),
                    decoration: InputDecoration(
                        labelText: m['hint'].toString(),
                        border: const OutlineInputBorder(),
                        isDense: true),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: const Color(0xFF10B981),
                    title: const Text('Visível no Overlay da Live',
                        style: TextStyle(fontSize: 12)),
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
            margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            decoration: BoxDecoration(
              color: const Color(0xFF11151F),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF1E2536)),
            ),
            child: const TabBar(
              indicatorColor: Color(0xFF38BDF8),
              labelColor: Color(0xFF38BDF8),
              unselectedLabelColor: Colors.white60,
              labelStyle:
                  TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              tabs: [
                Tab(text: 'Presentes & Sons'),
                Tab(text: 'Metas & Eventos'),
                Tab(text: 'Donations & Leaderboard'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildGiftsTab(),
                _buildGoalsAndEventsTab(),
                _buildDonationsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
