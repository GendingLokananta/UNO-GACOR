import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'arcade_theme.dart';
import 'game_controller.dart';
import 'music_manager.dart';

/// The HTML reference artboards are 390 x 844. All screen layouts below are
/// authored at that exact size and uniformly scaled to the available device.
class ArcadeCanvas extends StatelessWidget {
  const ArcadeCanvas({super.key, required this.child, this.grid = true});
  final Widget child;
  final bool grid;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.center,
        child: SizedBox(
          width: 390,
          height: 844,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Arcade.bg),
              if (grid) const CustomPaint(painter: _ArcadeGridPainter()),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _ArcadeGridPainter extends CustomPainter {
  const _ArcadeGridPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Arcade.cyan.withOpacity(.08)..strokeWidth = 1;
    for (var x = 0.0; x <= size.width; x += 16) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (var y = 0.0; y <= size.height; y += 16) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ArcadeIconButton extends StatelessWidget {
  const ArcadeIconButton({super.key, required this.label, required this.child, required this.onTap, this.size = 44, this.border = Arcade.cyan});
  final String label;
  final Widget child;
  final VoidCallback onTap;
  final double size;
  final Color border;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Arcade.panel, border: Border.all(color: border, width: 3)),
        child: child,
      ),
    ),
  );
}

class ArcadeTextButton extends StatelessWidget {
  const ArcadeTextButton({super.key, required this.label, required this.onTap, required this.color, required this.textColor, this.shadow = Arcade.pink, this.shadowOffset = const Offset(5, 5), this.shadowEnabled = true, this.height = 56, this.fontSize = 14, this.subtitle, this.border = Arcade.white, this.pixelFont = true});
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color color;
  final Color textColor;
  final Color shadow;
  final Offset shadowOffset;
  final bool shadowEnabled;
  final Color border;
  final double height;
  final double fontSize;
  final bool pixelFont;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onTap == null ? const Color(0xFF24243E) : color,
          border: Border.all(color: border, width: 3),
          boxShadow: onTap == null || !shadowEnabled ? null : [BoxShadow(color: shadow, offset: shadowOffset)],
        ),
        child: subtitle == null
            ? Text(label, textAlign: TextAlign.center, style: (pixelFont ? Arcade.pixel(size: fontSize, color: textColor, height: 1.4) : Arcade.vt(size: fontSize, color: textColor, height: 1.0)))
            : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(label, textAlign: TextAlign.center, style: Arcade.pixel(size: fontSize, color: textColor, height: 1.4)),
                Text(subtitle!, textAlign: TextAlign.center, style: Arcade.vt(size: 20, color: textColor, height: 1.0)),
              ]),
      ),
    );
  }
}

class _ArcadeInput extends StatelessWidget {
  const _ArcadeInput({required this.controller, required this.height, this.pixel = false, this.dashed = false, this.center = false, this.maxLength, this.capitalization = TextCapitalization.none, this.fontSize = 26});
  final TextEditingController controller;
  final double height;
  final double fontSize;
  final bool pixel;
  final bool dashed;
  final bool center;
  final int? maxLength;
  final TextCapitalization capitalization;
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: Arcade.panel, border: dashed ? null : Border.all(color: Arcade.white, width: 3)),
    foregroundDecoration: dashed ? const ShapeDecoration(shape: _DashedBorder(color: Arcade.cyan, width: 3)) : null,
    child: TextField(
      controller: controller,
      maxLength: maxLength,
      textAlign: center ? TextAlign.center : TextAlign.start,
      textCapitalization: pixel ? TextCapitalization.characters : capitalization,
      style: pixel ? Arcade.pixel(size: 20, color: Arcade.white, height: 1.2).copyWith(letterSpacing: 4) : Arcade.vt(size: fontSize, color: Arcade.white, height: 1),
      cursorColor: Arcade.cyan,
      decoration: const InputDecoration(border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, counterText: '', contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 0)),
    ),
  );
}

class _DashedBorder extends ShapeBorder {
  const _DashedBorder({required this.color, required this.width});
  final Color color;
  final double width;
  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(width);
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()..addRect(rect);
  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => Path()..addRect(rect.deflate(width));
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = width;
    const dash = 7.0, gap = 5.0;
    for (var x = rect.left; x < rect.right; x += dash + gap) {
      canvas.drawLine(Offset(x, rect.top), Offset(math.min(x + dash, rect.right).toDouble(), rect.top), p);
      canvas.drawLine(Offset(x, rect.bottom), Offset(math.min(x + dash, rect.right).toDouble(), rect.bottom), p);
    }
    for (var y = rect.top; y < rect.bottom; y += dash + gap) {
      canvas.drawLine(Offset(rect.left, y), Offset(rect.left, math.min(y + dash, rect.bottom).toDouble()), p);
      canvas.drawLine(Offset(rect.right, y), Offset(rect.right, math.min(y + dash, rect.bottom).toDouble()), p);
    }
  }
  @override
  ShapeBorder scale(double t) => _DashedBorder(color: color, width: width * t);
}

class _MusicButton extends StatelessWidget {
  const _MusicButton({required this.music});
  final MusicManager music;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: music,
    builder: (_, __) => ArcadeIconButton(
      label: music.muted ? 'Aktifkan musik' : 'Musik',
      onTap: music.toggleMuted,
      child: Text('♪', style: Arcade.pixel(size: 14, color: Arcade.yellow, height: 1)),
    ),
  );
}

class ArcadeHomeScreen extends StatefulWidget {
  const ArcadeHomeScreen({super.key, required this.controller, required this.music});
  final GameController controller;
  final MusicManager music;
  @override
  State<ArcadeHomeScreen> createState() => _ArcadeHomeScreenState();
}

