import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game_controller.dart';
import 'game_screen.dart';
import 'help_screen.dart';
import 'music_manager.dart';
import 'theme.dart';

InputDecoration _field(String hint, {Color border = Colors.white}) => InputDecoration(
      hintText: hint,
      hintStyle: body(22, const Color(0xFF7A7EAA)),
      counterText: '',
      filled: true,
      fillColor: panelColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: border, width: 3)),
      focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: yellow, width: 3)),
    );

/// Halaman yang bisa digulir; [footer] menempel di bawah kalau layarnya cukup tinggi.
class _Page extends StatelessWidget {
  const _Page({required this.children, this.footer});
  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bgColor,
        body: ArcadeBackground(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(children: [
                Expanded(
                  child: ListView(padding: const EdgeInsets.fromLTRB(22, 20, 22, 20), children: children),
                ),
                if (footer != null) Padding(padding: const EdgeInsets.fromLTRB(20, 0, 24, 20), child: footer),
              ]),
            ),
          ),
        ),
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller, required this.music});
  final GameController controller;
  final MusicManager music;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TextEditingController _name = TextEditingController(text: widget.controller.nickname);
  final TextEditingController _code = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<bool> _prepare() async {
    final c = widget.controller;
    await c.saveSettings(name: _name.text, url: c.serverUrl);
    if (c.nickname.isEmpty) {
      c.setNotice('Masukkan nama pemain dulu.', error: true);
      return false;
    }
    if (c.serverUrl.isEmpty) {
      c.setNotice('Isi alamat server dulu lewat tombol SERVER di atas.', error: true);
      return false;
    }
    return true;
  }

  Future<void> _create(String mode) async {
    if (await _prepare()) await widget.controller.createRoom(gameMode: mode);
  }

  Future<void> _join() async {
    if (!await _prepare()) return;
    if (_code.text.trim().isEmpty) {
      widget.controller.setNotice('Masukkan kode room temanmu.', error: true);
      return;
    }
    await widget.controller.joinRoom(_code.text);
  }

  Widget _mode(String mode, String title, String subtitle, Color color, Color shadow) => PixelButton(
        height: 78,
        color: color,
        border: Colors.white,
        shadow: shadow,
        onTap: widget.controller.busy ? null : () => _create(mode),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: pixel(16)),
          Text(subtitle, style: body()),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final status = c.serverUrl.isEmpty ? 'ISI SERVER' : (c.connected ? 'SERVER OK' : 'SERVER');
    return _Page(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        PixelButton(
          width: 150,
          height: 44,
          onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ServerScreen(controller: c))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, color: c.connected ? green : (c.serverUrl.isEmpty ? pink : yellow)),
            const SizedBox(width: 8),
            Text(status, style: body()),
          ]),
        ),
        MusicButton(music: widget.music),
      ]),
      const SizedBox(height: 18),
      Center(child: Image.asset('assets/images/logo.jpg', width: 140, height: 140, semanticLabel: 'Logo UNO Gacor')),
      const SizedBox(height: 16),
      Text(
        'UNO\nGACOR',
        textAlign: TextAlign.center,
        style: pixel(42, yellow).copyWith(shadows: const [Shadow(color: pink, offset: Offset(5, 5))]),
      ),
      const SizedBox(height: 10),
      Text('2-8 PEMAIN · MABAR BARENG TEMAN', textAlign: TextAlign.center, style: body(20, cyan)),
      const SizedBox(height: 22),
      Text('NAMA PEMAIN', style: body()),
      const SizedBox(height: 6),
      TextField(
        controller: _name,
        maxLength: 18,
        textCapitalization: TextCapitalization.words,
        style: body(26),
        decoration: _field('Nama kamu'),
      ),
      const SizedBox(height: 16),
      Text('KODE ROOM TEMAN', style: body()),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(
          child: TextField(
            controller: _code,
            maxLength: 6,
            textCapitalization: TextCapitalization.characters,
            textAlign: TextAlign.center,
            style: pixel(17),
            decoration: _field('ABC123', border: cyan),
          ),
        ),
        const SizedBox(width: 10),
        PixelButton(
          width: 96,
          height: 56,
          color: yellow,
          border: Colors.white,
          onTap: c.busy ? null : _join,
          child: Text('JOIN', style: pixel(14, bgColor)),
        ),
      ]),
      const SizedBox(height: 22),
      Text(c.busy ? 'MENYAMBUNGKAN…' : 'ATAU BUAT ROOM BARU', style: body()),
      const SizedBox(height: 10),
      _mode('classic', 'CLASSIC', 'aturan biasa', const Color(0xFFB8135B), cyan),
      const SizedBox(height: 16),
      _mode('unollele', 'UNOLLELE', 'elemen dan dragon', const Color(0xFF5B2BA8), pink),
      const SizedBox(height: 18),
      NoticeToast(controller: c),
    ]);
  }
}

class ServerScreen extends StatefulWidget {
  const ServerScreen({super.key, required this.controller});
  final GameController controller;

  @override
  State<ServerScreen> createState() => _ServerScreenState();
}

