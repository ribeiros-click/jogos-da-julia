import 'dart:math';

import 'package:flutter/rendering.dart';

import '../games/atelie/boneca.dart';
import '../games/atelie/pecas.dart' show Look;
import '../games/bicho/desenho.dart';
import '../games/bicho/regras.dart' show Bichinhos, Especie;
import '../games/junta/bichos.dart' show desenharBicho;
import 'itens.dart';

const _b = Color(0xFFFFFFFF), _rosa = Color(0xFFFF9CC8), _rosaE = Color(0xFFD95A95), _lil = Color(0xFFB3A8FB);
const _lilE = Color(0xFF8B7CF6), _mad = Color(0xFFD9A066), _madE = Color(0xFFB9774A), _ouro = Color(0xFFFFC93C);
const _azul = Color(0xFF8FD3F5), _verde = Color(0xFF6FC276), _verdeE = Color(0xFF4AA957), _tinta = Color(0xFF4A2C5A);

Paint _p(Color c) => Paint()..color = c;
Paint _l(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Desenha um item no espaço (0, 0) até o tamanho dele.
void pintarItem(Canvas c, Item i) {
  void r(double x, double y, double w, double h, Color cor, [double raio = 0]) =>
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(raio)), _p(cor));
  void o(double x, double y, double rx, Color cor, [double? ry]) =>
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: (ry ?? rx) * 2), _p(cor));
  void f(List<double> v, Color cor) {
    final p = Path()..moveTo(v[0], v[1]);
    for (var k = 2; k < v.length; k += 2) {
      p.lineTo(v[k], v[k + 1]);
    }
    c.drawPath(p..close(), _p(cor));
  }

  void lin(List<double> v, Color cor, double w) {
    final p = Path()..moveTo(v[0], v[1]);
    for (var k = 2; k < v.length; k += 2) {
      p.lineTo(v[k], v[k + 1]);
    }
    c.drawPath(p, _l(cor, w));
  }

  void cor(double x, double y, double s, Color q) => c.drawPath(
      Path()
        ..moveTo(x, y + s)
        ..cubicTo(x - s * 1.9, y - s * .2, x - s * .8, y - s * 1.4, x, y - s * .4)
        ..cubicTo(x + s * .8, y - s * 1.4, x + s * 1.9, y - s * .2, x, y + s),
      _p(q));
  void est(double x, double y, double s, Color q) => f([
        for (var k = 0; k < 10; k++) ...[
          x + cos(k * pi / 5 - pi / 2) * (k.isEven ? s : s * .48),
          y + sin(k * pi / 5 - pi / 2) * (k.isEven ? s : s * .48),
        ],
      ], q);
  void olhos(double x, double y, double d) {
    for (final s in [-1, 1]) {
      o(x + d * s, y, 2.4, _tinta, 3);
      o(x + d * s + .8, y - 1, .8, _b);
    }
  }

  switch (i) {
    case Item.cama:
      r(0, 0, 11, 70, _madE, 5);
      r(112, 22, 10, 48, _madE, 5);
      r(8, 42, 108, 18, _mad, 3);
      r(10, 26, 104, 20, _b, 8);
      r(14, 16, 32, 18, const Color(0xFFFFF1C9), 8);
      r(46, 24, 68, 30, _rosa, 8);
      r(46, 24, 68, 8, _rosaE, 4);
      for (final x in [60.0, 80.0, 100.0]) {
        cor(x, 43, 4, _b);
      }
    case Item.banquinho:
      lin([10, 12, 5, 36], _madE, 5);
      lin([30, 12, 35, 36], _madE, 5);
      lin([9, 26, 31, 26], _madE, 3);
      r(1, 3, 38, 12, _lilE, 6);
      r(1, 3, 38, 6, _lil, 5);
    case Item.puff:
      o(29, 24, 28, _lilE, 18);
      o(29, 18, 25, _lil, 14);
      o(29, 14, 4, _lilE, 2.5);
    case Item.mesa:
      r(6, 30, 7, 44, _madE);
      r(56, 30, 38, 42, _mad, 3);
      r(60, 36, 30, 14, _b, 3);
      r(60, 54, 30, 14, _b, 3);
      o(75, 43, 2, _rosaE);
      o(75, 61, 2, _rosaE);
      r(0, 24, 100, 9, _madE, 4);
      r(10, 18, 26, 6, _rosa, 1);
      r(13, 12, 22, 6, _azul, 1);
      r(56, 8, 14, 16, _ouro, 2);
      lin([59, 8, 57, 0], _rosaE, 2.5);
      lin([64, 8, 64, 1], _lilE, 2.5);
      lin([67, 8, 71, 1], _verdeE, 2.5);
    case Item.estante:
      r(0, 0, 70, 122, _madE, 5);
      const livros = [_rosa, _lilE, _ouro, _verde, _azul, _rosaE];
      for (var k = 0; k < 3; k++) {
        final y = 6.0 + k * 38;
        r(5, y, 60, 33, const Color(0xFFF3D9B6));
        for (var n = 0; n < (k == 1 ? 3 : 6); n++) {
          final h = 22.0 + (n * 7 + k * 5) % 9;
          r(8 + n * 8.5, y + 33 - h, 7, h, livros[(n + k * 2) % 6], 1);
        }
      }
      o(52, 66, 8, _lil);
      o(52, 57, 5, _lil);
      r(8, 119, 10, 3, _tinta);
      r(52, 119, 10, 3, _tinta);
    case Item.sofa:
      r(8, 4, 96, 40, _verdeE, 14);
      r(0, 20, 22, 38, _verde, 10);
      r(90, 20, 22, 38, _verde, 10);
      r(20, 32, 36, 22, _verde, 7);
      r(56, 32, 36, 22, _verde, 7);
      r(14, 50, 84, 9, _verdeE, 3);
      r(14, 58, 6, 6, _madE);
      r(92, 58, 6, 6, _madE);
      c.save();
      c.translate(38, 30);
      c.rotate(-.2);
      r(-11, -11, 22, 22, _ouro, 5);
      c.restore();
    case Item.guardaRoupa:
      r(0, 0, 82, 132, _lil, 7);
      r(6, 8, 33, 92, _b, 4);
      r(43, 8, 33, 92, _b, 4);
      cor(22, 32, 7, _rosa);
      cor(60, 32, 7, _rosa);
      o(35, 60, 2.6, _ouro);
      o(47, 60, 2.6, _ouro);
      r(6, 105, 70, 21, _b, 4);
      o(41, 115, 3, _ouro);
      r(6, 131, 10, 7, _lilE);
      r(66, 131, 10, 7, _lilE);
    case Item.penteadeira:
      o(40, 32, 30, _rosaE, 32);
      o(40, 32, 25, const Color(0xFFDDF3FF), 27);
      lin([28, 38, 44, 18], _b, 4);
      lin([36, 44, 50, 26], _b, 3);
      r(0, 68, 80, 10, _rosaE, 4);
      r(5, 78, 70, 16, _rosa, 2);
      o(22, 86, 2.4, _ouro);
      o(58, 86, 2.4, _ouro);
      lin([10, 94, 7, 116], _rosaE, 5);
      lin([70, 94, 73, 116], _rosaE, 5);
      r(8, 56, 9, 12, _lilE, 3);
      r(10, 51, 5, 5, _ouro, 1);
      r(62, 60, 12, 8, _azul, 2);
    case Item.barraca:
      lin([52, 12, 44, 1], _madE, 4);
      lin([52, 12, 60, 1], _madE, 4);
      f([52, 8, 104, 120, 0, 120], const Color(0xFFFFF1C9));
      f([52, 8, 62, 30, 28, 120, 0, 120], const Color(0xFFFFE08A));
      f([52, 34, 76, 120, 28, 120], _tinta.withValues(alpha: .55));
      f([52, 34, 40, 78, 26, 120, 40, 120], _rosa);
      f([52, 34, 64, 78, 78, 120, 64, 120], _rosa);
      for (final (x, y, q) in [(18.0, 98.0, _rosaE), (90.0, 100.0, _lilE), (80.0, 78.0, _rosaE), (26.0, 76.0, _lilE)]) {
        est(x, y, 5, q);
      }
    case Item.casinha:
      f([42, 0, 84, 36, 0, 36], _rosaE);
      r(6, 36, 72, 68, const Color(0xFFFFF1C9));
      r(6, 68, 72, 4, _madE);
      r(40, 36, 4, 68, _madE);
      r(12, 44, 22, 18, _azul, 2);
      lin([23, 44, 23, 62], _b, 2);
      r(50, 54, 22, 10, _rosa, 3);
      r(50, 48, 5, 18, _madE);
      r(14, 82, 20, 4, _madE);
      r(17, 86, 3, 18, _madE);
      r(28, 86, 3, 18, _madE);
      r(52, 76, 18, 28, _lilE, 8);
      o(66, 91, 1.6, _ouro);
      cor(42, 21, 6, _b);
    case Item.camaPrincesa:
      r(4, 14, 7, 136, _ouro, 3);
      r(125, 14, 7, 136, _ouro, 3);
      r(0, 104, 136, 34, _lil, 6);
      r(10, 88, 116, 22, _b, 9);
      r(16, 76, 38, 20, const Color(0xFFFFF1C9), 9);
      r(54, 86, 74, 36, _rosa, 9);
      r(54, 86, 74, 9, _rosaE, 5);
      for (final x in [70.0, 91.0, 112.0]) {
        est(x, 108, 5, _b);
      }
      c.drawPath(Path()..moveTo(2, 22)..quadraticBezierTo(38, 66, 6, 112)..lineTo(2, 112)..close(), _p(_rosa.withValues(alpha: .85)));
      c.drawPath(Path()..moveTo(134, 22)..quadraticBezierTo(98, 66, 130, 112)..lineTo(134, 112)..close(), _p(_rosa.withValues(alpha: .85)));
      final dossel = Path()..moveTo(0, 26)..quadraticBezierTo(68, -18, 136, 26);
      for (var k = 5; k >= 0; k--) {
        dossel.quadraticBezierTo(136 / 6 * (k + .5), 42, 136 / 6 * k, 26);
      }
      c.drawPath(dossel..close(), _p(_rosaE));
      est(68, 9, 9, _ouro);
    case Item.janela:
      r(6, 8, 74, 80, _b, 7);
      r(12, 14, 62, 66, _azul);
      o(60, 30, 9, const Color(0xFFFFE27A));
      o(30, 34, 10, _b, 5);
      o(38, 31, 8, _b, 5);
      c.save();
      c.clipRect(const Rect.fromLTWH(12, 14, 62, 66));
      o(24, 86, 28, _verde, 22);
      o(62, 88, 28, _verdeE, 20);
      c.restore();
      r(41, 14, 4, 66, _b);
      r(12, 45, 62, 4, _b);
      c.drawPath(Path()..moveTo(2, 5)..quadraticBezierTo(24, 44, 6, 86)..lineTo(0, 86)..close(), _p(_lil));
      c.drawPath(Path()..moveTo(84, 5)..quadraticBezierTo(62, 44, 80, 86)..lineTo(86, 86)..close(), _p(_lil));
      r(0, 0, 86, 7, _lilE, 3);
    case Item.quadro:
      r(0, 0, 52, 46, _ouro, 5);
      r(5, 5, 42, 36, const Color(0xFFD6F0FF), 2);
      f([15, 20, 16, 9, 24, 15], const Color(0xFFFF9F43));
      f([37, 20, 36, 9, 28, 15], const Color(0xFFFF9F43));
      o(26, 25, 13, const Color(0xFFFF9F43), 11);
      olhos(26, 23, 5);
      o(26, 28, 1.8, _rosaE);
      lin([22, 31, 26, 33, 30, 31], _tinta, 1.4);
    case Item.bandeirinhas:
      c.drawPath(Path()..moveTo(0, 3)..quadraticBezierTo(75, 32, 150, 3), _l(_tinta.withValues(alpha: .5), 1.8));
      const q = [_rosa, _ouro, _azul, _verde, _lilE, _rosaE, _ouro];
      for (var k = 0; k < 7; k++) {
        final t = (k + .5) / 7, x = 150 * t, y = 3 + 58 * t * (1 - t);
        f([x - 8, y, x + 8, y, x, y + 20], q[k]);
      }
    case Item.relogio:
      o(22, 22, 22, _rosaE);
      o(22, 22, 17, _b);
      for (var k = 0; k < 12; k++) {
        o(22 + cos(k * pi / 6) * 13.5, 22 + sin(k * pi / 6) * 13.5, k % 3 == 0 ? 1.6 : .9, _tinta);
      }
      lin([22, 22, 22, 12], _tinta, 2.4);
      lin([22, 22, 29, 26], _tinta, 2.4);
      o(22, 22, 2.2, _rosaE);
    case Item.luzinhas:
      c.drawPath(Path()..moveTo(0, 4)..quadraticBezierTo(40, 34, 80, 8)..quadraticBezierTo(120, 34, 160, 4), _l(_verdeE, 2));
      const q = [_ouro, _rosa, _azul, _ouro, _lil, _rosa, _azul, _ouro];
      for (var k = 0; k < 8; k++) {
        final m = (k % 4 + .5) / 4, x = (k ~/ 4) * 80 + 80 * m, y = 5 + 58 * m * (1 - m);
        o(x, y + 7, 9, q[k].withValues(alpha: .3));
        o(x, y + 7, 4.5, q[k], 6);
      }
    case Item.prateleira:
      r(0, 38, 88, 7, _madE, 3);
      f([12, 45, 18, 45, 12, 48], _madE);
      for (final (x, h, q) in [(8.0, 26.0, _rosa), (17.0, 30.0, _lilE), (26.0, 23.0, _ouro)]) {
        r(x, 38 - h, 8, h, q, 1);
      }
      r(46, 26, 12, 12, _b, 2);
      o(52, 19, 6, _verde, 9);
      o(75, 31, 7, const Color(0xFFC98B5E));
      o(75, 20, 6, const Color(0xFFC98B5E));
      o(70, 15, 2.6, const Color(0xFFC98B5E));
      o(80, 15, 2.6, const Color(0xFFC98B5E));
    case Item.espelho:
      o(25, 39, 25, _ouro, 39);
      o(25, 39, 20, const Color(0xFFDDF3FF), 34);
      lin([16, 46, 32, 22], _b, 4);
      lin([22, 54, 36, 34], _b, 3);
      cor(25, 5, 5, _rosaE);
    case Item.luaEstrelas:
      c.drawPath(
          Path.combine(PathOperation.difference, Path()..addOval(const Rect.fromLTWH(0, 4, 52, 52)),
              Path()..addOval(const Rect.fromLTWH(17, -2, 46, 46))),
          _p(_ouro));
      est(46, 22, 8, _ouro);
      est(66, 10, 7, _rosa);
      est(66, 46, 9, _lil);
    case Item.planta:
      for (final (a, q) in [(-.75, _verdeE), (.75, _verdeE), (-.35, _verde), (.35, _verde), (0.0, _verdeE)]) {
        c.save();
        c.translate(22, 42);
        c.rotate(a);
        o(0, -20, 7, q, 21);
        c.restore();
      }
      f([6, 40, 38, 40, 34, 66, 10, 66], const Color(0xFFE8875B));
      r(4, 38, 36, 7, const Color(0xFFC96A40), 3);
    case Item.bola:
      final cir = Path()..addOval(const Rect.fromLTWH(0, 0, 30, 30));
      c.save();
      c.clipPath(cir);
      const q = [_rosaE, _b, _azul, _b, _ouro, _b];
      for (var k = 0; k < 6; k++) {
        f([15, 13, 15 + cos(k * pi / 3) * 40, 13 + sin(k * pi / 3) * 40, 15 + cos((k + 1) * pi / 3) * 40, 13 + sin((k + 1) * pi / 3) * 40], q[k]);
      }
      c.restore();
      c.drawPath(cir, _l(_tinta.withValues(alpha: .25), 1));
    case Item.urso:
      const pelo = Color(0xFFC98B5E), claro = Color(0xFFF0D3B0);
      o(10, 48, 9, pelo, 8);
      o(38, 48, 9, pelo, 8);
      o(24, 42, 16, pelo, 14);
      o(24, 43, 9, claro, 9);
      o(7, 36, 6, pelo, 8);
      o(41, 36, 6, pelo, 8);
      for (final x in [11.0, 37.0]) {
        o(x, 7, 6.5, pelo);
        o(x, 7, 3.4, claro);
      }
      o(24, 18, 17, pelo, 15.5);
      o(24, 23, 7.5, claro, 6);
      olhos(24, 15, 7);
      o(24, 20, 2.6, _tinta, 2);
      f([24, 33, 15, 28, 15, 38], _rosaE);
      f([24, 33, 33, 28, 33, 38], _rosaE);
    case Item.tapete:
      o(75, 24, 75, _lil, 24);
      o(75, 24, 62, _b, 19);
      o(75, 24, 50, const Color(0xFFE6E0FF), 15);
      o(75, 24, 26, _lil, 8);
    case Item.abajur:
      r(18, 32, 6, 46, _madE);
      o(21, 79, 15, _madE, 5);
      o(21, 40, 20, const Color(0x44FFE27A), 9);
      f([11, 0, 31, 0, 42, 36, 0, 36], _ouro);
      f([11, 0, 17, 0, 12, 36, 0, 36], const Color(0xFFFFE08A));
    case Item.tapeteCoracao:
      final p = Path()
        ..moveTo(65, 57)
        ..cubicTo(-28, 30, 10, -14, 65, 14)
        ..cubicTo(120, -14, 158, 30, 65, 57)
        ..close();
      c.drawPath(p, _p(_rosa));
      c.save();
      c.translate(65, 29);
      c.scale(.74);
      c.translate(-65, -29);
      c.drawPath(p, _l(_b, 3.5));
      c.restore();
    case Item.globo:
      lin([21, 40, 21, 50], _madE, 4);
      o(21, 52, 13, _madE, 4);
      c.drawArc(const Rect.fromLTWH(1, 0, 40, 42), -.9, pi * 1.25, false, _l(_ouro, 3));
      o(20, 20, 17, const Color(0xFF58B7EE));
      c.save();
      c.clipPath(Path()..addOval(const Rect.fromLTWH(3, 3, 34, 34)));
      o(13, 14, 8, _verde, 6);
      o(16, 27, 5, _verde, 7);
      o(32, 21, 6, _verde, 9);
      c.restore();
    case Item.aquario:
      r(4, 48, 58, 26, _mad, 3);
      r(8, 74, 7, 4, _madE);
      r(51, 74, 7, 4, _madE);
      r(2, 4, 62, 44, const Color(0xFFCDEFFF), 6);
      r(4, 11, 58, 35, const Color(0xFF7CC9F2), 4);
      r(4, 41, 58, 5, const Color(0xFFFFE08A), 2);
      lin([14, 41, 11, 32, 15, 24], _verdeE, 3);
      lin([54, 41, 57, 33, 53, 27], _verdeE, 3);
      o(29, 23, 7, const Color(0xFFFF9F43), 4.5);
      f([35, 23, 42, 18, 42, 28], const Color(0xFFFF9F43));
      o(26, 22, 1.2, _tinta);
      o(42, 34, 5, _rosa, 3.4);
      f([38, 34, 33, 30, 33, 38], _rosa);
      o(44, 33, 1, _tinta);
      for (final (x, y) in [(20.0, 18.0), (22.0, 13.0), (48.0, 25.0)]) {
        o(x, y, 1.6, _b);
      }
    case Item.coelho:
      const pelo = Color(0xFFFFFFFF), som = Color(0xFFE4D8EC);
      o(35, 46, 5, som);
      o(21, 42, 14, som, 12);
      o(20, 41, 13, pelo, 12);
      for (final (x, a) in [(14.0, -.15), (27.0, .15)]) {
        c.save();
        c.translate(x, 11);
        c.rotate(a);
        o(0, 0, 4.8, som, 11);
        o(0, 0, 2.4, _rosa, 8);
        c.restore();
      }
      o(20.5, 25, 13, som, 11.5);
      o(20.5, 25, 12, pelo, 10.8);
      olhos(20.5, 23, 5);
      o(20.5, 27.5, 1.8, _rosaE, 1.4);
      lin([17.5, 30, 20.5, 31.5, 23.5, 30], _tinta, 1.2);
      o(13, 51, 6, pelo, 3);
      o(27, 51, 6, pelo, 3);
      lin([8, 52.6, 33, 52.6], som, 1.4);
    case Item.gato:
      const pelo = Color(0xFFFF9F43), esc = Color(0xFFDB7D24), claro = Color(0xFFFFE3C2);
      c.drawPath(Path()..moveTo(36, 50)..cubicTo(54, 52, 52, 30, 45, 28), _l(esc, 6));
      o(24, 43, 15, pelo, 13);
      o(24, 46, 8, claro, 9);
      f([8, 16, 9, 0, 21, 8], pelo);
      f([40, 16, 39, 0, 27, 8], pelo);
      f([11, 11, 11.5, 4, 17, 8], _rosa);
      f([37, 11, 36.5, 4, 31, 8], _rosa);
      o(24, 20, 18, pelo, 15);
      for (final x in [18.0, 24.0, 30.0]) {
        lin([x, 6.5, x, 11], esc, 2.2);
      }
      olhos(24, 19, 7);
      o(24, 24, 2, _rosaE, 1.5);
      lin([19.5, 27, 24, 29, 28.5, 27], _tinta, 1.4);
      lin([5, 21, 12, 22], esc, 1.2);
      lin([5, 27, 12, 26], esc, 1.2);
      lin([43, 21, 36, 22], esc, 1.2);
      lin([43, 27, 36, 26], esc, 1.2);
      o(17, 54, 6, claro, 2.8);
      o(31, 54, 6, claro, 2.8);
    case Item.cachorro:
      const pelo = Color(0xFFF1DDBF), esc = Color(0xFFA8713F);
      c.drawPath(Path()..moveTo(40, 46)..quadraticBezierTo(54, 42, 51, 30), _l(esc, 6));
      o(27, 45, 15, pelo, 13);
      o(37, 42, 6, esc, 7);
      o(27, 21, 17, pelo, 15.5);
      o(35, 16, 7, esc, 8);
      o(9, 21, 6, esc, 13);
      o(45, 21, 6, esc, 13);
      olhos(27, 18, 7.5);
      o(27, 27, 8, _b, 6);
      o(27, 23.5, 3.4, _tinta, 2.5);
      o(27, 32, 3, _rosaE, 3.6);
      lin([21.5, 29, 27, 30, 32.5, 29], _tinta, 1.5);
      r(16, 36, 22, 5, _rosaE, 2.5);
      o(27, 42, 3, _ouro);
      o(19, 55.5, 6.5, pelo, 2.8);
      o(35, 55.5, 6.5, pelo, 2.8);
      lin([13, 57.6, 41, 57.6], esc.withValues(alpha: .35), 1);
    case Item.baleia:
      c.save();
      c.translate(37, 41);
      c.scale(28);
      desenharBicho(c, 10);
      c.restore();
    case Item.filhote:
      final b = Bichinhos.ler();
      c.save();
      c.translate(32, 84);
      c.scale(25);
      desenharFilhote(c, b.atual ?? Especie.panda, usando: b.usando.values);
      c.restore();
    case Item.papelRosa || Item.papelListras || Item.papelFlores || Item.papelCeu:
      _papel(c, i, Offset.zero & i.tam);
    case Item.pisoMadeira || Item.pisoXadrez || Item.pisoCarpete:
      _piso(c, i, Offset.zero & i.tam);
  }
}

