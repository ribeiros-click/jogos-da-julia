import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// A noite: lua, pinheiros, barraca, a Luna e a fogueira. [fogo] vai de 0 a 1.
class CenaNoite extends CustomPainter {
  final double fogo, brilho;
  final int tempo;
  final List<String> bichos;
  CenaNoite({required this.fogo, required this.brilho, required this.tempo, required this.bichos});

  static final _escritos = <String, TextPainter>{};
  static const _lugares = [
    (268.0, 214.0), (306.0, 252.0), (56.0, 262.0), (232.0, 262.0), (330.0, 206.0), //
    (24.0, 226.0), (128.0, 270.0), (272.0, 276.0), (180.0, 282.0), (336.0, 284.0),
  ];

  Paint _p(int c) => Paint()..color = Color(c);

  Path _t(double x, double y, List<(double, double)> l) {
    final p = Path()..moveTo(x + l.first.$1, y + l.first.$2);
    for (final (a, b) in l.skip(1)) {
      p.lineTo(x + a, y + b);
    }
    return p..close();
  }

  @override
  void paint(Canvas c, Size s) {
    // o desenho tem 360 x 310 e aparece inteiro; o que sobrar vira céu ou mato
    final k = min(s.width / 360, s.height / 310), lado = (s.width / k - 360) / 2 + 2, alto = s.height / k - 310;
    c.clipRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(24)));
    c.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF23235C), Color(0xFF4A3F8C)])
              .createShader(Offset.zero & s));
    c.translate((s.width - 360 * k) / 2, s.height - 310 * k);
    c.scale(k);
    final sorte = Random(3);
    for (var i = 0; i < 44; i++) {
      c.drawCircle(Offset(-lado + sorte.nextDouble() * (360 + 2 * lado), -alto + 6 + sorte.nextDouble() * (alto + 100)), 1.2 + sorte.nextInt(2) * .8, _p(0xFFFFF8D6));
    }
    c.save();
    c.translate(0, -min(alto * .5, 90.0));
    c.drawPath(
        Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: const Offset(290, 42), radius: 26)),
            Path()..addOval(Rect.fromCircle(center: const Offset(279, 36), radius: 23))),
        _p(0xFFFFF3C4));
    c.restore();
    c.drawPath(Path()..moveTo(-lado, 110)..lineTo(0, 110)..quadraticBezierTo(80, 50, 170, 96)..quadraticBezierTo(280, 40, 360, 80)..lineTo(360 + lado, 80)..lineTo(360 + lado, 200)..lineTo(-lado, 200)..close(), _p(0xFF3A3D7D));
    for (final (x, y, z) in const [(24.0, 122.0, 1.0), (74.0, 112.0, .8), (300.0, 104.0, .9), (346.0, 124.0, 1.1), (250.0, 104.0, .62), (122.0, 104.0, .55)]) {
      c.save();
      c.translate(x, y);
      c.scale(z);
      c.drawRect(const Rect.fromLTWH(-5, 0, 10, 14), _p(0xFF4B3040));
      c.drawPath(_t(0, 0, [(0, -86), (24, -44), (11, -44), (32, -20), (14, -20), (38, 2), (-38, 2), (-14, -20), (-32, -20), (-11, -44), (-24, -44)]), _p(0xFF27506B));
      c.drawPath(_t(0, 0, [(0, -86), (24, -44), (11, -44), (32, -20), (14, -20), (38, 2), (6, 2)]), _p(0xFF1F4260));
      c.restore();
    }
    c.drawPath(Path()..moveTo(-lado, 124)..lineTo(0, 124)..quadraticBezierTo(180, 88, 360, 124)..lineTo(360 + lado, 124)..lineTo(360 + lado, 320)..lineTo(-lado, 320)..close(), _p(0xFF356B57));
    if (tempo == 1) {
      c.drawPath(Path()..moveTo(0, 124)..quadraticBezierTo(180, 88, 360, 124)..quadraticBezierTo(180, 100, 0, 132)..close(), _p(0xCCEAF6FF));
    }
    final luz = .55 + fogo * .6;
    c.drawOval(Rect.fromCenter(center: const Offset(180, 232), width: 320 * luz, height: 132 * luz), _p(0x33FFB13D));
    c.drawOval(Rect.fromCenter(center: const Offset(180, 236), width: 208 * luz, height: 84 * luz), _p(0x40FFD66B));
    // barraca
    c.drawPath(_t(0, 0, [(44, 198), (100, 112), (156, 198)]), _p(0xFFFF9F6B));
    c.drawPath(_t(0, 0, [(100, 112), (156, 198), (122, 198)]), _p(0xFFD9592B));
    c.drawPath(_t(0, 0, [(100, 138), (118, 198), (82, 198)]), _p(0xFF5A2F3F));
    _fogueira(c);
    _luna(c, 94, 216);
    for (final (i, b) in bichos.indexed) {
      final (x, y) = _lugares[i % _lugares.length];
      final t = _escritos[b] ??= TextPainter(text: TextSpan(text: b, style: const TextStyle(fontSize: 32)), textDirection: TextDirection.ltr)..layout();
      t.paint(c, Offset(x - t.width / 2, y - t.height / 2));
    }
    if (tempo == 2) {
      final p = _p(0x99CDE6FF)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 70; i++) {
        final x = -lado + sorte.nextDouble() * (370 + 2 * lado), y = -alto + sorte.nextDouble() * (alto + 300);
        c.drawLine(Offset(x, y), Offset(x - 4, y + 13), p);
      }
    }
  }

  void _fogueira(Canvas c) {
    c.save();
    c.translate(180, 250);
    final p = _p(0xFF6B4030)
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(-32, 12), const Offset(32, -6), p);
    c.drawLine(const Offset(-32, -6), const Offset(32, 12), p..color = const Color(0xFF8A5A3C));
    c.translate(0, 5);
    final z = .35 + fogo * .85;
    c.scale(z * (1 + brilho * .04), z * (1 + brilho * .1));
    c.drawPath(
        Path()
          ..moveTo(0, -84)
          ..quadraticBezierTo(36, -46, 26, -20)
          ..cubicTo(18, 0, 0, 0, 0, 0)
          ..cubicTo(-20, 0, -27, -20, -27, -20)
          ..cubicTo(-34, -44, -16, -58, -16, -58)
          ..cubicTo(-14, -46, -8, -44, -8, -44)
          ..cubicTo(-12, -66, 0, -84, 0, -84)
          ..close(),
        _p(0xFFFF7A2F));
    c.drawPath(
        Path()
          ..moveTo(1, -50)
          ..quadraticBezierTo(20, -28, 14, -14)
          ..cubicTo(8, -4, 0, -4, 0, -4)
          ..cubicTo(-11, -4, -14, -16, -14, -16)
          ..cubicTo(-16, -28, -8, -36, -8, -36)
          ..cubicTo(-5, -30, -2, -30, -2, -30)
          ..cubicTo(-4, -40, 1, -50, 1, -50)
          ..close(),
        _p(0xFFFFD66B));
    c.restore();
  }

  void _luna(Canvas c, double x, double y) {
    c.save();
    c.translate(x, y);
    const cabelo = 0xFF6B3F2E, pele = 0xFFF7CFAE, tinta = 0xFF4A2C5A;
    c.drawPath(Path()..moveTo(-24, -16)..cubicTo(-26, -46, 26, -46, 24, -16)..cubicTo(28, 6, 24, 18, 20, 22)..lineTo(-20, 22)..cubicTo(-24, 18, -28, 6, -24, -16)..close(), _p(cabelo));
    c.drawPath(Path()..moveTo(-20, 52)..quadraticBezierTo(-24, 16, 0, 16)..quadraticBezierTo(24, 16, 20, 52)..close(), _p(0xFFD9478A));
    final braco = _p(pele)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    c.drawPath(Path()..moveTo(-14, 28)..quadraticBezierTo(-4, 40, 12, 34)..moveTo(14, 28)..quadraticBezierTo(10, 38, 2, 38), braco);
    c.drawRRect(RRect.fromLTRBR(-6, 28, 6, 41, const Radius.circular(3)), _p(0xFFFFFFFF));
    c.drawCircle(const Offset(0, -8), 19, _p(pele));
    c.drawPath(Path()..moveTo(-20, -8)..cubicTo(-20, -34, 20, -34, 20, -8)..cubicTo(10, -12, 4, -20, 0, -22)..cubicTo(-6, -16, -12, -12, -20, -8)..close(), _p(cabelo));
    for (final l in const [-1.0, 1.0]) {
      c.drawCircle(Offset(l * 7, -5), 2.4, _p(tinta));
      c.drawCircle(Offset(l * 12, 1), 3.2, _p(0xFFFF9FB8));
    }
    c.drawPath(Path()..moveTo(-5, 2)..quadraticBezierTo(0, 7, 5, 2), _p(0xFFB4574A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round);
    c.restore();
  }

  @override
  bool shouldRepaint(CenaNoite o) => o.fogo != fogo || o.brilho != brilho || o.tempo != tempo || o.bichos.length != bichos.length;
}
