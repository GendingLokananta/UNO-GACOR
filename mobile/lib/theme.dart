import 'dart:async';

import 'package:flutter/material.dart';

import 'game_controller.dart';
import 'music_manager.dart';

const Color bgColor = Color(0xFF0B0B1A);
const Color panelColor = Color(0xFF16163A);
const Color cyan = Color(0xFF38F0FF);
const Color yellow = Color(0xFFFFE600);
const Color pink = Color(0xFFFF3DAE);
const Color green = Color(0xFF3DFF8B);
const Color dim = Color(0xFFB8BCE8);
const Color tableColor = Color(0xFF101050);

const String pixelFont = 'PressStart2P';
const String bodyFont = 'VT323';

/// Huruf pixel besar untuk judul dan tombol.
TextStyle pixel(double size, [Color color = Colors.white]) =>
    TextStyle(fontFamily: pixelFont, fontSize: size, color: color, height: 1.4);

/// Huruf terminal untuk teks biasa.
TextStyle body([double size = 20, Color color = Colors.white]) =>
    TextStyle(fontFamily: bodyFont, fontSize: size, color: color, height: 1.1);

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()..color = cyan.withAlpha(20);
    for (var x = 0.0; x < size.width; x += 16) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), line);
    }
    for (var y = 0.0; y < size.height; y += 16) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ArcadeBackground extends StatelessWidget {
  const ArcadeBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: bgColor,
        child: CustomPaint(painter: const _GridPainter(), child: SafeArea(child: child)),
      );
}

/// Tombol kotak dengan bingkai tebal dan bayangan keras. [onTap] null = mati.
class PixelButton extends StatelessWidget {
  const PixelButton({
    super.key,
    required this.child,
    required this.onTap,
    this.color = panelColor,
    this.border = cyan,
    this.shadow,
    this.height = 48,
    this.width,
    this.tooltip,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final Color border;
  final Color? shadow;
  final double height;
  final double? width;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Semantics(
      button: true,
      enabled: onTap != null,
      label: tooltip,
      child: Opacity(
        opacity: onTap == null ? .45 : 1,
        child: Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
            boxShadow: shadow == null ? null : [BoxShadow(color: shadow!, offset: const Offset(5, 5))],
          ),
          child: Material(
            color: color,
            shape: Border.all(color: border, width: 3),
            child: InkWell(onTap: onTap, child: Center(child: child)),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class SquareButton extends StatelessWidget {
  const SquareButton({super.key, required this.child, required this.onTap, required this.tooltip});
  final Widget child;
  final VoidCallback? onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) =>
      PixelButton(width: 44, height: 44, onTap: onTap, tooltip: tooltip, child: child);
}

class MusicButton extends StatelessWidget {
  const MusicButton({super.key, required this.music});
  final MusicManager music;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: music,
        builder: (context, _) => SquareButton(
          tooltip: music.muted ? 'Aktifkan musik' : 'Matikan musik',
          onTap: music.toggleMuted,
          child: Icon(
            music.muted ? Icons.volume_off_sharp : Icons.volume_up_sharp,
            color: music.muted ? dim : yellow,
            size: 20,
          ),
        ),
      );
}

/// Pesan dari controller. Hilang sendiri setelah beberapa detik.
class NoticeToast extends StatefulWidget {
  const NoticeToast({super.key, required this.controller});
  final GameController controller;

  @override
  State<NoticeToast> createState() => _NoticeToastState();
}

class _NoticeToastState extends State<NoticeToast> {
  Timer? _timer;
  String _shown = '';

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.notice;
    if (text != _shown) {
      _shown = text;
      _timer?.cancel();
      if (text.isNotEmpty) {
        _timer = Timer(const Duration(seconds: 4), () {
          if (mounted && widget.controller.notice == text) widget.controller.setNotice('');
        });
      }
    }
    if (text.isEmpty) return const SizedBox.shrink();
    final error = widget.controller.noticeIsError;
    return GestureDetector(
      onTap: () => widget.controller.setNotice(''),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: error ? const Color(0xFF8E1F2F) : const Color(0xFF10281F),
          border: Border.all(color: error ? Colors.white : green, width: 3),
        ),
        child: Text(text, textAlign: TextAlign.center, style: body(19)),
      ),
    );
  }
}