void _papel(Canvas c, Item i, Rect r) {
  c.save();
  c.clipRect(r);
  c.drawRect(r, _p(switch (i) {
    Item.papelListras => const Color(0xFFEDE8FF),
    Item.papelFlores => const Color(0xFFFFF6DC),
    Item.papelCeu => const Color(0xFF5B62B5),
    _ => const Color(0xFFFFD3E6),
  }));
  switch (i) {
    case Item.papelListras:
      for (var x = r.left; x < r.right; x += 30) {
        c.drawRect(Rect.fromLTWH(x, r.top, 15, r.height), _p(const Color(0xFFD9D0FF)));
      }
    case Item.papelFlores:
      var n = 0;
      for (var y = r.top + 15; y < r.bottom + 10; y += 30, n++) {
        for (var x = r.left + (n.isOdd ? 30 : 15); x < r.right + 10; x += 30) {
          for (var k = 0; k < 5; k++) {
            c.drawCircle(Offset(x + cos(k * 1.2566) * 4, y + sin(k * 1.2566) * 4), 3, _p(n.isOdd ? _lil : _rosa));
          }
          c.drawCircle(Offset(x, y), 2.4, _p(_ouro));
        }
      }
    case Item.papelCeu:
      var n = 0;
      for (var y = r.top + 14; y < r.bottom; y += 26, n++) {
        for (var x = r.left + (n * 19) % 34 + 6; x < r.right; x += 34) {
          c.drawCircle(Offset(x, y), n.isOdd ? 2.4 : 1.5, _p(const Color(0xFFFFF1A8)));
        }
      }
    default:
      var n = 0;
      for (var y = r.top + 12; y < r.bottom; y += 24, n++) {
        for (var x = r.left + (n.isOdd ? 24 : 12); x < r.right; x += 24) {
          c.drawCircle(Offset(x, y), 2, _p(const Color(0xFFFFE6F1)));
        }
      }
  }
  c.restore();
}

