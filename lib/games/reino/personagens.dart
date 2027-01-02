import 'dart:math';

import 'package:flutter/painting.dart';

import 'cenario.dart';
import 'chefe.dart';
import 'pincel.dart';
import 'regras.dart';

const _tinta = 0x3A2547;

/// Olhos grandes e brilhantes. [olha] leva a pupila para um lado; [fecha] é uma piscada.
void _olhos(Lapis p, double x, double y, double abre, double r, {double olha = 0, bool fecha = false, bool bravo = false, int iris = _tinta}) {
  for (final v in const [-1, 1]) {
    final ox = x + v * abre;
    if (fecha) {
      p.tracos(Path()..moveTo(ox - r, y)..quadraticBezierTo(ox, y + r * .9, ox + r, y), _tinta, r * .5);
      continue;
    }
    p
      ..oval(ox, y, r, r * 1.22, 0xFFFFFF)
      ..oval(ox + olha * r * .35, y + r * .12, r * .7, r * .92, iris)
      ..bola(ox + olha * r * .35 - r * .2, y - r * .3, r * .28, 0xFFFFFF)
      ..bola(ox + olha * r * .35 + r * .24, y + r * .42, r * .14, 0xFFFFFF, .8);
    if (bravo) p.tracos(Path()..moveTo(ox - v * r * 1.1, y - r * .8)..lineTo(ox + v * r * 1.1, y - r * 1.55), _tinta, r * .5);
  }
}

void _sorriso(Lapis p, double x, double y, double l, {bool aberto = false}) {
  if (!aberto) return p.tracos(Path()..moveTo(x - l, y)..quadraticBezierTo(x, y + l * .9, x + l, y), _tinta, l * .28);
  p
    ..forma(Path()..moveTo(x - l, y)..quadraticBezierTo(x, y + l * 2.1, x + l, y)..quadraticBezierTo(x, y + l * .3, x - l, y)..close(), 0xA12F4B)
    ..oval(x, y + l * .78, l * .42, l * .22, 0xFF8FA0);
}

void _bochechas(Lapis p, double x, double y, double abre, double r) => p
  ..oval(x - abre, y, r, r * .65, 0xFF7E9C, a: .5)
  ..oval(x + abre, y, r, r * .65, 0xFF7E9C, a: .5);

void coracao(Lapis p, double x, double y, double s, int cor, [double a = 1]) =>
    p.em(x, y, sx: s, () => p.forma(Path()..moveTo(0, 8)..cubicTo(-14, -2, -8, -12, 0, -5)..cubicTo(8, -12, 14, -2, 0, 8)..close(), cor, a));

void estrela(Lapis p, double x, double y, double r, int cor, {double gira = 0, double a = 1}) {
  final f = Path();
  for (var k = 0; k < 10; k++) {
    final q = -pi / 2 + k * pi / 5 + gira, d = k.isEven ? r : r * .52;
    k == 0 ? f.moveTo(x + d * cos(q), y + d * sin(q)) : f.lineTo(x + d * cos(q), y + d * sin(q));
  }
  f.close();
  p
    ..forma(f, cor, a)
    ..tracos(f, cor, r * .25, a);
}

// ----- coisas de pegar -----

void vagalume(Lapis p, double x, double y, double t) => p.em(x, y + sin(t * 3 + x) * 3, () {
      final pulsa = .5 + .5 * sin(t * 4 + x * .1), bate = sin(t * 26 + x) * .35 + .65;
      p
        ..brilho(0, 1, 19 + pulsa * 4, 0xFFE45C, .55)
        ..em(-3, -4, sx: 1, sy: bate, gira: -24, () => p.oval(-2, -5, 3.6, 6.4, 0xFFFFFF, a: .8))
        ..em(3, -4, sx: 1, sy: bate, gira: 24, () => p.oval(2, -5, 3.6, 6.4, 0xFFFFFF, a: .8))
        ..esfera(0, 2, 6, 7, 0xFFCB2E, .12)
        ..oval(0, -2.6, 4.6, 3.6, 0x6A4A2C)
        ..bola(-1.7, -2.8, .9, 0xFFFFFF)
        ..bola(1.7, -2.8, .9, 0xFFFFFF);
    });

void lanterna(Lapis p, double x, double y, double s, {bool acesa = true, double t = 0}) => p.em(x, y, sx: s, gira: acesa ? sin(t * 2) * 5 : 0, () {
      if (acesa) p.brilho(0, 2, 44 + sin(t * 4) * 3, 0xFFB43A, .6);
      final corpo = Path()..addRRect(RRect.fromLTRBR(-14, -14, 14, 16, const Radius.circular(12)));
      p
        ..tracos(Path()..addArc(const Rect.fromLTWH(-7, -30, 14, 14), pi, pi), acesa ? 0xB5533C : 0xA79CC0, 3)
        ..luz(corpo, acesa ? 0xFFF3B0 : 0xF1EDF7, acesa ? 0xFF8F3D : 0xCFC6DF)
        ..risco('M-6 -14Q-9 1 -6 16M6 -14Q9 1 6 16', acesa ? 0xF2703A : 0xB9AECF, 1.8, .7)
        ..caixa(-11, -19, 22, 7, acesa ? 0xD8453E : 0xA79CC0, 3)
        ..caixa(-9, 14, 18, 6, acesa ? 0xD8453E : 0xA79CC0, 3);
      if (acesa) p.oval(-7, -5, 2.6, 6, 0xFFFFFF, a: .75);
    });

void florMola(Lapis p, double x, double y, double aperto, double t) => p.em(x, y, sx: 1 + aperto * .22, sy: 1 - aperto * .42, () {
      p
        ..risco('M0 0V-13', 0x2F8F4A, 8)
        ..cheio('M-3 -2Q-24 -4 -27 -15Q-8 -17 -3 -6Z', 0x4DB65A)
        ..cheio('M3 -2Q24 -4 27 -15Q8 -17 3 -6Z', 0x3FA24E);
      for (var k = 0; k < 7; k++) {
        final a = k * 2 * pi / 7 + sin(t * 1.5) * .05;
        p.esfera(18 * cos(a), -20 + 6 * sin(a), 11, 6, k.isEven ? 0xFF6FA8 : 0xFF8DBB, .12);
      }
      p
        ..esfera(0, -21, 15, 6.5, 0xFFC93C, .15)
        ..tracos(Path()..moveTo(-5, -32)..lineTo(0, -37 - sin(t * 5) * 2)..lineTo(5, -32), 0xFFFFFF, 3, .9);
    });

void bandeirinha(Lapis p, double x, double y, double sobe, double t) => p.em(x, y, () {
      p
        ..oval(0, 0, 15, 4, _tinta, a: .15)
        ..luz(Path()..addRRect(RRect.fromLTRBR(-3, -84, 3, 0, const Radius.circular(3))), 0xFFFFFF, 0xC9B9DC)
        ..esfera(0, -87, 5.5, 5.5, 0xFFC93C);
      final alto = -36 - 42 * sobe, o = sin(t * 4) * 3, cor = sobe > 0 ? 0xFF5D9E : 0xB3A6C9;
      p
        ..luz(Path()..moveTo(3, alto)..cubicTo(15, alto - 6 + o, 27, alto + 6 - o, 40, alto + o)..lineTo(38, alto + 24 + o)..cubicTo(26, alto + 30 - o, 15, alto + 18 + o, 3, alto + 24)..close(), claro(cor, .2), cor)
        ..em(20, alto + 13, sx: .9, () => coracao(p, 0, 0, .8, 0xFFFFFF));
    });

