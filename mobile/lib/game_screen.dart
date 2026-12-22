import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'cards.dart';
import 'game_controller.dart';
import 'help_screen.dart';
import 'music_manager.dart';
import 'theme.dart';

const List<Color> seatColors = [
  Color(0xFFFFD447), Color(0xFFFF9AA2), Color(0xFF9CC4FF), Color(0xFF7BE3A8),
  Color(0xFFFFB56B), Color(0xFFD3B0FF), Color(0xFF8EF0F0), Color(0xFFE6F08E),
];

List<Map<String, dynamic>> mapList(dynamic value) =>
    (value as List? ?? []).map((item) => GameController.mapData(item)).toList();

String initialOf(String name) => name.isEmpty ? '?' : name.characters.first.toUpperCase();

/// Urutan main mulai dari pemain yang sedang jalan, mengikuti arah putaran.
/// Penonton dan pemain offline dilewati, sama seperti di server.
List<String> turnSequence({
  required List<String> order,
  required Map<String, Map<String, dynamic>> players,
  required String currentId,
  required int direction,
}) {
  final start = order.indexOf(currentId);
  if (start < 0) return const [];
  final result = <String>[];
  for (var i = 0; i < order.length; i++) {
    final id = order[(start + (direction >= 0 ? i : -i)) % order.length];
    final player = players[id];
    if (player == null || player['isSpectator'] == true) continue;
    if (id != currentId && player['connected'] != true) continue;
    result.add(id);
  }
  return result;
}

/// Daftar elemen yang boleh menimpa kartu teratas UNOLLELE.
String beatHint(Map<String, dynamic> top, String? blocked) {
  if (top.isEmpty) return '';
  final element = top['element']?.toString() ?? '';
  final number = (top['number'] as num?)?.toInt() ?? 0;
  const all = ['fire', 'water', 'grass', 'electric', 'ground'];
  const weakness = {
    'fire': ['water', 'ground'],
    'water': ['grass', 'electric'],
    'grass': ['fire'],
    'electric': ['ground'],
    'ground': ['water', 'grass'],
  };
  final options = <String>[];
  if (top['type'] == 'dragon' || element == 'dragon') {
    for (final item in [...all, 'colorless', 'dragon']) {
      if (item != blocked) options.add(elementName(item));
    }
  } else if (element == 'colorless') {
    for (final item in all) {
      if (item != blocked) options.add(elementName(item));
    }
  } else {
    if (number < 10 && element != blocked) options.add('${elementName(element)} ${number + 1}+');
    for (final item in weakness[element] ?? const <String>[]) {
      if (item != blocked) options.add(elementName(item));
    }
    if (number < 10 && blocked != 'colorless') options.add('NETRAL 10');
    if (blocked != 'dragon') options.add('DRAGON');
  }
  return options.isEmpty ? 'Tidak ada yang bisa menimpa.' : 'Bisa ditimpa: ${options.join(' · ')}';
}

class GameScreen extends StatelessWidget {
  const GameScreen({super.key, required this.controller, required this.music});
  final GameController controller;
  final MusicManager music;

  Future<void> _play(
    BuildContext context,
    Map<String, dynamic> card,
    List<Map<String, dynamic>> hand,
    Map<String, dynamic> game,
    List<Map<String, dynamic>> players,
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
    if (card['type'] == 'dragon' && context.mounted) {
      switch (card['effect']) {
        case 'switch_hand':
          final eligible = players
              .where((p) => p['id'] != controller.myId && p['connected'] == true && p['isSpectator'] != true)
              .toList();
          if (eligible.isEmpty) {
            controller.setNotice('Tidak ada pemain lain yang sedang online untuk ditukar kartunya.', error: true);
            return;
          }
          targetPlayerId = await _chooseTarget(context, eligible);
          if (targetPlayerId == null) return;
        case 'discard':
          if (hand.length > 1) {
            final selected = await _chooseCard(
              context,
              title: 'DRAGON DISCARD',
              text: 'Pilih satu kartu untuk dibuang. Efeknya tidak aktif.',
              cards: hand.where((item) => item['id'] != id).toList(),
              cancel: 'TIDAK MEMBUANG',
              cancelValue: '__none__',
            );
            if (selected == null) return;
            if (selected != '__none__') discardHandCardId = selected;
          }
        case 'revive':
          if (hand.length > 1) {
            reviveCardId = await _chooseCard(
              context,
              title: 'DRAGON REVIVE',
              text: 'Ambil satu kartu dari tumpukan buangan.',
              cards: mapList(game['discardPile']),
              cancel: 'BATAL',
            );
            if (reviveCardId == null) return;
          }
        case 'block':
          blockedElement = await _chooseElement(context);
          if (blockedElement == null) return;
      }
    }
    controller.playCard(id,
        chosenColor: chosenColor,
        targetPlayerId: targetPlayerId,
        discardHandCardId: discardHandCardId,
        reviveCardId: reviveCardId,
        blockedElement: blockedElement);
  }