class _ArcadeHomeScreenState extends State<ArcadeHomeScreen> {
  late final TextEditingController _name;
  final _code = TextEditingController();
  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.controller.nickname);
  }
  @override
  void dispose() { _name.dispose(); _code.dispose(); super.dispose(); }

  Future<void> _openServer() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ArcadeServerSettingsScreen(controller: widget.controller)));
    if (mounted) setState(() {});
  }

  Future<bool> _prepare() async {
    await widget.controller.saveSettings(name: _name.text, url: widget.controller.serverUrl);
    if (widget.controller.nickname.isEmpty) {
      widget.controller.setNotice('Masukkan nickname terlebih dahulu.', error: true);
      return false;
    }
    if (widget.controller.serverUrl.isEmpty) {
      widget.controller.setNotice('Atur alamat server terlebih dahulu.', error: true);
      await _openServer();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Arcade.bg,
      body: ArcadeCanvas(child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
        child: AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 44, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                GestureDetector(
                  onTap: _openServer,
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(color: Arcade.panel, border: Border.all(color: Arcade.cyan, width: 3)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('● ', style: Arcade.vt(size: 19, color: widget.controller.connected ? Arcade.green : Arcade.danger)),
                      Text(widget.controller.connected ? 'SERVER OK' : 'SERVER', style: Arcade.vt(size: 19, color: Arcade.white, height: 1)),
                    ]),
                  ),
                ),
                _MusicButton(music: widget.music),
              ])),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.only(top: 22),
                child: Text('UNO\nGACOR', textAlign: TextAlign.center,
                  style: Arcade.pixel(size: 42, color: Arcade.yellow, height: 1.35).copyWith(shadows: const [Shadow(color: Arcade.pink, offset: Offset(5, 5))])),
              ),
              const SizedBox(height: 16),
              Text('2–8 PEMAIN · MABAR BARENG TEMAN', textAlign: TextAlign.center, style: Arcade.vt(size: 20, color: Arcade.cyan, height: 1)),
              const SizedBox(height: 24),
              Padding(padding: const EdgeInsets.only(top: 8), child: Text('NAMA PEMAIN', style: Arcade.vt(size: 20, color: Arcade.white))),
              const SizedBox(height: 6),
              _ArcadeInput(controller: _name, height: 52, capitalization: TextCapitalization.words, maxLength: 18),
              const SizedBox(height: 16),
              Text('KODE ROOM TEMAN', style: Arcade.vt(size: 20, color: Arcade.white)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: _ArcadeInput(controller: _code, height: 56, pixel: true, dashed: true, center: true, maxLength: 6)),
                const SizedBox(width: 10),
                SizedBox(width: 100, child: ArcadeTextButton(label: 'JOIN', onTap: widget.controller.busy ? null : _join, color: Arcade.yellow, textColor: Arcade.ink, shadow: Arcade.pink, shadowEnabled: false, height: 56, fontSize: 14)),
              ]),
              const SizedBox(height: 16),
              Padding(padding: const EdgeInsets.only(top: 8), child: Text('ATAU BUAT ROOM BARU', style: Arcade.vt(size: 20, color: Arcade.white))),
              const SizedBox(height: 16),
              ArcadeTextButton(label: 'CLASSIC', subtitle: 'aturan biasa', onTap: widget.controller.busy ? null : () => _create('classic'), color: const Color(0xFFB8135B), textColor: Arcade.white, shadow: Arcade.cyan, height: 76, fontSize: 16),
              const SizedBox(height: 16),
              ArcadeTextButton(label: 'UNOLLELE', subtitle: 'elemen dan dragon', onTap: widget.controller.busy ? null : () => _create('unollele'), color: const Color(0xFF5B2BA8), textColor: Arcade.white, shadow: Arcade.pink, height: 76, fontSize: 16),
              if (widget.controller.busy) const Padding(padding: EdgeInsets.only(top: 10), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Arcade.cyan)))),
              if (widget.controller.notice.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(widget.controller.notice, textAlign: TextAlign.center, maxLines: 2, style: Arcade.vt(size: 17, color: widget.controller.noticeIsError ? Arcade.pink : Arcade.green))),
            ],
          ),
        ),
      )),
    );
  }
}

class ArcadeServerSettingsScreen extends StatefulWidget {
  const ArcadeServerSettingsScreen({super.key, required this.controller});
  final GameController controller;
  @override
  State<ArcadeServerSettingsScreen> createState() => _ArcadeServerSettingsScreenState();
}

class _ArcadeServerSettingsScreenState extends State<ArcadeServerSettingsScreen> {
  late final TextEditingController _server;
  @override
  void initState() { super.initState(); _server = TextEditingController(text: widget.controller.serverUrl); }
  @override
  void dispose() { _server.dispose(); super.dispose(); }
  Future<void> _save() async {
    await widget.controller.saveSettings(name: widget.controller.nickname, url: _server.text);
    await widget.controller.testConnection();
    if (!mounted) return;
    if (widget.controller.connected) Navigator.pop(context);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: false,
    backgroundColor: Arcade.bg,
    body: ArcadeCanvas(grid: false, child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          ArcadeIconButton(label: 'Kembali', onTap: () => Navigator.pop(context), child: Text('<', style: Arcade.pixel(size: 14))),
          const SizedBox(width: 14),
          Text('SERVER', style: Arcade.pixel(size: 18, color: Arcade.yellow)),
        ]),
        const SizedBox(height: 18),
        Text('ALAMAT SERVER LAPTOP', style: Arcade.vt(size: 21, color: Arcade.white)),
        const SizedBox(height: 8),
        _ArcadeInput(controller: _server, height: 56, fontSize: 23),
        const SizedBox(height: 18),
        AnimatedBuilder(
          animation: widget.controller,
          builder: (_, __) => Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            decoration: BoxDecoration(color: widget.controller.connected ? const Color(0xFF10281F) : const Color(0xFF28151F), border: Border.all(color: widget.controller.connected ? Arcade.green : Arcade.danger, width: 3)),
            child: Text(widget.controller.busy ? '● Menghubungkan ke server…' : (widget.controller.connected ? '● Terhubung ke server' : '● Belum terhubung ke server'), style: Arcade.vt(size: 21, color: widget.controller.connected ? Arcade.green : const Color(0xFFFFA8B7))),
          ),
        ),
        if (widget.controller.noticeIsError && widget.controller.notice.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(widget.controller.notice, style: Arcade.vt(size: 17, color: Arcade.pink))),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          color: Arcade.panel,
          child: Text('Semua pemain pakai alamat yang sama.\nSatu Wi-Fi: pakai alamat IP laptop.\nBeda jaringan: pakai link tunnel.\nCukup diisi sekali, nanti tersimpan.', style: Arcade.vt(size: 21, color: const Color(0xFFD5D8FF), height: 1.35)),
        ),
        const Spacer(),
        ArcadeTextButton(label: 'SIMPAN', onTap: _save, color: Arcade.yellow, textColor: Arcade.ink, shadow: Arcade.cyan, shadowEnabled: false, height: 58, fontSize: 15),
      ]),
    )),
  );
}

class ArcadeLobbyScreen extends StatelessWidget {
  const ArcadeLobbyScreen({super.key, required this.controller, required this.music});
  final GameController controller;
  final MusicManager music;