/// A lanterna grande do fim: apagada e cinza até a Julia chegar.
void mastro(Lapis p, double x, double y, double acende, double t) => p.em(x, y, () {
      if (acende > 0) p.brilho(0, -104, 70 + 150 * acende, 0xFFC24A, .7 * acende);
      p
        ..oval(0, 0, 26, 5, _tinta, a: .18)
        ..luz(Path()..addRRect(RRect.fromLTRBR(-5, -148, 5, 0, const Radius.circular(4))), 0xB98A6A, 0x6F4A44)
        ..luz(Path()..addRRect(RRect.fromLTRBR(-20, -10, 20, 2, const Radius.circular(6))), 0xD7C3EA, 0x9C86BC)
        ..tracos(Path()..moveTo(0, -144)..quadraticBezierTo(4, -160, 20, -156), 0x8A5F50, 6);
      p.em(0, -104, sx: 2.1, () => lanterna(p, 0, 0, 1, acesa: acende > 0, t: t));
      for (var k = 0; k < 8 && acende > 0; k++) {
        final a = t * .8 + k * pi / 4;
        estrela(p, 62 * cos(a) * acende, -104 + 62 * sin(a) * acende, 5, 0xFFE58A, gira: t);
      }
    });

void gatinho(Lapis p, double x, double y, double s, double t) => p.em(x, y, sx: s, () {
      const pelo = 0xFFA95C, escuro = 0xE8813A;
      p
        ..oval(0, 1, 20, 4, _tinta, a: .14)
        ..tracos(Path()..moveTo(15, -8)..cubicTo(34, -6, 30, -28 + sin(t * 3) * 5, 38, -32 + sin(t * 3) * 5), escuro, 7)
        ..esfera(0, -14, 17, 15, pelo)
        ..oval(0, -9, 9, 9, 0xFFF1DF)
        ..cheio('M-19 -42L-18 -62L-5 -50Z', pelo)
        ..cheio('M19 -42L18 -62L5 -50Z', pelo)
        ..cheio('M-16 -47L-15 -57L-8 -50Z', 0xFF9FB2)
        ..cheio('M16 -47L15 -57L8 -50Z', 0xFF9FB2)
        ..esfera(0, -38, 21, 18, pelo, .14)
        ..risco('M0 -55V-49M-6 -54L-5 -49M6 -54L5 -49', escuro, 2.8)
        ..oval(0, -31, 9, 6.5, 0xFFF1DF);
      _olhos(p, 0, -39, 8.5, 5, fecha: t % 3.1 > 2.95, iris: 0x2E7D5B);
      _bochechas(p, 0, -32, 14, 3.6);
      p
        ..cheio('M-2.5 -34H2.5L0 -31Z', 0xE0527A)
        ..risco('M0 -31Q-3 -27 -6 -29M0 -31Q3 -27 6 -29', _tinta, 1.5)
        ..risco('M-14 -33L-25 -35M-14 -30L-25 -29M14 -33L25 -35M14 -30L25 -29', 0xFFFFFF, 1.3, .9)
        ..esfera(-8, -1.5, 6, 4, 0xFFF1DF, .06)
        ..esfera(8, -1.5, 6, 4, 0xFFF1DF, .06);
    });

/// O desenho de cada poder, para a caixa-surpresa e o placar.
void figuraPoder(Lapis p, Poder q, double x, double y, double s, double t) => p.em(x, y, sx: s, () {
      switch (q) {
        case Poder.bolha:
          p
            ..bola(0, 0, 14, 0x8FE0FF, .45)
            ..tracos(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 14)), 0xFFFFFF, 2.4)
            ..oval(-5, -6, 4, 2.4, 0xFFFFFF, gira: -35);
        case Poder.asas:
          _asas(p, .8 + .2 * sin(t * 8), .5);
        case Poder.guarda:
          p.em(0, 12, sx: .5, () => _guardaChuva(p));
        case Poder.estrela:
          p.brilho(0, 0, 24, 0xFFE45C, .6);
          estrela(p, 0, 0, 13, 0xFFCB2E);
          _olhos(p, 0, 0, 3.6, 2);
      }
    });

void _asas(Lapis p, double abre, double s) {
  for (final v in const [-1.0, 1.0]) {
    p.em(0, 0, sx: v * s * abre, sy: s, () => p
      ..luz(caminho('M2 2C14 -34 46 -36 44 -12C43 4 22 8 2 2Z'), 0xFFB3E3, 0xB07BFF)
      ..luz(caminho('M2 2C20 2 34 12 28 24C20 32 6 18 2 2Z'), 0xFFD88A, 0xFF7EB6)
      ..bola(31, -17, 5, 0xFFFFFF, .75)
      ..bola(20, 15, 3.4, 0xFFFFFF, .75));
  }
}

void _guardaChuva(Lapis p) => p
  ..risco('M0 -46V2Q0 9 -7 7', 0x8A5A3B, 4)
  ..luz(caminho('M-44 -40Q-40 -78 0 -80Q40 -78 44 -40Q36 -47 29 -40Q22 -47 15 -40Q7 -47 0 -40Q-7 -47 -15 -40Q-22 -47 -29 -40Q-36 -47 -44 -40Z'), 0xFF8DBB, 0xE0437F)
  ..cheio('M-15 -40Q-14 -72 0 -80Q14 -72 15 -40Q7 -47 0 -40Q-7 -47 -15 -40Z', 0xFFE27A)
  ..bola(0, -82, 3.4, 0xFFC93C);

// ----- pisos que se mexem -----

