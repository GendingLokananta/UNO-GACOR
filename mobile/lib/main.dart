import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'arcade_theme.dart';
import 'arcade_screens.dart';
import 'game_controller.dart';
import 'music_manager.dart';

// Alias warna lama agar dialog di bawah tetap kompatibel; nilainya kini
// mengikuti palet arcade dari redesign.
const Color pageColor = Arcade.bg;
const Color panelColor = Arcade.panel;
const Color accentColor = Arcade.yellow;
const Color redCard = Color(0xFFFF4D6D);
const Color yellowCard = Color(0xFFFFE600);
const Color greenCard = Color(0xFF3DFF8B);
const Color blueCard = Color(0xFF38B6FF);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final controller = GameController();
  await controller.initialize();
  final music = MusicManager(controller);
  await music.initialize();
  runApp(UnoPartyApp(controller: controller, music: music));
}

class UnoPartyApp extends StatelessWidget {
  const UnoPartyApp({super.key, required this.controller, required this.music});
  final GameController controller;
  final MusicManager music;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UNO Gacor',
      debugShowCheckedModeBanner: false,
      theme: Arcade.theme(),
      home: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final current = controller.state;
          if (current == null) return ArcadeHomeScreen(controller: controller, music: music);
          final room = GameController.mapData(current['room']);
          if (room['status'] == 'lobby') return ArcadeLobbyScreen(controller: controller, music: music);
          return ArcadeGameScreen(controller: controller, music: music);
        },
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller, required this.music});
  final GameController controller;
  final MusicManager music;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TextEditingController _name;
  late final TextEditingController _server;
  final TextEditingController _code = TextEditingController();

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.controller.nickname);
    _server = TextEditingController(text: widget.controller.serverUrl);
  }

  @override
  void dispose() {
    _name.dispose();
    _server.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<bool> _prepare() async {
    await widget.controller.saveSettings(name: _name.text, url: _server.text);
    if (widget.controller.nickname.isEmpty) {
      widget.controller.setNotice('Masukkan nickname terlebih dahulu.', error: true);
      return false;
    }
    return true;
  }

  Future<void> _create() async {
    final gameMode = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: panelColor,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('PILIH MODE PERMAINAN', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
              const SizedBox(height: 7),
              const Text('Tentukan mode yang akan digunakan di room ini.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 18),
              _gameModeOption(
                sheetContext,
                mode: 'classic',
                title: 'UNO',
                subtitle: 'Aturan dan kartu UNO klasik',
                icon: Icons.style_rounded,
                color: accentColor,
              ),
              const SizedBox(height: 10),
              _gameModeOption(
                sheetContext,
                mode: 'unollele',
                title: 'UNOLLELE',
                subtitle: 'Kartu elemental, weakness, dan Dragon',
                icon: Icons.auto_awesome_rounded,
                color: const Color(0xFFB58BFF),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || gameMode == null) return;
    if (await _prepare()) await widget.controller.createRoom(gameMode: gameMode);
  }

  Widget _gameModeOption(
    BuildContext sheetContext, {
    required String mode,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return GestureDetector(
      onTap: () => Navigator.pop(sheetContext, mode),
      child: PixelPanel(
        edge: color,
        shadow: color,
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            color: color,
            child: Icon(icon, color: Arcade.ink, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: Arcade.pixel(size: 11, color: color, height: 1.6)),
              Text(subtitle, style: Arcade.vt(size: 19, color: Arcade.muted, height: 1.1)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: color, size: 28),
        ]),
      ),
    );
  }

  Future<void> _join() async {
    if (!await _prepare()) return;
    if (_code.text.trim().isEmpty) {
      widget.controller.setNotice('Masukkan kode room temanmu.', error: true);
      return;
    }
    await widget.controller.joinRoom(_code.text);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Scaffold(
      body: ArcadeBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(alignment: Alignment.centerRight, child: MusicToggleButton(music: widget.music)),
                    const SizedBox(height: 8),
                    Text('UNO', textAlign: TextAlign.center, style: Arcade.pixel(size: 36, color: Arcade.cyan, height: 1.3)),
                    Text(
                      'GACOR',
                      textAlign: TextAlign.center,
                      style: Arcade.pixel(size: 36, color: Arcade.yellow, height: 1.3)
                          .copyWith(shadows: const [Shadow(color: Arcade.pink, offset: Offset(4, 4))]),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '2–8 PEMAIN · MABAR BARENG TEMAN',
                      textAlign: TextAlign.center,
                      style: Arcade.vt(size: 22, color: Arcade.muted),
                    ),
                    const SizedBox(height: 26),
                    PixelPanel(
                      shadow: Arcade.cyan,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        TextField(
                          controller: _name,
                          maxLength: 18,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'NAMA PEMAIN',
                            prefixIcon: Icon(Icons.person_outline),
                            counterText: '',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _server,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'ALAMAT SERVER',
                            prefixIcon: Icon(Icons.dns_outlined),
                            hintText: 'https://alamat-tunnel-kamu',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Semua pemain pakai alamat server yang sama. Pastikan server dan tunnel sedang aktif.',
                          style: Arcade.vt(size: 18, color: Arcade.muted, height: 1.1),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 24),
                    PixelButton(
                      label: 'BUAT ROOM BARU',
                      icon: Icons.add_rounded,
                      onPressed: controller.busy ? null : _create,
                      color: Arcade.yellow,
                      shadowColor: Arcade.pink,
                      height: 58,
                      fontSize: 12,
                    ),
                    const SizedBox(height: 22),
                    Row(children: [
                      Expanded(child: Container(height: 2, color: Arcade.muted)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('ATAU', style: Arcade.vt(size: 20, color: Arcade.muted)),
                      ),
                      Expanded(child: Container(height: 2, color: Arcade.muted)),
                    ]),
                    const SizedBox(height: 22),
                    TextField(
                      controller: _code,
                      maxLength: 6,
                      textCapitalization: TextCapitalization.characters,
                      textAlign: TextAlign.center,
                      style: Arcade.pixel(size: 16, color: Arcade.yellow, height: 1.6),
                      decoration: const InputDecoration(
                        labelText: 'KODE ROOM TEMAN',
                        counterText: '',
                        hintText: 'ABC123',
                      ),
                    ),
                    const SizedBox(height: 12),
                    PixelButton(
                      label: 'GABUNG ROOM',
                      icon: Icons.login_rounded,
                      onPressed: controller.busy ? null : _join,
                      color: Arcade.bg,
                      textColor: Arcade.white,
                      shadowColor: Arcade.cyan,
                      height: 54,
                      fontSize: 11,
                    ),
                    if (controller.busy) ...[
                      const SizedBox(height: 18),
                      const Center(child: CircularProgressIndicator(color: Arcade.cyan)),
                    ],
                    if (controller.notice.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      NoticeBanner(text: controller.notice, isError: controller.noticeIsError),
                    ],
                    const SizedBox(height: 26),
                    Text(
                      'Host bebas mulai tanpa menunggu 8 slot penuh.',
                      textAlign: TextAlign.center,
                      style: Arcade.vt(size: 19, color: Arcade.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LobbyScreen extends StatelessWidget {
  const LobbyScreen({super.key, required this.controller, required this.music});
  final GameController controller;
  final MusicManager music;


  Widget _playerSlot(Map<String, dynamic> player, Object? hostId) {
    final name = player['name']?.toString() ?? 'Player';
    final online = player['connected'] == true;
    final isHostPlayer = player['id'] == hostId;
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return PixelPanel(
      edge: isHostPlayer ? Arcade.yellow : Arcade.cyan,
      shadow: null,
      padding: const EdgeInsets.all(10),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          color: _avatarColor(name),
          child: Text(initial, style: Arcade.pixel(size: 14, color: Arcade.ink, height: 1)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Arcade.vt(size: 22, height: 1)),
            Text(
              isHostPlayer ? 'HOST' : (online ? 'siap' : 'offline'),
              style: Arcade.vt(
                size: 17,
                color: isHostPlayer ? Arcade.yellow : (online ? Arcade.green : Arcade.muted),
                height: 1,
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _emptySlot() {
    return PixelPanel(
      edge: Arcade.disabled,
      shadow: null,
      padding: const EdgeInsets.all(10),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(border: Border.all(color: Arcade.disabled, width: 2)),
          child: Text('?', style: Arcade.pixel(size: 14, color: Arcade.muted, height: 1)),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text('KOSONG · menunggu…', maxLines: 2, style: Arcade.vt(size: 18, color: Arcade.muted, height: 1))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final room = controller.room;
    final players = (room['players'] as List? ?? []).map((item) => GameController.mapData(item)).toList();
    final isHost = room['hostId'] == controller.myId;
    final canStart = isHost && players.where((p) => p['connected'] == true).length >= 2;
    final gameMode = (room['gameMode'] ?? 'classic').toString();
    final isUnollele = gameMode == 'unollele';
    final modeColor = isUnollele ? Arcade.purple : Arcade.yellow;
    final emptySlots = math.max(0, 8 - players.length);
    return Scaffold(
      appBar: AppBar(
        title: Text(isUnollele ? 'MODE UNOLLELE' : 'MODE UNO', style: Arcade.pixel(size: 12, color: modeColor)),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: controller.leaveRoom),
        actions: [
          MusicToggleButton(music: music),
          IconButton(tooltip: 'Keluar room', onPressed: controller.leaveRoom, icon: const Icon(Icons.exit_to_app_rounded)),
        ],
      ),
      body: ArcadeBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  PixelPanel(
                    shadow: Arcade.pink,
                    padding: const EdgeInsets.all(18),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('KODE ROOM', textAlign: TextAlign.center, style: Arcade.vt(size: 22, color: Arcade.muted)),
                      const SizedBox(height: 10),
                      Text(
                        room['code']?.toString() ?? '------',
                        textAlign: TextAlign.center,
                        style: Arcade.pixel(size: 28, color: Arcade.yellow).copyWith(letterSpacing: 4),
                      ),
                      const SizedBox(height: 14),
                      PixelButton(
                        label: 'SALIN KODE',
                        icon: Icons.copy_rounded,
                        color: Arcade.cyan,
                        shadowColor: Arcade.pink,
                        height: 46,
                        fontSize: 10,
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: room['code']?.toString() ?? ''));
                          controller.setNotice('Kode room disalin. Kirim ke temanmu.');
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Bagikan kode ini ke teman yang mau bermain.',
                        textAlign: TextAlign.center,
                        style: Arcade.vt(size: 18, color: Arcade.muted),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 22),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('PLAYER SELECT', style: Arcade.pixel(size: 10)),
                    Text('${players.length} / 8', style: Arcade.pixel(size: 10, color: Arcade.yellow)),
                  ]),
                  const SizedBox(height: 12),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.4,
                    children: [
                      ...players.map((player) => _playerSlot(player, room['hostId'])),
                      ...List.generate(emptySlots, (_) => _emptySlot()),
                    ],
                  ),
                  const SizedBox(height: 14),
                  PixelPanel(
                    color: isUnollele ? const Color(0xFF241A3D) : Arcade.panel,
                    edge: modeColor,
                    shadow: null,
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      isUnollele
                          ? 'UNOLLELE: elemental & weakness, 10 kartu Colorless 10, 10 efek Dragon, serta spectator sampai pemain terakhir kalah.'
                          : 'Permainan bisa dimulai saat minimal 2 pemain sudah masuk. Tidak perlu menunggu sampai 8 pemain.',
                      style: Arcade.vt(size: 19, color: Arcade.muted, height: 1.1),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (isHost)
                    PixelButton(
                      label: 'MULAI PERMAINAN',
                      icon: Icons.play_arrow_rounded,
                      onPressed: canStart ? controller.startGame : null,
                      color: isUnollele ? Arcade.purple : Arcade.green,
                      shadowColor: Arcade.pink,
                      height: 60,
                      fontSize: 12,
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'Menunggu host memulai permainan…',
                        textAlign: TextAlign.center,
                        style: Arcade.vt(size: 22, color: Arcade.muted),
                      ),
                    ),
                  if (controller.notice.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    NoticeBanner(text: controller.notice, isError: controller.noticeIsError),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GameScreen extends StatelessWidget {
  const GameScreen({super.key, required this.controller, required this.music});
  final GameController controller;
  final MusicManager music;

  Future<void> _playDroppedCard(
    BuildContext context,
    Map<String, dynamic> card,
    List<Map<String, dynamic>> hand,
    Map<String, dynamic> game,
    List<Map<String, dynamic>> players,
    bool isUnollele,
  ) async {
    final id = card['id']?.toString() ?? '';
    String? chosenColor;
    if (card['color'] == 'wild') {
      chosenColor = await _chooseColor(context);
      if (chosenColor == null) return;
    }
    String? targetPlayerId;
    String? discardHandCardId;
    String? reviveCardId;
    String? blockedElement;
    if (isUnollele && card['type'] == 'dragon') {
      switch (card['effect']) {
        case 'switch_hand':
          targetPlayerId = await _chooseSwitchTarget(context, players, controller.myId);
          if (targetPlayerId == null) return;
          break;
        case 'discard':
          if (hand.length > 1) {
            final choices = hand.where((item) => item['id'] != id).toList();
            final selected = await _chooseDiscardHandCard(context, choices);
            if (selected == null) return;
            if (selected != '__none__') discardHandCardId = selected;
          }
          break;
        case 'revive':
          if (hand.length > 1) {
            final pile = (game['discardPile'] as List? ?? []).map((item) => GameController.mapData(item)).toList();
            reviveCardId = await _chooseReviveCard(context, pile);
            if (reviveCardId == null) return;
          }
          break;
        case 'block':
          blockedElement = await _chooseBlockedElement(context);
          if (blockedElement == null) return;
          break;
      }
    }
    controller.playCard(id, chosenColor: chosenColor, targetPlayerId: targetPlayerId,
      discardHandCardId: discardHandCardId, reviveCardId: reviveCardId, blockedElement: blockedElement);
  }

  Future<void> _showCardDescriptions(BuildContext context, bool isUnollele) async {
    final entries = isUnollele
        ? <(String, String)>[
            ('Kartu Elemental', 'Mainkan kartu dengan angka lebih tinggi pada elemen yang sama, atau manfaatkan hubungan weakness antar elemen.'),
            ('Colorless 10', 'Dapat melawan Dragon atau kartu elemental dengan angka di bawah 10. Colorless dapat dikalahkan oleh kartu elemental angka berapa pun.'),
            ('Dragon Skip All', 'Melewati pemain lain dan mempertahankan giliran sesuai aturan Dragon Skip All.'),
            ('Dragon Reverse', 'Membalik arah permainan.'),
            ('Dragon +2', 'Pemain berikutnya mengambil 2 kartu dan gilirannya dilewati.'),
            ('Dragon Reroll 4', 'Buang sisa kartu tangan ke deck, kocok, lalu ambil 4 kartu baru.'),
            ('Dragon Switch', 'Tukar seluruh kartu tangan dengan pemain aktif yang dipilih.'),
            ('Dragon +1 All', 'Semua pemain aktif selain pemain yang memainkan kartu mengambil 1 kartu.'),
            ('Dragon Discard', 'Buang hingga 1 kartu dari tangan ke discard pile tanpa mengaktifkan efek kartu yang dibuang.'),
            ('Dragon Reset All', 'Semua pemain aktif membuang tangan lalu mengambil 7 kartu baru. Spectator tidak terkena efek.'),
            ('Dragon Revive', 'Pilih 1 kartu dari discard pile untuk diambil ke tangan. Jika kartu ini menghabiskan tangan, langsung menang.'),
            ('Dragon Block', 'Pilih satu elemen yang tidak boleh dimainkan sampai giliran kembali kepada pemain yang memblokir.'),
          ]
        : <(String, String)>[
            ('Kartu Angka', 'Mainkan jika warna atau angka cocok dengan kartu teratas.'),
            ('Skip', 'Melewati giliran pemain berikutnya.'),
            ('Reverse', 'Membalik arah permainan.'),
            ('Draw 2', 'Pemain berikutnya mengambil 2 kartu dan kehilangan giliran.'),
            ('Wild', 'Pilih warna aktif berikutnya.'),
            ('Wild Draw 4', 'Pilih warna; pemain berikutnya mengambil 4 kartu dan kehilangan giliran.'),
          ];
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: panelColor,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * .68,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('DESKRIPSI KARTU', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1)),
              const SizedBox(height: 12),
              Expanded(child: ListView.separated(
                itemCount: entries.length,
                separatorBuilder: (_, __) => const Divider(color: Colors.white12),
                itemBuilder: (_, index) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(entries[index].$1, style: const TextStyle(fontWeight: FontWeight.w900, color: accentColor)),
                    const SizedBox(height: 4),
                    Text(entries[index].$2, style: const TextStyle(fontSize: 13, height: 1.4, color: Colors.white70)),
                  ]),
                ),
              )),
            ]),
          ),
        ),
      ),
    );
  }


  Future<String?> _chooseColor(BuildContext context) async {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: panelColor,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('PILIH WARNA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            const SizedBox(height: 18),
            Row(children: [
              _colorChoice(context, 'red', redCard),
              _colorChoice(context, 'yellow', yellowCard),
              _colorChoice(context, 'green', greenCard),
              _colorChoice(context, 'blue', blueCard),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _colorChoice(BuildContext context, String value, Color color) {
    return Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: InkWell(
      onTap: () => Navigator.pop(context, value),
      borderRadius: BorderRadius.circular(14),
      child: Container(height: 62, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.check, color: Colors.black, size: 28)),
    )));
  }

  Future<String?> _chooseSwitchTarget(
    BuildContext context,
    List<Map<String, dynamic>> players,
    String myId,
  ) async {
    final eligible = players
        .where((player) =>
            player['id'] != myId &&
            player['connected'] == true &&
            player['isSpectator'] != true)
        .toList();
    if (eligible.isEmpty) {
      controller.setNotice('Tidak ada pemain lain yang sedang online untuk ditukar kartunya.', error: true);
      return null;
    }

    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: panelColor,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('DRAGON SWITCH', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.3, color: Color(0xFFD7B8FF))),
            const SizedBox(height: 5),
            const Text('Pilih pemain yang akan bertukar seluruh kartu tangan denganmu.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 12)),
            const SizedBox(height: 12),
            SizedBox(
              height: (MediaQuery.of(sheetContext).size.height * .55).clamp(120.0, 420.0).toDouble(),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: eligible.length,
                separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
                itemBuilder: (context, index) {
                  final player = eligible[index];
                  final id = player['id'].toString();
                  final name = player['name']?.toString() ?? 'Pemain';
                  return ListTile(
                    leading: CircleAvatar(backgroundColor: const Color(0xFF7043A5), child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900))),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('${player['cardCount'] ?? 0} kartu di tangan', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                    trailing: const Icon(Icons.swap_horiz_rounded, color: Color(0xFFD7B8FF)),
                    onTap: () => Navigator.pop(sheetContext, id),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Future<String?> _chooseBlockedElement(BuildContext context) {
    const elements = [
      ('fire', 'FIRE', Icons.local_fire_department_rounded),
      ('water', 'WATER', Icons.water_drop_rounded),
      ('grass', 'GRASS', Icons.eco_rounded),
      ('electric', 'ELECTRIC', Icons.bolt_rounded),
      ('ground', 'GROUND', Icons.terrain_rounded),
      ('colorless', 'COLORLESS', Icons.circle_outlined),
      ('dragon', 'DRAGON', Icons.auto_awesome_rounded),
    ];
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: panelColor,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('DRAGON BLOCK', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFD7B8FF), letterSpacing: 1.2)),
            const SizedBox(height: 5),
            const Text('Pilih elemen yang tidak boleh dimainkan sampai giliranmu kembali.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 12)),
            const SizedBox(height: 10),
            ...elements.map((item) => ListTile(
              dense: true,
              leading: Icon(item.$3, color: _elementColor(item.$1)),
              title: Text(item.$2, style: const TextStyle(fontWeight: FontWeight.w800)),
              trailing: const Icon(Icons.block_rounded, color: Color(0xFFD7B8FF)),
              onTap: () => Navigator.pop(sheetContext, item.$1),
            )),
          ]),
        ),
      ),
    );
  }

  Future<String?> _chooseDiscardHandCard(
    BuildContext context,
    List<Map<String, dynamic>> cards,
  ) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: panelColor,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('DRAGON DISCARD', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFD7B8FF), letterSpacing: 1.2)),
            const SizedBox(height: 5),
            const Text('Pilih hingga satu kartu untuk dibuang tanpa mengaktifkan efeknya.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 12)),
            const SizedBox(height: 10),
            SizedBox(
              height: (MediaQuery.of(sheetContext).size.height * .45).clamp(120.0, 340.0).toDouble(),
              child: ListView.separated(
                itemCount: cards.length,
                separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
                itemBuilder: (context, index) {
                  final card = cards[index];
                  final id = card['id']?.toString() ?? '';
                  return ListTile(
                    leading: CardFace(card: card, width: 34, height: 52),
                    title: Text(_cardDescription(card), style: const TextStyle(fontWeight: FontWeight.w800)),
                    trailing: const Icon(Icons.delete_outline_rounded, color: Color(0xFFD7B8FF)),
                    onTap: () => Navigator.pop(sheetContext, id),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            OutlinedButton(
              onPressed: () => Navigator.pop(sheetContext, '__none__'),
              child: const Text('TIDAK MEMBUANG KARTU'),
            ),
          ]),
        ),
      ),
    );
  }

  Future<String?> _chooseReviveCard(
    BuildContext context,
    List<Map<String, dynamic>> cards,
  ) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: panelColor,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('DRAGON REVIVE', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFD7B8FF), letterSpacing: 1.2)),
            const SizedBox(height: 5),
            const Text('Lihat discard pile dan pilih satu kartu untuk diambil ke tangan.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 12)),
            const SizedBox(height: 10),
            SizedBox(
              height: (MediaQuery.of(sheetContext).size.height * .58).clamp(150.0, 440.0).toDouble(),
              child: ListView.separated(
                itemCount: cards.length,
                separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
                itemBuilder: (context, index) {
                  final card = cards[index];
                  final id = card['id']?.toString() ?? '';
                  return ListTile(
                    leading: CardFace(card: card, width: 34, height: 52),
                    title: Text(_cardDescription(card), style: const TextStyle(fontWeight: FontWeight.w800)),
                    trailing: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFFD7B8FF)),
                    onTap: () => Navigator.pop(sheetContext, id),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }

  String _cardDescription(Map<String, dynamic> card) {
    if (card['type'] == 'dragon') {
      final effect = card['effect']?.toString() ?? '';
      const labels = {
        'skip': 'Dragon Skip All',
        'switch_direction': 'Dragon Switch Direction',
        'draw_two': 'Dragon +2',
        'reroll': 'Dragon Reroll 4',
        'switch_hand': 'Dragon Switch',
        'draw_one_all': 'Dragon +1 All',
        'discard': 'Dragon Discard',
        'reset_all': 'Dragon Reset All',
        'revive': 'Dragon Revive',
        'block': 'Dragon Block',
      };
      return labels[effect] ?? 'Dragon';
    }
    return '${(card['element'] ?? 'Colorless').toString().toUpperCase()} ${card['number'] ?? ''}';
  }

  @override
  Widget build(BuildContext context) {
    final room = controller.room;
    final game = controller.game;
    final isUnollele = room['gameMode'] == 'unollele';
    final players = (room['players'] as List? ?? []).map((item) => GameController.mapData(item)).toList();
    final hand = (game['hand'] as List? ?? []).map((item) => GameController.mapData(item)).toList();
    final playableIds = (game['playableCardIds'] as List? ?? []).map((item) => item.toString()).toSet();
    final winnerIds = (game['winnerIds'] as List? ?? []).map((item) => item.toString()).toSet();
    final isWinner = game['isSpectator'] == true || winnerIds.contains(controller.myId);
    final myTurn = game['currentPlayerId'] == controller.myId &&
        room['status'] == 'playing' &&
        !isWinner;
    final pendingUno = game['pendingUno']?.toString();
    final topCard = GameController.mapData(game['topCard']);
    final currentPlayer = players.where((player) => player['id'] == game['currentPlayerId']).firstOrNull;
    final loserId = game['loserId']?.toString();
    final loser = players.where((player) => player['id'] == loserId).firstOrNull;
    final loserName = loser?['name']?.toString() ?? 'Pemain';
    final onlinePlayerCount = players.where((player) => player['connected'] == true).length;
    final modeColor = isUnollele ? Arcade.purple : Arcade.yellow;
    final playing = room['status'] == 'playing';
    final finished = room['status'] == 'finished';

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        title: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(isUnollele ? 'MODE UNOLLELE' : 'MODE UNO', style: Arcade.pixel(size: 11, color: modeColor)),
          Text('ROOM ${room['code'] ?? ''}', style: Arcade.vt(size: 18, color: Arcade.muted, height: 1)),
        ]),
        actions: [
          MusicToggleButton(music: music),
          IconButton(onPressed: controller.leaveRoom, icon: const Icon(Icons.exit_to_app_rounded), tooltip: 'Keluar permainan'),
        ],
      ),
      body: ArcadeBackground(
        child: SafeArea(
          child: Stack(children: [
            Column(children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if ((game['lastMove']?.toString() ?? '').isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: Arcade.panel, border: Border.all(color: Arcade.cyan, width: 2)),
                        child: Text(
                          game['lastMove'].toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Arcade.vt(size: 19, color: Arcade.muted, height: 1.1),
                        ),
                      ),
                    if (isUnollele && game['blockedElement'] != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'BLOCK: ${game['blockedElement'].toString().toUpperCase()}',
                          textAlign: TextAlign.center,
                          style: Arcade.pixel(size: 9, color: Arcade.pink),
                        ),
                      ),
                    DragTarget<Map<String, dynamic>>(
                      onWillAcceptWithDetails: (details) => myTurn && playableIds.contains(details.data['id']?.toString()),
                      onAcceptWithDetails: (details) => _playDroppedCard(context, details.data, hand, game, players, isUnollele),
                      builder: (context, candidates, rejected) => AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        decoration: BoxDecoration(
                          border: Border.all(color: candidates.isNotEmpty ? Arcade.yellow : Colors.transparent, width: 3),
                        ),
                        child: CircularGameTable(
                          players: players,
                          turnOrder: (game['turnOrder'] as List? ?? []).map((item) => item.toString()).toList(),
                          myId: controller.myId,
                          currentPlayerId: game['currentPlayerId']?.toString() ?? '',
                          direction: (game['direction'] as num?)?.toInt() ?? 1,
                          center: _buildTableCenter(
                            game: game,
                            topCard: topCard,
                            currentPlayerName: currentPlayer?['name']?.toString() ?? 'PEMAIN',
                            isFinished: finished,
                            isWinner: isWinner,
                            isUnollele: isUnollele,
                            myTurn: myTurn,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('KARTUMU', style: Arcade.pixel(size: 10, color: Arcade.cyan)),
                      Text('${hand.length} KARTU', style: Arcade.vt(size: 19, color: Arcade.muted)),
                    ]),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 128,
                      child: hand.isEmpty
                          ? Center(
                              child: Text(
                                isWinner ? 'Kamu sudah menang — sekarang menjadi spectator.' : 'Tidak ada kartu di tangan.',
                                textAlign: TextAlign.center,
                                style: Arcade.vt(size: 20, color: Arcade.muted),
                              ),
                            )
                          : ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: hand.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 6),
                              itemBuilder: (context, index) {
                                final card = hand[index];
                                final id = card['id']?.toString() ?? '';
                                final canPlay = playableIds.contains(id) && myTurn && playing;
                                final face = CardFace(card: card, width: 66, height: 98, glow: canPlay);
                                return Opacity(
                                  opacity: canPlay ? 1 : .48,
                                  child: LongPressDraggable<Map<String, dynamic>>(
                                    data: card,
                                    maxSimultaneousDrags: canPlay ? 1 : 0,
                                    feedback: Material(
                                      color: Colors.transparent,
                                      child: Transform.scale(scale: 1.12, child: CardFace(card: card, width: 66, height: 98, glow: true)),
                                    ),
                                    childWhenDragging: Opacity(opacity: .22, child: face),
                                    child: InkWell(
                                      onTap: canPlay ? () => _playDroppedCard(context, card, hand, game, players, isUnollele) : null,
                                      child: face,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                    if (playing) ...[
                      const SizedBox(height: 16),
                      Row(children: [
                        Expanded(
                          child: PixelButton(
                            label: 'UNO!',
                            icon: Icons.campaign_rounded,
                            onPressed: !isWinner && pendingUno == controller.myId ? controller.callUno : null,
                            color: Arcade.yellow,
                            shadowColor: Arcade.pink,
                            height: 52,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: PixelButton(
                            label: 'TEMBAK UNO',
                            icon: Icons.gps_fixed_rounded,
                            onPressed: pendingUno != null && pendingUno != controller.myId ? controller.catchUno : null,
                            color: Arcade.danger,
                            textColor: Arcade.white,
                            shadowColor: Arcade.cyan,
                            height: 52,
                            fontSize: 9,
                          ),
                        ),
                      ]),
                    ],
                  ]),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                decoration: const BoxDecoration(
                  color: Arcade.panel,
                  border: Border(top: BorderSide(color: Arcade.white, width: 3)),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (playing) ...[
                    PixelButton(
                      label: 'DESKRIPSI KARTU',
                      icon: Icons.info_outline_rounded,
                      onPressed: () => _showCardDescriptions(context, isUnollele),
                      color: Arcade.bg,
                      textColor: Arcade.cyan,
                      shadowColor: Arcade.cyan,
                      height: 42,
                      fontSize: 9,
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (finished)
                    const SizedBox.shrink()
                  else if (isWinner)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        'KAMU MENANG! Kamu sekarang menjadi spectator sampai permainan selesai.',
                        textAlign: TextAlign.center,
                        style: Arcade.vt(size: 22, color: Arcade.green, height: 1.1),
                      ),
                    )
                  else ...[
                    Row(children: [
                      Expanded(
                        child: PixelButton(
                          label: 'AMBIL 1 KARTU',
                          icon: Icons.add_card_rounded,
                          onPressed: myTurn && game['canDraw'] == true ? controller.drawCard : null,
                          color: modeColor,
                          shadowColor: Arcade.pink,
                          fontSize: 9,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PixelButton(
                          label: 'LEWATI',
                          icon: Icons.skip_next_rounded,
                          onPressed: myTurn && game['turnHasDrawn'] == true ? controller.passTurn : null,
                          color: Arcade.bg,
                          textColor: Arcade.white,
                          shadowColor: Arcade.cyan,
                          fontSize: 9,
                        ),
                      ),
                    ]),
                    if (myTurn && playableIds.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Ambil 1 kartu dulu, lalu mainkan kartu atau lewati giliran.',
                          textAlign: TextAlign.center,
                          style: Arcade.vt(size: 18, color: Arcade.muted),
                        ),
                      ),
                  ],
                  if (controller.notice.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    NoticeBanner(text: controller.notice, isError: controller.noticeIsError),
                  ],
                ]),
              ),
            ]),
            if (finished)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withOpacity(.8),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 340),
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: PixelPanel(
                          edge: Arcade.pink,
                          shadow: Arcade.pink,
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Icon(Icons.sentiment_very_dissatisfied_rounded, color: Arcade.pink, size: 46),
                              const SizedBox(height: 12),
                              Text(
                                '$loserName KALAH',
                                textAlign: TextAlign.center,
                                style: Arcade.pixel(size: 13, color: Arcade.pink, height: 1.6),
                              ),
                              const SizedBox(height: 22),
                              PixelButton(
                                label: 'MAIN ULANG',
                                icon: Icons.replay_rounded,
                                onPressed: controller.connected && onlinePlayerCount >= 2 ? controller.restartGame : null,
                                color: Arcade.green,
                                shadowColor: Arcade.cyan,
                                height: 52,
                                fontSize: 10,
                              ),
                              if (onlinePlayerCount < 2)
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text(
                                    'Minimal 2 pemain harus online untuk memulai ulang.',
                                    textAlign: TextAlign.center,
                                    style: Arcade.vt(size: 18, color: Arcade.yellow),
                                  ),
                                ),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: controller.leaveRoom,
                                icon: const Icon(Icons.home_rounded, size: 17),
                                label: Text('KELUAR KE BERANDA', style: Arcade.pixel(size: 9, color: Arcade.muted)),
                                style: TextButton.styleFrom(foregroundColor: Arcade.muted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _buildTableCenter({
    required Map<String, dynamic> game,
    required Map<String, dynamic> topCard,
    required String currentPlayerName,
    required bool isFinished,
    required bool isWinner,
    required bool isUnollele,
    required bool myTurn,
  }) {
    final turnLabel = isFinished
        ? 'SELESAI'
        : (isWinner ? 'SPECTATOR' : (myTurn ? 'GILIRANMU' : currentPlayerName.toUpperCase()));
    final turnColor = isFinished || isWinner || myTurn ? Arcade.yellow : Arcade.white;
    final reversed = game['direction'] == -1;
    return Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
      Text(
        turnLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: Arcade.pixel(size: 9, color: turnColor),
      ),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Column(children: [
          Container(
            width: 40,
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Arcade.panel, border: Border.all(color: Arcade.white, width: 3)),
            child: Text('${game['deckCount'] ?? 0}', style: Arcade.pixel(size: 11, color: Arcade.cyan)),
          ),
          const SizedBox(height: 4),
          Text('AMBIL', style: Arcade.vt(size: 16, color: Arcade.muted, height: 1)),
        ]),
        const SizedBox(width: 10),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          transitionBuilder: (child, animation) => ScaleTransition(
            scale: Tween<double>(begin: .72, end: 1).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack)),
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: CardFace(key: ValueKey(topCard['id']?.toString() ?? 'empty'), card: topCard, width: 50, height: 74),
        ),
        const SizedBox(width: 10),
        Column(children: [
          Icon(reversed ? Icons.rotate_left_rounded : Icons.rotate_right_rounded, color: Arcade.cyan, size: 26),
          const SizedBox(height: 4),
          Text(reversed ? 'BALIK' : 'SEARAH', style: Arcade.vt(size: 16, color: Arcade.muted, height: 1)),
        ]),
      ]),
      const SizedBox(height: 6),
      TurnCountdown(deadline: (game['turnDeadline'] as num?)?.toInt(), active: !isFinished),
    ]);
  }
}