  Future<String?> _sheet(BuildContext context, String title, String text, Widget content,
      {String cancel = 'BATAL', String? cancelValue}) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: panelColor,
      shape: const Border(top: BorderSide(color: cyan, width: 4)),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, textAlign: TextAlign.center, style: pixel(13, yellow)),
            const SizedBox(height: 8),
            Text(text, textAlign: TextAlign.center, style: body()),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(sheet).size.height * .5),
              child: SingleChildScrollView(child: content),
            ),
            const SizedBox(height: 12),
            PixelButton(
              color: bgColor,
              onTap: () => Navigator.pop(sheet, cancelValue),
              child: Text(cancel, style: pixel(11)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _grid(List<Widget> children, {int columns = 2}) => LayoutBuilder(
        builder: (context, constraints) => Wrap(spacing: 10, runSpacing: 10, children: [
          for (final child in children)
            SizedBox(width: (constraints.maxWidth - 10 * (columns - 1)) / columns, child: child),
        ]),
      );

  Future<String?> _chooseColor(BuildContext context) {
    const colors = [('red', 'MERAH'), ('yellow', 'KUNING'), ('green', 'HIJAU'), ('blue', 'BIRU')];
    return _sheet(
      context,
      'PILIH WARNA',
      'Warna berikutnya yang dimainkan.',
      Builder(builder: (sheet) {
        return _grid([
          for (final item in colors)
            PixelButton(
              height: 84,
              color: classicColor(item.$1),
              border: Colors.white,
              onTap: () => Navigator.pop(sheet, item.$1),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                ShapeIcon(shapeForColor(item.$1), size: 26, color: item.$1 == 'yellow' ? bgColor : Colors.white),
                const SizedBox(height: 6),
                Text(item.$2, style: body(22, item.$1 == 'yellow' ? bgColor : Colors.white)),
              ]),
            ),
        ]);
      }),
    );
  }

  Future<String?> _chooseTarget(BuildContext context, List<Map<String, dynamic>> players) => _sheet(
        context,
        'DRAGON SWITCH',
        'Tukar semua kartumu dengan siapa?',
        Builder(
          builder: (sheet) => _grid(columns: 1, [
            for (final player in players)
              PixelButton(
                height: 60,
                color: bgColor,
                border: Colors.white,
                onTap: () => Navigator.pop(sheet, player['id'].toString()),
                child: Text('${player['name'] ?? 'Pemain'} · ${player['cardCount'] ?? 0} kartu', style: body(22)),
              ),
          ]),
        ),
      );

  Future<String?> _chooseElement(BuildContext context) {
    const elements = ['fire', 'water', 'grass', 'electric', 'ground', 'colorless', 'dragon'];
    return _sheet(
      context,
      'DRAGON BLOCK',
      'Elemen ini dilarang sampai giliranmu lagi.',
      Builder(
        builder: (sheet) => _grid([
          for (final element in elements)
            PixelButton(
              height: 56,
              color: elementColor(element),
              border: Colors.white,
              onTap: () => Navigator.pop(sheet, element),
              child: Text(elementName(element), style: pixel(11, element == 'electric' ? bgColor : Colors.white)),
            ),
        ]),
      ),
    );
  }

  Future<String?> _chooseCard(
    BuildContext context, {
    required String title,
    required String text,
    required List<Map<String, dynamic>> cards,
    required String cancel,
    String? cancelValue,
  }) =>
      _sheet(
        context,
        title,
        text,
        Builder(
          builder: (sheet) => Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
            for (final card in cards)
              Semantics(
                button: true,
                label: cardLabel(card),
                child: GestureDetector(
                  onTap: () => Navigator.pop(sheet, card['id']?.toString()),
                  child: CardFace(card: card, width: 72, height: 108),
                ),
              ),
          ]),
        ),
        cancel: cancel,
        cancelValue: cancelValue,
      );

  @override
  Widget build(BuildContext context) {
    final room = controller.room;
    final game = controller.game;
    final isUnollele = room['gameMode'] == 'unollele';
    final players = mapList(room['players']);
    final byId = {for (final p in players) p['id'].toString(): p};
    final hand = mapList(game['hand']);
    final playable = (game['playableCardIds'] as List? ?? []).map((e) => e.toString()).toSet();
    final winnerIds = (game['winnerIds'] as List? ?? []).map((e) => e.toString()).toList();
    final spectator = game['isSpectator'] == true || winnerIds.contains(controller.myId);
    final playing = room['status'] == 'playing';
    final finished = room['status'] == 'finished';
    final myTurn = playing && !spectator && game['currentPlayerId'] == controller.myId;
    final direction = (game['direction'] as num?)?.toInt() ?? 1;
    final currentId = game['currentPlayerId']?.toString() ?? '';
    var order = (game['turnOrder'] as List? ?? []).map((e) => e.toString()).toList();
    if (order.isEmpty) order = players.map((p) => p['id'].toString()).toList();
    final sequence = turnSequence(order: order, players: byId, currentId: currentId, direction: direction);
    String nameOf(String id) => id == controller.myId ? 'Kamu' : (byId[id]?['name']?.toString() ?? 'Pemain');
    final top = GameController.mapData(game['topCard']);
    final blocked = game['blockedElement']?.toString();
    final pending = game['pendingUno']?.toString();
    final lastMove = game['lastMove']?.toString() ?? '';
    final currentColor = game['currentColor']?.toString();

    // Tidak punya kartu yang cocok: satu-satunya langkah adalah ambil kartu.
    final mustDraw = myTurn && playable.isEmpty && game['canDraw'] == true;

    final actions = <Widget>[
      if (mustDraw)
        Blink(
          builder: (on) => PixelButton(
            height: 52,
            color: on ? yellow : pink,
            border: Colors.white,
            shadow: cyan,
            onTap: controller.drawCard,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('AMBIL KARTU!', style: pixel(15, bgColor)),
              ),
            ),
          ),
        ),
      if (myTurn && game['turnHasDrawn'] == true)
        PixelButton(height: 52, onTap: controller.passTurn, child: Text('LEWATI >>', style: pixel(12))),
      if (playing && !spectator && pending == controller.myId)
        PixelButton(
          height: 52,
          color: yellow,
          border: Colors.white,
          shadow: pink,
          onTap: controller.callUno,
          child: Text('UNO!', style: pixel(20, bgColor)),
        ),
      if (playing && pending != null && pending != controller.myId)
        PixelButton(
          height: 52,
          color: redCard,
          border: Colors.white,
          shadow: cyan,
          onTap: controller.catchUno,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text('${nameOf(pending).toUpperCase()} LUPA! TEMBAK', style: pixel(11)),
            ),
          ),
        ),
    ];

    final String hint;
    if (spectator) {
      hint = 'Kamu cuma menonton sekarang.';
    } else if (isUnollele) {
      hint = beatHint(top, blocked);
    } else if (!myTurn) {
      hint = 'Tunggu giliranmu.';
    } else if (playable.isEmpty) {
      hint = 'Tidak ada yang cocok.';
    } else {
      hint = hand.length > 4
          ? 'Ketuk kartu yang naik. Geser untuk lihat semua.'
          : 'Ketuk kartu yang naik, atau ambil dari tumpukan.';
    }

    final handArea = spectator
        ? Center(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: panelColor, border: Border.all(color: green, width: 3)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('KAMU MENANG!', style: pixel(13, green)),
                const SizedBox(height: 6),
                Text('Sekarang jadi penonton sampai selesai.', style: body()),
              ]),
            ),
          )
        : LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final card in hand)
                      _handCard(context, card, myTurn && playable.contains(card['id']?.toString()), hand, game, players),
                  ],
                ),
              ),
            ),
          );

    final column = Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          SquareButton(
            tooltip: 'Keluar permainan',
            onTap: controller.leaveRoom,
            child: const Icon(Icons.chevron_left_sharp, color: Colors.white),
          ),
          Expanded(
            child: Column(children: [
              Text(isUnollele ? 'UNOLLELE' : 'UNO GACOR',
                  style: pixel(12, isUnollele ? const Color(0xFFD3B0FF) : Colors.white)),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Text('ROOM ${room['code'] ?? ''}', style: body(18, dim)),
                const SizedBox(width: 10),
                const Icon(Icons.timer_sharp, size: 15, color: cyan),
                const SizedBox(width: 3),
                PlayClock(elapsedMs: (game['elapsedMs'] as num?)?.toInt(), running: playing),
              ]),
            ]),
          ),
          MusicButton(music: music),
          const SizedBox(width: 6),
          SquareButton(
            tooltip: 'Deskripsi kartu',
            onTap: () => Navigator.push(
                context, MaterialPageRoute<void>(builder: (_) => HelpScreen(unollele: isUnollele))),
            child: Text('?', style: pixel(14, yellow)),
          ),
        ]),
        const SizedBox(height: 8),
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: panelColor, border: Border.all(color: cyan, width: 3)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('URUTAN: ', style: body()),
              if (sequence.isNotEmpty)
                Container(
                  color: yellow,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(nameOf(sequence.first), style: body(20, bgColor)),
                ),
              for (final id in sequence.skip(1).take(3)) Text(' > ${nameOf(id)}', style: body()),
            ]),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 22,
          child: Text(lastMove, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: body(18, dim)),
        ),
        Expanded(
          child: DragTarget<Map<String, dynamic>>(
            onWillAcceptWithDetails: (details) => myTurn && playable.contains(details.data['id']?.toString()),
            onAcceptWithDetails: (details) => _play(context, details.data, hand, game, players),
            builder: (context, candidates, rejected) => RoundTable(
              players: byId,
              order: order,
              sequence: sequence,
              myId: controller.myId,
              direction: direction,
              highlight: candidates.isNotEmpty,
              center: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(
                  finished ? 'SELESAI' : (myTurn ? 'GILIRANMU!' : 'GILIRAN ${nameOf(currentId).toUpperCase()}'),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: pixel(10, yellow),
                ),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (mustDraw)
                    Blink(
                      builder: (on) => PixelButton(
                        width: 56,
                        height: 82,
                        color: on ? yellow : pink,
                        border: Colors.white,
                        shadow: on ? pink : yellow,
                        tooltip: 'Ambil kartu',
                        onTap: controller.drawCard,
                        child: Text('AMBIL\n${game['deckCount'] ?? 0}',
                            textAlign: TextAlign.center, style: pixel(8, bgColor)),
                      ),
                    )
                  else
                    PixelButton(
                      width: 56,
                      height: 82,
                      border: Colors.white,
                      tooltip: 'Ambil kartu',
                      onTap: myTurn && game['canDraw'] == true ? controller.drawCard : null,
                      child: Text('AMBIL\n${game['deckCount'] ?? 0}', textAlign: TextAlign.center, style: pixel(8)),
                    ),
                  const SizedBox(width: 10),
                  CardFace(card: top, width: 72, height: 106),
                ]),
                const SizedBox(height: 6),
                if (mustDraw)
                  Text('GAK ADA YANG COCOK!', textAlign: TextAlign.center, style: body(18, yellow)),
                // Setelah kartu Wild, warna aktif berbeda dari warna kartu teratas.
                if (!isUnollele && top['color'] == 'wild' && currentColor != null && currentColor != 'wild')
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('WARNA ', style: body(18)),
                    Container(
                      padding: const EdgeInsets.all(3),
                      color: classicColor(currentColor),
                      child: ShapeIcon(shapeForColor(currentColor),
                          size: 14, color: currentColor == 'yellow' ? bgColor : Colors.white),
                    ),
                  ])
                else
                  Text(direction >= 0 ? 'searah jarum jam' : 'ARAH DIBALIK', style: body(18)),
                if (blocked != null) Text('BLOCK: ${elementName(blocked)}', style: body(18, pink)),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TurnBar(
          deadline: (game['turnDeadline'] as num?)?.toInt(),
          duration: (game['turnDurationMs'] as num?)?.toInt() ?? 15000,
          active: playing,
        ),
        const SizedBox(height: 6),
        SizedBox(height: 132, child: handArea),
        const SizedBox(height: 6),
        SizedBox(
          height: 57,
          child: actions.isEmpty
              ? Center(child: Text(hint, textAlign: TextAlign.center, maxLines: 2, style: body(19, dim)))
              : Padding(
                  padding: const EdgeInsets.only(right: 5, bottom: 5),
                  child: Row(children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(child: actions[i]),
                    ],
                  ]),
                ),
        ),
      ]),
    );

    return Scaffold(
      backgroundColor: bgColor,
      body: ArcadeBackground(
        child: MediaQuery(
          // Meja punya ukuran tetap; ukuran huruf sistem tidak boleh merusaknya.
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
          child: Stack(children: [
            // Digambar pada lebar 390 lalu diskalakan agar pas di semua ukuran HP.
            LayoutBuilder(builder: (context, constraints) {
              final height = (constraints.maxHeight * 390 / constraints.maxWidth).clamp(760.0, 900.0);
              return Center(
                child: FittedBox(child: SizedBox(width: 390, height: height, child: column)),
              );
            }),
            Positioned(
              left: 16,
              right: 16,
              top: 64,
              child: controller.connected
                  ? NoticeToast(controller: controller)
                  : Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: const Color(0xFF8E1F2F), border: Border.all(color: Colors.white, width: 3)),
                      child: Column(children: [
                        Text('KONEKSI PUTUS', style: pixel(12)),
                        const SizedBox(height: 6),
                        Text('Lagi nyambung ulang… jangan tutup aplikasi.', textAlign: TextAlign.center, style: body()),
                      ]),
                    ),
            ),
            if (finished) Positioned.fill(child: _gameOver(winnerIds, game['loserId']?.toString(), players, nameOf, (game['elapsedMs'] as num?)?.toInt())),
          ]),
        ),
      ),
    );
  }

  Widget _handCard(
    BuildContext context,
    Map<String, dynamic> card,
    bool canPlay,
    List<Map<String, dynamic>> hand,
    Map<String, dynamic> game,
    List<Map<String, dynamic>> players,
  ) {
    final face = CardFace(card: card, active: canPlay);
    return Padding(
      padding: EdgeInsets.fromLTRB(2, 0, 2, canPlay ? 12 : 0),
      child: Opacity(
        opacity: canPlay ? 1 : .55,
        child: LongPressDraggable<Map<String, dynamic>>(
          data: card,
          maxSimultaneousDrags: canPlay ? 1 : 0,
          feedback: Material(color: Colors.transparent, child: CardFace(card: card, width: 72, height: 108)),
          childWhenDragging: Opacity(opacity: .25, child: face),
          child: Semantics(
            button: true,
            enabled: canPlay,
            label: cardLabel(card),
            child: GestureDetector(
              onTap: canPlay ? () => _play(context, card, hand, game, players) : null,
              child: face,
            ),
          ),
        ),
      ),
    );
  }

  Widget _gameOver(
    List<String> winnerIds,
    String? loserId,
    List<Map<String, dynamic>> players,
    String Function(String) nameOf,
    int? elapsedMs,
  ) {
    final ranking = [...winnerIds, if (loserId != null && !winnerIds.contains(loserId)) loserId];
    final online = players.where((p) => p['connected'] == true).length;
    final title = loserId == null
        ? 'Permainan selesai'
        : (loserId == controller.myId ? 'Kamu kalah!' : '${nameOf(loserId)} kalah!');
    return ColoredBox(
      color: const Color(0xD904040C),
      child: Center(
        child: Container(
          width: 310,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: panelColor,
            border: Border.all(color: pink, width: 4),
            boxShadow: const [BoxShadow(color: cyan, offset: Offset(8, 8))],
          ),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('GAME OVER', textAlign: TextAlign.center, style: pixel(22, const Color(0xFFFF6B8A))),
              const SizedBox(height: 12),
              Text(title, textAlign: TextAlign.center, style: body(28)),
              if (elapsedMs != null)
                Text('Lama main ${clockText(elapsedMs)}', textAlign: TextAlign.center, style: body(21, cyan)),
              const Divider(color: cyan, thickness: 2, height: 24),
              for (var i = 0; i < ranking.length; i++) Text('${i + 1}. ${nameOf(ranking[i])}', style: body(22)),
              const Divider(color: cyan, thickness: 2, height: 24),
              PixelButton(
                height: 54,
                color: yellow,
                border: Colors.white,
                onTap: controller.connected && online >= 2 ? controller.restartGame : null,
                child: Text('MAIN LAGI', style: pixel(14, bgColor)),
              ),
              if (online < 2) ...[
                const SizedBox(height: 8),
                Text('Minimal 2 pemain harus online.', textAlign: TextAlign.center, style: body(19, yellow)),
              ],
              const SizedBox(height: 10),
              PixelButton(onTap: controller.leaveRoom, child: Text('KE BERANDA', style: pixel(10))),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Meja melingkar. Posisi kursi tetap; yang berubah saat Reverse hanya
/// arah panah dan nomor urutan.
class RoundTable extends StatelessWidget {
  const RoundTable({
    super.key,
    required this.players,
    required this.order,
    required this.sequence,
    required this.myId,
    required this.direction,
    required this.center,
    this.highlight = false,
  });

  final Map<String, Map<String, dynamic>> players;
  final List<String> order;
  final List<String> sequence;
  final String myId;
  final int direction;
  final Widget center;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      // Sisakan ruang di bawah untuk label MAIN/NEXT pada kursi paling bawah.
      final rx = size.width / 2 - 38;
      final ry = (size.height - 112) / 2;
      final middle = Offset(size.width / 2, ry + 42);
      final count = order.length;
      final mine = math.max(0, order.indexOf(myId));
      final compact = count >= 7;
      return Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _TablePainter(middle: middle, seats: count, rx: rx, ry: ry, direction: direction, highlight: highlight),
          ),
        ),
        Positioned(
          left: middle.dx - 80,
          width: 160,
          top: middle.dy - 100,
          height: 200,
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(width: 160, child: center))),
        ),
        for (var i = 0; i < count; i++)
          () {
            final id = order[(mine + i) % count];
            final angle = math.pi / 2 + 2 * math.pi * i / count;
            return Positioned(
              left: middle.dx + rx * math.cos(angle) - 38,
              top: middle.dy + ry * math.sin(angle) - (compact ? 28 : 34),
              width: 76,
              child: _Seat(
                player: players[id] ?? const {},
                isMe: id == myId,
                position: sequence.indexOf(id),
                color: seatColors[order.indexOf(id) % seatColors.length],
                compact: compact,
              ),
            );
          }(),
      ]);
    });
  }
}