void pisoVivo(Lapis p, Piso s, Offset d, Fase f, double t, {double? pisado, bool aberta = false, double pulo = 0}) {
  final m = paletaDe(f), x = s.x + d.dx, y = s.y + d.dy, l = s.l;
  switch (s.tipo) {
    case TipoPiso.caixa:
      // a flor fechada dentro da caixa: bate por baixo e ela abre
      final yy = y - 12 * sin(pi * pulo);
      final c = Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, yy, l, l), const Radius.circular(11)));
      p
        ..luz(c, aberta ? 0xE9DFF2 : 0xFFE38A, aberta ? 0xC5B5D8 : 0xFF9E3D)
        ..tracos(c, aberta ? 0xAD9CC4 : 0xD9692B, 2.4)
        ..caixa(x + 5, yy + 4, l - 10, 4, 0xFFFFFF, 2, .55);
      if (!aberta) {
        final k = .9 + .1 * sin(t * 4 + x);
        for (var i = 0; i < 5; i++) {
          p.bola(x + l / 2 + 8 * k * cos(i * 1.2566 - 1.57), yy + 22 + 8 * k * sin(i * 1.2566 - 1.57), 6 * k, 0xFFFFFF);
        }
        p.bola(x + l / 2, yy + 22, 4.5, 0xFF5D9E);
      }
    case TipoPiso.cai:
      final treme = pisado != null && d.dy == 0 ? sin(t * 60) * 1.8 : 0.0;
      p.em(x + l / 2 + treme, y, gira: d.dy > 0 ? min(14, d.dy * .08) : 0, () {
        final gelo = f.gelo, cor = gelo ? 0xBFE9FF : f.mundo == 5 ? 0xFFD9E8 : 0x8BD65A;
        final folha = Path()..moveTo(-l / 2 - 4, 3)..quadraticBezierTo(-l * .3, -4, 0, -1)..quadraticBezierTo(l * .3, -4, l / 2 + 4, 3)..quadraticBezierTo(l * .3, 21, 0, 19)..quadraticBezierTo(-l * .3, 21, -l / 2 - 4, 3)..close();
        p
          ..luz(folha, claro(cor, .35), fundo(cor, .25))
          ..tracos(Path()..moveTo(-l / 2 + 4, 4)..quadraticBezierTo(0, 9, l / 2 - 4, 4), 0xFFFFFF, 2.4, .6);
        for (final q in const [-.28, 0.0, .28]) {
          p.tracos(Path()..moveTo(l * q, 6)..lineTo(l * q + 7, 14), fundo(cor, .2), 1.8, .5);
        }
        // pinguinhos embaixo avisam que ela não é firme
        for (final q in const [-.3, 0.0, .3]) {
          p.bola(l * q, 23 + sin(t * 3 + q * 9) * 1.5, 2, cor, .8);
        }
      });
    default:
      // tapete de nuvem (carona) ou tronco com flores (vai e vem)
      final carona = s.tipo == TipoPiso.carona;
      if (carona) {
        for (var k = 0; k < 4; k++) {
          p.esfera(x + 14 + (l - 28) * k / 3, y + 13 + sin(t * 3 + k) * 1.5, 21, 15, 0xFFFFFF, .14);
        }
        p
          ..luz(Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 2, y - 2, l + 4, 11), const Radius.circular(6))), 0xFFD26B, 0xFF9A4D)
          ..tracos(Path()..moveTo(x + l / 2 - 8, y + 11)..relativeLineTo(8, 6)..relativeLineTo(-8, 6)..moveTo(x + l / 2 + 2, y + 11)..relativeLineTo(8, 6)..relativeLineTo(-8, 6), 0xFF7EB6, 3.4);
      } else {
        final c = Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, l, 20), const Radius.circular(10)));
        p
          ..luz(c, m.terra, fundo(m.terra, .35))
          ..luz(Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 2, y - 2, l + 4, 11), const Radius.circular(6))), m.topoLuz, m.topo)
          ..esfera(x + 11, y + 14, 5, 5, 0xFFC93C)
          ..esfera(x + l - 11, y + 14, 5, 5, 0xFFC93C);
      }
  }
}

// ----- o que machuca -----

void perigo(Lapis p, Perigo q, Fase f, double t) {
  switch (q.tipo) {
    case TipoPerigo.espinhos:
      final n = max(2, (q.tam / 15).round()), passo = q.tam / n;
      final (c1, c2) = switch (f.mundo) { 1 => (0xF3C7FF, 0x9B4DE0), 3 => (0xFFFFFF, 0x77B4EE), _ => (0xFF9AB0, 0xB2325C) };
      for (var k = 0; k < n; k++) {
        final x = q.x + passo * k, h = 19 + (k * 7 % 3) * 3.0;
        p.luz(Path()..moveTo(x, q.y + 2)..quadraticBezierTo(x + passo * .42, q.y - h * .4, x + passo / 2, q.y - h)..quadraticBezierTo(x + passo * .58, q.y - h * .4, x + passo, q.y + 2)..close(), c1, c2);
      }
    case TipoPerigo.roda:
      final a = q.giro(t);
      for (var r = 22.0; r <= q.tam; r += 20) {
        final x = q.x + r * cos(a), y = q.y + r * sin(a);
        p
          ..brilho(x, y, 22, 0xFF7A3D, .6)
          ..esfera(x, y, 9 + sin(t * 18 + r), 9 + sin(t * 18 + r), 0xFFA62E, .5)
          ..bola(x - 1, y - 1, 4.5, 0xFFF3B0);
      }
      p
        ..esfera(q.x, q.y, 9, 9, 0x8B7CC0)
        ..bola(q.x, q.y, 3.4, 0xFFE27A);
    case TipoPerigo.pedra:
      final d = q.quanto(t), y = q.y + q.tam * d, treme = q.avisando(t) ? sin(t * 70) * 2 : 0.0;
      p
        ..oval(q.x, q.y + q.tam, 15 + 14 * d, 4, _tinta, a: .12 + .16 * d)
        ..em(q.x + treme, y, () {
          final c = f.mundo == 3 ? 0xA9D3F5 : f.mundo == 5 ? 0xC9B3E6 : 0xA393BD;
          final r = Path()..addRRect(RRect.fromLTRBR(-28, -52, 28, 0, const Radius.circular(15)));
          p
            ..luz(r, claro(c, .3), fundo(c, .3))
            ..oval(-12, -43, 9, 4, 0xFFFFFF, a: .5, gira: -14);
          final bravo = d > 0 && q._descendo(t) || q.avisando(t);
          _olhos(p, 0, -28, 10, 6, bravo: bravo, fecha: !bravo && d == 0);
          bravo ? p.oval(0, -12, 7, 5, 0x8A2E4A) : p.risco('M-6 -12H6', _tinta, 2.6);
        });
    case TipoPerigo.lancador:
      for (final s in q.sopros(t)) {
        p
          ..brilho(s.dx, s.dy, 20, 0xFF8DBB, .35)
          ..esfera(s.dx, s.dy, 11, 11, 0xC9578B)
          ..oval(s.dx - 3, s.dy - 4, 3.4, 2.2, 0xFFFFFF, a: .75, gira: -30);
      }
      final v = (t / q.periodo + q.fase) % 1, infla = v > .82 ? (v - .82) / .18 : v < .1 ? -v * 4 : 0.0;
      p.em(q.x, q.y, sx: 1 + infla * .14, sy: 1 + infla * .1, () => p
        ..cheio('M10 0Q24 -4 26 -16Q12 -16 8 -4Z', 0x4DB65A)
        ..risco('M6 0Q12 -12 4 -20', 0x3A9A4E, 7)
        ..esfera(4, -24, 19, 17, 0x7C5CD0)
        ..esfera(-13, -20, 9, 11, 0xA98BF0)
        ..oval(-17, -20, 4, 7, 0x3C2470)
        ..em(4, -32, () => _olhos(p, 0, 0, 7, 4.4, olha: -1, bravo: true)));
    case TipoPerigo.peixe:
      final k = q.quanto(t);
      if (k <= 0) return;
      final desce = (q._v2(t)) > .725;
      p.em(q.x, q.y - q.tam * k, gira: desce ? 90 : -90, () => p
        ..cheio('M-12 0L-27 -11Q-22 0 -27 11Z', 0xE0562B)
        ..esfera(0, 0, 18, 12, 0xFF8A4D)
        ..cheio('M-4 -10Q2 -21 9 -10Z', 0xE0562B)
        ..risco('M-4 -8Q0 0 -4 8M3 -9Q7 0 3 9', 0xFFFFFF, 2.4, .7)
        ..oval(11, -4, 4, 4.6, 0xFFFFFF)
        ..oval(12, -4, 2.4, 3, _tinta));
    case TipoPerigo.planta:
      final k = q.quanto(t);
      // o vaso fica no bloco; a planta sobe de dentro dele
      p.c.save();
      p.c.clipRect(Rect.fromLTRB(q.x - 40, q.y - 80, q.x + 40, q.y + 2));
      p.em(q.x, q.y + 50 * (1 - k), () {
        final b = sin(t * 9) * 2.5;
        p
          ..risco('M0 4Q5 -14 0 -26', 0x3A9A4E, 7)
          ..cheio('M1 -8Q17 -12 20 -22Q6 -22 1 -12Z', 0x5DC466)
          ..esfera(0, -37, 15, 14, 0xE0447C)
          ..bola(-7, -44, 2.6, 0xFFFFFF, .8)
          ..bola(7, -46, 2, 0xFFFFFF, .8)
          ..cheio('M-15 ${-36 - b}Q0 ${-26 - b} 15 ${-36 - b}Q8 ${-24 + b} 0 ${-24 + b}Q-8 ${-24 + b} -15 ${-36 - b}Z', 0x6E1E44)
          ..cheio('M-10 -34L-7 -28L-4 -33Z', 0xFFFFFF)
          ..cheio('M10 -34L7 -28L4 -33Z', 0xFFFFFF);
      });
      p.c.restore();
      p
        ..caixa(q.x - 21, q.y - 5, 42, 10, 0xC7794A, 5)
        ..caixa(q.x - 18, q.y - 4, 36, 3, 0xFFFFFF, 2, .35);
  }
}