class UnoCallButton extends StatefulWidget {
  const UnoCallButton({super.key, required this.onCall});
  final VoidCallback onCall;

  @override
  State<UnoCallButton> createState() => _UnoCallButtonState();
}

class _UnoCallButtonState extends State<UnoCallButton> {
  bool _expired = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _expired = true);
    });
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: _expired ? null : widget.onCall,
      style: FilledButton.styleFrom(backgroundColor: yellowCard, foregroundColor: Colors.black, disabledBackgroundColor: Colors.white12, disabledForegroundColor: Colors.white54, minimumSize: const Size.fromHeight(44)),
      child: Text(_expired ? 'WAKTU UNO HABIS' : 'UNO!', style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
    ),
  );
}

class UnoShootButton extends StatefulWidget {
  const UnoShootButton({super.key, required this.onShoot});
  final VoidCallback onShoot;

  @override
  State<UnoShootButton> createState() => _UnoShootButtonState();
}

class _UnoShootButtonState extends State<UnoShootButton> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton.icon(
      onPressed: _ready ? widget.onShoot : null,
      icon: const Icon(Icons.gps_fixed_rounded),
      label: Text(_ready ? 'TEMBAK UNO (+2)' : 'TUNGGU 0,5 DETIK...'),
      style: FilledButton.styleFrom(backgroundColor: redCard, foregroundColor: Colors.white, disabledBackgroundColor: Colors.white12, disabledForegroundColor: Colors.white54, minimumSize: const Size.fromHeight(44), textStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: .6)),
    ),
  );
}