class _Seat extends StatelessWidget {
  const _Seat({
    required this.player,
    required this.isMe,
    required this.position,
    required this.color,
    required this.compact,
  });

  final Map<String, dynamic> player;
  final bool isMe;
  final int position;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final spectator = player['isSpectator'] == true;
    final offline = player['connected'] != true;
    final name = isMe ? 'Kamu' : (player['name']?.toString() ?? 'Pemain');
    final current = position == 0;
    final next = position == 1;
    final size = compact ? 40.0 : 48.0;
    final info = spectator ? 'MENANG' : (offline ? 'offline' : '${player['cardCount'] ?? 0} kartu');
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Stack(clipBehavior: Clip.none, children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: offline ? const Color(0xFF6A6A80) : color,
            border: Border.all(color: current ? yellow : Colors.white, width: current ? 4 : 2),
            boxShadow: current
                ? const [
                    BoxShadow(color: yellow, blurRadius: 16, spreadRadius: 8),
                    BoxShadow(color: Colors.white, spreadRadius: 3),
                  ]
                : null,
          ),
          child: Text(initialOf(name), style: pixel(15, const Color(0xFF141414))),
        ),
        Positioned(
          left: -13,
          top: -8,
          child: Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            color: current ? yellow : (spectator ? green : Colors.white),
            child: spectator
                ? const Icon(Icons.star_sharp, size: 16, color: bgColor)
                : Text(position < 0 ? '-' : '${position + 1}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: bgColor)),
          ),
        ),
      ]),
      const SizedBox(height: 2),
      Container(
        color: panelColor,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: body(17)),
          Text(info, maxLines: 1, style: body(16, dim)),
        ]),
      ),
      if (current || next)
        Container(
          color: current ? yellow : cyan,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(current ? 'MAIN' : 'NEXT', style: body(16, bgColor)),
        ),
    ]);
  }
}