extension on Perigo {
  double _v2(double t) => (t / periodo + fase) % 1;
  bool _descendo(double t) => _v2(t) >= .42 && _v2(t) < .56;
}

// ----- bichos -----

/// Um bicho com os pés em ([x], [y]). [feliz] vai de 0 a 1 enquanto ele vai embora contente.
void bicho(Lapis p, TipoBicho tipo, double x, double y, int lado, double t, {double feliz = 0, int mundo = 0}) {
  final ok = feliz > 0, olha = ok ? 0.0 : lado * 1.0, pisca = (t + x * .01) % 3.7 > 3.55;
  if (ok) {
    p.c.saveLayer(Rect.fromCenter(center: Offset(x, y - 60 - feliz * 50), width: 130, height: 190), Paint()..color = Color.fromRGBO(0, 0, 0, 1 - max(0, feliz - .6) / .4));
    y -= feliz * 62;
    coracao(p, x + 20, y - 46 - sin(feliz * 9) * 3, .9, 0xFF5D9E);
    coracao(p, x - 22, y - 38 + sin(feliz * 9) * 3, .6, 0xFF8DBB);
  }
  switch (tipo) {
    case TipoBicho.resmungo:
      // uma jujuba rabugenta com um brotinho
      final b = sin(t * 9 + x * .05), cor = const [0x8B7CF6, 0x4FB6C9, 0xFF8A5C, 0x6E9BE8, 0xB45FD0, 0xF08BB4][mundo];
      p
        ..oval(x, y, 20, 4, _tinta, a: .16)
        ..em(x, y, sx: 1 + b * .05, sy: 1 - b * .05, () {
          p
            ..oval(-8, -2, 7, 4, fundo(cor, .35))
            ..oval(8, -2, 7, 4, fundo(cor, .35))
            ..esfera(0, -18, 20, 17, cor)
            ..oval(0, -11, 12, 8, 0xFFFFFF, a: .22)
            ..risco('M0 -34Q${2 + b * 2} -42 ${4 + b * 2} -44', 0x3A9A4E, 2.8)
            ..oval(9 + b * 2, -45, 6, 3, 0x7FD45F, gira: -20)
            ..oval(-1 + b * 2, -47, 5, 2.6, 0x5DC466, gira: 28);
          _olhos(p, olha * 3, -20, 7, 5, olha: olha, bravo: !ok, fecha: ok || pisca);
          ok ? _sorriso(p, 0, -12, 5, aberto: true) : p.tracos(Path()..moveTo(olha * 3 - 5, -8)..quadraticBezierTo(olha * 3, -12, olha * 3 + 5, -8), _tinta, 2.2);
          _bochechas(p, 0, -13, 14, 3.4);
        });
    case TipoBicho.espinhudo:
      p
        ..oval(x, y, 24, 4, _tinta, a: .16)
        ..em(x, y, sx: lado * 1.0, sy: 1, () {
          final a = sin(t * 7);
          for (var k = 0; k < 9; k++) {
            final q = pi + .1 + k * (pi - .5) / 8;
            p.luz(Path()..moveTo(15 * cos(q - .17), -9 + 14 * sin(q - .17))..lineTo(29 * cos(q), -9 + 27 * sin(q))..lineTo(15 * cos(q + .17), -9 + 14 * sin(q + .17))..close(), 0xFFD98A, 0xC9683A);
          }
          p
            ..oval(-9 + a * 2, -2, 6, 3.6, 0x9A5A3B)
            ..oval(9 - a * 2, -2, 6, 3.6, 0x9A5A3B)
            ..esfera(0, -12, 21, 13, 0xB5653F)
            ..esfera(15, -10, 11, 9, 0xFFD9B0, .12)
            ..bola(25, -10, 3, _tinta);
          _olhos(p, 15, -14, 4.4, 3.4, olha: 1, bravo: true, fecha: pisca);
        });
    case TipoBicho.saltitao:
      // sapinho de mola: amassa no chão e estica no ar
      final v = sin(pi * ((t * 1.15) % 1));
      p.em(x, y, sx: 1, sy: 1, () {
        p
          ..risco('M-14 -6Q-24 ${-2 + v * 6} -18 ${2 + v * 5}M14 -6Q24 ${-2 + v * 6} 18 ${2 + v * 5}', 0x3E9F52, 6)
          ..esfera(0, -15, 18, 14, 0x62C95E)
          ..oval(0, -9, 11, 7, 0xE8FBC8, a: .9)
          ..esfera(-9, -28, 7.5, 7.5, 0x62C95E, .1)
          ..esfera(9, -28, 7.5, 7.5, 0x62C95E, .1);
        _olhos(p, 0, -28, 9, 5, olha: olha, fecha: ok || pisca);
        _sorriso(p, 0, -17, 7, aberto: ok);
        _bochechas(p, 0, -16, 13, 3);
      });
    case TipoBicho.zumzum:
      final bate = sin(t * 40);
      p.em(x, y, sx: lado * 1.0, sy: 1, gira: sin(t * 3) * 4, () {
        p
          ..em(-3, -23, gira: -18 + bate * 16, () => p.oval(0, -8, 7, 12, 0xFFFFFF, a: .72))
          ..em(5, -23, gira: 14 - bate * 16, () => p.oval(0, -8, 6, 11, 0xE4F4FF, a: .72))
          ..cheio('M-17 -13L-25 -12L-17 -9Z', _tinta)
          ..esfera(0, -13, 18, 13, 0xFFC93C);
        p.c
          ..save()
          ..clipPath(Path()..addOval(const Rect.fromLTRB(-18, -26, 18, 0)));
        p
          ..caixa(-11, -28, 6, 30, 0x5A3A2A)
          ..caixa(0, -28, 5, 30, 0x5A3A2A);
        p.c.restore();
        p
          ..risco('M10 -24Q12 -33 17 -33M6 -25Q6 -34 9 -36', 0x5A3A2A, 2)
          ..bola(17, -33, 2.4, 0x5A3A2A)
          ..bola(9, -36, 2.4, 0x5A3A2A);
        _olhos(p, 11, -15, 4, 3.6, olha: 1, bravo: !ok, fecha: ok || pisca);
      });
    case TipoBicho.aguaviva:
      final a = sin(t * 4 + x);
      p
        ..brilho(x, y - 22, 42, 0xFF9BE8, .35)
        ..em(x, y, sx: 1 + a * .07, sy: 1 - a * .07, () {
          for (var k = -2; k <= 2; k++) {
            p.tracos(Path()..moveTo(k * 7.0, -16)..cubicTo(k * 7.0 + a * 5, -8, k * 7.0 - a * 5, 2, k * 7.0 + a * 4, 9), 0xF5A6EE, 3.4, .85);
          }
          p
            ..luz(caminho('M-19 -14Q-20 -38 0 -38Q20 -38 19 -14Q14 -9 9.5 -14Q5 -9 0 -14Q-5 -9 -9.5 -14Q-14 -9 -19 -14Z'), 0xFFD6F6, 0xC763E0)
            ..oval(-8, -31, 5, 3, 0xFFFFFF, a: .8, gira: -28);
          _olhos(p, 0, -23, 6.5, 3.8, fecha: pisca);
        });
    case TipoBicho.baiacu:
      p.em(x, y, sx: lado * 1.0, sy: 1, gira: sin(t * 3 + y) * 5, () {
        for (var k = 0; k < 12; k++) {
          final q = k * pi / 6;
          p.tracos(Path()..moveTo(15 * cos(q), -16 + 13 * sin(q))..lineTo(22 * cos(q), -16 + 19 * sin(q)), 0xE08A2E, 3);
        }
        p
          ..em(-17, -16, gira: sin(t * 12) * 16, () => p.cheio('M2 0L-13 -9Q-8 0 -13 9Z', 0xE08A2E))
          ..esfera(0, -16, 18, 15, 0xFFC05A)
          ..oval(2, -8, 11, 6, 0xFFF4DC, a: .9);
        _olhos(p, 6, -19, 6, 4.6, olha: 1, bravo: true, fecha: pisca);
        p.oval(13, -11, 2.6, 2, 0xB5533C);
      });
  }
  if (ok) p.c.restore();
}

