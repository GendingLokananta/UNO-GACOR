import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Token warna & tipografi dari redesign "UNO Gacor - Final Arcade".
class Arcade {
  Arcade._();

  static const bg = Color(0xFF0B0B1A);
  static const panel = Color(0xFF16163A);
  static const panelHi = Color(0xFF242462);
  static const deep = Color(0xFF101050);
  static const cyan = Color(0xFF38F0FF);
  static const yellow = Color(0xFFFFE600);
  static const pink = Color(0xFFFF3DAE);
  static const green = Color(0xFF3DFF8B);
  static const danger = Color(0xFFC22F2F);
  static const purple = Color(0xFFB57BFF);
  static const white = Color(0xFFFFFFFF);
  static const muted = Color(0xFFB8BCE8);
  static const ink = Color(0xFF0B0B1A);
  static const disabled = Color(0xFF3A3A60);

  /// Press Start 2P — judul, tombol, label kartu.
  static TextStyle pixel({double size = 12, Color color = white, double height = 1.5}) =>
      GoogleFonts.pressStart2P(fontSize: size, color: color, height: height);

  /// VT323 — teks isi dan keterangan.
  static TextStyle vt({double size = 20, Color color = white, double height = 1.1}) =>
      GoogleFonts.vt323(fontSize: size, color: color, height: height);

  static ThemeData theme() {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: const BorderSide(color: white, width: 3),
    );
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.dark(
        primary: cyan,
        onPrimary: ink,
        secondary: yellow,
        onSecondary: ink,
        surface: panel,
        onSurface: white,
        error: pink,
      ),
      textTheme: GoogleFonts.vt323TextTheme(base.textTheme).apply(bodyColor: white, displayColor: white),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: pixel(size: 12, color: yellow),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: panel,
        labelStyle: vt(size: 20, color: muted),
        floatingLabelStyle: vt(size: 20, color: cyan),
        hintStyle: vt(size: 20, color: muted),
        prefixIconColor: cyan,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(borderSide: const BorderSide(color: cyan, width: 3)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
    );
  }
}

/// Latar grid neon cyan seperti di mockup.
class ArcadeBackground extends StatelessWidget {
  const ArcadeBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      const Positioned.fill(child: ColoredBox(color: Arcade.bg)),
      const Positioned.fill(child: CustomPaint(painter: _GridPainter())),
      child,
    ]);
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Arcade.cyan.withOpacity(.08)
      ..strokeWidth = 1;
    for (double x = 0; x <= size.width; x += 16) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += 16) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Kotak berbingkai tebal dengan bayangan keras (hard shadow) khas arcade.
class PixelPanel extends StatelessWidget {
  const PixelPanel({
    super.key,
    required this.child,
    this.color = Arcade.panel,
    this.edge = Arcade.white,
    this.shadow,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final Color color;
  final Color edge;
  final Color? shadow;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final shadowColor = shadow;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: edge, width: 3),
        boxShadow: shadowColor == null ? null : [BoxShadow(color: shadowColor, offset: const Offset(6, 6))],
      ),
      child: child,
    );
  }
}

/// Tombol pixel: menekan = bergeser ke bawah-kanan dan bayangan hilang.
class PixelButton extends StatefulWidget {
  const PixelButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = Arcade.cyan,
    this.textColor = Arcade.ink,
    this.shadowColor = Arcade.pink,
    this.height = 52,
    this.fontSize = 10,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final Color textColor;
  final Color shadowColor;
  final double height;
  final double fontSize;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  static const _depth = 4.0;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final pressed = enabled && _down;
    final fill = enabled ? widget.color : Arcade.panelHi;
    final ink = enabled ? widget.textColor : Arcade.muted;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTap: widget.onPressed,
      child: Padding(
        padding: EdgeInsets.only(
          right: enabled ? _depth : 0,
          bottom: enabled ? _depth : 0,
        ),
        child: Transform.translate(
          offset: pressed ? const Offset(_depth, _depth) : Offset.zero,
          child: Container(
            height: widget.height,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: fill,
              border: Border.all(color: Arcade.white, width: 3),
              boxShadow: enabled && !pressed
                  ? [BoxShadow(color: widget.shadowColor, offset: const Offset(_depth, _depth))]
                  : null,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 18, color: ink),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Arcade.pixel(size: widget.fontSize, color: ink, height: 1.4),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Cincin meja putus-putus (dashed) berwarna pink.
class DashedRing extends StatelessWidget {
  const DashedRing({super.key, required this.color, this.fill = Arcade.deep, this.strokeWidth = 6, this.dashes = 28});
  final Color color;
  final Color fill;
  final double strokeWidth;
  final int dashes;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRingPainter(color: color, fill: fill, strokeWidth: strokeWidth, dashes: dashes),
      child: const SizedBox.expand(),
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  _DashedRingPainter({required this.color, required this.fill, required this.strokeWidth, required this.dashes});
  final Color color;
  final Color fill;
  final double strokeWidth;
  final int dashes;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawOval(rect, Paint()..color = fill);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final inset = rect.deflate(strokeWidth / 2);
    final step = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(inset, i * step, step / 2, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRingPainter old) =>
      old.color != color || old.fill != fill || old.strokeWidth != strokeWidth || old.dashes != dashes;
}