class _ServerScreenState extends State<ServerScreen> {
  late final TextEditingController _url = TextEditingController(text: widget.controller.serverUrl);

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final c = widget.controller;
    await c.saveSettings(name: c.nickname, url: _url.text);
    await c.testServer();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final c = widget.controller;
          return _Page(
            footer: PixelButton(
              height: 58,
              color: yellow,
              border: Colors.white,
              onTap: c.busy ? null : _save,
              child: Text(c.busy ? 'CEK…' : 'SIMPAN', style: pixel(15, bgColor)),
            ),
            children: [
              Row(children: [
                SquareButton(
                  tooltip: 'Kembali',
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.chevron_left_sharp, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Text('SERVER', style: pixel(18, yellow)),
              ]),
              const SizedBox(height: 20),
              Text('ALAMAT SERVER LAPTOP', style: body(22)),
              const SizedBox(height: 8),
              TextField(
                controller: _url,
                keyboardType: TextInputType.url,
                autocorrect: false,
                style: body(23),
                decoration: _field('http://192.168.1.20:3000'),
              ),
              const SizedBox(height: 16),
              NoticeToast(controller: c),
              const SizedBox(height: 16),
              Container(
                color: panelColor,
                padding: const EdgeInsets.all(14),
                child: Text(
                  'Semua pemain pakai alamat yang sama.\nSatu Wi-Fi: pakai alamat IP laptop.\n'
                  'Beda jaringan: pakai link tunnel.\nCukup diisi sekali, nanti tersimpan.',
                  style: body(21, const Color(0xFFD5D8FF)),
                ),
              ),
            ],
          );
        },
      );
}

class LobbyScreen extends StatelessWidget {
  const LobbyScreen({super.key, required this.controller, required this.music});
  final GameController controller;
  final MusicManager music;

  void _copy(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    controller.setNotice(message);
  }

  Widget _player(Map<String, dynamic>? player, int index, String hostId) {
    final empty = player == null;
    final name = empty ? 'KOSONG' : (player['id'] == controller.myId ? 'Kamu' : player['name']?.toString() ?? 'Pemain');
    final info = empty
        ? 'menunggu…'
        : (player['connected'] != true ? 'offline' : (player['id'] == hostId ? 'HOST' : 'siap'));
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: panelColor,
        border: Border.all(color: empty ? const Color(0xFF5A5A80) : cyan, width: 3),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          color: empty ? const Color(0xFF3A3A60) : seatColors[index % seatColors.length],
          child: Text(empty ? '?' : initialOf(name), style: pixel(14, const Color(0xFF141414))),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: body()),
            Text(info, style: body(18, dim)),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final room = controller.room;
    final players = mapList(room['players']);
    final hostId = room['hostId']?.toString() ?? '';
    final isHost = hostId == controller.myId;
    final online = players.where((p) => p['connected'] == true).length;
    final unollele = room['gameMode'] == 'unollele';
    final code = room['code']?.toString() ?? '------';
    return _Page(
      footer: isHost
          ? PixelButton(
              height: 62,
              color: green,
              border: Colors.white,
              shadow: pink,
              onTap: online >= 2 ? controller.startGame : null,
              child: Text(online >= 2 ? 'START GAME' : 'TUNGGU TEMAN', style: pixel(15, bgColor)),
            )
          : Text('Menunggu host memulai permainan…', textAlign: TextAlign.center, style: body(22, dim)),
      children: [
        Row(children: [
          SquareButton(
            tooltip: 'Keluar room',
            onTap: controller.leaveRoom,
            child: const Icon(Icons.chevron_left_sharp, color: Colors.white),
          ),
          Expanded(
            child: Text(unollele ? 'UNOLLELE' : 'MODE CLASSIC', textAlign: TextAlign.center, style: pixel(12)),
          ),
          MusicButton(music: music),
          const SizedBox(width: 6),
          SquareButton(
            tooltip: 'Deskripsi kartu',
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => HelpScreen(unollele: unollele))),
            child: Text('?', style: pixel(14, yellow)),
          ),
        ]),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: panelColor,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: const [BoxShadow(color: pink, offset: Offset(6, 6))],
          ),
          child: Column(children: [
            Text('KODE ROOM', style: body()),
            const SizedBox(height: 8),
            FittedBox(fit: BoxFit.scaleDown, child: Text(code, style: pixel(36, yellow))),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: PixelButton(
                  color: bgColor,
                  onTap: () => _copy(code, 'Kode room disalin.'),
                  child: Text('SALIN KODE', style: body(21)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PixelButton(
                  color: cyan,
                  border: Colors.white,
                  onTap: () => _copy(
                    'Ayo main UNO Gacor!\nServer: ${controller.serverUrl}\nKode room: $code',
                    'Undangan disalin. Tempel di chat temanmu.',
                  ),
                  child: Text('UNDANGAN', style: body(21, bgColor)),
                ),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('PLAYER SELECT', style: body()),
          Text('${players.length} / 8', style: body(20, yellow)),
        ]),
        const SizedBox(height: 8),
        for (var row = 0; row < 4; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              for (var column = 0; column < 2; column++) ...[
                if (column == 1) const SizedBox(width: 10),
                Expanded(
                  child: _player(
                    row * 2 + column < players.length ? players[row * 2 + column] : null,
                    row * 2 + column,
                    hostId,
                  ),
                ),
              ],
            ]),
          ),
        NoticeToast(controller: controller),
      ],
    );
  }
}