// ----- a Julia -----

/// Tudo o que muda no jeito dela a cada quadro.
class PoseJulia {
  double x = 0, y = 0, vy = 0, correr = 0, passada = 0, aperto = 0, t = 0, estrela = 0;

  /// Quanto o cabelo e o vestido ficam para trás (mola).
  double caboX = 0, caboY = 0;
  int lado = 1;
  bool noAr = false, agua = false, planando = false, feliz = false, freio = false;
  Poder? poder;
}

void julia(Lapis p, PoseJulia j, {double s = .62}) {
  const pele = 0xFFD3B0, cabelo = 0x6B3A28, vestido = 0xFF4F93, bota = 0x6A55D9;
  final noAr = j.noAr, correr = noAr ? 0.0 : j.correr, sobe = noAr && j.vy < -40, t = j.t;
  final estica = noAr && !j.agua ? (j.vy.abs() / 620).clamp(0.0, 1.0) * .1 : 0.0;
  final sx = 1 + j.aperto * .2 - estica * .7, sy = 1 - j.aperto * .2 + estica;
  if (j.estrela > 0) {
    final cor = HSVColor.fromAHSV(1, (t * 260) % 360, .55, 1).toColor().toARGB32() & 0xFFFFFF;
    p
      ..brilho(j.x, j.y - 32, 78, cor, .85)
      ..brilho(j.x, j.y - 32, 46, 0xFFFFFF, .5);
  }
  final double giro = j.agua && noAr ? j.lado * (28 + j.vy / 12) : j.lado * (noAr ? j.vy / 130 : j.freio ? -7.0 : correr * 6);
  p.em(j.x, j.y, sx: s * j.lado * sx, sy: s * sy, gira: giro, () {
    final c1 = sin(j.passada), c2 = cos(j.passada);
    final respira = correr < .1 && !noAr ? sin(t * 2.6) : 0.0;
    final sobeCorpo = correr * (c1 * c1) * -5 + respira * .8;

    if (j.poder == Poder.asas) p.em(-4, -46 + sobeCorpo, () => _asas(p, noAr ? .6 + .4 * sin(t * 24) : .5 + .12 * sin(t * 3), 1.05));

    // pernas com joelho: coxa, canela e botinha
    void perna(double quadril, double px, double py, double giro, bool tras) {
      final jx = (quadril + px) / 2 + 5 + correr * 3, jy = (-28 + py) / 2 - 1;
      p.tracos(Path()..moveTo(quadril, -27 + sobeCorpo)..quadraticBezierTo(jx, jy, px, py - 7), tras ? fundo(pele, .16) : pele, 9.5);
      p.em(px, py, gira: giro, () => p
        ..luz(caminho('M-7 -12Q-8 -14 -5 -14H5Q7 -14 7 -11V-7Q15 -7 15 0Q15 2 12 2H-6Q-8 2 -8 0Z'), tras ? fundo(bota, .12) : claro(bota, .15), fundo(bota, tras ? .35 : .22))
        ..caixa(-8, -15, 15, 5, tras ? 0xE3D9F7 : 0xFFFFFF, 2.5)
        ..caixa(-8, 0, 23, 3, 0xFFFFFF, 1.5, .85));
    }

    final a = correr * 20;
    if (j.agua && noAr) {
      perna(-5, -14, 2 + c1 * 0 + sin(t * 9) * 7, 46, true);
      perna(5, -3, 4 - sin(t * 9) * 7, 46, false);
    } else if (noAr) {
      perna(-6, sobe ? -17 : -13, sobe ? -5 : -9, sobe ? 42 : 12, true);
      perna(7, sobe ? 15 : 12, sobe ? -17 : -5, sobe ? -16 : 6, false);
    } else {
      perna(-6, -7 * (1 - correr) - c1 * a, -max(0.0, c2) * 14 * correr, (c1 * 20 + max(0.0, c2) * 34) * correr, true);
      perna(6, 7 * (1 - correr) + c1 * a, -max(0.0, -c2) * 14 * correr, (-c1 * 20 + max(0.0, -c2) * 34) * correr, false);
    }

    final mao = j.planando ? -96.0 : j.feliz ? -92.0 : noAr ? (sobe ? -72.0 : -64.0) : -33.0;
    void braco(double ombro, double mx, double my, bool tras) {
      final c = tras ? fundo(pele, .14) : pele;
      p
        ..tracos(Path()..moveTo(ombro, -51)..quadraticBezierTo((ombro + mx) / 2 + (noAr ? 4 : -4), (-51 + my) / 2 + 5, mx, my), c, 8)
        ..bola(mx, my, 5, c)
        ..esfera(ombro, -51, 7, 6, tras ? fundo(vestido, .2) : vestido, .15);
    }

    p.em(0, sobeCorpo, () {
      final v = j.caboX.clamp(-22.0, 22.0), h = j.caboY.clamp(-20.0, 20.0);
      // cabelo de trás, com as pontas soltas
      p
        ..luz(
            Path()
              ..moveTo(-25, -92)
              ..cubicTo(-38 + v * .3, -74, -36 + v, -50 + h, -30 + v, -36 + h)
              ..quadraticBezierTo(-22 + v, -42 + h, -18 + v * .7, -37 + h)
              ..quadraticBezierTo(-12 + v * .5, -46 + h * .5, -6, -46)
              ..lineTo(12, -50)
              ..quadraticBezierTo(18 + v * .6, -42 + h, 22 + v * .7, -42 + h)
              ..cubicTo(30 + v * .5, -56, 30, -74, 25, -92)
              ..close(),
            0x7D4630,
            0x4E2719)
        ..risco('M-26 -80Q${-32 + v * .5} -60 ${-27 + v} ${-44 + h}', 0x9A5A3E, 2.6, .7);
      braco(-9, j.planando ? 2 : noAr ? -26 : -14 + c1 * 17 * correr - 6 * (1 - correr), mao + (noAr ? 5 : -correr * 4), true);
      final b = v * .35, sai = noAr ? (-j.vy / 75).clamp(-7.0, 7.0) : 0.0;
      // vestido rodado, com cinto e barra branca
      final saia = Path()
        ..moveTo(-9, -45)
        ..lineTo(10, -45)
        ..quadraticBezierTo(17 + b * .4, -34, 23 + b * .6 + sai * .4, -23 - sai)
        ..quadraticBezierTo(12 + b, -17 - sai * .6, 0 + b, -18 - sai * .4)
        ..quadraticBezierTo(-12 + b, -17 - sai * .6, -22 + b, -23 - sai)
        ..quadraticBezierTo(-16 + b * .5, -34, -9, -45)
        ..close();
      p
        ..luz(saia, claro(vestido, .1), fundo(vestido, .18))
        ..tracos(Path()..moveTo(23 + b * .6 + sai * .4, -23 - sai)..quadraticBezierTo(12 + b, -17 - sai * .6, b, -18 - sai * .4)..quadraticBezierTo(-12 + b, -17 - sai * .6, -22 + b, -23 - sai), 0xFFFFFF, 3.4)
        ..luz(Path()..addRRect(RRect.fromLTRBR(-11, -60, 12, -41, const Radius.circular(7))), claro(vestido, .22), vestido)
        ..caixa(-10.5, -46, 22, 4.5, 0xFFD24A, 2)
        ..cheio('M-8 -59Q1 -51 10 -59L7 -61H-5Z', 0xFFFFFF);
      for (final (bx, by) in const [(-9.0, -31.0), (2.0, -35.0), (12.0, -30.0), (3.0, -26.0)]) {
        p.bola(bx + b * .5, by, 2, 0xFFFFFF, .9);
      }
      if (j.planando) p.em(5, mao, sx: 1.15, gira: sin(t * 3) * 4, () => p.em(0, 4, () => _guardaChuva(p)));
      braco(10, j.planando ? 7 : j.feliz ? 22 : noAr ? 25 : 15 - c1 * 19 * correr, j.planando ? mao + 4 : mao - correr * 5, false);

      // cabeça
      p.em(0, respira * .6, () {
        p
          ..esfera(0, -81, 25.5, 24, pele, .12)
          ..oval(-22, -79, 4, 5, fundo(pele, .1));
        _bochechas(p, 4, -71, 15, 4.6);
        final pisca = t % 3.4 > 3.27;
        if (j.feliz) {
          p.risco('M-9 -79q5 -6 10 0M9 -79q5 -6 10 0', _tinta, 3);
        } else {
          _olhos(p, 5.5, -79, 9, 5.8, olha: .6, fecha: pisca, iris: 0x5A3422);
          if (!pisca) p.risco('M-9 -84l-3 -2M20 -84l3 -2', _tinta, 1.8);
        }
        p
          ..risco('M-7 -90Q-3 -93 1 -91M11 -91Q15 -93 19 -90', fundo(cabelo, .2), 2)
          ..risco('M7 -73q1.5 1 3 0', 0xE39A7C, 1.8);
        _sorriso(p, 6, -68.5, 5.4, aberto: noAr || j.feliz || j.estrela > 0);
        // franja, mecha da frente e fita
        p
          ..luz(caminho('M-27 -74C-33 -104 -14 -113 2 -112C22 -112 32 -98 26 -78C25 -88 20 -94 13 -97C8 -91 -4 -88 -11 -92C-13 -84 -18 -79 -20 -72Q-24 -68 -27 -74Z'), 0x8A4F36, cabelo)
          ..risco('M-17 -102Q-6 -109 9 -106', 0xB97452, 4, .75)
          ..em(-17, -105, gira: -14 + v * .5, () => p
            ..luz(caminho('M0 0C-8 -14 -22 -14 -20 -1C-21 10 -9 10 0 0Z'), 0xFFE58A, 0xF7A928)
            ..luz(caminho('M0 0C8 -14 20 -13 18 -1C19 9 8 9 0 0Z'), 0xFFE58A, 0xF7A928)
            ..esfera(0, 0, 4.6, 5, 0xFF9D3D));
      });
      if (j.poder == Poder.guarda && !j.planando) p.em(-17, -30, sx: .5, gira: 155, () => _guardaChuva(p));
    });
  });
  if (j.poder == Poder.bolha) bolha(p, j.x, j.y - 33, t);
}