class CircularGameTable extends StatelessWidget {
  const CircularGameTable({
    super.key,
    required this.players,
    required this.turnOrder,
    required this.myId,
    required this.currentPlayerId,
    required this.direction,
    required this.center,
  });

  final List<Map<String, dynamic>> players;
  final List<String> turnOrder;
  final String myId;
  final String currentPlayerId;
  final int direction;
  final Widget center;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 330,
      width: double.infinity,
      child: LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth;
        const height = 330.0;
        final seatWidth = players.length >= 7 ? 64.0 : players.length >= 5 ? 72.0 : 80.0;
        const seatHeight = 82.0;
        final centerX = width / 2;
        final centerY = height / 2;
        final radiusX = width * .42;
        final radiusY = height * .40;
        final ids = turnOrder.isNotEmpty ? turnOrder : players.map((player) => player['id'].toString()).toList();
        final myIndex = ids.indexOf(myId);
        final count = ids.length;
        final widgets = <Widget>[];

        widgets.add(Positioned.fromRect(
          rect: Rect.fromCenter(center: Offset(centerX, centerY), width: radiusX * 2, height: radiusY * 2),
          child: DashedRing(color: Arcade.pink),
        ));

        final centerWidth = math.min(width * .46, 190.0).toDouble();
        widgets.add(Positioned(left: centerX - centerWidth / 2, top: centerY - 75, width: centerWidth, height: 150, child: center));