  static const _avatarColors = [Color(0xFFFFD447), Color(0xFFFF9AA2), Color(0xFF9CC4FF), Color(0xFF7BE3A8), Color(0xFFFFB56B), Color(0xFFD3B0FF), Color(0xFF8EF0F0), Color(0xFFE6F08E)];
  @override
  Widget build(BuildContext context) {
    final room = controller.room;
    final players = (room['players'] as List? ?? []).map((v) => GameController.mapData(v)).toList();
    final isHost = room['hostId'] == controller.myId;
    final canStart = isHost && players.where((p) => p['connected'] == true).length >= 2;
    final isUnollele = room['gameMode'] == 'unollele';
    final modeText = isUnollele ? 'MODE UNOLLELE' : 'MODE CLASSIC';
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Arcade.bg,
      body: ArcadeCanvas(child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: 44, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            ArcadeIconButton(label: 'Keluar room', onTap: controller.leaveRoom, child: Text('<', style: Arcade.pixel(size: 14))),
            Text(modeText, style: Arcade.pixel(size: 12, color: isUnollele ? const Color(0xFFD3B0FF) : Arcade.white)),
            ArcadeIconButton(label: 'Deskripsi kartu', onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ArcadeCardInfoScreen(initialUnollele: isUnollele))), child: Text('?', style: Arcade.pixel(size: 14, color: Arcade.yellow))),
          ])),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Arcade.panel, border: Border.all(color: Arcade.white, width: 4), boxShadow: const [BoxShadow(color: Arcade.pink, offset: Offset(6, 6))]),
            child: Column(children: [
              Text('KODE ROOM', style: Arcade.vt(size: 20, color: Arcade.white)),
              const SizedBox(height: 14),
              Text(room['code']?.toString() ?? '------', style: Arcade.pixel(size: 36, color: Arcade.yellow, height: 1.2).copyWith(letterSpacing: 4)),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: _SmallLobbyButton(label: 'SALIN', color: Arcade.bg, textColor: Arcade.white, border: Arcade.cyan, onTap: () { Clipboard.setData(ClipboardData(text: room['code']?.toString() ?? '')); controller.setNotice('Kode room disalin.'); })),
                const SizedBox(width: 10),
                Expanded(child: _SmallLobbyButton(label: 'BAGIKAN', color: Arcade.cyan, textColor: Arcade.ink, border: Arcade.white, onTap: () { Clipboard.setData(ClipboardData(text: room['code']?.toString() ?? '')); controller.setNotice('Kode room disalin. Bagikan ke temanmu.'); })),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('PLAYER SELECT', style: Arcade.vt(size: 20, color: Arcade.white)),
            Text('${players.length} / 8', style: Arcade.vt(size: 20, color: Arcade.yellow)),
          ]),
          const SizedBox(height: 16),
          Expanded(child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: 8,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, mainAxisExtent: 82),
            itemBuilder: (_, index) {
              if (index >= players.length) {
                return Container(padding: const EdgeInsets.symmetric(horizontal: 10), decoration: const BoxDecoration(color: Arcade.panel), foregroundDecoration: const ShapeDecoration(shape: _DashedBorder(color: Color(0xFF5A5A80), width: 3)), child: Row(children: [
                  Container(width: 42, height: 42, alignment: Alignment.center, color: const Color(0xFF3A3A60), child: Text('?', style: Arcade.pixel(size: 16, color: const Color(0xFF141414)))),
                  const SizedBox(width: 10), Expanded(child: Text.rich(TextSpan(children: [
                    TextSpan(text: 'KOSONG\n', style: Arcade.vt(size: 20, color: Arcade.white, height: 1.1)),
                    TextSpan(text: 'menunggu…', style: Arcade.vt(size: 20, color: Arcade.muted, height: 1.1)),
                  ]))),
                ]));
              }
              final player = players[index];
              final name = player['name']?.toString() ?? 'Pemain';
              final isMe = player['id'] == controller.myId;
              final info = player['id'] == room['hostId'] ? 'HOST' : (player['connected'] == true ? 'siap' : 'offline');
              final color = _avatarColors[index % _avatarColors.length];
              return Container(padding: const EdgeInsets.symmetric(horizontal: 10), decoration: BoxDecoration(color: Arcade.panel, border: Border.all(color: isMe ? Arcade.cyan : Arcade.cyan, width: 3)), child: Row(children: [
                Container(width: 42, height: 42, alignment: Alignment.center, color: color, child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: Arcade.pixel(size: 16, color: const Color(0xFF141414), height: 1))),
                const SizedBox(width: 10),
                Expanded(child: Text.rich(TextSpan(children: [
                  TextSpan(text: '$name\n', style: Arcade.vt(size: 20, color: Arcade.white, height: 1.1)),
                  TextSpan(text: info, style: Arcade.vt(size: 20, color: Arcade.muted, height: 1.1)),
                ]), maxLines: 2, overflow: TextOverflow.ellipsis)),
              ]));
            },
          )),
          if (controller.notice.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(controller.notice, maxLines: 1, textAlign: TextAlign.center, style: Arcade.vt(size: 17, color: controller.noticeIsError ? Arcade.pink : Arcade.green))),
          ArcadeTextButton(label: '▶ START GAME', onTap: canStart ? controller.startGame : null, color: Arcade.green, textColor: Arcade.ink, shadow: Arcade.pink, height: 62, fontSize: 16),
        ]),
      )),
    );
  }
}

class _SmallLobbyButton extends StatelessWidget {
  const _SmallLobbyButton({required this.label, required this.color, required this.textColor, required this.border, required this.onTap});
  final String label; final Color color; final Color textColor; final Color border; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(onTap: onTap, child: Container(height: 46, alignment: Alignment.center, decoration: BoxDecoration(color: color, border: Border.all(color: border, width: 3)), child: Text(label, style: Arcade.vt(size: 21, color: textColor, height: 1))));
}

class ArcadeCardInfoScreen extends StatefulWidget {
  const ArcadeCardInfoScreen({super.key, this.initialUnollele = false});
  final bool initialUnollele;
  @override
  State<ArcadeCardInfoScreen> createState() => _ArcadeCardInfoScreenState();
}

class _ArcadeCardInfoScreenState extends State<ArcadeCardInfoScreen> {
  late bool unollele;
  @override
  void initState() { super.initState(); unollele = widget.initialUnollele; }
  @override
  Widget build(BuildContext context) {
    final classic = <(String,String,String,Color)>[
      ('0–9','KARTU ANGKA','Cocokkan warna atau angka dengan kartu teratas.',const Color(0xFFB8135B)),
      ('SKP','SKIP','Pemain berikutnya kehilangan giliran.',const Color(0xFFB8135B)),
      ('REV','REVERSE','Membalik arah permainan.',const Color(0xFFB8135B)),
      ('+2','DRAW TWO','Pemain berikutnya mengambil 2 kartu.',const Color(0xFFB8135B)),
      ('W','WILD','Pilih warna aktif berikutnya.',const Color(0xFF242430)),
      ('+4','WILD DRAW 4','Pilih warna dan pemain berikutnya mengambil 4 kartu.',const Color(0xFF242430)),
    ];
    final dragons = <(String,String,String,Color)>[
      ('10','COLORLESS 10','Lawan Dragon atau angka di bawah 10.',const Color(0xFF5C6370)),
      ('SKP','SKIP ALL','Lewati pemain lain.',const Color(0xFF6535A0)),
      ('REV','REVERSE','Balik arah main.',const Color(0xFF6535A0)),
      ('+2','DRAGON +2','Berikutnya ambil 2 dan dilewati.',const Color(0xFF6535A0)),
      ('R4','REROLL 4','Kocok tanganmu, ambil 4 baru.',const Color(0xFF6535A0)),
      ('SW','SWITCH','Tukar semua kartu dengan 1 pemain.',const Color(0xFF6535A0)),
      ('+1','+1 ALL','Pemain lain ambil 1 kartu.',const Color(0xFF6535A0)),
      ('DIS','DISCARD','Buang sampai 1 kartu.',const Color(0xFF6535A0)),
      ('RST','RESET ALL','Semua ambil 7 kartu baru.',const Color(0xFF6535A0)),
      ('RVV','REVIVE','Ambil 1 kartu dari buangan.',const Color(0xFF6535A0)),
      ('BLK','BLOCK','Larang 1 elemen satu putaran.',const Color(0xFF6535A0)),
    ];
    final entries = unollele ? dragons : classic;
    return Scaffold(backgroundColor: Arcade.bg, body: ArcadeCanvas(grid: false, child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('INFO KARTU', style: Arcade.pixel(size: 15, color: Arcade.yellow)), ArcadeIconButton(label: 'Tutup', onTap: () => Navigator.pop(context), child: Text('X', style: Arcade.pixel(size: 14))) ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _InfoTabButton(label: 'CLASSIC', selected: !unollele, onTap: () => setState(() => unollele = false))),
          const SizedBox(width: 8),
          Expanded(child: _InfoTabButton(label: 'UNOLLELE', selected: unollele, onTap: () => setState(() => unollele = true))),
        ]),
        const SizedBox(height: 10),
        Expanded(child: ListView.separated(
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: entries.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, index) {
            final e = entries[index];
            return Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), color: Arcade.panel, child: Row(children: [
              Container(width: 40, height: 42, alignment: Alignment.center, color: e.$4, child: Text(e.$1, textAlign: TextAlign.center, style: Arcade.pixel(size: 10, color: Arcade.white, height: 1))),
              const SizedBox(width: 10),
              Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: '${e.$2}\n', style: Arcade.vt(size: 19, color: Arcade.yellow, height: 1)), TextSpan(text: e.$3, style: Arcade.vt(size: 19, color: Arcade.white, height: 1))]))),
            ]));
          },
        )),
      ]),
    )));
  }
}