void bolha(Lapis p, double x, double y, double t) => p.em(x, y, sx: 1 + sin(t * 4) * .03, sy: 1 - sin(t * 4) * .03, () {
      p
        ..c.drawCircle(
            Offset.zero,
            45,
            Paint()
              ..shader = const RadialGradient(colors: [Color(0x00FFFFFF), Color(0x22A8E8FF), Color(0x88B9ECFF)], stops: [0, .7, 1]).createShader(Rect.fromCircle(center: Offset.zero, radius: 45)))
        ..tracos(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 45)), 0xFFFFFF, 2, .8)
        ..risco('M-33 -14Q-28 -30 -14 -35', 0xFFFFFF, 5, .9)
        ..bola(-36, -3, 2.6, 0xFFFFFF, .9)
        ..tracos(Path()..addArc(Rect.fromCircle(center: Offset.zero, radius: 39), .3, .9), 0xFFC1F0, 4, .6);
    });

// ----- chefes -----

void chefe(Lapis p, Chefe q, double t) {
  for (final b in q.tiros) {
    final cor = const [0xFF9AB0, 0xA27A5C, 0xFF9D4D, 0xFFFFFF, 0xB07BFF, 0x8FD3FF][q.mundo];
    p
      ..brilho(b.x, b.y, b.raio * 2, cor, .4)
      ..esfera(b.x, b.y, b.raio, b.raio, cor);
  }
  final g = q.gesto, tonto = g == Gesto.tonto, feliz = g == Gesto.feliz, levou = g == Gesto.levou;
  if (q.mundo == 1 && g == Gesto.cava) {
    for (var k = 0; k < 7; k++) {
      p.esfera(q.x - 30 + k * 10, q.a.chao - 3 - sin(t * 20 + k * 2).abs() * 9, 9, 7, 0x8A6AAE);
    }
    return;
  }
  p.oval(q.x, q.a.chao, 34, 5, _tinta, a: .18);
  final prepara = g == Gesto.prepara ? sin(t * 40) * 2 : 0.0;
  final sx = levou ? 1.25 - min(.25, q.t) : 1 + sin(t * 4) * .025, sy = levou ? .7 + min(.3, q.t * 1.2) : 1 - sin(t * 4) * .025;
  p.em(q.x + prepara, q.y - (feliz ? sin(t * 8).abs() * 16 : 0), sx: sx * 1.12, sy: sy * 1.12, () {
    final bravo = !tonto && !feliz && !levou, olha = q.lado * .9;
    switch (q.mundo) {
      case 0: // Dom Espinho
        p.em(0, -29, gira: g == Gesto.rola ? t * 620 * q.lado : 0, () {
          for (var k = 0; k < 16; k++) {
            final a = k * pi / 8;
            p.luz(Path()..moveTo(23 * cos(a - .15), 23 * sin(a - .15))..lineTo(38 * cos(a), 38 * sin(a))..lineTo(23 * cos(a + .15), 23 * sin(a + .15))..close(), 0xFFB25C, 0xC24A3A);
          }
          p.esfera(0, 0, 28, 28, 0xC2553F);
          if (g == Gesto.rola) p.risco('M-16 -8Q0 -20 16 -8M-16 8Q0 20 16 8', 0xFFB25C, 5);
        });
        if (g != Gesto.rola) {
          p.esfera(0, -23, 20, 17, 0xFFDDB5, .1);
          _rosto(p, 0, -28, 8, 6, olha, bravo, tonto || levou, feliz, t);
          _coroa(p, 0, -55);
        }
      case 1: // Toupeirão
        p
          ..esfera(0, -27, 31, 28, 0x7C5A86)
          ..oval(0, -14, 19, 13, 0xC9A9C9, a: .8)
          ..esfera(0, -24, 9, 7, 0xFF8FA8)
          ..luz(caminho('M-31 -38Q-28 -66 0 -66Q28 -66 31 -38Z'), 0xFFE27A, 0xEE9A2B)
          ..caixa(-35, -42, 70, 7, 0xD9782B, 3.5)
          ..brilho(0, -54, 22, 0xFFFFFF, .7)
          ..esfera(0, -54, 7, 7, 0xE6FBFF, .05);
        for (final v in const [-1, 1]) {
          p
            ..esfera(v * 29.0, -12, 11, 9, 0xFFB3C1)
            ..tracos(Path()..moveTo(v * 34.0, -16)..lineTo(v * 42.0, -18)..moveTo(v * 35.0, -11)..lineTo(v * 43.0, -11), 0xFFFFFF, 3);
        }
        _rosto(p, 0, -33, 12, 4.6, olha, bravo, tonto || levou, feliz, t, boca: -12);
      case 2: // Polvo Malabarista
        for (var k = 0; k < 6; k++) {
          final dx = -25.0 + k * 10, o = sin(t * 5 + k) * 6;
          p.tracos(Path()..moveTo(dx * .7, -18)..quadraticBezierTo(dx + o, -6, dx * 1.35 + o, -1), k.isEven ? 0xE0567F : 0xF06F95, 9);
        }
        p
          ..esfera(0, -38, 29, 28, 0xFF7FA3)
          ..bola(-15, -54, 3.6, 0xFFC1D2)
          ..bola(-7, -60, 2.6, 0xFFC1D2);
        _rosto(p, 0, -36, 10, 7, olha, bravo, tonto || levou, feliz, t);
        if (bravo) {
          for (var k = 0; k < 3; k++) {
            final a = t * 4 + k * 2.1;
            p.esfera(34 * cos(a), -76 + 13 * sin(a), 7, 7, const [0xFFC93C, 0x7BE0FF, 0x9BF08A][k]);
          }
        }
      case 3: // Friorento
        p
          ..esfera(-29, -24, 10, 13, 0xE6F2FF, .12)
          ..esfera(29, -24, 10, 13, 0xE6F2FF, .12)
          ..oval(-13, -3, 11, 6, 0xA9C4EE)
          ..oval(13, -3, 11, 6, 0xA9C4EE)
          ..esfera(0, -29, 31, 30, 0xF2F8FF, .13);
        for (var k = -2; k <= 2; k++) {
          p.oval(k * 9.0, -57 + k.abs() * 3, 8, 7, 0xFFFFFF, gira: k * 18);
        }
        p
          ..oval(0, -36, 20, 13, 0xC9E2FB)
          ..luz(caminho('M-29 -22Q0 -10 29 -22L28 -13Q0 -1 -28 -13Z'), 0xFF7EA8, 0xD93F74)
          ..caixa(10, -16, 11, 20, 0xE85888, 4);
        _rosto(p, 0, -39, 9, 6, olha, bravo, tonto || levou, feliz, t, boca: -29);
      case 4: // Maestro Morcego
        final a = g == Gesto.mergulha ? sin(t * 22) : sin(t * 5) * .4;
        for (final v in const [-1.0, 1.0]) {
          p.em(v * 16, -34, sx: v, sy: 1, gira: v * a * 26, () => p.luz(caminho('M0 -8C20 -30 44 -26 56 -8Q46 -10 42 2Q33 -6 27 6Q17 -2 0 12Z'), 0x8B6BE0, 0x46308F));
        }
        p
          ..cheio('M-21 -50L-23 -76L-5 -58Z', 0x6A4CC4)
          ..cheio('M21 -50L23 -76L5 -58Z', 0x6A4CC4)
          ..cheio('M-18 -55L-19 -68L-9 -58Z', 0xFF9FC8)
          ..cheio('M18 -55L19 -68L9 -58Z', 0xFF9FC8)
          ..esfera(0, -33, 26, 27, 0x7C5CD8)
          ..oval(0, -18, 13, 11, 0xFFFFFF)
          ..cheio('M0 -23L-11 -29V-17ZM0 -23L11 -29V-17Z', 0xFF4F6F)
          ..tracos(Path()..moveTo(28, -28)..lineTo(42, -46 + a * 8), 0xFFF3D0, 3.4);
        _rosto(p, 0, -41, 9, 6.4, olha, bravo, tonto || levou, feliz, t, boca: -30);
      default: // Nuvem Ranzinza
        final cor = feliz ? 0xFFFFFF : tonto ? 0xB9C3E6 : 0x7D86BE;
        for (final (dx, dy, r) in const [(-28.0, -20.0, 18.0), (28.0, -20.0, 18.0), (-15.0, -42.0, 21.0), (16.0, -44.0, 22.0), (0.0, -24.0, 26.0)]) {
          p.esfera(dx, dy, r, r, cor, .2);
        }
        p.oval(0, -28, 27, 19, claro(cor, .1));
        if (bravo) {
          final z = (t * 5).floor().isEven;
          p.cheio(z ? 'M-26 -4L-34 10H-28L-33 22L-18 6H-25L-20 -4Z' : 'M22 -4L14 10H20L15 22L30 6H23L28 -4Z', 0xFFE45C);
        }
        _rosto(p, 0, -33, 11, 7, olha, bravo, tonto || levou, feliz, t);
        if (!feliz) _coroa(p, 0, -66);
    }
  });
  if (tonto) {
    for (var k = 0; k < 4; k++) {
      final a = t * 4 + k * pi / 2;
      estrela(p, q.x + 30 * cos(a), q.y - q.altura - 18 + 7 * sin(a), 6.5, 0xFFD93C, gira: t * 2);
    }
    // a seta mostra: agora!
    final y = q.y - q.altura - 48 + sin(t * 9) * 6;
    p.forma(Path()..addPolygon([Offset(q.x - 14, y - 10), Offset(q.x + 14, y - 10), Offset(q.x, y + 8)], true), 0xFF4F93);
    p.tracos(Path()..addPolygon([Offset(q.x - 14, y - 10), Offset(q.x + 14, y - 10), Offset(q.x, y + 8)], true), 0xFFFFFF, 3);
  }
  if (feliz) {
    for (var k = 0; k < 5; k++) {
      final v = (q.t * .7 + k * .2) % 1;
      coracao(p, q.x - 40 + k * 20, q.y - 70 - v * 70, 1, k.isEven ? 0xFF5D9E : 0xFF9AC2, 1 - v);
    }
  }
}

