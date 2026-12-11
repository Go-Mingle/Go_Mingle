import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The Pakistan flag for the +92 country picker, drawn to scale (3:2).
class PakistanFlag extends StatelessWidget {
  const PakistanFlag({this.width = 36, super.key});

  final double width;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(width / 3),
        child: CustomPaint(size: Size(width, width * 2 / 3), painter: _FlagPainter()),
      );
}

class _FlagPainter extends CustomPainter {
  static const _green = Color(0xFF01411C);
  static const _white = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = _green)
      ..drawRect(Rect.fromLTWH(0, 0, w / 4, h), Paint()..color = _white);
    // Crescent: a white disc with a green disc cut out of it.
    final centre = Offset(w * 0.625, h * 0.5);
    canvas
      ..drawCircle(centre, h * 0.3, Paint()..color = _white)
      ..drawCircle(centre + Offset(h * 0.09, -h * 0.07), h * 0.26, Paint()..color = _green);
    // Five-pointed star.
    final star = Path();
    final sc = centre + Offset(h * 0.15, -h * 0.12);
    final r = h * 0.1;
    for (var i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5 + 0.6;
      final rad = i.isEven ? r : r * 0.4;
      final p = sc + Offset(rad * math.cos(angle), rad * math.sin(angle));
      if (i == 0) {
        star.moveTo(p.dx, p.dy);
      } else {
        star.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(star..close(), Paint()..color = _white);
  }

  @override
  bool shouldRepaint(_FlagPainter oldDelegate) => false;
}