void _piso(Canvas c, Item i, Rect r) {
  c.save();
  c.clipRect(r);
  switch (i) {
    case Item.pisoXadrez:
      c.drawRect(r, _p(const Color(0xFFFFFFFF)));
      var n = 0;
      for (var y = r.top; y < r.bottom; y += 20, n++) {
        for (var x = r.left + (n.isOdd ? 30 : 0); x < r.right; x += 60) {
          c.drawRect(Rect.fromLTWH(x, y, 30, 20), _p(const Color(0xFFC9EBDD)));
        }
      }
    case Item.pisoCarpete:
      c.drawRect(r, _p(const Color(0xFFCDBEF5)));
      var n = 0;
      for (var y = r.top + 6; y < r.bottom; y += 10, n++) {
        for (var x = r.left + (n.isOdd ? 14 : 5); x < r.right; x += 18) {
          c.drawLine(Offset(x, y), Offset(x + 4, y + 2), _l(const Color(0xFFBBA9EC), 2));
        }
      }
    default:
      c.drawRect(r, _p(const Color(0xFFE0B184)));
      var n = 0;
      for (var y = r.top; y < r.bottom; y += 20, n++) {
        c.drawLine(Offset(r.left, y), Offset(r.right, y), _l(const Color(0xFFCB9665), 1.5));
        for (var x = r.left + (n.isOdd ? 30 : 75); x < r.right; x += 90) {
          c.drawLine(Offset(x, y), Offset(x, y + 20), _l(const Color(0xFFCB9665), 1.5));
        }
      }
  }
  c.restore();
}

