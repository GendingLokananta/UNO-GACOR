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
      'electric' => 'VOLT',
      'colorless' => 'NETRAL',
      _ => element.toUpperCase(),
    };

const Map<String, String> dragonShort = {
  'skip': 'SKIP',
  'switch_direction': 'REV',
  'draw_two': '+2',
  'reroll': 'R4',
  'switch_hand': 'SWAP',
  'draw_one_all': '+1',
  'discard': 'DIS',
  'reset_all': 'RST',
  'revive': 'RVV',
  'block': 'BLK',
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
  return '${card['color'] ?? ''} ${card['value'] ?? ''}';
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

class CardFace extends StatelessWidget {
  const CardFace({super.key, required this.card, this.width = 62, this.height = 94, this.active = true});
  final Map<String, dynamic> card;
  final double width;
  final double height;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final String value;
    final Color color;
    final Widget mark;
    if (card.isEmpty) {
      value = '?';
      color = wildCard;
      mark = const SizedBox.shrink();
    } else if (isElementCard(card)) {
      final element = card['element']?.toString() ?? 'colorless';
      final isDragon = card['type'] == 'dragon' || element == 'dragon';
      value = isDragon ? (dragonShort[card['effect']] ?? 'D') : '${card['number'] ?? ''}';
      color = elementColor(isDragon ? 'dragon' : element);
      final ink = color.computeLuminance() > .4 ? bgColor : Colors.white;
      mark = Text(isDragon ? 'DRAGON' : elementName(element), style: body(width * .27, ink));
    } else {
      final raw = card['value']?.toString() ?? '?';
      value = switch (raw) {
        'wild' => 'W',
        'wild_draw4' => '+4',
        'draw2' => '+2',
        'reverse' => 'REV',
        'skip' => 'SKIP',
        _ => raw,
      };
      color = classicColor(card['color']?.toString());
      final ink = color.computeLuminance() > .4 ? bgColor : Colors.white;
      mark = ShapeIcon(shapeForColor(card['color']?.toString()), size: width * .34, color: ink);
    }
    final ink = color.computeLuminance() > .4 ? bgColor : Colors.white;
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: active ? Colors.white : const Color(0xFF5A5A80), width: 3),
      ),
      child: Column(children: [
        SizedBox(
          height: height * .36,
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topLeft,
            child: Text(value, style: pixel(width * .27, ink)),
          ),
        ),
        Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: mark))),
      ]),
    );
  }
}