class _InfoTabButton extends StatelessWidget {
  const _InfoTabButton({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? const Color(0xFF5B2BA8) : Arcade.bg,
        border: Border.all(color: selected ? Arcade.white : Arcade.cyan, width: 3),
      ),
      child: Text(label, style: Arcade.vt(size: 20, color: Arcade.white, height: 1)),
    ),
  );
}

class ArcadeGameScreen extends StatelessWidget {
  const ArcadeGameScreen({super.key, required this.controller, required this.music});
  final GameController controller;
  final MusicManager music;

  static const _elementColors = <String,Color>{
    'fire': Color(0xFFB93A22), 'water': Color(0xFF1D67A6), 'grass': Color(0xFF1D6B45), 'electric': Color(0xFFF2C230), 'volt': Color(0xFFF2C230), 'ground': Color(0xFF7A5638), 'colorless': Color(0xFF5C6370), 'dragon': Color(0xFF6535A0),
  };
  static const _classicColors = <String,Color>{'red': Color(0xFFC22F2F), 'yellow': Color(0xFFF2C230), 'green': Color(0xFF1F7A4A), 'blue': Color(0xFF2458B8), 'wild': Color(0xFF242430)};
  Color _cardColor(Map<String,dynamic> c, bool unollele) => unollele ? (_elementColors[(c['element'] ?? (c['type'] == 'dragon' ? 'dragon' : 'colorless')).toString()] ?? _elementColors['colorless']!) : (_classicColors[c['color']?.toString()] ?? Arcade.disabled);
  String _cardValue(Map<String,dynamic> c, bool unollele) {
    if (unollele) {
      if (c['type'] == 'dragon') {
        return switch ((c['effect'] ?? '').toString()) {'skip' => 'SKP', 'switch_direction' => 'REV', 'draw_two' => '+2', 'reroll' => 'R4', 'switch_hand' => 'SW', 'draw_one_all' => '+1', 'discard' => 'DIS', 'reset_all' => 'RST', 'revive' => 'RVV', 'block' => 'BLK', _ => 'DRG'};
      }
      return (c['number'] ?? '10').toString();
    }
    final value = (c['value'] ?? '?').toString();
    return switch (value) {'wild' => 'W', 'wild_draw4' => '+4', 'draw2' => '+2', 'reverse' => 'REV', 'skip' => 'SKP', _ => value};
  }
  String _cardSub(Map<String,dynamic> c, bool unollele) {
    if (unollele) return (c['element'] ?? 'DRAGON').toString().toUpperCase();
    final color = (c['color'] ?? '').toString().toLowerCase();
    const labels = {'red': '▲ MERAH', 'yellow': '● KUNING', 'green': '■ HIJAU', 'blue': '◆ BIRU', 'wild': '★ WILD'};
    return labels[color] ?? color.toUpperCase();
  }
  String _cardLabel(Map<String,dynamic> c, bool unollele) => '${_cardValue(c, unollele)} ${_cardSub(c, unollele)}';

