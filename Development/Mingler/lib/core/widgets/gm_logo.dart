import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';

/// The GoMingle wordmark: "G", the open-seat mark as the O, "Mingle".
class GmLogo extends StatelessWidget {
  const GmLogo({this.height = 36, super.key});

  final double height;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: GmText.family,
      fontWeight: FontWeight.w600,
      fontSize: height * 0.62,
      height: 1,
      letterSpacing: -0.3,
      color: context.gm.contentPrimary,
    );
    return Semantics(
      label: 'GoMingle',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('G', style: style),
          SizedBox(width: height * 0.04),
          GmMark(size: height * 0.86),
          SizedBox(width: height * 0.04),
          Text('Mingle', style: style),
        ],
      ),
    );
  }
}

/// The mark: a round table with guests around it and one open seat.
class GmMark extends StatelessWidget {
  const GmMark({this.size = 36, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _MarkPainter(context.gm));
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.c);

  final GmColors c;

  static const _seats = [
    (32.0, 7.0, true),
    (53.7, 19.5, false),
    (53.7, 44.5, true),
    (32.0, 57.0, false),
    (10.3, 44.5, true),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64;
    final table = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 * s
      ..color = c.brand;
    canvas.drawArc(Rect.fromCircle(center: Offset(32 * s, 32 * s), radius: 14 * s), -math.pi / 2, 2 * math.pi, false, table);
    for (final (x, y, warm) in _seats) {
      canvas.drawCircle(Offset(x * s, y * s), 4.6 * s, Paint()..color = warm ? c.gold : c.accentSoft);
    }
    canvas.drawCircle(
      Offset(10.3 * s, 19.5 * s),
      3.8 * s,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * s
        ..color = c.gold,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => oldDelegate.c != c;
}