        for (var i = 0; i < count; i++) {
          final index = (myIndex < 0 ? i : (myIndex + (direction >= 0 ? i : -i) + count * 2) % count);
          final id = ids[index];
          final player = players.where((item) => item['id'] == id).firstOrNull;
          if (player == null) continue;
          final angle = math.pi / 2 + (direction >= 0 ? 1 : -1) * (2 * math.pi * i / count);
          final left = (centerX + radiusX * math.cos(angle) - seatWidth / 2).clamp(0.0, width - seatWidth).toDouble();
          final top = (centerY + radiusY * math.sin(angle) - seatHeight / 2).clamp(0.0, height - seatHeight).toDouble();
          widgets.add(Positioned(
            left: left,
            top: top,
            width: seatWidth,
            height: seatHeight,
            child: PlayerSeat(
              player: player,
              isMe: id == myId,
              isCurrent: id == currentPlayerId,
              compact: players.length >= 7,
            ),
          ));
        }
        return Stack(clipBehavior: Clip.none, children: widgets);
      }),
    );
  }
}

class PlayerSeat extends StatelessWidget {
  const PlayerSeat({super.key, required this.player, required this.isMe, required this.isCurrent, required this.compact});
  final Map<String, dynamic> player;
  final bool isMe;
  final bool isCurrent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final name = player['name']?.toString() ?? 'Player';
    final spectator = player['isSpectator'] == true;
    final online = player['connected'] == true;
    final ring = spectator
        ? Arcade.green
        : (isCurrent ? Arcade.yellow : (isMe ? Arcade.cyan : Arcade.white));
    final size = compact ? 38.0 : 44.0;
    final label = spectator ? '${isMe ? 'KAMU' : name} · MENANG' : (isMe ? 'KAMU' : name);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _avatarColor(name),
          border: Border.all(color: ring, width: 3),
          boxShadow: isCurrent ? const [BoxShadow(color: Arcade.yellow, blurRadius: 12)] : null,
        ),
        child: Text(
          name.isEmpty ? '?' : name.characters.first.toUpperCase(),
          style: Arcade.pixel(size: compact ? 12 : 14, color: Arcade.ink, height: 1),
        ),
      ),
      const SizedBox(height: 3),
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: Arcade.vt(
          size: 16,
          color: isCurrent ? Arcade.yellow : (spectator ? Arcade.green : Arcade.white),
          height: 1,
        ),
      ),
      Text(
        spectator ? 'SPECTATOR' : '${player['cardCount'] ?? 0} kartu${online ? '' : ' · offline'}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Arcade.vt(size: 14, color: Arcade.muted, height: 1),
      ),
    ]);
  }
}