void _rosto(Lapis p, double x, double y, double abre, double r, double olha, bool bravo, bool zonzo, bool feliz, double t, {double? boca}) {
  if (zonzo) {
    for (final v in const [-1, 1]) {
      final f = Path();
      for (var k = 0; k < 22; k++) {
        final a = k * .6 + t * 6 * v, d = r * 1.1 * k / 22;
        k == 0 ? f.moveTo(x + v * abre, y) : f.lineTo(x + v * abre + d * cos(a), y + d * sin(a));
      }
      p
        ..oval(x + v * abre, y, r * 1.2, r * 1.3, 0xFFFFFF)
        ..tracos(f, _tinta, 1.7);
    }
  } else {
    _olhos(p, x, y, abre, r, olha: olha, bravo: bravo, fecha: feliz);
  }
  final b = boca ?? y + r * 2;
  if (feliz) {
    _sorriso(p, x, b - 1, 7, aberto: true);
    _bochechas(p, x, y + r * 1.3, abre + r * 1.3, 4);
  } else if (zonzo) {
    p.tracos(Path()..moveTo(x - 7, b)..quadraticBezierTo(x - 3.5, b - 4, x, b)..quadraticBezierTo(x + 3.5, b + 4, x + 7, b), _tinta, 2.4);
  } else {
    p.tracos(Path()..moveTo(x - 7, b + 2)..quadraticBezierTo(x, b - 4, x + 7, b + 2), _tinta, 2.8);
  }
}