  Future<String?> _choiceSheet(BuildContext context, {required String title, required String subtitle, required List<_ChoiceOption> options, required int columns, required String cancel, bool showCancel = true, String? cancelResult}) async {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xC904040C),
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: Center(child: SizedBox(width: 390, child: Container(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          decoration: const BoxDecoration(color: Arcade.panel, border: Border(top: BorderSide(color: Arcade.cyan, width: 4))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(title, textAlign: TextAlign.center, style: Arcade.pixel(size: 13, color: Arcade.yellow, height: 1.6)),
            const SizedBox(height: 12),
            Text(subtitle, textAlign: TextAlign.center, style: Arcade.vt(size: 20, color: Arcade.white, height: 1.1)),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: options.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 10, mainAxisSpacing: 10, mainAxisExtent: options.isEmpty ? 76.0 : options.map((e) => e.height).reduce((a, b) => math.max(a, b).toDouble())),
              itemBuilder: (_, index) => _ChoiceTile(option: options[index], onTap: () => Navigator.pop(sheetContext, options[index].value)),
            ),
            if (showCancel) ...[
              const SizedBox(height: 12),
              ArcadeTextButton(label: cancel, onTap: () => Navigator.pop(sheetContext, cancelResult), color: Arcade.bg, textColor: Arcade.white, shadow: Arcade.cyan, shadowEnabled: false, border: Arcade.cyan, height: 46, fontSize: 11),
            ],
          ]),
        ))),
      ),
    );
  }

  Future<void> _playCard(BuildContext context, Map<String,dynamic> card, List<Map<String,dynamic>> hand, Map<String,dynamic> game, List<Map<String,dynamic>> players, bool unollele) async {
    final id = card['id']?.toString() ?? '';
    String? color, target, discardId, reviveId, blocked;
    if ((card['color'] ?? '') == 'wild') {
      final choices = [
        _ChoiceOption('red', '▲', 'MERAH', const Color(0xFFC22F2F), height: 76),
        _ChoiceOption('yellow', '●', 'KUNING', const Color(0xFFF2C230), ink: Arcade.ink, height: 76),
        _ChoiceOption('green', '■', 'HIJAU', const Color(0xFF1F7A4A), height: 76),
        _ChoiceOption('blue', '◆', 'BIRU', const Color(0xFF2458B8), height: 76),
      ];
      color = await _choiceSheet(context, title: 'PILIH WARNA', subtitle: 'Warna berikutnya yang dimainkan.', options: choices, columns: 2, cancel: 'BATAL');
      if (color == null) return;
    }
    if (unollele && card['type'] == 'dragon') {
      switch ((card['effect'] ?? '').toString()) {
        case 'switch_hand':
          final eligible = players.where((p) => p['id'] != controller.myId && p['connected'] == true && p['isSpectator'] != true).toList();
          final choices = eligible.map((p) => _ChoiceOption(p['id'].toString(), (p['name'] ?? 'P').toString().toUpperCase(), '${p['cardCount'] ?? 0} kartu', Arcade.bg, height: 60)).toList();
          if (choices.isEmpty) { controller.setNotice('Tidak ada pemain lain yang bisa ditukar.', error: true); return; }
          target = await _choiceSheet(context, title: 'DRAGON SWITCH', subtitle: 'Tukar semua kartumu dengan siapa?', options: choices, columns: 1, cancel: 'BATAL');
          if (target == null) return;
          break;
        case 'discard':
          if (hand.length > 1) {
            final choices = hand.where((c) => c['id'] != id).map((c) => _ChoiceOption(c['id'].toString(), _cardValue(c,true), _cardSub(c,true), _cardColor(c,true), height: 96)).toList();
            final selected = await _choiceSheet(context, title: 'DRAGON DISCARD', subtitle: 'Pilih satu kartu untuk dibuang. Efeknya tidak aktif.', options: choices, columns: 3, cancel: 'TIDAK MEMBUANG', cancelResult: '__none__');
            if (selected == null) return;
            if (selected != '__none__') discardId = selected;
          }
          break;
        case 'revive':
          if (hand.length > 1) {
            final pile = (game['discardPile'] as List? ?? []).map((v) => GameController.mapData(v)).toList();
            final choices = pile.map((c) => _ChoiceOption(c['id'].toString(), _cardValue(c,true), _cardSub(c,true), _cardColor(c,true), height: 96)).toList();
            reviveId = await _choiceSheet(context, title: 'DRAGON REVIVE', subtitle: 'Ambil satu kartu dari tumpukan buangan.', options: choices, columns: 3, cancel: 'BATAL');
            if (reviveId == null) return;
          }
          break;
        case 'block':
          const elems = [('fire','FIRE'),('water','WATER'),('grass','GRASS'),('electric','VOLT'),('ground','GROUND'),('colorless','NETRAL'),('dragon','DRAGON')];
          final choices = elems.map((e) => _ChoiceOption(e.$1, e.$2, e.$1 == 'electric' ? 'electric' : '', _elementColors[e.$1]!, ink: e.$1 == 'electric' ? Arcade.ink : Arcade.white, height: 56)).toList();
          blocked = await _choiceSheet(context, title: 'DRAGON BLOCK', subtitle: 'Elemen ini dilarang sampai giliranmu lagi.', options: choices, columns: 2, cancel: 'BATAL');
          if (blocked == null) return;
          break;
      }
    }
    controller.playCard(id, chosenColor: color, targetPlayerId: target, discardHandCardId: discardId, reviveCardId: reviveId, blockedElement: blocked);
  }

  @override
  Widget build(BuildContext context) {
    final room = controller.room;
    final game = controller.game;
    final unollele = room['gameMode'] == 'unollele';
    final players = (room['players'] as List? ?? []).map((v) => GameController.mapData(v)).toList();
    final hand = (game['hand'] as List? ?? []).map((v) => GameController.mapData(v)).toList();
    final playable = (game['playableCardIds'] as List? ?? []).map((v) => v.toString()).toSet();
    final winnerIds = (game['winnerIds'] as List? ?? []).map((v) => v.toString()).toList();
    final spectator = game['isSpectator'] == true || winnerIds.contains(controller.myId);
    final finished = room['status'] == 'finished';
    final playing = room['status'] == 'playing';
    final myTurn = game['currentPlayerId'] == controller.myId && playing && !spectator;
    final currentId = game['currentPlayerId']?.toString() ?? '';
    final current = players.where((p) => p['id'] == currentId).firstOrNull ?? <String,dynamic>{};
    final pendingUno = game['pendingUno']?.toString();
    final loserId = game['loserId']?.toString();
    final loser = players.where((p) => p['id'] == loserId).firstOrNull ?? <String,dynamic>{};
    final direction = (game['direction'] as num?)?.toInt() ?? 1;
    final turnOrder = (game['turnOrder'] as List? ?? []).map((v) => v.toString()).toList();
    final orderedIds = turnOrder.isEmpty ? players.map((p) => p['id'].toString()).toList() : turnOrder;
    final meIndex = orderedIds.indexOf(controller.myId);
    // Seat positions stay anchored to the local player, like the HTML artboard.
    // Reverse changes turn order/arrows, not the physical order of the seats.
    final seatOrder = meIndex < 0
        ? orderedIds
        : List.generate(orderedIds.length, (i) => orderedIds[(meIndex + i) % orderedIds.length]);
    final activeIndex = orderedIds.indexOf(currentId);
    final orderNames = List.generate(orderedIds.length < 4 ? orderedIds.length : 4, (i) {
      final base = activeIndex < 0 ? (meIndex < 0 ? 0 : meIndex) : activeIndex;
      final index = (base + (direction >= 0 ? i : -i) + orderedIds.length * 2) % orderedIds.length;
      return players.where((p) => p['id'] == orderedIds[index]).firstOrNull?['name']?.toString() ?? 'Pemain';
    });
    final currentName = current['name']?.toString() ?? 'PEMAIN';
    final top = GameController.mapData(game['topCard']);
    final topBg = _cardColor(top, unollele);
    final topValue = _cardValue(top, unollele);
    final topSub = _cardSub(top, unollele);
    final deckCount = game['deckCount'] ?? 0;
    final hint = spectator ? 'Kamu cuma menonton sekarang.' : (unollele ? 'Bisa ditimpa: FIRE 7+ · WATER · GROUND · 10 · DRAGON' : (myTurn ? 'Ketuk kartu yang naik, atau ambil dari tumpukan.' : 'Giliran $currentName.'));
    final showUno = pendingUno == controller.myId && !spectator;
    final showShoot = pendingUno != null && pendingUno != controller.myId;
    final showPass = myTurn && game['turnHasDrawn'] == true;
    final canvasPlayers = _playersForBoard(players, seatOrder, currentId, controller.myId, direction);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Arcade.bg,
      body: ArcadeCanvas(child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Stack(children: [
          Column(children: [
            SizedBox(height: 52, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              ArcadeIconButton(label: 'Keluar', onTap: controller.leaveRoom, child: Text('<', style: Arcade.pixel(size: 14))),
              Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(unollele ? 'UNOLLELE' : 'UNO GACOR', style: Arcade.pixel(size: 13, color: unollele ? const Color(0xFFD3B0FF) : Arcade.white, height: 1.2)),
                Text('ROOM ${room['code'] ?? ''}', style: Arcade.vt(size: 18, color: Arcade.muted, height: 1)),
              ])),
              Row(children: [
                _MusicButton(music: music),
                const SizedBox(width: 6),
                ArcadeIconButton(label: 'Deskripsi kartu', onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ArcadeCardInfoScreen(initialUnollele: unollele))), child: Text('?', style: Arcade.pixel(size: 14, color: Arcade.yellow))),
              ]),
            ])),
            const SizedBox(height: 10),
            Container(height: 36, alignment: Alignment.center, decoration: BoxDecoration(color: Arcade.panel, border: Border.all(color: Arcade.cyan, width: 3)), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('URUTAN: ', style: Arcade.vt(size: 19, color: Arcade.white)),
              if (orderNames.isNotEmpty) Container(padding: const EdgeInsets.symmetric(horizontal: 6), color: Arcade.yellow, child: Text(orderNames.first, style: Arcade.vt(size: 19, color: Arcade.ink, height: 1))),
              if (orderNames.length > 1) Flexible(child: Text('  → ${orderNames.skip(1).take(3).join(' → ')}', overflow: TextOverflow.clip, maxLines: 1, style: Arcade.vt(size: 19, color: Arcade.white))),
            ])),
            const SizedBox(height: 10),
            SizedBox(height: 430, width: 358, child: DragTarget<Map<String,dynamic>>(
              onWillAcceptWithDetails: (d) => myTurn && playable.contains(d.data['id']?.toString()),
              onAcceptWithDetails: (d) => _playCard(context, d.data, hand, game, players, unollele),
              builder: (_, candidates, __) => _ArcadeBoard(
                players: canvasPlayers,
                orderNames: orderNames,
                currentId: currentId,
                myId: controller.myId,
                direction: direction,
                turnText: finished ? 'GAME OVER' : spectator ? 'SPECTATOR' : myTurn ? 'GILIRANMU!' : 'GILIRAN ${currentName.toUpperCase()}',
                deckCount: deckCount,
                topValue: topValue,
                topSub: topSub,
                topColor: topBg,
                centerNote: game['blockedElement'] != null ? 'BLOCK: ${game['blockedElement'].toString().toUpperCase()}' : (direction < 0 ? '↺ arah dibalik' : '↻ searah jarum jam'),
                hand: hand,
                playable: playable,
                myTurn: myTurn,
                spectator: spectator,
                unollele: unollele,
                onDraw: myTurn && game['canDraw'] == true ? controller.drawCard : null,
                onPlay: (card) => _playCard(context, card, hand, game, players, unollele),
                dragHighlight: candidates.isNotEmpty,
              ),
            )),
            const SizedBox(height: 10),
            _ArcadeTurnProgress(deadline: (game['turnDeadline'] as num?)?.toInt(), active: playing),
            const SizedBox(height: 10),
            SizedBox(height: 108, child: spectator
              ? Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), decoration: BoxDecoration(color: Arcade.panel, border: Border.all(color: Arcade.green, width: 3)), child: Column(mainAxisSize: MainAxisSize.min, children: [Text('KAMU MENANG!', style: Arcade.pixel(size: 13, color: Arcade.green)), Text('Sekarang jadi penonton sampai selesai.', style: Arcade.vt(size: 18, color: Arcade.white))])))
              : _ArcadeHand(hand: hand, playable: playable, myTurn: myTurn && playing, unollele: unollele, onPlay: (card) => _playCard(context, card, hand, game, players, unollele))),
            const SizedBox(height: 10),
            SizedBox(height: 54, child: Center(child: showPass
              ? ArcadeTextButton(label: 'LEWATI >>', onTap: controller.passTurn, color: Arcade.panel, textColor: Arcade.white, shadow: Arcade.cyan, shadowEnabled: false, border: Arcade.cyan, height: 52, fontSize: 13)
              : showUno
                ? ArcadeTextButton(label: 'UNO!', onTap: controller.callUno, color: Arcade.yellow, textColor: Arcade.ink, shadow: Arcade.pink, shadowOffset: const Offset(4, 4), height: 52, fontSize: 20)
                : showShoot
                  ? ArcadeTextButton(label: 'BIMO LUPA! TEMBAK', onTap: controller.catchUno, color: const Color(0xFFC22F2F), textColor: Arcade.white, shadow: Arcade.cyan, shadowOffset: const Offset(4, 4), height: 52, fontSize: 11)
                  : Text(hint, textAlign: TextAlign.center, style: Arcade.vt(size: 19, color: Arcade.muted, height: 1.1)))),
          ]),
          if (!controller.connected)
            Positioned(left: 0, right: 0, top: 56, child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFF8E1F2F), border: Border.all(color: Arcade.white, width: 3)), child: Column(children: [Text('KONEKSI PUTUS', style: Arcade.pixel(size: 12, color: Arcade.white)), const SizedBox(height: 6), Text('Lagi nyambung ulang… jangan tutup aplikasi.', textAlign: TextAlign.center, style: Arcade.vt(size: 19, color: Arcade.white))]))),
          if (finished)
            Positioned.fill(child: Container(color: const Color(0xD904040C), alignment: Alignment.center, child: Container(
              width: 310,
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
              decoration: BoxDecoration(color: Arcade.panel, border: Border.all(color: Arcade.pink, width: 4), boxShadow: const [BoxShadow(color: Arcade.cyan, offset: Offset(8, 8))]),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('GAME OVER', style: Arcade.pixel(size: 22, color: const Color(0xFFFF6B8A), height: 1.5)),
                const SizedBox(height: 16),
                Text('${loser['name'] ?? 'Pemain'} kalah!', style: Arcade.vt(size: 26, color: Arcade.white)),
                const SizedBox(height: 16),
                Column(children: [
                  const _ArcadeDashedRule(),
                  Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Align(alignment: Alignment.centerLeft, child: Text(_ranking(players, winnerIds, loserId), style: Arcade.vt(size: 19, color: Arcade.white, height: 1.3)))),
                  const _ArcadeDashedRule(),
                ]),
                const SizedBox(height: 16),
                ArcadeTextButton(label: 'MAIN LAGI', onTap: controller.connected && players.where((p) => p['connected'] == true).length >= 2 ? controller.restartGame : null, color: Arcade.yellow, textColor: Arcade.ink, shadow: Arcade.cyan, shadowOffset: const Offset(4, 4), shadowEnabled: false, height: 54, fontSize: 14),
                const SizedBox(height: 16),
                ArcadeTextButton(label: 'KE BERANDA', onTap: controller.leaveRoom, color: Arcade.panel, textColor: Arcade.white, shadow: Arcade.cyan, shadowEnabled: false, border: Arcade.cyan, height: 46, fontSize: 10),
              ]),
            ))),
          if (controller.notice.isNotEmpty && !finished)
            Positioned(left: 0, right: 0, bottom: 62, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), color: controller.noticeIsError ? const Color(0xFF3A1020) : const Color(0xFF0F2E24), child: Text(controller.notice, maxLines: 1, textAlign: TextAlign.center, style: Arcade.vt(size: 16, color: controller.noticeIsError ? Arcade.pink : Arcade.green)))),
        ]),
      )),
    );
  }

  List<Map<String,dynamic>> _playersForBoard(List<Map<String,dynamic>> players, List<String> seatOrder, String currentId, String myId, int direction) {
    final ids = seatOrder.isEmpty ? players.map((p) => p['id'].toString()).toList() : seatOrder;
    final active = ids.indexOf(currentId);
    return ids.map((id) {
      final source = players.where((v) => v['id'] == id).firstOrNull ?? <String,dynamic>{};
      final p = Map<String, dynamic>.from(source);
      final seatIndex = ids.indexOf(id);
      final distance = active < 0 ? -1 : (direction >= 0
          ? (seatIndex - active + ids.length) % ids.length
          : (active - seatIndex + ids.length) % ids.length);
      p['_isCurrent'] = id == currentId;
      p['_turnOrder'] = distance < 0 ? 0 : distance + 1;
      p['_isMe'] = id == myId;
      p['_isWinner'] = p['isSpectator'] == true;
      return p;
    }).toList();
  }

  String _ranking(List<Map<String,dynamic>> players, List<String> winners, String? loserId) {
    final ordered = <Map<String,dynamic>>[];
    // Keep the exact finish order sent by the server.
    for (final id in winners) {
      final winner = players.where((p) => p['id']?.toString() == id).firstOrNull;
      if (winner != null) ordered.add(winner);
    }
    for (final p in players) {
      if (!winners.contains(p['id']?.toString()) && p['id']?.toString() != loserId) ordered.add(p);
    }
    final loser = players.where((p) => p['id']?.toString() == loserId).firstOrNull;
    if (loser != null) ordered.add(loser);
    return ordered.asMap().entries.map((e) => '${e.key + 1}. ${e.value['name'] ?? 'Pemain'}').join('\n');
  }
}