class _TablePainter extends CustomPainter {
  const _TablePainter({
    required this.middle,
    required this.seats,
    required this.rx,
    required this.ry,
    required this.direction,
    required this.highlight,
  });

  final Offset middle;
  final int seats;
  final double rx;
  final double ry;
  final int direction;
  final bool highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final oval = Rect.fromCenter(center: middle, width: rx * 2, height: ry * 2);
    canvas.drawOval(oval, Paint()..color = tableColor);
    final ring = Paint()
      ..color = highlight ? yellow : pink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    const dashes = 44;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(oval, 2 * math.pi * i / dashes, math.pi / dashes * 1.2, false, ring);
    }
    if (seats == 0) return;
    for (var i = 0; i < seats; i++) {
      final angle = math.pi / 2 + 2 * math.pi * (i + .5) / seats;
      final point = middle + Offset(rx * math.cos(angle), ry * math.sin(angle));
      final heading = math.atan2(ry * math.cos(angle), -rx * math.sin(angle)) + (direction >= 0 ? 0 : math.pi);
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(heading);
      canvas.drawRect(const Rect.fromLTWH(-12, -12, 24, 24), Paint()..color = yellow);
      canvas.drawPath(
        Path()..addPolygon(const [Offset(-5, -7), Offset(8, 0), Offset(-5, 7)], true),
        Paint()..color = bgColor,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _TablePainter old) =>
      old.middle != middle || old.seats != seats || old.rx != rx || old.ry != ry || old.direction != direction || old.highlight != highlight;
}

