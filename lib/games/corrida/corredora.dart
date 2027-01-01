import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// Um vestido da loja: cor do tecido, sombra, laço e preço.
class Vestido {
  final Color cor, sombra, laco;
  final int preco;
  const Vestido(this.cor, this.sombra, this.laco, this.preco);
}

const vestidoRosa = Vestido(Color(0xFFFF6FAE), Color(0xFFD94B8C), Color(0xFFFFC93C), 0);
const vestidos = [
  vestidoRosa,
  Vestido(Color(0xFF55B4F2), Color(0xFF2F86C6), Color(0xFFFF7EB6), 60),
  Vestido(Color(0xFF9B7BEA), Color(0xFF6F4FC6), Color(0xFF7CE0C3), 120),
  Vestido(Color(0xFF4CC98A), Color(0xFF2B9A63), Color(0xFFFF8A5B), 200),
  Vestido(Color(0xFFFFC53D), Color(0xFFD99400), Color(0xFFE5484D), 300),
];

/// A Julia correndo, vista de costas. [pe] é o chão entre os pés e [alt] a altura dela.
void corredora(Canvas c, Offset pe, double alt, Vestido v,
    {double passo = 0, double pulo = 0, double inclina = 0, int frutas = 0, ui.Image? fruta}) {
  const pele = Color(0xFFF7C9A3), cabelo = Color(0xFF7A4B2C), cabeloSombra = Color(0xFF5E3820), palha = Color(0xFFD9A05B);
  Paint cor(Color x) => Paint()..color = x;
  Paint traco(Color x, double w) => cor(x)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = w;

  c.drawOval(Rect.fromCenter(center: pe, width: alt * .5, height: alt * .12), cor(const Color(0x33000000)));
  c.save();
  c.translate(pe.dx, pe.dy - pulo);
  c.rotate(inclina);
  c.scale(alt); // daqui para baixo, 1 é a altura dela
  final balanco = sin(passo);

  // pernas: uma sobe enquanto a outra pisa
  for (final lado in const [-1.0, 1.0]) {
    final sobe = max(0.0, balanco * lado) * .11, x = lado * .075;
    c.drawLine(Offset(x, -.3), Offset(x, -.07 - sobe), traco(pele, .065));
    c.drawOval(Rect.fromCenter(center: Offset(x, -.035 - sobe), width: .11, height: .075), cor(const Color(0xFF5B49C9)));
  }
  // braço que balança
  c.drawLine(const Offset(-.13, -.47), Offset(-.21, -.33 - balanco * .05), traco(pele, .055));
  // vestido
  final saia = Path()
    ..moveTo(-.11, -.55)
    ..lineTo(.11, -.55)
    ..quadraticBezierTo(.15, -.4, .22, -.25)
    ..quadraticBezierTo(0, -.19, -.22, -.25)
    ..quadraticBezierTo(-.15, -.4, -.11, -.55)
    ..close();
  c.drawPath(saia, cor(v.cor));
  c.drawPath(
      Path()
        ..moveTo(-.21, -.26)
        ..quadraticBezierTo(0, -.2, .21, -.26),
      traco(v.sombra, .03));
  for (final o in const [Offset(-.1, -.31), Offset(.02, -.29), Offset(.12, -.32), Offset(-.03, -.38)]) {
    c.drawCircle(o, .016, cor(const Color(0xCCFFFFFF)));
  }
  // cesta no outro braço, mais cheia quando tem mais frutas
  c.drawLine(const Offset(.12, -.47), const Offset(.25, -.37), traco(pele, .055));
  c.drawArc(const Rect.fromLTWH(.17, -.47, .24, .26), pi, pi, false, traco(palha, .025));
  final quantas = frutas <= 0 ? 0 : min(6, 1 + frutas ~/ 4);
  if (fruta != null) {
    for (var i = 0; i < quantas; i++) {
      final o = Offset(.225 + (i % 3) * .065 + (i > 2 ? .01 : 0), -.35 - (i ~/ 3) * .055);
      c.drawImageRect(fruta, const Rect.fromLTWH(0, 0, 128, 128), Rect.fromCenter(center: o, width: .1, height: .1), Paint()..filterQuality = FilterQuality.medium);
    }
  }
  c.drawPath(
      Path()
        ..moveTo(.16, -.33)
        ..lineTo(.42, -.33)
        ..lineTo(.38, -.18)
        ..lineTo(.2, -.18)
        ..close(),
      cor(palha));
  c.drawLine(const Offset(.16, -.33), const Offset(.42, -.33), traco(const Color(0xFFB97F3D), .03));
  c.drawLine(const Offset(.2, -.255), const Offset(.38, -.255), traco(const Color(0xFFB97F3D), .014));
  // cabelo comprido, que acompanha o passo
  final b = balanco * .025;
  c.drawPath(
      Path()
        ..moveTo(-.19, -.76)
        ..cubicTo(-.2, -1.03, .2, -1.03, .19, -.76)
        ..cubicTo(.2, -.64, .19 + b, -.56, .15 + b, -.47)
        ..quadraticBezierTo(b, -.42, -.15 + b, -.47)
        ..cubicTo(-.19 + b, -.56, -.2, -.64, -.19, -.76)
        ..close(),
      cor(cabelo));
  for (final x in const [-.07, .07]) {
    c.drawLine(Offset(x, -.7), Offset(x + b, -.52), traco(cabeloSombra, .014));
  }
  // laço
  for (final lado in const [-1.0, 1.0]) {
    c.drawPath(
        Path()
          ..moveTo(0, -.83)
          ..lineTo(lado * .13, -.9)
          ..quadraticBezierTo(lado * .15, -.83, lado * .13, -.76)
          ..close(),
        cor(v.laco));
  }
  c.drawCircle(const Offset(0, -.83), .032, cor(Color.lerp(v.laco, const Color(0xFF000000), .18)!));
  c.restore();
}