class _ChoiceOption {
  const _ChoiceOption(this.value, this.big, this.small, this.bg, {this.ink = Arcade.white, this.height = 76});
  final String value, big, small;
  final Color bg, ink;
  final double height;
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({required this.option, required this.onTap});
  final _ChoiceOption option;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(onTap: onTap, child: Container(height: option.height, decoration: BoxDecoration(color: option.bg, border: Border.all(color: Arcade.white, width: 3)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(option.big, textAlign: TextAlign.center, style: Arcade.pixel(size: 12, color: option.ink, height: 1.4)), if (option.small.isNotEmpty) ...[const SizedBox(height: 6), Text(option.small, textAlign: TextAlign.center, style: Arcade.vt(size: 19, color: option.ink, height: 1))]])));
}

class _ArcadeBoard extends StatelessWidget {
  const _ArcadeBoard({required this.players, required this.orderNames, required this.currentId, required this.myId, required this.direction, required this.turnText, required this.deckCount, required this.topValue, required this.topSub, required this.topColor, required this.centerNote, required this.hand, required this.playable, required this.myTurn, required this.spectator, required this.unollele, required this.onDraw, required this.onPlay, required this.dragHighlight});
  final List<Map<String,dynamic>> players;
  final List<String> orderNames;
  final String currentId, myId;
  final int direction;
  final String turnText;
  final dynamic deckCount;
  final String topValue, topSub;
  final Color topColor;
  final String centerNote;
  final List<Map<String,dynamic>> hand;
  final Set<String> playable;
  final bool myTurn, spectator, unollele, dragHighlight;
  final VoidCallback? onDraw;
  final ValueChanged<Map<String,dynamic>> onPlay;