class TurnCountdown extends StatefulWidget {
  const TurnCountdown({super.key, required this.deadline, required this.active});
  final int? deadline;
  final bool active;

  @override
  State<TurnCountdown> createState() => _TurnCountdownState();
}

class _TurnCountdownState extends State<TurnCountdown> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.active && widget.deadline != null
        ? ((widget.deadline! - DateTime.now().millisecondsSinceEpoch) / 1000).ceil().clamp(0, 15)
        : 0;
    final color = remaining <= 5 ? const Color(0xFFFF6B6B) : accentColor;
    return Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.timer_outlined, size: 13, color: color),
      const SizedBox(width: 3),
      Text(widget.active ? '$remaining dtk' : '—', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: color)),
    ]);
  }
}

class MusicToggleButton extends StatelessWidget {
  const MusicToggleButton({super.key, required this.music});
  final MusicManager music;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: music,
      builder: (context, _) => IconButton(
        tooltip: music.muted ? 'Aktifkan musik' : 'Matikan musik',
        onPressed: music.toggleMuted,
        icon: Icon(music.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, color: music.muted ? Colors.white54 : accentColor),
      ),
    );
  }
}

class CardFace extends StatelessWidget {
  const CardFace({super.key, required this.card, required this.width, required this.height, this.glow = false});
  final Map<String, dynamic> card;
  final double width;
  final double height;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    if (card['type'] == 'number' || card['type'] == 'dragon' || card.containsKey('element')) {
      return _buildUnolleleCard();
    }
    return _buildClassicCard();
  }

  BoxDecoration _frame(Color color) => BoxDecoration(
        color: color,
        border: Border.all(color: glow ? Arcade.white : Arcade.ink, width: 3),
        boxShadow: [
          BoxShadow(color: glow ? Arcade.yellow : Colors.black, offset: const Offset(3, 3)),
        ],
      );

  Widget _buildUnolleleCard() {
    final element = card['element']?.toString() ?? 'colorless';
    final isDragon = card['type'] == 'dragon' || element == 'dragon';
    final color = _elementColor(element);
    final number = card['number']?.toString() ?? '';
    final effect = card['effect']?.toString() ?? '';
    final effectLabel = switch (effect) {
      'skip' => 'SKIP ALL',
      'switch_direction' => 'REVERSE',
      'draw_two' => '+2',
      'reroll' => 'REROLL 4',
      'switch_hand' => 'SWITCH',
      'draw_one_all' => '+1 ALL',
      'discard' => 'DISCARD',
      'reset_all' => 'RESET',
      'revive' => 'REVIVE',
      'block' => 'BLOCK',
      _ => 'DRAGON',
    };
    final icon = isDragon ? Icons.auto_awesome_rounded : _elementIcon(element);
    final ink = color.computeLuminance() < .36 ? Colors.white : Arcade.ink;

    return Container(
      width: width,
      height: height,
      padding: EdgeInsets.all(width * .06),
      decoration: _frame(color),
      child: Column(children: [
        Text(
          isDragon ? 'DRAGON' : element.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.clip,
          style: Arcade.pixel(size: width * .095, color: ink, height: 1.3),
        ),
        Expanded(
          child: Center(
            child: isDragon
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icon, size: width * .36, color: ink),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(effectLabel, style: Arcade.pixel(size: width * .11, color: ink, height: 1.2)),
                    ),
                  ])
                : Container(
                    width: width * .72,
                    height: height * .46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: Arcade.white, border: Border.all(color: Arcade.ink, width: 2)),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        number,
                        style: Arcade.pixel(
                          size: width * .36,
                          color: color.computeLuminance() < .36 ? color : Arcade.ink,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        Text(
          isDragon ? 'EFEK UNIK' : 'UNOLLELE',
          maxLines: 1,
          textAlign: TextAlign.center,
          style: Arcade.vt(size: width * .17, color: ink, height: 1),
        ),
      ]),
    );
  }

  Widget _buildClassicCard() {
    final color = _colorFor(card['color']?.toString());
    final value = card['value']?.toString() ?? '?';
    final label = switch (value) {
      'wild' => 'WILD',
      'wild_draw4' => '+4',
      'draw2' => '+2',
      'reverse' => 'REV',
      'skip' => 'SKIP',
      _ => value,
    };
    final ink = color.computeLuminance() < .45 ? Colors.white : Arcade.ink;
    final big = label.length > 2 ? width * .17 : width * .32;
    return Container(
      width: width,
      height: height,
      padding: EdgeInsets.all(width * .07),
      decoration: _frame(color),
      child: Stack(children: [
        Positioned(left: 1, top: 0, child: Text(label, style: Arcade.pixel(size: width * .12, color: ink, height: 1.2))),
        Center(
          child: Container(
            width: width * .8,
            height: height * .42,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Arcade.white, border: Border.all(color: Arcade.ink, width: 2)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: Arcade.pixel(size: big, color: color.computeLuminance() < .45 ? color : Arcade.ink, height: 1)),
            ),
          ),
        ),
        Positioned(right: 1, bottom: 0, child: Text(label, style: Arcade.pixel(size: width * .12, color: ink, height: 1.2))),
      ]),
    );
  }
}

