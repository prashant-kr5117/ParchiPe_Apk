import 'package:flutter/material.dart';
import '../theme.dart';

/// Placeholder ParchiPe logo: a torn parchi slip with a tick, plus wordmark.
class ParchiMark extends StatelessWidget {
  final double size;
  const ParchiMark({super.key, this.size = 40});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _MarkPainter());
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final bg = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(w * .24));
    c.drawRRect(bg, Paint()..color = Brand.ink);
    // slip with zig-zag bottom
    final p = Path()
      ..moveTo(w * .28, h * .18)
      ..lineTo(w * .72, h * .18)
      ..lineTo(w * .72, h * .78);
    const teeth = 4;
    for (var i = 0; i < teeth; i++) {
      final x1 = w * .72 - (w * .44) * (i + .5) / teeth;
      final x2 = w * .72 - (w * .44) * (i + 1) / teeth;
      p.lineTo(x1, h * .72);
      p.lineTo(x2, h * .78);
    }
    p.close();
    c.drawPath(p, Paint()..color = Colors.white);
    final line = Paint()
      ..color = Brand.ink.withValues(alpha: .25)
      ..strokeWidth = h * .035
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(w * .36, h * .30), Offset(w * .64, h * .30), line);
    c.drawLine(Offset(w * .36, h * .40), Offset(w * .56, h * .40), line);
    // marigold tick
    final tick = Paint()
      ..color = Brand.marigold
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * .075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    c.drawPath(
        Path()
          ..moveTo(w * .38, h * .54)
          ..lineTo(w * .47, h * .63)
          ..lineTo(w * .64, h * .45),
        tick);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ParchiLogo extends StatelessWidget {
  final double size;
  final bool light;
  const ParchiLogo({super.key, this.size = 32, this.light = false});
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      ParchiMark(size: size),
      SizedBox(width: size * .3),
      Text.rich(TextSpan(children: [
        TextSpan(
            text: 'Parchi',
            style: TextStyle(color: light ? Colors.white : Brand.ink)),
        const TextSpan(text: 'Pe', style: TextStyle(color: Brand.marigold)),
      ]),
          style: TextStyle(
              fontSize: size * .7,
              fontWeight: FontWeight.w800,
              letterSpacing: -.5)),
    ]);
  }
}
