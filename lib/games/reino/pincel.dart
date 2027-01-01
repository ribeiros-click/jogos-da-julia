import 'dart:math';

import 'package:flutter/painting.dart';

final _caminhos = <String, Path>{};
final _numeros = RegExp(r'[a-zA-Z]|-?(?:\d+\.?\d*|\.\d+)');

/// Lê um desenho escrito como no SVG: M, L, H, V, Q, C e Z (minúsculas andam a partir do último ponto).
Path caminho(String d) => _caminhos.putIfAbsent(d, () {
      final t = [for (final m in _numeros.allMatches(d)) m[0]!], p = Path();
      var i = 0, op = 'M', x = 0.0, y = 0.0;
      double n() => double.parse(t[i++]);
      while (i < t.length) {
        if (RegExp('[a-zA-Z]').hasMatch(t[i])) op = t[i++];
        final rel = op == op.toLowerCase(), ox = rel ? x : 0.0, oy = rel ? y : 0.0;
        switch (op.toUpperCase()) {
          case 'M':
            p.moveTo(x = ox + n(), y = oy + n());
            op = rel ? 'l' : 'L';
          case 'L':
            p.lineTo(x = ox + n(), y = oy + n());
          case 'H':
            p.lineTo(x = ox + n(), y);
          case 'V':
            p.lineTo(x, y = oy + n());
          case 'Q':
            p.quadraticBezierTo(ox + n(), oy + n(), x = ox + n(), y = oy + n());
          case 'C':
            p.cubicTo(ox + n(), oy + n(), ox + n(), oy + n(), x = ox + n(), y = oy + n());
          default:
            p.close();
        }
      }
      return p;
    });

/// Uma cor [a] partes a caminho da outra.
int mistura(int de, int para, double a) => Color.lerp(Color(0xFF000000 | de), Color(0xFF000000 | para), a)!.toARGB32() & 0xFFFFFF;
int claro(int cor, [double a = .25]) => mistura(cor, 0xFFFFFF, a);
int fundo(int cor, [double a = .25]) => mistura(cor, 0x2A1746, a);

/// Pincel com atalhos curtos para formas redondas, coloridas e com luz.
class Lapis {
  final Canvas c;
  const Lapis(this.c);

  static Paint tinta(int cor, [double a = 1]) => Paint()..color = Color(0xFF000000 | cor).withValues(alpha: a);
  void bola(double x, double y, double r, int cor, [double a = 1]) => c.drawCircle(Offset(x, y), r, tinta(cor, a));
  void oval(double x, double y, double rx, double ry, int cor, {double a = 1, double gira = 0}) {
    if (gira == 0) return c.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), tinta(cor, a));
    em(x, y, () => oval(0, 0, rx, ry, cor, a: a), gira: gira);
  }

  void caixa(double x, double y, double l, double h, int cor, [double r = 0, double a = 1]) =>
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, l, h), Radius.circular(r)), tinta(cor, a));
  void forma(Path p, int cor, [double a = 1]) => c.drawPath(p, tinta(cor, a));
  void cheio(String d, int cor, {double a = 1, int? borda, double l = 0}) {
    forma(caminho(d), cor, a);
    if (borda != null) risco(d, borda, l);
  }

  void risco(String d, int cor, double l, [double a = 1]) => tracos(caminho(d), cor, l, a);
  void tracos(Path p, int cor, double l, [double a = 1]) => c.drawPath(
      p,
      tinta(cor, a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = l
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round);

  /// Pinta de uma cor em cima até outra embaixo.
  void luz(Path p, int cima, int baixo, [double a = 1]) {
    final b = p.getBounds();
    c.drawPath(
        p,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF000000 | cima).withValues(alpha: a), Color(0xFF000000 | baixo).withValues(alpha: a)])
              .createShader(b));
  }

  /// Bola com volume: a luz vem de cima, à esquerda.
  void esfera(double x, double y, double rx, double ry, int cor, [double sombra = .28]) {
    final r = Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2);
    c.drawOval(
        r,
        Paint()
          ..shader = RadialGradient(center: const Alignment(-.35, -.5), radius: 1.05, colors: [Color(0xFF000000 | claro(cor, .32)), Color(0xFF000000 | cor), Color(0xFF000000 | fundo(cor, sombra))], stops: const [0, .5, 1])
              .createShader(r));
  }

  /// Clarão redondo que some nas bordas.
  void brilho(double x, double y, double r, int cor, [double a = .5]) {
    final q = Rect.fromCircle(center: Offset(x, y), radius: r), k = Color(0xFF000000 | cor);
    c.drawRect(q, Paint()..shader = RadialGradient(colors: [k.withValues(alpha: a), k.withValues(alpha: a * .35), k.withValues(alpha: 0)], stops: const [0, .45, 1]).createShader(q));
  }

  /// Desenha em outro lugar, girado (em graus) e no tamanho pedido.
  void em(double x, double y, void Function() desenho, {double gira = 0, double sx = 1, double? sy}) {
    c
      ..save()
      ..translate(x, y)
      ..rotate(gira * pi / 180)
      ..scale(sx, sy ?? sx.abs());
    desenho();
    c.restore();
  }
}