class TurnBar extends StatefulWidget {
  const TurnBar({super.key, required this.deadline, required this.duration, required this.active});
  final int? deadline;
  final int duration;
  final bool active;

  @override
  State<TurnBar> createState() => _TurnBarState();
}

class _TurnBarState extends State<TurnBar> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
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
    final left = widget.active && widget.deadline != null
        ? (widget.deadline! - DateTime.now().millisecondsSinceEpoch).clamp(0, widget.duration)
        : 0;
    final seconds = (left / 1000).ceil();
    final color = seconds <= 5 ? const Color(0xFFFF4F6D) : yellow;
    return Row(children: [
      Expanded(
        child: Container(
          height: 14,
          padding: const EdgeInsets.all(2),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(color: panelColor, border: Border.all(color: Colors.white, width: 2)),
          child: FractionallySizedBox(
            widthFactor: widget.duration <= 0 ? 0 : left / widget.duration,
            heightFactor: 1,
            child: ColoredBox(color: color),
          ),
        ),
      ),
      SizedBox(width: 36, child: Text('${seconds}s', textAlign: TextAlign.right, style: body(19, color))),
    ]);
  }
}

String clockText(int ms) {
  final total = ms ~/ 1000;
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = total ~/ 3600;
  final rest = '${two(total % 3600 ~/ 60)}:${two(total % 60)}';
  return hours > 0 ? '$hours:$rest' : rest;
}