Color _elementColor(String element) => switch (element) {
  'fire' => const Color(0xFFFF5A36),
  'water' => const Color(0xFF38B6FF),
  'grass' => const Color(0xFF3DFF8B),
  'electric' => const Color(0xFFFFE600),
  'ground' => const Color(0xFFC68B59),
  'colorless' => const Color(0xFF8A90B8),
  'dragon' => const Color(0xFFB57BFF),
  _ => const Color(0xFF8A90B8),
};

IconData _elementIcon(String element) => switch (element) {
  'fire' => Icons.local_fire_department_rounded,
  'water' => Icons.water_drop_rounded,
  'grass' => Icons.eco_rounded,
  'electric' => Icons.bolt_rounded,
  'ground' => Icons.terrain_rounded,
  'colorless' => Icons.circle_outlined,
  _ => Icons.style_rounded,
};

String _unolleleRuleHint(Map<String, dynamic> topCard) {
  if (topCard['type'] == 'dragon') {
    return 'Colorless 10 dapat melawan Dragon; elemen lain mengikuti aturan weakness.';
  }
  final element = topCard['element']?.toString() ?? '';
  if (element == 'colorless') {
    return 'Colorless 10: dapat dikalahkan semua kartu elemental (angka berapa pun); Dragon tidak bisa.';
  }
  const weakness = {
    'fire': 'Water / Ground',
    'water': 'Grass / Electric',
    'grass': 'Fire',
    'electric': 'Ground',
    'ground': 'Water / Grass',
  };
  final weakTypes = weakness[element] ?? '-';
  return 'Weakness: $weakTypes • Colorless 10 hanya di atas angka yang lebih rendah atau Dragon';
}

class NoticeBanner extends StatelessWidget {
  const NoticeBanner({super.key, required this.text, this.isError = false});
  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final accent = isError ? Arcade.pink : Arcade.green;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFF3A1020) : const Color(0xFF0F2E24),
        border: Border.all(color: accent, width: 2),
      ),
      child: Text(text, style: Arcade.vt(size: 19, color: isError ? const Color(0xFFFFB9D9) : Arcade.green, height: 1.2)),
    );
  }
}

Color _colorFor(String? value) => switch (value) {
      'red' => redCard,
      'yellow' => yellowCard,
      'green' => greenCard,
      'blue' => blueCard,
      'wild' => const Color(0xFF2A2A55),
      _ => Colors.grey,
    };

Color _avatarColor(String value) {
  const colors = [Arcade.cyan, Arcade.yellow, Arcade.pink, Arcade.green, Arcade.purple, Color(0xFFFF9AA2)];
  return colors[value.hashCode.abs() % colors.length];
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
