import 'dart:math';

import 'package:material_ui/material_ui.dart';

const _tinta = Color(0xFF4A2C5A);

/// Cor clara de cada bicho, usada também nos efeitos.
const coresBicho = [
  Color(0xFFF2585B), Color(0xFFFFD84F), Color(0xFFF0B06A), Color(0xFFFFF6F2), Color(0xFFA9A3BE), Color(0xFFC98D5B), //
  Color(0xFFFF8E3C), Color(0xFFFCFCFF), Color(0xFFFFC445), Color(0xFF9DB4CE), Color(0xFF4FA3E3),
];
const _bordas = [
  Color(0xFFB5323C), Color(0xFFDDA41C), Color(0xFFC07F3B), Color(0xFFE0BFC9), Color(0xFF7D769A), Color(0xFF93602F), //
  Color(0xFFCF6217), Color(0xFFB9B9CC), Color(0xFFD48F16), Color(0xFF6C87A6), Color(0xFF2B73B3),
];

/// Desenha o bicho [t] com raio 1 em volta do zero. Com [sombra], só a
/// silhueta, para os que ainda não foram descobertos.
void desenharBicho(Canvas c, int t, {bool sombra = false}) {
  final cor = sombra ? const Color(0xFFD9C8E4) : coresBicho[t], borda = sombra ? const Color(0xFFC4AFD3) : _bordas[t];
  Paint p(Color x) => Paint()..color = sombra ? cor : x;
  Paint l(Color x, double w) => Paint()
    ..color = sombra ? cor : x
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  void bola(double x, double y, double r, Color k) => c.drawCircle(Offset(x, y), r, p(k));
  void oval(double x, double y, double w, double h, Color k, [double a = 0]) {
    c.save();
    c.translate(x, y);
    c.rotate(a);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: w * 2, height: h * 2), p(k));
    c.restore();
  }

  void dosLados(void Function(double s) f) {
    f(-1);
    f(1);
  }

  void ponta(double s, Color fora, Color dentro, {double alto = 1.06, double abre = .84}) {
    Path tri(double e) => Path()
      ..moveTo(s * (.2 + e), -.8 + e * .4)
      ..quadraticBezierTo(s * (.5 + e * .3), -alto + e, s * (abre - e * .3), -alto + .02 + e * 1.4)
      ..quadraticBezierTo(s * (.98 - e), -.7 + e * .4, s * (.86 - e), -.36)
      ..close();
    c.drawPath(tri(0), p(fora));
    c.drawPath(tri(.12), p(dentro));
  }

  // atrás do corpo: orelhas, juba e nadadeiras
  switch (t) {
    case 0:
      dosLados((s) {
        c.drawPath(Path()..moveTo(s * .3, -.8)..quadraticBezierTo(s * .4, -1.12, s * .66, -1.1), l(_tinta, .09));
        bola(s * .68, -1.08, .1, _tinta);
      });
    case 1:
      for (final a in [-.35, 0.0, .35]) {
        oval(a * .55, -1.02, .1, .2, _bordas[1], a);
      }
    case 2:
      dosLados((s) {
        bola(s * .68, -.76, .3, borda);
        bola(s * .68, -.76, .18, const Color(0xFFFFB9B0));
      });
    case 3:
      dosLados((s) {
        oval(s * .42, -.98, .2, .42, borda, s * .22);
        oval(s * .42, -.98, .11, .31, const Color(0xFFFFAFC6), s * .22);
      });
    case 4:
      dosLados((s) => ponta(s, borda, const Color(0xFFFFB9C8)));
    case 6:
      dosLados((s) => ponta(s, borda, const Color(0xFF5A3A33), alto: 1.14));
    case 7:
      dosLados((s) => bola(s * .7, -.74, .32, const Color(0xFF3B3448)));
    case 8:
      for (var i = 0; i < 14; i++) {
        final o = Offset.fromDirection(i * pi / 7, .88);
        bola(o.dx, o.dy, .24, const Color(0xFFC46A22));
      }
    case 9:
      dosLados((s) {
        oval(s * .92, -.18, .34, .5, borda);
        oval(s * .92, -.16, .22, .36, const Color(0xFFF3B9C6));
      });
    case 10:
      c.drawPath(
          Path()
            ..moveTo(0, -.86)
            ..cubicTo(-.06, -1.3, -.5, -1.3, -.52, -1.08)
            ..cubicTo(-.4, -1.0, -.16, -1.06, 0, -.86)
            ..cubicTo(.06, -1.3, .5, -1.3, .52, -1.08)
            ..cubicTo(.4, -1.0, .16, -1.06, 0, -.86),
          p(const Color(0xFF9BE0FF)));
      dosLados((s) => oval(s * .96, .36, .2, .34, borda, -s * .7));
  }

  final corpo = t == 8 ? .86 : 1.0;
  bola(0, 0, corpo, borda);
  bola(0, 0, corpo - .06, cor);
  if (sombra) {
    final tp = TextPainter(
        text: const TextSpan(text: '?', style: TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w700, fontSize: 1.2, color: Colors.white)),
        textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    tp.dispose();
    return;
  }
  c.save();
  c.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: corpo - .06)));

  // manchas do rosto
  switch (t) {
    case 0:
      c.drawRect(const Rect.fromLTRB(-1, -1, 1, -.42), p(_tinta));
      c.drawLine(const Offset(0, -.42), const Offset(0, 1), l(_tinta, .07));
      for (final (x, y, r) in const [(-.62, -.1, .15), (.62, -.1, .15), (-.52, .56, .17), (.52, .56, .17)]) {
        bola(x, y, r, _tinta);
      }
    case 2:
      oval(0, .5, .74, .56, const Color(0xFFFFF1DC));
      oval(0, -.86, .16, .5, const Color(0xFFFFF1DC));
    case 4:
      for (final x in [-.24, 0.0, .24]) {
        c.drawLine(Offset(x, -.95), Offset(x * .8, -.58), l(_bordas[4], .1));
      }
      dosLados((s) {
        c.drawLine(Offset(s * .98, .02), Offset(s * .74, .08), l(_bordas[4], .09));
        c.drawLine(Offset(s * .96, .3), Offset(s * .74, .28), l(_bordas[4], .09));
      });
      oval(0, .46, .42, .3, const Color(0xFFEFECF8));
    case 5:
      oval(.42, -.18, .36, .42, const Color(0xFFA86C3B));
      oval(0, .46, .5, .4, const Color(0xFFFFEBD2));
    case 6:
      dosLados((s) => oval(s * .62, .52, .56, .5, const Color(0xFFFFF6EA), s * .5));
    case 7:
      dosLados((s) => oval(s * .4, -.04, .24, .32, const Color(0xFF3B3448), s * .5));
    case 8:
      oval(0, .4, .42, .32, const Color(0xFFFFE9B8));
    case 10:
      oval(0, .98, .96, .52, const Color(0xFFE4F5FF));
      for (final x in [-.5, -.25, 0.0, .25, .5]) {
        c.drawLine(Offset(x, .64 + x.abs() * .16), Offset(x * 1.05, 1), l(const Color(0xFFB5DDF5), .05));
      }
  }
  // luz de cima
  c.drawArc(Rect.fromCircle(center: Offset.zero, radius: corpo - .2), pi * 1.12, pi * .26, false, l(Colors.white.withValues(alpha: .55), .1));
  c.restore();

  // olhos
  final (ex, ey, er) = switch (t) {
    0 => (.32, .04, .16),
    1 => (.4, -.12, .13),
    7 => (.38, -.04, .13),
    8 => (.32, -.08, .12),
    9 => (.42, -.18, .12),
    10 => (.56, .02, .12),
    _ => (.42, -.06, .14),
  };
  dosLados((s) {
    if (t == 0 || t == 7) bola(s * ex, ey, er + .05, Colors.white);
    bola(s * ex, ey, er, const Color(0xFF33213F));
    bola(s * ex - .045, ey - .05, er * .38, Colors.white);
    // bochechas
    if (t != 0) oval(s * (ex + .2), ey + .3, .13, .08, const Color(0xFFFF8FA8).withValues(alpha: .65));
  });

  // focinho e boca
  void sorriso(double y, [double w = .16]) => c.drawPath(
      Path()
        ..moveTo(-w, y)
        ..quadraticBezierTo(-w / 2, y + .14, 0, y)
        ..quadraticBezierTo(w / 2, y + .14, w, y),
      l(_tinta, .06));
  switch (t) {
    case 0:
      c.drawArc(const Rect.fromLTWH(-.16, .2, .32, .22), .2, pi - .4, false, l(_tinta, .06));
    case 1:
      c.drawPath(Path()..moveTo(-.2, .1)..quadraticBezierTo(0, -.06, .2, .1)..quadraticBezierTo(0, .4, -.2, .1), p(const Color(0xFFFF8A2B)));
      c.drawLine(const Offset(-.18, .1), const Offset(.18, .1), l(const Color(0xFFC75E0E), .04));
    case 2:
      oval(0, .2, .09, .07, const Color(0xFFE8788A));
      sorriso(.32, .13);
      c.drawRRect(RRect.fromLTRBR(-.07, .37, .07, .5, const Radius.circular(.03)), p(Colors.white));
    case 3:
      oval(0, .18, .09, .07, const Color(0xFFFF8FA8));
      sorriso(.3, .14);
    case 4:
      oval(0, .22, .09, .07, const Color(0xFFF27C93));
      sorriso(.34);
      dosLados((s) {
        c.drawLine(Offset(s * .4, .36), Offset(s * .76, .3), l(const Color(0xFF7D769A), .035));
        c.drawLine(Offset(s * .4, .46), Offset(s * .74, .5), l(const Color(0xFF7D769A), .035));
      });
    case 5:
      dosLados((s) => oval(s * .9, -.14, .2, .5, const Color(0xFF7B4B22), -s * .22));
      c.drawPath(Path()..moveTo(-.11, .42)..lineTo(-.11, .56)..arcToPoint(const Offset(.11, .56), radius: const Radius.circular(.11), clockwise: false)..lineTo(.11, .42), p(const Color(0xFFFF7E93)));
      oval(0, .22, .17, .12, _tinta);
      sorriso(.38, .2);
    case 6:
      oval(0, .34, .14, .1, _tinta);
      sorriso(.48, .15);
    case 7:
      oval(0, .26, .13, .09, _tinta);
      sorriso(.4, .15);
    case 8:
      c.drawPath(Path()..moveTo(-.14, .18)..lineTo(.14, .18)..quadraticBezierTo(.08, .34, 0, .34)..quadraticBezierTo(-.08, .34, -.14, .18), p(const Color(0xFF8A4A1C)));
      sorriso(.42, .17);
    case 9:
      final tromba = Path()..moveTo(0, .06)..quadraticBezierTo(-.04, .5, .06, .66)..quadraticBezierTo(.2, .8, .36, .62);
      dosLados((s) => c.drawPath(Path()..moveTo(s * .24, .34)..quadraticBezierTo(s * .3, .58, s * .42, .56), l(Colors.white, .11)));
      c.drawPath(tromba, l(_bordas[9], .4));
      c.drawPath(tromba, l(coresBicho[9], .3));
      for (final y in [.22, .36, .5]) {
        c.drawLine(Offset(-.1, y), Offset(.08, y + .01), l(_bordas[9], .035));
      }
    case 10:
      c.drawArc(const Rect.fromLTWH(-.42, .02, .84, .42), .25, pi - .5, false, l(const Color(0xFF1E4F80), .06));
  }
}

/// Um bicho parado, para o placar, a coleção e os resultados.
class FiguraBicho extends StatelessWidget {
  final int tipo;
  final double tamanho;
  final bool sombra;
  const FiguraBicho(this.tipo, {super.key, required this.tamanho, this.sombra = false});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(tamanho), painter: _FiguraPainter(tipo, sombra));
}

class _FiguraPainter extends CustomPainter {
  final int tipo;
  final bool sombra;
  _FiguraPainter(this.tipo, this.sombra);
  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width / 2, s.height * .56);
    c.scale(s.width / 2.5);
    desenharBicho(c, tipo, sombra: sombra);
  }

  @override
  bool shouldRepaint(_FiguraPainter o) => o.tipo != tipo || o.sombra != sombra;
}