class ItemPainter extends CustomPainter {
  final Item item;
  const ItemPainter(this.item);
  @override
  void paint(Canvas c, Size s) {
    final k = min(s.width / item.tam.width, s.height / item.tam.height);
    c.translate((s.width - item.tam.width * k) / 2, (s.height - item.tam.height * k) / 2);
    c.scale(k);
    pintarItem(c, item);
  }

  @override
  bool shouldRepaint(ItemPainter o) => o.item != item;
}

/// O quarto inteiro, no espaço de [quartoL] por [quartoA].
class QuartoPainter extends CustomPainter {
  final Quarto q;
  final Look look;
  final Item? escolhido;
  final bool elaEscolhida;
  const QuartoPainter(this.q, this.look, {this.escolhido, this.elaEscolhida = false});

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / quartoL, s.height / quartoA);
    c.clipRect(const Rect.fromLTWH(0, 0, quartoL, quartoA));
    _papel(c, q.papel, const Rect.fromLTWH(0, 0, quartoL, chao));
    _piso(c, q.piso, const Rect.fromLTWH(0, chao, quartoL, quartoA - chao));
    c.drawRect(const Rect.fromLTWH(0, chao - 5, quartoL, 9), _p(_b));
    c.drawRect(const Rect.fromLTWH(0, chao + 4, quartoL, 2), _p(_tinta.withValues(alpha: .12)));
    for (final i in q.ordem) {
      final a = q.area(i), posto = i == null ? q.ela : q.postos[i]!;
      if (i == escolhido && (i != null || elaEscolhida)) {
        final m = RRect.fromRectAndRadius(a.inflate(4), const Radius.circular(12));
        c.drawRRect(m, _p(_b.withValues(alpha: .45)));
        c.drawRRect(m, _l(_lilE, 2.5));
      }
      if (i != null && i.lugar == Lugar.chao) {
        c.drawOval(Rect.fromCenter(center: Offset(a.center.dx, a.bottom - 1), width: a.width * .95, height: 9), _p(_tinta.withValues(alpha: .14)));
      }
      c.save();
      c.translate(posto.virado ? a.right : a.left, a.top);
      if (posto.virado) c.scale(-1, 1);
      if (i == null) {
        final k = a.height / 262; // da cabeça ao pé, sem contar chapéu alto
        c.translate(a.width / 2, a.height - 219 * k);
        c.scale(k);
        pintarBoneca(c, look);
      } else {
        pintarItem(c, i);
      }
      c.restore();
    }
  }

  @override
  bool shouldRepaint(QuartoPainter o) => true;
}
