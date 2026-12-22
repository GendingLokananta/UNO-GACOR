import 'package:flutter/material.dart';

import 'theme.dart';

const Color redCard = Color(0xFFC22F2F);
const Color yellowCard = Color(0xFFF2C230);
const Color greenCard = Color(0xFF1F7A4A);
const Color blueCard = Color(0xFF2458B8);
const Color wildCard = Color(0xFF242430);

/// Simbol tiap warna, supaya kartu tetap bisa dibedakan tanpa melihat warnanya.
enum CardShape { triangle, circle, square, diamond, star }

CardShape shapeForColor(String? color) => switch (color) {
      'red' => CardShape.triangle,
      'yellow' => CardShape.circle,
      'green' => CardShape.square,
      'blue' => CardShape.diamond,
      _ => CardShape.star,
    };

Color classicColor(String? value) => switch (value) {
      'red' => redCard,
      'yellow' => yellowCard,
      'green' => greenCard,
      'blue' => blueCard,
      _ => wildCard,
    };

Color elementColor(String element) => switch (element) {
      'fire' => const Color(0xFFB93A22),
      'water' => const Color(0xFF1D67A6),
      'grass' => const Color(0xFF1D6B45),
      'electric' => yellowCard,
      'ground' => const Color(0xFF7A5638),
      'dragon' => const Color(0xFF6535A0),
      _ => const Color(0xFF5C6370),
    };

String elementName(String element) => switch (element) {
      'fire' => 'API',
      'water' => 'AIR',
      'grass' => 'DAUN',
      'electric' => 'LISTRIK',
      'ground' => 'TANAH',
      'colorless' => 'NETRAL',
      _ => element.toUpperCase(),
    };

/// Judul dan penjelasan singkat yang tercetak di kartu Dragon.
const Map<String, (String, String)> dragonFace = {
  'skip': ('LEWATI', 'SEMUA\nLAWAN'),
  'switch_direction': ('BALIK', 'ARAH\nMAIN'),
  'draw_two': ('+2', 'BERIKUT\nAMBIL 2'),
  'reroll': ('ACAK 4', 'GANTI\nKARTUMU'),
  'switch_hand': ('TUKAR', 'KARTU\nTANGAN'),
  'draw_one_all': ('+1', 'SEMUA\nLAWAN'),
  'discard': ('BUANG', '1 KARTU\nTANGAN'),
  'reset_all': ('RESET', 'SEMUA\nJADI 7'),
  'revive': ('PUNGUT', 'DARI\nBUANGAN'),
  'block': ('BLOKIR', '1\nELEMEN'),
};

const Map<String, String> _colorNames = {
  'red': 'MERAH',
  'yellow': 'KUNING',
  'green': 'HIJAU',
  'blue': 'BIRU',
};

