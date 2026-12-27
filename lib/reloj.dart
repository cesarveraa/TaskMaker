import 'dart:math';

import 'package:flutter/material.dart';

/// El despertador rojo del logo, con un visto en lugar de agujas.
class Reloj extends StatelessWidget {
  const Reloj(this.lado, {super.key});

  final double lado;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(lado), painter: const _Reloj()),
  );
}

class _Reloj extends CustomPainter {
  const _Reloj();

  static const _metal = Color(0xFF37474F);

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 100);
    final relleno = Paint()..color = _metal;
    final trazo = Paint()
      ..color = _metal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    for (final lado in [-1.0, 1.0]) {
      c.save();
      c.translate(50, 54);
      c.rotate(lado * pi / 4.4);
      c.drawArc(Rect.fromCenter(center: const Offset(0, -38), width: 34, height: 30), pi, pi, true, relleno);
      c.restore();
      c.drawLine(Offset(50 + lado * 22, 82), Offset(50 + lado * 29, 92), trazo);
    }
    c.drawRect(const Rect.fromLTWH(46, 9, 8, 9), relleno);
    c.drawCircle(const Offset(50, 54), 38, Paint()..color = const Color(0xFFC62828));
    c.drawCircle(const Offset(50, 54), 29.5, Paint()..color = const Color(0xFFF1F1F1));
    c.drawPath(
      Path()
        ..moveTo(37, 55)
        ..lineTo(47, 65)
        ..lineTo(64, 41),
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Reloj _) => false;
}