/// Lama permainan. [elapsedMs] datang dari server; di antara pembaruan
/// dihitung sendiri supaya jam terus berjalan.
class PlayClock extends StatefulWidget {
  const PlayClock({super.key, required this.elapsedMs, required this.running});
  final int? elapsedMs;
  final bool running;

  @override
  State<PlayClock> createState() => _PlayClockState();
}

class _PlayClockState extends State<PlayClock> {
  Timer? _ticker;
  DateTime _anchor = DateTime.now();

  void _sync() => _anchor = DateTime.now().subtract(Duration(milliseconds: widget.elapsedMs ?? 0));

  @override
  void initState() {
    super.initState();
    _sync();
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted && widget.running) setState(() {});
    });
  }

  @override
  void didUpdateWidget(PlayClock old) {
    super.didUpdateWidget(old);
    if (old.elapsedMs != widget.elapsedMs) _sync();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final server = widget.elapsedMs;
    if (server == null) return Text('--:--', style: body(18, dim));
    final ms = widget.running ? DateTime.now().difference(_anchor).inMilliseconds : server;
    return Text(clockText(ms), style: body(18, cyan));
  }
}

/// Kedip bergantian untuk menarik perhatian. Diam jika animasi dimatikan di HP.
class Blink extends StatefulWidget {
  const Blink({super.key, required this.builder});
  final Widget Function(bool on) builder;

  @override
  State<Blink> createState() => _BlinkState();
}

class _BlinkState extends State<Blink> {
  Timer? _ticker;
  bool _on = true;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 450), (_) {
      if (mounted && !MediaQuery.of(context).disableAnimations) setState(() => _on = !_on);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_on);
}
