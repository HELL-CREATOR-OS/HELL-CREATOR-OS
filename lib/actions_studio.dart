import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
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
  final Widget child;

  const _StudioActionCard({
    required this.title,
    required this.icon,
    required this.accent,
    this.badge,
    this.onTestPressed,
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
                  const SizedBox(width: 6),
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
      {'name': 'TikTok', 'coins': 1, 'unit': 'moeda'},
      {'name': 'Coração com Dedos', 'coins': 5, 'unit': 'moedas'},
      {'name': 'Perfume', 'coins': 20, 'unit': 'moedas'},
      {'name': 'Donut', 'coins': 30, 'unit': 'moedas'},
      {'name': 'Coração de Mãos', 'coins': 100, 'unit': 'moedas'},
      {'name': 'Confetti', 'coins': 100, 'unit': 'moedas'},
      {'name': 'Óculos de Sol', 'coins': 199, 'unit': 'moedas'},
      {'name': 'Cisne', 'coins': 699, 'unit': 'moedas'},
      {'name': 'Galáxia', 'coins': 1000, 'unit': 'moedas'},
      {'name': 'Baleia', 'coins': 2150, 'unit': 'moedas'},
      {'name': 'Leão', 'coins': 29999, 'unit': 'moedas'},
      {'name': 'Universo TikTok', 'coins': 44999, 'unit': 'moedas'},
    ],
    'Twitch': [
      {'name': 'Cheer 1 Bit', 'coins': 1, 'unit': 'Bit'},
      {'name': 'Cheer 100 Bits', 'coins': 100, 'unit': 'Bits'},
      {'name': 'Cheer 500 Bits', 'coins': 500, 'unit': 'Bits'},
      {'name': 'Cheer 1.000 Bits', 'coins': 1000, 'unit': 'Bits'},
      {'name': 'Sub Tier 1', 'coins': 500, 'unit': 'Sub'},
      {'name': 'Sub Tier 2 / Tier 3', 'coins': 1000, 'unit': 'Sub'},
      {'name': 'Gift Sub (Sub Ofertada)', 'coins': 500, 'unit': 'Sub'},
      {'name': 'Prime Gaming Sub', 'coins': 500, 'unit': 'Sub'},
    ],
    'YouTube': [
      {'name': 'Super Chat Azul / Verde', 'coins': 2, 'unit': 'EUR'},
      {'name': 'Super Chat Amarelo / Laranja', 'coins': 10, 'unit': 'EUR'},
      {'name': 'Super Chat Vermelho', 'coins': 50, 'unit': 'EUR'},
      {'name': 'Novo Membro do Canal', 'coins': 1, 'unit': 'Membro'},
      {'name': 'Membro Ofertado (Gift)', 'coins': 1, 'unit': 'Membro'},
    ],
    'Kick': [
      {'name': 'Subscrição Kick', 'coins': 1, 'unit': 'Sub'},
      {'name': 'Gifted Sub Kick', 'coins': 1, 'unit': 'Sub'},
      {'name': 'Kick Tip / Gorjeta', 'coins': 5, 'unit': 'EUR'},
    ],
  };

  final Map<String, bool> _platformGiftsEnabled = <String, bool>{
    'TikTok': true,
    'Twitch': true,
    'YouTube': true,
    'Kick': true,
  };

  String _activeGiftFilterTab = 'TikTok';
  String _selectedCatalogPlatform = 'TikTok';
  String _giftSearchQuery = '';
  bool _singleGlobalSoundMode = false;
  bool _repeatOnStreaks = true;
  bool _defaultGiftsVoice = true;
  String _defaultGiftSound = 'sounds/tap_pulse.wav';
  String _defaultGiftSoundLabel = 'Pulso Studio';
  final TextEditingController _defaultGiftMsgCtrl = TextEditingController(
    text: 'Muito obrigado {user} por {presente}!',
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
    {
      'platform': 'TikTok',
      'iconUrl': '',
      'name': 'Galáxia',
      'coins': 1000,
      'unit': 'moedas',
      'enabled': true,
      'sound': 'sounds/hell_startup.wav',
      'soundLabel': 'Fanfarra HELL',
      'msg': 'Incrível {user}! Enviou uma Galáxia!',
    },
    {
      'platform': 'Twitch',
      'iconUrl': '',
      'name': 'Sub Tier 1',
      'coins': 500,
      'unit': 'Sub',
      'enabled': true,
      'sound': 'sounds/hell_startup.wav',
      'soundLabel': 'Fanfarra HELL',
      'msg': 'Bem-vindo aos subscritores {user}!',
    },
    {
      'platform': 'YouTube',
      'iconUrl': '',
      'name': 'Super Chat Azul / Verde',
      'coins': 2,
      'unit': 'EUR',
      'enabled': true,
      'sound': 'sounds/tap_glass.wav',
      'soundLabel': 'Cristal HD',
      'msg': 'Obrigado pelo Super Chat {user}!',
    },
    {
      'platform': 'Kick',
      'iconUrl': '',
      'name': 'Subscrição Kick',
      'coins': 1,
      'unit': 'Sub',
      'enabled': true,
      'sound': 'sounds/tap_cyber.wav',
      'soundLabel': 'Sinal Cyber',
      'msg': 'Obrigado pela subscrição na Kick {user}!',
    },
  ];

  bool _goalEnabled = true;
  String _goalType = 'Seguidores';
  String _goalTitle = 'Meta da Live';
  String _goalVisualStyle = 'Barra Horizontal Neon';
  String _goalIconUrl = '';
  String _goalSound = 'sounds/hell_startup.wav';
  String _goalSoundLabel = 'Fanfarra HELL';
  int _goalTarget = 100;
  int _goalCurrent = 0;

  static const List<String> _goalVisualStyles = <String>[
    'Barra Horizontal Neon',
    'Círculo Radial Progresso',
    'Barra Vertical Lateral',
    'Termómetro Gamer',
    'Cápsula Minimalista',
    'Barra Épica Dourada',
  ];

  final List<Map<String, dynamic>> _eventAlerts = [
    {
      'id': 'follow',
      'icon': Icons.person_add_alt_1_rounded,
      'title': 'Novo Seguidor (TikTok / Twitch / Kick)',
      'enabled': true,
      'iconUrl': '',
      'sound': 'sounds/tap_glass.wav',
      'soundLabel': 'Cristal HD',
      'msg': 'Obrigado por seguires {user}!'
    },
    {
      'id': 'like',
      'icon': Icons.favorite_rounded,
      'title': 'Gostos / Likes em Massa (TikTok)',
      'enabled': true,
      'iconUrl': '',
      'sound': 'sounds/tap_pulse.wav',
      'soundLabel': 'Pulso Studio',
      'msg': 'Obrigado pelos gostos {user}!'
    },
    {
      'id': 'share',
      'icon': Icons.share_rounded,
      'title': 'Partilha da Live',
      'enabled': true,
      'iconUrl': '',
      'sound': 'sounds/tap_cyber.wav',
      'soundLabel': 'Sinal Cyber',
      'msg': 'Valeu pela partilha {user}!'
    },
    {
      'id': 'sub',
      'icon': Icons.star_rounded,
      'title': 'Subscritor / Membro Oficial',
      'enabled': true,
      'iconUrl': '',
      'sound': 'sounds/hell_startup.wav',
      'soundLabel': 'Fanfarra HELL',
      'msg': 'Novo membro na família: {user}!'
    },
  ];

  String _donationCurrency = 'EUR';
  double _donationTestAmount = 0.20;
  String _donationSound = 'sounds/hell_startup.wav';
  String _donationSoundLabel = 'Fanfarra HELL';
  final TextEditingController _donationMsgCtrl = TextEditingController(
    text: 'Muito obrigado {user} pela doação de {valor}!',
  );

  final List<Map<String, dynamic>> _supportMethods = [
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
    _donationMsgCtrl.dispose();
    for (final m in _supportMethods) {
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
  void _openOfficialGiftPicker() {
    _selectedCatalogPlatform = _activeGiftFilterTab == 'Todas'
        ? 'TikTok'
        : _activeGiftFilterTab;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF11151F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final items = (_officialPlatformCatalog[_selectedCatalogPlatform] ??
                  [])
              .where((it) =>
                  _giftSearchQuery.isEmpty ||
                  it['name']
                      .toString()
                      .toLowerCase()
                      .contains(_giftSearchQuery.toLowerCase()))
              .toList();
          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.78,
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
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancelar')),
                      Text(
                        'Presentes $_selectedCatalogPlatform',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 14.5),
                      ),
                      const SizedBox(width: 60),
                    ],
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: _officialPlatformCatalog.keys.map((plat) {
                      final sel = _selectedCatalogPlatform == plat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(plat,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 12)),
                          selected: sel,
                          selectedColor: const Color(0xFF0284C7),
                          onSelected: (_) => setModalState(
                              () => _selectedCatalogPlatform = plat),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: TextField(
                    onChanged: (v) => setModalState(() => _giftSearchQuery = v),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded),
                      hintText:
                          'Pesquisar presente (ex: Rosa, Galáxia, Bits, Super Chat)...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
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
                        leading: const Icon(Icons.redeem_rounded,
                            color: Color(0xFF38BDF8)),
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
                              'msg': 'Obrigado {user} por ${it['name']}!',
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

  void _openGoalEditorModal() {
    final titleCtrl = TextEditingController(text: _goalTitle);
    final targetCtrl = TextEditingController(text: _goalTarget.toString());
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
                        child: const Text('Voltar')),
                    const Text('Personalizar Meta da Live',
                        style: TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 15)),
                    TextButton(
                      onPressed: () {
                        final parsed =
                            int.tryParse(targetCtrl.text.trim()) ?? 100;
                        setState(() {
                          if (titleCtrl.text.trim().isNotEmpty) {
                            _goalTitle = titleCtrl.text.trim();
                          }
                          _goalTarget = parsed > 0 ? parsed : 100;
                          LocalObsServer.latestGoal = {
                            'title': '$_goalTitle ($_goalType)',
                            'style': _goalVisualStyle,
                            'current': _goalCurrent,
                            'target': _goalTarget,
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
                    labelText: 'Título da Meta (escreve o que quiseres)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Estilo Visual da Barra (Tipo Tikfinity):',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _goalVisualStyles.map((st) {
                    return ChoiceChip(
                      label: Text(st,
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w800)),
                      selected: _goalVisualStyle == st,
                      selectedColor: const Color(0xFF1E78FF),
                      onSelected: (_) =>
                          setModalState(() => _goalVisualStyle = st),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text('O que esta meta deve contar?',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    'Seguidores',
                    'Gostos / Likes',
                    'Partilhas',
                    'Moedas / Bits',
                    'Subscritores / Membros',
                    'Meta Personalizada'
                  ].map((t) {
                    return ChoiceChip(
                      label: Text(t,
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w800)),
                      selected: _goalType == t,
                      selectedColor: const Color(0xFF0284C7),
                      onSelected: (_) => setModalState(() => _goalType = t),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: targetCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w900),
                  decoration: const InputDecoration(
                      labelText: 'Valor Objetivo (ex: 100, 1000, 10000)',
                      border: OutlineInputBorder(),
                      isDense: true),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.image_search_rounded, size: 15),
                        label: const Text('Imagem / GIF Online',
                            style: TextStyle(fontSize: 11)),
                        onPressed: () async {
                          final picked =
                              await DeckMediaHub.openMediaPickerSheet(context,
                                  initialType: 'icon');
                          if (picked != null && mounted) {
                            setModalState(() => _goalIconUrl =
                                picked.localPath ?? picked.remoteUrl);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.music_note_rounded, size: 15),
                        label: Text('Som: $_goalSoundLabel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11)),
                        onPressed: () async {
                          final picked =
                              await DeckMediaHub.openMediaPickerSheet(context,
                                  initialType: 'sound',
                                  previewPlayer: widget.sfxPlayer);
                          if (picked != null && mounted) {
                            setModalState(() {
                              _goalSound =
                                  picked.localPath ?? picked.remoteUrl;
                              _goalSoundLabel = picked.title;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  Widget _buildGiftsTab() {
    final alertsUrl =
        'http://${LocalObsServer.localIp}:${LocalObsServer.port}/overlay/alerts';
    final filteredGifts = _configuredGifts
        .where((g) =>
            _activeGiftFilterTab == 'Todas' ||
            (g['platform'] ?? '') == _activeGiftFilterTab)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _StudioActionCard(
          title: 'PRESENTES POR PLATAFORMA · ATIVAÇÃO REAL',
          icon: Icons.card_giftcard_rounded,
          accent: const Color(0xFFF43F5E),
          badge: widget.allGiftsEnabled ? 'ATIVO' : 'DESLIGADO',
          onTestPressed: () => _triggerPreview(
            title: 'Presente Real ($_activeGiftFilterTab)',
            sound: _defaultGiftSound,
            voice: _defaultGiftsVoice
                ? _defaultGiftMsgCtrl.text
                    .replaceAll('{user}', 'Alex')
                    .replaceAll('{presente}', 'Rosa')
                : '',
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: const Color(0xFF10B981),
                title: const Text('Motor Geral de Presentes na Live',
                    style:
                        TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
                subtitle: const Text(
                    'Ativa ou desativa alertas e animações de presentes reais.',
                    style: TextStyle(fontSize: 11, color: Colors.white60)),
                value: widget.allGiftsEnabled,
                onChanged: widget.onToggleAllGifts,
              ),
              const Divider(height: 14, color: Colors.white12),
              const Text(
                'ATIVAR PRESENTES POR PLATAFORMA:',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: Color(0xFF38BDF8),
                ),
              ),
              const SizedBox(height: 6),
              ..._platformGiftsEnabled.keys.map((plat) {
                final isOn = _platformGiftsEnabled[plat] ?? true;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Icon(
                        Icons.live_tv_rounded,
                        size: 16,
                        color: isOn ? const Color(0xFF10B981) : Colors.white38,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Ativar Presentes $plat',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: isOn ? Colors.white : Colors.white54,
                          ),
                        ),
                      ),
                      Switch(
                        value: isOn,
                        activeColor: const Color(0xFF10B981),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onChanged: (v) =>
                            setState(() => _platformGiftsEnabled[plat] = v),
                      ),
                    ],
                  ),
                );
              }),
              const Divider(height: 14, color: Colors.white12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: const Color(0xFF38BDF8),
                title: const Text('Som único para todos os presentes',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                value: _singleGlobalSoundMode,
                onChanged: (v) => setState(() => _singleGlobalSoundMode = v),
              ),
              if (_singleGlobalSoundMode) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.music_note_rounded,
                            size: 16, color: Color(0xFF38BDF8)),
                        label: Text('Som Global: $_defaultGiftSoundLabel',
                            style: const TextStyle(fontSize: 11.5)),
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
                    IconButton(
                      tooltip: 'Ouvir Som Global',
                      icon: const Icon(Icons.volume_up_rounded,
                          color: Color(0xFF10B981)),
                      onPressed: () => _playSoundSource(_defaultGiftSound),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.link_rounded, size: 16),
                      label: const Text('Copiar URL Overlay Presentes',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 11)),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: alertsUrl));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  'URL Browser Source copiado: $alertsUrl')),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _openOfficialGiftPicker,
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text('Nova Regra',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 11.5)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['TikTok', 'Twitch', 'YouTube', 'Kick', 'Todas']
                .map((tab) {
              final sel = _activeGiftFilterTab == tab;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(tab,
                      style: const TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w900)),
                  selected: sel,
                  selectedColor: const Color(0xFF1E78FF),
                  onSelected: (_) =>
                      setState(() => _activeGiftFilterTab = tab),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        ...filteredGifts.map((g) {
          final enabled = g['enabled'] == true;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _StudioActionCard(
              title:
                  '${g['name']} · ${g['coins']} ${g['unit']} (${g['platform']})',
              icon: Icons.redeem_rounded,
              accent: enabled ? const Color(0xFFA855F7) : Colors.blueGrey,
              badge: enabled ? 'ATIVO' : 'PAUSADO',
              onTestPressed: () => _triggerPreview(
                title: g['name'].toString(),
                sound: _singleGlobalSoundMode
                    ? _defaultGiftSound
                    : g['sound'].toString(),
                voice: g['msg']
                    .toString()
                    .replaceAll('{user}', 'Sofia')
                    .replaceAll('{presente}', g['name'].toString()),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: const Color(0xFF10B981),
                    title: const Text('Ativar regra para este presente',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 12.5)),
                    value: enabled,
                    onChanged: (v) => setState(() => g['enabled'] = v),
                  ),
                  TextFormField(
                    initialValue: g['msg'].toString(),
                    style: const TextStyle(fontSize: 12),
                    decoration: const InputDecoration(
                        labelText: 'Mensagem Vocal ({user})',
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
                        label: const Text('Ícone / GIF',
                            style: TextStyle(fontSize: 11)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final picked =
                                await DeckMediaHub.openMediaPickerSheet(context,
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
                          icon: const Icon(Icons.music_note_rounded, size: 15),
                          label: Text('Som: ${g['soundLabel']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11)),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Ouvir Som deste Presente',
                        icon: const Icon(Icons.volume_up_rounded,
                            color: Color(0xFF10B981), size: 20),
                        onPressed: () =>
                            _playSoundSource(g['sound'].toString()),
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
        _StudioActionCard(
          title: 'METAS DA LIVE · ESTILOS TIPO TIKFINITY',
          icon: Icons.track_changes_rounded,
          accent: const Color(0xFFF59E0B),
          badge: _goalEnabled ? 'ATIVA' : 'OCULTA',
          onTestPressed: () => _triggerPreview(
            title: '$_goalTitle ($_goalVisualStyle)',
            sound: _goalSound,
            voice: 'Meta atualizada: $_goalTitle! $_goalCurrent de $_goalTarget!',
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: const Color(0xFF10B981),
                title: Text('$_goalTitle ($_goalCurrent / $_goalTarget)',
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 13)),
                subtitle: Text(
                    'Tipo: $_goalType · Estilo: $_goalVisualStyle',
                    style: const TextStyle(fontSize: 11, color: Colors.white60)),
                value: _goalEnabled,
                onChanged: (v) => setState(() => _goalEnabled = v),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openGoalEditorModal,
                      icon: const Icon(Icons.tune_rounded, size: 16),
                      label: const Text('Estilo & Valores da Meta',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 11.5)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: goalsUrl));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content:
                                Text('URL Browser Source copiado: $goalsUrl')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 15),
                    label: const Text('URL Meta',
                        style: TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ..._eventAlerts.map((ev) {
          final enabled = ev['enabled'] == true;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _StudioActionCard(
              title: ev['title'].toString(),
              icon: ev['icon'] as IconData,
              accent: enabled ? const Color(0xFF38BDF8) : Colors.blueGrey,
              badge: enabled ? 'ATIVO' : 'PAUSADO',
              onTestPressed: () => _triggerPreview(
                title: ev['title'].toString(),
                sound: ev['sound'].toString(),
                voice: ev['msg'].toString().replaceAll('{user}', 'Daniel'),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: const Color(0xFF10B981),
                    title: const Text('Ativar alerta para este evento',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 12.5)),
                    value: enabled,
                    onChanged: (v) => setState(() => ev['enabled'] = v),
                  ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.image_search_rounded, size: 15),
                        label: const Text('GIF / Ícone',
                            style: TextStyle(fontSize: 11)),
                        onPressed: () async {
                          final picked =
                              await DeckMediaHub.openMediaPickerSheet(context,
                                  initialType: 'icon');
                          if (picked != null && mounted) {
                            setState(() => ev['iconUrl'] =
                                picked.localPath ?? picked.remoteUrl);
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.music_note_rounded, size: 15),
                          label: Text(
                            'Som: ${ev['soundLabel']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                          onPressed: () async {
                            final picked =
                                await DeckMediaHub.openMediaPickerSheet(context,
                                    initialType: 'sound',
                                    previewPlayer: widget.sfxPlayer);
                            if (picked != null && mounted) {
                              setState(() {
                                ev['sound'] =
                                    picked.localPath ?? picked.remoteUrl;
                                ev['soundLabel'] = picked.title;
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Ouvir Som',
                        icon: const Icon(Icons.volume_up_rounded,
                            color: Color(0xFF10B981), size: 20),
                        onPressed: () =>
                            _playSoundSource(ev['sound'].toString()),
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
  Widget _buildDonationsTab() {
    final alertsUrl =
        'http://${LocalObsServer.localIp}:${LocalObsServer.port}/overlay/alerts';
    final spokenExample =
        _formatSpokenCurrency(_donationTestAmount, _donationCurrency);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _StudioActionCard(
          title: 'ALERTAS DE DONATIONS & KO-FI · LEITURA REAL DE MOEDAS',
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
              const Text(
                'Moeda Principal & Simulação de Leitura Vocal:',
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white70),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  {'code': 'EUR', 'label': 'Euro (€)'},
                  {'code': 'BRL', 'label': 'Real (R\$)'},
                  {'code': 'USD', 'label': 'Dólar (\$)'},
                  {'code': 'GBP', 'label': 'Libra (£)'},
                ].map((c) {
                  return ChoiceChip(
                    label: Text(c['label']!,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w800)),
                    selected: _donationCurrency == c['code'],
                    selectedColor: const Color(0xFF10B981),
                    onSelected: (_) =>
                        setState(() => _donationCurrency = c['code']!),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [0.10, 0.20, 1.00, 5.00, 20.00].map((val) {
                  return ActionChip(
                    label: Text(val < 1
                        ? '0,${(val * 100).round()}'
                        : '${val.toStringAsFixed(0)}'),
                    onPressed: () =>
                        setState(() => _donationTestAmount = val),
                  );
                }).toList(),
              ),
              const SizedBox(height: 4),
              Text(
                'Leitura automática: "$spokenExample"',
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF38BDF8)),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _donationMsgCtrl,
                style: const TextStyle(fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'Mensagem Vocal ({user}, {valor})',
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
                      label: Text('Som: $_donationSoundLabel',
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
                            _donationSound =
                                picked.localPath ?? picked.remoteUrl;
                            _donationSoundLabel = picked.title;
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
                        SnackBar(
                            content:
                                Text('URL Browser Source copiado: $alertsUrl')),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ..._supportMethods.map((m) {
          final isPublic = m['isPublic'] == true;
          final iconUrl = (m['iconUrl'] ?? '').toString();
          final labelCtrl = m['labelCtrl'] as TextEditingController;
          final valueCtrl = m['valueCtrl'] as TextEditingController;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _StudioActionCard(
              title: m['platform'].toString().toUpperCase(),
              icon: m['fallbackIcon'] as IconData,
              accent: isPublic ? const Color(0xFF10B981) : Colors.blueGrey,
              badge: isPublic ? 'ATIVO NO OVERLAY' : 'DESATIVADO (PRIVADO)',
              onTestPressed: () {
                final spoken = _formatSpokenCurrency(
                    _donationTestAmount, _donationCurrency);
                _triggerPreview(
                  title: '${labelCtrl.text} ($spoken)',
                  sound: _donationSound,
                  voice:
                      'Obrigado pelo apoio de $spoken em ${labelCtrl.text}!',
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () async {
                          final picked =
                              await DeckMediaHub.openMediaPickerSheet(context,
                                  initialType: 'icon');
                          if (picked != null && mounted) {
                            setState(() => m['iconUrl'] =
                                picked.localPath ?? picked.remoteUrl);
                          }
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFF090B10),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color:
                                    const Color(0xFF38BDF8).withOpacity(0.45)),
                          ),
                          child: iconUrl.isNotEmpty
                              ? Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: Image.network(iconUrl,
                                      fit: BoxFit.contain))
                              : Icon(m['fallbackIcon'] as IconData,
                                  color: const Color(0xFF38BDF8)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: labelCtrl,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700),
                          decoration: const InputDecoration(
                              labelText: 'Texto Personalizado',
                              border: OutlineInputBorder(),
                              isDense: true),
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
                        isDense: true),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: const Color(0xFF10B981),
                    title: Text(
                      isPublic
                          ? 'Ativo & Visível no Overlay da Live'
                          : 'Desativado (Privado / Oculto)',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isPublic
                              ? const Color(0xFF10B981)
                              : Colors.white70),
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
                Tab(text: 'Donations & Ko-fi'),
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