void _coroa(Lapis p, double x, double y) => p.em(x, y, gira: -8, () => p
  ..luz(caminho('M-14 0L-17 -15L-7 -8L0 -19L7 -8L17 -15L14 0Q0 4 -14 0Z'), 0xFFF0A0, 0xF0A52B)
  ..bola(0, -5, 2.6, 0xFF4F6F));

// ----- o que só aparece em algumas brincadeiras -----

/// O skate, debaixo dos pés. [roda] gira as rodinhas.
void skate(Lapis p, double x, double y, double gira, double roda) => p.em(x, y, gira: gira, () {
      p
        ..luz(caminho('M-33 -14Q-31 -7 -22 -8H22Q31 -7 33 -14L36 -12Q33 -2 22 -3H-22Q-33 -2 -36 -12Z'), 0xFF7EB6, 0xD63C80)
        ..risco('M-22 -7H22', 0xFFE27A, 2.4);
      for (final v in const [-17.0, 17.0]) {
        p
          ..bola(v, -2, 6, 0x4B3F8F)
          ..bola(v, -2, 3.4, 0xFFE27A)
          ..bola(v + 2.4 * cos(roda), -2 + 2.4 * sin(roda), 1.5, 0xFFFFFF);
      }
    });

/// O avião de papel: a asa de trás vai antes da Julia e a da frente, depois.
void aviao(Lapis p, double x, double y, double gira, bool frente) => p.em(x, y - 14, gira: gira, () {
      if (!frente) {
        p.luz(caminho('M-52 -14L62 2L-20 -24Z'), 0xFFFFFF, 0xC7D8F5);
        return;
      }
      p
        ..luz(caminho('M-52 -14L62 2L-14 8Z'), 0xFFFFFF, 0xDCE6FA)
        ..luz(caminho('M-14 8L62 2L-6 26Z'), 0xC2D2F2, 0x93AADB)
        ..risco('M-52 -14L62 2L-14 8', 0x8FA5D4, 1.6, .7);
      coracao(p, -2, 1, .55, 0xFF5D9E);
    });

/// A bola gigante e rabugenta da fuga.
void bolona(Lapis p, double x, double y, double r, double giro, int cor) {
  p
    ..oval(x, y + r, r * .8, 8, _tinta, a: .22)
    ..esfera(x, y, r, r, cor, .4)
    ..em(x, y, gira: giro * 180 / pi, () {
      for (final (a, d, q) in const [(.4, .62, .17), (1.7, .7, .13), (2.9, .55, .2), (4.1, .68, .15), (5.3, .6, .18)]) {
        p.oval(r * d * cos(a), r * d * sin(a), r * q, r * q * .8, fundo(cor, .3), a: .55);
      }
    });
  // o rosto balança, mas não gira: dá para ver que ela está brava
  p.em(x + r * .2, y - r * .06, gira: sin(giro * 2) * 9, () {
    _olhos(p, 0, -6, 20, 13, olha: .8, bravo: true);
    p
      ..forma(caminho('M-20 20Q0 10 20 20Q16 36 0 36Q-16 36 -20 20Z'), 0x5A2440)
      ..caixa(-9, 16, 8, 7, 0xFFFFFF, 2)
      ..caixa(2, 16, 8, 7, 0xFFFFFF, 2);
  });
}
