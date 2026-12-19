import 'dart:math' as math;

import 'package:flutter/material.dart';

class CoverArt extends CustomPainter {
  final String style;
  CoverArt(this.style);

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final colors = switch (style) {
      'cover-lilac' => [const Color(0xFFB39AFD), const Color(0xFF292064)],
      'cover-ember' => [const Color(0xFFFFA55D), const Color(0xFF671D39)],
      _ => [const Color(0xFF38D9CB), const Color(0xFF12345B)],
    };
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(bounds);
    canvas.drawRect(bounds, paint);
    final w = size.width;
    final h = size.height;
    if (style == 'cover-lilac') {
      for (int i = 0; i < 22; i++) {
        final line = Paint()
          ..color = Colors.white.withValues(alpha: .12 + i / 100)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .008;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w * .58, h * .48),
            width: w * (.12 + i * .065),
            height: h * (.08 + i * .043),
          ),
          line,
        );
      }
    } else if (style == 'cover-ember') {
      for (int i = 0; i < 18; i++) {
        final y = h * i / 17;
        final path = Path()..moveTo(0, y);
        for (int x = 1; x <= 60; x++) {
          final t = x / 60;
          path.lineTo(w * t, y + h * .11 * math.sin(t * 7 + i * .15));
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = Colors.white.withValues(alpha: .35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * .008,
        );
      }
    } else {
      for (int i = 0; i < 25; i++) {
        final x = w * i / 24;
        final height = h * (.12 + .64 * math.pow(math.sin(i * .43), 2));
        canvas.drawLine(
          Offset(x, (h - height) / 2),
          Offset(x, (h + height) / 2),
          Paint()
            ..color = Colors.white.withValues(alpha: .43)
            ..strokeWidth = w * .018,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CoverArt oldDelegate) =>
      style != oldDelegate.style;
}