const Map<String, String> dragonNames = {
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

bool isElementCard(Map<String, dynamic> card) =>
    card['type'] == 'number' || card['type'] == 'dragon' || card.containsKey('element');

String cardLabel(Map<String, dynamic> card) {
  if (card['type'] == 'dragon') return dragonNames[card['effect']] ?? 'Dragon';
  if (isElementCard(card)) {
    return '${elementName(card['element']?.toString() ?? 'colorless')} ${card['number'] ?? ''}';
  }
  final color = _colorNames[card['color']] ?? 'BEBAS';
  final value = switch (card['value']?.toString()) {
    'skip' => 'Lewati',
    'reverse' => 'Balik arah',
    'draw2' => 'Ambil 2',
    'wild' => 'Pilih warna',
    'wild_draw4' => 'Ambil 4 dan pilih warna',
    final other => other ?? '',
  };
  return '$color $value';
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter(this.shape, this.color);
  final CardShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width;
    final h = size.height;
    Path polygon(List<Offset> points) => Path()..addPolygon(points, true);
    switch (shape) {
      case CardShape.triangle:
        canvas.drawPath(polygon([Offset(w / 2, 0), Offset(w, h), Offset(0, h)]), paint);
      case CardShape.circle:
        canvas.drawCircle(Offset(w / 2, h / 2), w / 2, paint);
      case CardShape.square:
        canvas.drawRect(Offset.zero & size, paint);
      case CardShape.diamond:
        canvas.drawPath(
            polygon([Offset(w / 2, 0), Offset(w, h / 2), Offset(w / 2, h), Offset(0, h / 2)]), paint);
      case CardShape.star:
        canvas.drawPath(
            polygon([
              Offset(w * .5, 0), Offset(w * .64, h * .36), Offset(w, h * .38), Offset(w * .72, h * .62),
              Offset(w * .82, h), Offset(w * .5, h * .78), Offset(w * .18, h), Offset(w * .28, h * .62),
              Offset(0, h * .38), Offset(w * .36, h * .36),
            ]),
            paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ShapePainter old) => old.shape != shape || old.color != color;
}

class ShapeIcon extends StatelessWidget {
  const ShapeIcon(this.shape, {super.key, this.size = 20, this.color = Colors.white});
  final CardShape shape;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _ShapePainter(shape, color));
}

/// Kartu: nama warna/elemen di atas, angka atau efek di tengah, arti di bawah.
/// Digambar pada ukuran 80x120 lalu diskalakan sesuai kebutuhan.
class CardFace extends StatelessWidget {
  const CardFace({super.key, required this.card, this.width = 80, this.height = 120, this.active = true});
  final Map<String, dynamic> card;
  final double width;
  final double height;
  final bool active;

  @override
  Widget build(BuildContext context) {
    var name = '';
    var color = wildCard;
    String? big = '?';
    IconData? icon;
    var note = '';
    CardShape? shape;

    if (card.isNotEmpty && isElementCard(card)) {
      final element = card['element']?.toString() ?? 'colorless';
      if (card['type'] == 'dragon' || element == 'dragon') {
        final face = dragonFace[card['effect']] ?? ('?', '');
        name = 'DRAGON';
        color = elementColor('dragon');
        big = face.$1;
        note = face.$2;
      } else {
        name = elementName(element);
        color = elementColor(element);
        big = '${card['number'] ?? ''}';
        note = 'ANGKA';
      }
    } else if (card.isNotEmpty) {
      final key = card['color']?.toString();
      name = _colorNames[key] ?? 'BEBAS';
      color = classicColor(key);
      shape = shapeForColor(key);
      switch (card['value']?.toString()) {
        case 'skip':
          big = null;
          icon = Icons.block_sharp;
          note = 'LEWATI';
        case 'reverse':
          big = null;
          icon = Icons.swap_horiz_sharp;
          note = 'BALIK\nARAH';
        case 'draw2':
          big = '+2';
          note = 'AMBIL 2';
        case 'wild':
          big = null;
          icon = Icons.palette_sharp;
          note = 'PILIH\nWARNA';
        case 'wild_draw4':
          big = '+4';
          note = 'AMBIL 4\n+ WARNA';
        default:
          big = card['value']?.toString() ?? '?';
      }
    }

    final ink = color.computeLuminance() > .4 ? bgColor : Colors.white;
    final shapeValue = shape;
    return SizedBox(
      width: width,
      height: height,
      child: FittedBox(
        child: Container(
          width: 80,
          height: 120,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: active ? Colors.white : const Color(0xFF5A5A80), width: 3),
          ),
          child: Column(children: [
            Container(
              height: 22,
              width: double.infinity,
              color: const Color(0xFF0B0B1A),
              alignment: Alignment.center,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (shapeValue != null) ...[ShapeIcon(shapeValue, size: 9), const SizedBox(width: 4)],
                Text(name, style: body(18)),
              ]),
            ),
            Expanded(
              child: Center(
                child: icon != null
                    ? Icon(icon, size: 40, color: ink)
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(big ?? '',
                              style: pixel((big?.length ?? 0) > 2 ? 11 : 28, ink)),
                        ),
                      ),
              ),
            ),
            SizedBox(
              height: 40,
              child: Center(
                child: note.isEmpty && shapeValue != null
                    ? ShapeIcon(shapeValue, size: 24, color: ink)
                    : Text(note, textAlign: TextAlign.center, maxLines: 2, style: body(18, ink).copyWith(height: .95)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