  static const colors = <String,Color>{'red': Color(0xFFC22F2F), 'yellow': Color(0xFFF2C230), 'green': Color(0xFF1F7A4A), 'blue': Color(0xFF2458B8), 'fire': Color(0xFFB93A22), 'water': Color(0xFF1D67A6), 'grass': Color(0xFF1D6B45), 'electric': Color(0xFFF2C230), 'ground': Color(0xFF7A5638), 'colorless': Color(0xFF5C6370), 'dragon': Color(0xFF6535A0), 'wild': Color(0xFF242430)};
  String _initial(String s) => s.isEmpty ? '?' : s.characters.first.toUpperCase();
  @override
  Widget build(BuildContext context) {
    final count = players.length.clamp(1, 8).toInt();
    final seatWidgets = <Widget>[];
    final arrows = <Widget>[];
    for (var i = 0; i < count; i++) {
      final p = players[i];
      final name = p['name']?.toString() ?? 'Pemain';
      final angle = (90 + 360 / count * i) * math.pi / 180;
      final left = (179 + 142 * math.cos(angle) - 35).roundToDouble();
      final top = (217 + 170 * math.sin(angle) - (count >= 8 ? 24 : 30)).roundToDouble();
      final avatarSize = count >= 8 ? 40.0 : 48.0;
      final isCurrent = p['_isCurrent'] == true;
      final order = p['_turnOrder'] ?? (i + 1);
      final isWinner = p['_isWinner'] == true;
      final tag = isCurrent ? 'MAIN' : (order == 2 ? 'NEXT' : '');
      final avatarColor = const [Color(0xFFFFD447), Color(0xFFFF9AA2), Color(0xFF9CC4FF), Color(0xFF7BE3A8), Color(0xFFFFB56B), Color(0xFFD3B0FF), Color(0xFF8EF0F0), Color(0xFFE6F08E)][i % 8];
      seatWidgets.add(Positioned(left: left, top: top, width: 70, child: Column(mainAxisSize: MainAxisSize.min, children: [
        Stack(clipBehavior: Clip.none, children: [
          Container(width: avatarSize, height: avatarSize, alignment: Alignment.center, decoration: BoxDecoration(color: avatarColor, border: Border.all(color: isCurrent ? Arcade.yellow : Arcade.white, width: isCurrent ? 4 : 2), boxShadow: isCurrent ? const [BoxShadow(color: Arcade.white, spreadRadius: 4), BoxShadow(color: Arcade.yellow, blurRadius: 16, spreadRadius: 6)] : null), child: Text(_initial(name), style: Arcade.pixel(size: 16, color: const Color(0xFF141414), height: 1))),
          Positioned(left: -13, top: -8, child: Container(width: 22, height: 22, alignment: Alignment.center, color: isCurrent ? Arcade.yellow : Arcade.white, child: Text(isWinner ? '★' : '$order', style: const TextStyle(fontFamily: 'Arial', fontSize: 13, fontWeight: FontWeight.w900, color: Arcade.ink, height: 1)))),
        ]),
        const SizedBox(height: 2),
        Container(padding: const EdgeInsets.symmetric(horizontal: 4), color: Arcade.panel, child: Text(isWinner ? '$name ★' : '$name ${p['cardCount'] ?? 0}', maxLines: 1, overflow: TextOverflow.clip, style: Arcade.vt(size: 17, color: Arcade.white, height: 1))),
        if (tag.isNotEmpty) ...[
          const SizedBox(height: 2),
          Container(padding: const EdgeInsets.symmetric(horizontal: 4), color: tag == 'MAIN' ? Arcade.yellow : Arcade.cyan, child: Text(tag, style: Arcade.vt(size: 16, color: Arcade.ink, height: 1))),
        ],
      ])));
      final arrowAngle = (90 + 180 / count + 360 / count * i) * math.pi / 180;
      final arrowLeft = (179 + 137 * math.cos(arrowAngle) - 12).roundToDouble();
      final arrowTop = (217 + 168 * math.sin(arrowAngle) - 12).roundToDouble();
      final rotation = math.atan2(170 * math.cos(arrowAngle), -140 * math.sin(arrowAngle)) + (direction < 0 ? math.pi : 0);
      arrows.add(Positioned(left: arrowLeft, top: arrowTop, child: Transform.rotate(angle: rotation, child: Container(width: 24, height: 24, color: Arcade.yellow, alignment: Alignment.center, child: const CustomPaint(size: Size(14, 14), painter: _ArcadeArrowPainter())))));
    }
    final topCard = Container(width: 72, height: 106, decoration: BoxDecoration(color: topColor, border: Border.all(color: Arcade.white, width: 3)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(topValue, style: Arcade.pixel(size: topValue.length > 2 ? 14 : 30, color: Arcade.white, height: 1.1)), const SizedBox(height: 6), Text(topSub, textAlign: TextAlign.center, style: Arcade.vt(size: 18, color: Arcade.white, height: 1))]));
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(left: 39, top: 46, width: 280, height: 342, child: CustomPaint(painter: _DashedEllipsePainter(color: Arcade.pink, fill: const Color(0xFF101050), stroke: 6))),
      ...arrows,
      Positioned(left: 101, top: 110, width: 156, height: 210, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(turnText, maxLines: 1, overflow: TextOverflow.clip, style: Arcade.pixel(size: 11, color: Arcade.yellow, height: 1.5)),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          GestureDetector(onTap: onDraw, child: Container(width: 56, height: 82, decoration: BoxDecoration(color: Arcade.panel, border: Border.all(color: Arcade.white, width: 3)), alignment: Alignment.center, child: Text('AMBIL\n$deckCount', textAlign: TextAlign.center, style: Arcade.pixel(size: 9, color: Arcade.white, height: 1.6)))),
          const SizedBox(width: 10),
          topCard,
        ]),
        const SizedBox(height: 8),
        Text(centerNote, textAlign: TextAlign.center, style: Arcade.vt(size: 18, color: Arcade.white, height: 1.1)),
      ])),
      ...seatWidgets,
      if (dragHighlight) Positioned(left: 0, top: 0, width: 358, height: 430, child: IgnorePointer(child: Container(decoration: BoxDecoration(border: Border.all(color: Arcade.yellow, width: 3))))),
    ]);
  }
}

class _ArcadeDashedRule extends StatelessWidget {
  const _ArcadeDashedRule();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 2,
    child: CustomPaint(painter: _ArcadeDashedRulePainter()),
  );
}

class _ArcadeDashedRulePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Arcade.cyan..strokeWidth = 2;
    for (var x = 0.0; x < size.width; x += 12) {
      canvas.drawLine(Offset(x, 1), Offset(math.min(x + 7, size.width).toDouble(), 1), paint);
    }
  }
  @override
  bool shouldRepaint(covariant _ArcadeDashedRulePainter oldDelegate) => false;
}

class _ArcadeArrowPainter extends CustomPainter {
  const _ArcadeArrowPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .25, size.height * .1)
      ..lineTo(size.width * .9, size.height * .5)
      ..lineTo(size.width * .25, size.height * .9)
      ..close();
    canvas.drawPath(path, Paint()..color = Arcade.ink);
  }
  @override
  bool shouldRepaint(covariant _ArcadeArrowPainter oldDelegate) => false;
}

class _DashedEllipsePainter extends CustomPainter {
  const _DashedEllipsePainter({required this.color, required this.fill, required this.stroke});
  final Color color, fill; final double stroke;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawOval(rect, Paint()..color = fill);
    final p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = stroke;
    final inner = rect.deflate(stroke / 2);
    const n = 28; final sweep = 2 * math.pi / n;
    for (var i=0; i<n; i++) { canvas.drawArc(inner, i*sweep, sweep*.5, false, p); }
  }
  @override
  bool shouldRepaint(covariant _DashedEllipsePainter old) => old.color != color || old.fill != fill || old.stroke != stroke;
}

class _ArcadeTurnProgress extends StatefulWidget {
  const _ArcadeTurnProgress({required this.deadline, required this.active});
  final int? deadline;
  final bool active;
  @override
  State<_ArcadeTurnProgress> createState() => _ArcadeTurnProgressState();
}

class _ArcadeTurnProgressState extends State<_ArcadeTurnProgress> {
  Timer? _timer;
  @override
  void initState() { super.initState(); _timer = Timer.periodic(const Duration(milliseconds: 250), (_) { if (mounted) setState(() {}); }); }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final seconds = widget.active && widget.deadline != null ? ((widget.deadline! - DateTime.now().millisecondsSinceEpoch) / 1000).ceil().clamp(0, 15).toInt() : 0;
    final ratio = seconds / 15;
    return Container(height: 14, decoration: BoxDecoration(color: Arcade.panel, border: Border.all(color: Arcade.white, width: 2)), child: Align(alignment: Alignment.centerLeft, child: FractionallySizedBox(widthFactor: ratio, child: Container(height: 10, color: seconds <= 5 ? const Color(0xFFFF4F6D) : Arcade.yellow))));
  }
}

class _ArcadeHand extends StatelessWidget {
  const _ArcadeHand({required this.hand, required this.playable, required this.myTurn, required this.unollele, required this.onPlay});
  final List<Map<String,dynamic>> hand; final Set<String> playable; final bool myTurn, unollele; final ValueChanged<Map<String,dynamic>> onPlay;
  Color _color(Map<String,dynamic> c) {
    const elements={'fire':Color(0xFFB93A22),'water':Color(0xFF1D67A6),'grass':Color(0xFF1D6B45),'electric':Color(0xFFF2C230),'ground':Color(0xFF7A5638),'colorless':Color(0xFF5C6370),'dragon':Color(0xFF6535A0)};
    const classic={'red':Color(0xFFC22F2F),'yellow':Color(0xFFF2C230),'green':Color(0xFF1F7A4A),'blue':Color(0xFF2458B8),'wild':Color(0xFF242430)};
    return unollele ? (elements[(c['element'] ?? 'dragon').toString()] ?? elements['dragon']!) : (classic[c['color']?.toString()] ?? Arcade.disabled);
  }
  String _value(Map<String,dynamic> c) {
    if (unollele) return c['type']=='dragon' ? switch ((c['effect']??'').toString()) {'skip'=>'SKP','switch_direction'=>'REV','draw_two'=>'+2','reroll'=>'R4','switch_hand'=>'SW','draw_one_all'=>'+1','discard'=>'DIS','reset_all'=>'RST','revive'=>'RVV','block'=>'BLK',_=>'DRG'} : (c['number']??'10').toString();
    return switch ((c['value']??'?').toString()) {'wild'=>'W','wild_draw4'=>'+4','draw2'=>'+2','reverse'=>'REV','skip'=>'SKP',_ => (c['value']??'?').toString()};
  }
  String _sub(Map<String,dynamic> c) {
    if (unollele) return (c['element'] ?? 'DRAGON').toString().toUpperCase();
    return switch ((c['color'] ?? '').toString()) {'red' => '▲', 'yellow' => '●', 'green' => '■', 'blue' => '◆', 'wild' => '★', _ => ''};
  }
  @override
  Widget build(BuildContext context) {
    if (hand.isEmpty) return Center(child: Text('Tidak ada kartu.', style: Arcade.vt(size: 18, color: Arcade.muted)));
    final totalWidth = (hand.length * 62.0 - math.max(0, hand.length - 1) * 10.0).toDouble();
    return Align(alignment: Alignment.bottomCenter, child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: ConstrainedBox(constraints: BoxConstraints(minWidth: math.min(358.0, totalWidth).toDouble()), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: hand.map((card) {
      final id = card['id']?.toString() ?? ''; final canPlay = myTurn && playable.contains(id); final base = _color(card);
      final tile = GestureDetector(onTap: canPlay ? () => onPlay(card) : null, child: Container(width: 62, height: 94, padding: const EdgeInsets.fromLTRB(4,5,4,5), decoration: BoxDecoration(color: base, border: Border.all(color: canPlay ? Arcade.white : const Color(0xFF5A5A80), width: 3)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_value(card), style: Arcade.pixel(size: 16, color: base.computeLuminance() < .26 ? Arcade.white : Arcade.ink, height: 1)), const Spacer(), Align(alignment: Alignment.center, child: Text(_sub(card), maxLines: 1, overflow: TextOverflow.clip, style: Arcade.vt(size: 20, color: base.computeLuminance() < .26 ? Arcade.white : Arcade.ink, height: 1)))])));
      final slotWidth = hand.indexOf(card) == 0 ? 62.0 : 52.0;
      return SizedBox(width: slotWidth, child: OverflowBox(minWidth: 62, maxWidth: 62, alignment: Alignment.center, child: Transform.translate(offset: Offset(0, canPlay ? -12 : 0), child: LongPressDraggable<Map<String,dynamic>>(data: card, maxSimultaneousDrags: canPlay ? 1 : 0, feedback: Material(color: Colors.transparent, child: tile), childWhenDragging: Opacity(opacity: .2, child: tile), child: tile))));
    }).toList()))));
  }
}

extension _ArcadeFirstOrNull<T> on Iterable<T> { T? get firstOrNull => isEmpty ? null : first; }
