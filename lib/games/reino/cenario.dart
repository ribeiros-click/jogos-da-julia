import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'pincel.dart';
import 'regras.dart';

/// As cores de um mundo, do céu até a terra.
class Paleta {
  final int ceu1, ceu2, longe, meio, perto, topo, topoLuz, terra, terraFunda, agua, astro;
  const Paleta(this.ceu1, this.ceu2, this.longe, this.meio, this.perto, this.topo, this.topoLuz, this.terra, this.terraFunda, this.agua, this.astro);
}

const paletas = [
  Paleta(0x58B8F5, 0xFFF1D6, 0xB5DDF0, 0x9AD9A8, 0x6CC47E, 0x4DB65A, 0xA5E86B, 0xC98A5A, 0x7B4A3E, 0x3FA9E0, 0xFFF3B8), // flores
  Paleta(0x2B1B5A, 0x8A5BC9, 0x5A3FA0, 0x4A3189, 0x3A2570, 0x7E62D6, 0xC9A7FF, 0x564088, 0x2B1D55, 0x35D0D8, 0x9BF0FF), // gruta
  Paleta(0x2FB6E8, 0xFFE9BF, 0x9FE0EC, 0x6BCBDB, 0x3FB3C4, 0xF4D58A, 0xFFF0BE, 0xE0AD66, 0xA87545, 0x1E96CF, 0xFFF3B8), // mar
  Paleta(0x6E9BE8, 0xFBE6F4, 0xC3D5F5, 0xA9C4EE, 0x8DB0E2, 0xEAF4FF, 0xFFFFFF, 0x8FA9D8, 0x55699F, 0x6DB7EA, 0xFFFFFF), // neve
  Paleta(0x0E1440, 0x4B3F8F, 0x2C2C6B, 0x20225A, 0x171A48, 0x2F8F7E, 0x6FE3B0, 0x3D3468, 0x1C1840, 0x3A57B8, 0xFFF6D2), // noite
  Paleta(0xFF9A76, 0xFFE3C9, 0xF8C3C6, 0xF3AEC4, 0xE898BE, 0xFFFFFF, 0xFFFFFF, 0xF2C9DC, 0xB889BE, 0xFFD3DC, 0xFFF6D2), // castelo
];

const _fundoDoMar = Paleta(0x1B7FC4, 0x0B3C7E, 0x1E6FB0, 0x185E9C, 0x124C85, 0xEACB86, 0xFFF0BE, 0xC79A5E, 0x6E5A57, 0x1E96CF, 0xC8F4FF);

/// Cada brincadeira puxa as cores do mundo para um lado: noite na lua, pôr do sol na fuga...
const _luzes = {
  Jeito.skate: (0x22C7C0, .3),
  Jeito.torre: (0xFF8FC0, .42),
  Jeito.voo: (0xC8F0FF, .45),
  Jeito.festa: (0xA56BFF, .34),
  Jeito.lua: (0x15104A, .74),
  Jeito.fuga: (0xFF6A3A, .45),
};
final _tingidas = <(int, Jeito), Paleta>{};

Paleta _paleta(int mundo, bool agua, Jeito? j) {
  if (agua) return _fundoDoMar;
  // no castelo laranja, o verde do skate ficaria marrom
  final m = paletas[mundo], q = j == Jeito.skate && mundo == 5 ? (0x8F7BFF, .5) : _luzes[j];
  if (q == null) return m;
  return _tingidas[(mundo, j!)] ??= () {
    final (cor, a) = q;
    final f = mundo == 4 ? a * .5 : a;
    int t(int c, [double k = 1]) => mistura(c, cor, f * k);
    final tarde = j == Jeito.fuga && mundo != 4;
    return Paleta(tarde ? mistura(m.ceu1, 0xE8527E, .82) : t(m.ceu1), tarde ? mistura(m.ceu2, 0xFFC46B, .8) : t(m.ceu2, .8), t(m.longe), t(m.meio, .9), t(m.perto, .8), t(m.topo, .3), t(m.topoLuz, .3), t(m.terra, .35), t(m.terraFunda, .35), t(m.agua, .5), m.astro);
  }();
}

Paleta paletaDe(Fase f) => _paleta(f.mundo, f.agua, f.jeito);

const _larg = 1400.0;
final _camadas = <(int, bool, int, Jeito?), ui.Picture>{};

ui.Picture _gravar(void Function(Canvas) desenho) {
  final r = ui.PictureRecorder();
  desenho(Canvas(r));
  return r.endRecording();
}

/// O céu e três camadas de paisagem, que andam cada uma na sua velocidade.
void desenharFundo(Canvas c, int mundo, double camX, double camY, double l, double h, double t, {bool agua = false, Jeito? jeito}) {
  final j = _luzes.containsKey(jeito) ? jeito : null, p = Lapis(c), m = _paleta(mundo, agua, j), lua = j == Jeito.lua, noite = mundo == 4 || lua;
  final tudo = Rect.fromLTWH(0, 390 - h, l, h);
  c.drawRect(tudo, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF000000 | m.ceu1), Color(0xFF000000 | m.ceu2)]).createShader(tudo));
  final ax = l * (noite ? .74 : .68), ay = 390 - h + h * .2;
  if (agua) {
    // raios de sol que entram na água
    for (var k = 0; k < 5; k++) {
      final x = l * (k * .24 - .05) + sin(t * .3 + k) * 24;
      p.luz(Path()..addPolygon([Offset(x, 390 - h), Offset(x + 60, 390 - h), Offset(x - 90, 400), Offset(x - 240, 400)], true), 0xBFF1FF, 0x1B7FC4, .16);
    }
  } else if (mundo != 1 || lua) {
    p.brilho(ax, ay, 190, m.astro, noite ? .5 : .75);
    p.bola(ax, ay, lua ? 62 : noite ? 34 : 30, m.astro, .95);
    if (noite) {
      p
        ..bola(ax - 10, ay - 6, 7, 0xE9DDB0, .7)
        ..bola(ax + 11, ay + 9, 5, 0xE9DDB0, .7)
        ..bola(ax + 8, ay - 14, 3.5, 0xE9DDB0, .7);
      for (var k = 0; k < 46; k++) {
        p.bola((k * 197.3) % l, 390 - h + (k * 83.7) % (h * .62), 1 + (k % 3) * .5, 0xFFFFFF, .45 + .4 * sin(t * 1.6 + k));
      }
    }
  }
  if (!agua && mundo != 1 && !noite) {
    for (var k = 0; k < 5; k++) {
      final x = (k * 330 + t * (5 + k % 3 * 2) - camX * .08) % (l + 340) - 170;
      _nuvem(p, x, 390 - h + h * (.12 + (k * 37 % 30) / 100), .75 + (k % 3) * .28, mundo == 5 ? 0xFFF3EE : 0xFFFFFF);
    }
  }
  for (final (k, v) in const [.12, .26, .46].indexed) {
    final pic = _camadas[(mundo, agua, k, j)] ??= _gravar((q) => _camada(Lapis(q), mundo, agua, k, m));
    final desl = (camX * v) % _larg;
    c
      ..save()
      ..translate(-desl, -camY * v * .6);
    for (var x = 0.0; x < l + desl; x += _larg) {
      c
        ..drawPicture(pic)
        ..translate(_larg, 0);
    }
    c.restore();
  }
}

/// Uma linha de morros que emenda com ela mesma.
Path _serra(double y, double a, int ondas, double fase, {double bico = 0}) {
  final f = Path()..moveTo(-2, 1000);
  for (var x = -2.0; x <= _larg + 14; x += 12) {
    final q = 2 * pi * x / _larg;
    final onda = bico > 0 ? 1 - 2 * (((x / _larg * ondas + fase) % 1) - .5).abs() * 2 : sin(q * ondas + fase);
    f.lineTo(x, y - a * onda - a * .38 * sin(q * (ondas * 2 + 1) + fase * 2));
  }
  return f
    ..lineTo(_larg + 14, 1000)
    ..close();
}

void _camada(Lapis p, int mundo, bool agua, int k, Paleta m) {
  final cor = [m.longe, m.meio, m.perto][k], r = Random(mundo * 10 + k + (agua ? 99 : 0));
  // só o que cabe inteiro na faixa, para emendar sem corte
  void espalhar(int q, void Function(double x, double s) f) {
    for (var i = 0; i < q; i++) {
      f(70 + (_larg - 140) * (i + .25 + r.nextDouble() * .5) / q, .8 + r.nextDouble() * .5);
    }
  }

  double alto(double x, double y, double a, int ondas, double fase) => y - a * sin(2 * pi * x / _larg * ondas + fase) - a * .38 * sin(2 * pi * x / _larg * (ondas * 2 + 1) + fase * 2);
  void arvoredo(double y, double a, int ondas, double fase, int q, void Function(double, double, double) f) => espalhar(q, (x, s) => f(x, alto(x, y, a, ondas, fase) + 6, s));
  final (y, a, ondas, fase) = [(205.0, 38.0, 2, .6), (252.0, 28.0, 3, 2.1), (300.0, 20.0, 4, 4.0)][k];

  if (agua) {
    arvoredo(y + 30, a, ondas, fase, 9, (x, yy, s) {
      for (var j = -2; j <= 2; j++) {
        p.tracos(Path()..moveTo(x, yy)..quadraticBezierTo(x + j * 12, yy - 40 * s, x + j * 17 * s, yy - 78 * s + j.abs() * 14), cor, 11 - k * 2.0);
      }
    });
    p.luz(_serra(y + 30, a, ondas, fase), cor, fundo(cor, .2));
    return;
  }
  switch (mundo) {
    case 1:
      // cristais que brilham lá no fundo, em cima e embaixo
      espalhar(11, (x, s) {
        final h = (70 + r.nextDouble() * 90) * s;
        p.luz(Path()..addPolygon([Offset(x - 24 * s, -700), Offset(x + 24 * s, -700), Offset(x + 20 * s, h * .4), Offset(x, h + k * 14), Offset(x - 20 * s, h * .4)], true), fundo(cor, .2), cor);
      });
      arvoredo(y + 20, a, ondas, fase, 6, (x, yy, s) => _cristal(p, x, yy, s * (1.5 - k * .3), mistura(const [0x7C5CD0, 0x4BB7D8, 0xC66BD6][r.nextInt(3)], cor, .45 - k * .1)));
      p.luz(_serra(y + 20, a, ondas, fase), claro(cor, .1), fundo(cor, .25));
    case 3:
      if (k == 0) {
        final f = _serra(178, 74, 3, .2, bico: 1);
        p.luz(f, 0xFFFFFF, cor);
        p.luz(_serra(214, 52, 5, .55, bico: 1), claro(cor, .45), cor);
      } else {
        arvoredo(y, a, ondas, fase, 9 + k * 2, (x, yy, s) => _pinheiro(p, x, yy, s * (.8 + k * .2), fundo(cor, .12), claro(cor, .55)));
        p.luz(_serra(y, a, ondas, fase), claro(cor, .5), cor);
      }
    case 4:
      arvoredo(y, a, ondas, fase, 7 + k, (x, yy, s) {
        final t = 9.0 + k * 3;
        p
          ..tracos(Path()..moveTo(x, yy)..quadraticBezierTo(x + 14 * s, yy - 80, x - 4, yy - 150 * s), cor, t)
          ..tracos(Path()..moveTo(x + 5, yy - 78)..quadraticBezierTo(x + 34, yy - 100, x + 44, yy - 130), cor, t * .5)
          ..bola(x - 6, yy - 160 * s, 44 * s, cor)
          ..bola(x + 34, yy - 144 * s, 32 * s, cor)
          ..bola(x - 42, yy - 140 * s, 30 * s, cor);
      });
      p.luz(_serra(y, a, ondas, fase), cor, fundo(cor, .3));
    case 5:
      if (k == 0) {
        for (final (x, s) in const [(330.0, 1.0), (980.0, .78)]) {
          _castelo(p, x, 215, s, cor);
        }
      }
      // bancos de nuvem
      for (var i = 0; i < 15; i++) {
        p.bola(i * _larg / 14, y + 24 + (i % 3) * 9, 62 + (i % 3) * 14, claro(cor, .18));
      }
      p.luz(Path()..addRect(Rect.fromLTWH(-2, y + 24, _larg + 4, 700)), claro(cor, .18), cor);
    case 2:
      if (k == 0) {
        for (final x in const [260.0, 820.0, 1160.0]) {
          p.luz(Path()..addOval(Rect.fromCenter(center: Offset(x, 262), width: 230, height: 120)), claro(0x7CCFA0, .2), 0x69B9A8);
        }
        p.luz(Path()..addRect(const Rect.fromLTWH(-2, 250, _larg + 4, 700)), 0x8FE3F0, 0x3FB3D8);
      } else if (k == 1) {
        final f = Path()..moveTo(-2, 282);
        for (var x = 0; x < 20; x++) {
          f.relativeQuadraticBezierTo(_larg / 40, -12, (_larg + 4) / 20, 0);
        }
        f
          ..lineTo(_larg + 4, 1000)
          ..lineTo(-2, 1000)
          ..close();
        p.luz(f, 0x6BD3EA, 0x2E9DCB);
        p.tracos(Path()..addPath(f, Offset.zero), 0xFFFFFF, 3, .35);
      } else {
        arvoredo(330, 10, 4, fase, 6, (x, yy, s) => _palmeira(p, x, yy, s * .9, 0xB98A5A, 0x3FA886));
        p.luz(_serra(330, 10, 4, fase), 0xFBE3A6, 0xE3B873);
      }
    default:
      if (k > 0) {
        arvoredo(y, a, ondas, fase, 8 + k * 3, (x, yy, s) {
          final v = fundo(cor, .1 + k * .03);
          p
            ..caixa(x - 3, yy - 26 * s, 6, 30 * s, fundo(cor, .3))
            ..bola(x, yy - 42 * s, 23 * s, v)
            ..bola(x - 7, yy - 48 * s, 12 * s, claro(v, .14));
        });
      }
      p.luz(_serra(y, a, ondas, fase), claro(cor, .22), cor);
  }
}

void _nuvem(Lapis p, double x, double y, double s, int cor) => p.em(x, y, sx: s, () {
      final f = Path()..addRRect(RRect.fromLTRBR(-46, -4, 46, 18, const Radius.circular(11)));
      for (final (o, r) in const [(Offset(-22, -4), 18.0), (Offset(2, -14), 24.0), (Offset(26, -4), 17.0)]) {
        f.addOval(Rect.fromCircle(center: o, radius: r));
      }
      f.fillType = PathFillType.nonZero;
      p.luz(f, cor, mistura(cor, 0xBBD4F0, .25), .88);
    });

void _castelo(Lapis p, double x, double y, double s, int cor) => p.em(x, y, sx: s, () {
      final base = claro(cor, .3), teto = fundo(cor, .16);
      for (final (dx, l, h) in const [(-96.0, 34.0, 96.0), (-50.0, 42.0, 150.0), (0.0, 54.0, 200.0), (56.0, 42.0, 138.0), (100.0, 32.0, 92.0)]) {
        p
          ..luz(Path()..addRect(Rect.fromLTWH(dx - l / 2, -h + 40, l, h + 40)), base, cor)
          ..forma(Path()..addPolygon([Offset(dx - l / 2 - 7, -h + 42), Offset(dx, -h - 24), Offset(dx + l / 2 + 7, -h + 42)], true), teto)
          ..caixa(dx - 5, -h + 62, 10, 17, 0xFFE9A8, 5, .9);
      }
    });

void _cristal(Lapis p, double x, double y, double s, int cor) => p.em(x, y, sx: s, () {
      for (final (dx, l, h, g) in const [(-15.0, 11.0, 34.0, -18.0), (14.0, 12.0, 40.0, 16.0), (0.0, 15.0, 58.0, 0.0)]) {
        p.em(dx, 2, gira: g, () {
          p
            ..luz(Path()..addPolygon([Offset(-l, 0), Offset(-l, -h * .7), Offset(0, -h), Offset(l, -h * .7), Offset(l, 0)], true), claro(cor, .5), cor)
            ..forma(Path()..addPolygon([Offset(-l, 0), Offset(-l, -h * .7), Offset(0, -h), Offset(-l * .2, -h * .62), Offset(-l * .2, 0)], true), 0xFFFFFF, .28);
        });
      }
    });

void _pinheiro(Lapis p, double x, double y, double s, int cor, int neve) => p.em(x, y, sx: s, () {
      p.caixa(-4, -14, 8, 18, 0x7A5A66, 3);
      for (final (b, l) in const [(-10.0, 30.0), (-32.0, 24.0), (-52.0, 17.0)]) {
        p
          ..luz(Path()..moveTo(-l, b)..quadraticBezierTo(0, b + 9, l, b)..lineTo(0, b - 38)..close(), claro(cor, .1), fundo(cor, .12))
          ..forma(Path()..moveTo(-l * .48, b - 20)..quadraticBezierTo(-l * .2, b - 11, 0, b - 18)..quadraticBezierTo(l * .2, b - 11, l * .48, b - 20)..lineTo(0, b - 38)..close(), neve);
      }
    });

void _palmeira(Lapis p, double x, double y, double s, int tronco, int folha) => p.em(x, y, sx: s, () {
      p.tracos(Path()..moveTo(0, 0)..quadraticBezierTo(4, -50, 20, -92), tronco, 9);
      for (final (dx, dy) in const [(-42.0, 8.0), (-34.0, -24.0), (-4.0, -38.0), (32.0, -26.0), (44.0, 6.0)]) {
        p.forma(Path()..moveTo(20, -92)..quadraticBezierTo(20 + dx * .5, -104 + dy * .7, 20 + dx, -90 + dy)..quadraticBezierTo(20 + dx * .55, -88 + dy * .2, 20, -84)..close(), dy < -20 ? claro(folha, .12) : folha);
      }
      p
        ..bola(16, -84, 5, 0x8A5A3B)
        ..bola(25, -83, 5, 0x9A6A43);
    });

void _arvore(Lapis p, double x, double y, double s) => p.em(x, y, sx: s, () {
      p
        ..oval(0, 1, 30, 5, 0x1E4D2B, a: .18)
        ..luz(Path()..addRRect(RRect.fromLTRBR(-7, -38, 7, 2, const Radius.circular(4))), 0xA9744A, 0x7B4A3E)
        ..esfera(-18, -46, 21, 20, 0x3FA45A)
        ..esfera(18, -46, 21, 20, 0x3C9E57)
        ..esfera(0, -68, 28, 26, 0x52BA66)
        ..oval(-9, -79, 11, 6, 0xC6F59A, a: .55, gira: -22);
      for (final (fx, fy) in const [(-17.0, -40.0), (14.0, -62.0), (20.0, -38.0)]) {
        p.esfera(fx, fy, 3.6, 3.6, 0xFF6F7D);
      }
    });

void _flor(Lapis p, double x, double y, int cor, double s) => p.em(x, y, sx: s, () {
      p
        ..risco('M0 0Q2 -9 0 -18', 0x3F9E4F, 2.6)
        ..oval(5, -6, 5, 2.4, 0x63BD5F, gira: -28);
      for (var k = 0; k < 5; k++) {
        p.bola(6 * cos(k * 1.2566 - 1.57), -22 + 6 * sin(k * 1.2566 - 1.57), 4.8, k.isEven ? cor : claro(cor, .18));
      }
      p.bola(0, -22, 3.8, 0xFFCF4A);
    });

void _cogumelo(Lapis p, double x, double y, double s, int cor) => p.em(x, y, sx: s, () {
      p
        ..brilho(0, -18, 34, cor, .4)
        ..caixa(-4, -14, 8, 15, 0xEADFF7, 4)
        ..luz(Path()..moveTo(-16, -12)..quadraticBezierTo(-14, -31, 0, -31)..quadraticBezierTo(14, -31, 16, -12)..quadraticBezierTo(0, -7, -16, -12)..close(), claro(cor, .35), cor)
        ..bola(-5, -21, 2.6, 0xFFFFFF, .85)
        ..bola(5, -18, 2, 0xFFFFFF, .85);
    });

void _coral(Lapis p, double x, double y, double s, int cor) => p.em(x, y, sx: s, () {
      for (final d in const ['M0 0V-34', 'M0 -12Q-16 -14 -16 -30', 'M0 -18Q15 -20 15 -40', 'M-16 -24Q-24 -28 -24 -38']) {
        p
          ..risco(d, fundo(cor, .15), 9)
          ..risco(d, claro(cor, .12), 5);
      }
    });

void _alga(Lapis p, double x, double y, double s) {
  for (final (dx, h) in const [(-8.0, 46.0), (0.0, 66.0), (9.0, 38.0)]) {
    p.tracos(Path()..moveTo(x + dx, y)..cubicTo(x + dx + 10, y - h * .35 * s, x + dx - 12, y - h * .65 * s, x + dx + 4, y - h * s), dx == 0 ? 0x3CC28A : 0x2A9E78, 6);
  }
}

/// Pedaço de chão, bloco ou ponte, com a cara do mundo.
void _piso(Lapis p, Piso s, int mundo, bool agua, Paleta m) {
  final r = Random(s.x.toInt() + s.y.toInt() * 3), nuvem = mundo == 5;
  final ponte = s.tipo == TipoPiso.ponte, h = ponte ? 26.0 : min(s.h, 420.0);
  final teto = s.tipo == TipoPiso.bloco && s.y < 0 && agua;
  final corpo = Path()..addRRect(RRect.fromRectAndCorners(Rect.fromLTWH(s.x, s.y, s.l, h), topLeft: const Radius.circular(14), topRight: const Radius.circular(14), bottomLeft: Radius.circular(ponte || s.h < 300 ? 14 : 0), bottomRight: Radius.circular(ponte || s.h < 300 ? 14 : 0)));
  if (ponte && nuvem) {
    for (var k = 0; k <= 3; k++) {
      p.esfera(s.x + 10 + (s.l - 20) * k / 3, s.y + 12 + (k.isOdd ? 4 : 0), 19, 14, 0xFFF6FB, .12);
    }
    p.caixa(s.x, s.y, s.l, 9, 0xFFFFFF, 5);
    return;
  }
  p.c.drawPath(
      corpo,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF000000 | m.terra), Color(0xFF000000 | (ponte ? fundo(m.terra, .2) : m.terraFunda))])
            .createShader(Rect.fromLTWH(s.x, s.y, s.l, ponte ? 26 : 130)));
  if (!ponte) {
    // pedrinhas e veios na terra
    for (var k = 0; k < s.l * min(h, 120) / 3600; k++) {
      final x = s.x + 14 + r.nextDouble() * max(1, s.l - 28), y = s.y + 32 + r.nextDouble() * max(1, min(h, 120) - 44), rr = 4 + r.nextDouble() * 6;
      if (mundo == 1) {
        p.em(x, y, gira: r.nextDouble() * 90, sx: rr / 9, () => p.forma(Path()..addPolygon(const [Offset(0, -9), Offset(6, 0), Offset(0, 9), Offset(-6, 0)], true), const [0x9BF0FF, 0xE9A7FF, 0xC9A7FF][r.nextInt(3)], .8));
      } else {
        p
          ..oval(x, y, rr, rr * .62, fundo(m.terra, .22), a: .55)
          ..oval(x - 1, y - 1.4, rr * .7, rr * .3, claro(m.terra, .3), a: .5);
      }
    }
  }
  if (teto) return;
  // a cobertura: grama, areia, neve, musgo ou nuvem, com pingos redondos
  final q = max(1, (s.l / 24).round()), passo = s.l / q, fundoCapa = ponte ? 11.0 : 15.0;
  final capa = Path()
    ..moveTo(s.x - 2, s.y + 9)
    ..quadraticBezierTo(s.x - 2, s.y - 2, s.x + 12, s.y - 2)
    ..lineTo(s.fim - 12, s.y - 2)
    ..quadraticBezierTo(s.fim + 2, s.y - 2, s.fim + 2, s.y + 9)
    ..lineTo(s.fim + 2, s.y + fundoCapa);
  for (var k = q - 1; k >= 0; k--) {
    final f = fundoCapa + 7 + r.nextDouble() * (ponte ? 4 : 10);
    capa.quadraticBezierTo(s.x + passo * (k + .5), s.y + f + 6, s.x + passo * k - (k == 0 ? 2 : 0), s.y + fundoCapa - 2);
  }
  capa.close();
  p
    ..forma(capa.shift(const Offset(0, 3)), fundo(m.terra, .35), .35)
    ..luz(capa, m.topoLuz, m.topo)
    ..caixa(s.x + 8, s.y, s.l - 16, 3, 0xFFFFFF, 1.5, .45);
  if (nuvem) {
    for (var k = 0; k < s.l / 46; k++) {
      p.esfera(s.x + 20 + k * 46.0 + r.nextDouble() * 12, s.y + 15, 20, 11, 0xFFFFFF, .07);
    }
  }
}

void _mar(Lapis p, double de, double ate, Paleta m, int mundo) {
  if (mundo == 5) {
    for (var k = (de / 54).floor() - 2; k * 54 < ate + 54; k++) {
      p.esfera(k * 54 + 27, 372 + (k % 3) * 7, 48, 28, 0xFFF0F4, .1);
    }
    p.caixa(de, 380, ate - de + 2, 500, 0xFCE3EC);
    return;
  }
  p.luz(Path()..addRect(Rect.fromLTWH(de, 352, ate - de + 1, 500)), claro(m.agua, .18), fundo(m.agua, .45));
}

/// As ondas se mexem, então são desenhadas a cada quadro.
void desenharOndas(Canvas c, Fase f, double camX, double l, double t) {
  if (f.agua || f.mundo == 5) return;
  final m = paletaDe(f), de = (camX / 28).floor() * 28.0 - 56;
  for (final (k, y) in const [352.0, 358.0].indexed) {
    final o = Path()..moveTo(de, y + 40);
    o.lineTo(de, y);
    for (var x = de; x < camX + l + 56; x += 28) {
      o.relativeQuadraticBezierTo(14, -9 + sin(t * 2.4 + x * .05 + k * 2) * 5, 28, 0);
    }
    o
      ..relativeLineTo(0, 40)
      ..close();
    Lapis(c).luz(o, claro(m.agua, k == 0 ? .55 : .28), m.agua, k == 0 ? .6 : .95);
  }
}

/// Tudo o que fica parado, gravado em pedaços para só desenhar o que aparece.
const pedaco = 700.0;
ui.Picture gravarPedaco(Fase f, int k) => _gravar((c) {
      final p = Lapis(c), m = paletaDe(f), de = k * pedaco, ate = de + pedaco;
      c.clipRect(Rect.fromLTRB(de, -5000, ate + .6, 2000));
      if (!f.agua) _mar(p, de, ate, m, f.mundo);
      bool aqui(double a, double b) => b > de - 120 && a < ate + 120;
      bool livre(double x, double folga) =>
          f.molas.every((o) => (o.dx - x).abs() > 40 + folga) &&
          (x - f.bandeira).abs() > 34 + folga &&
          (x - f.mastro).abs() > 46 + folga &&
          f.perigos.every((o) => o.tipo != TipoPerigo.espinhos || x < o.x - 8 - folga || x > o.x + o.tam + 8 + folga) &&
          f.pisos.every((o) => o.tipo != TipoPiso.bloco || x < o.x - 12 - folga || x > o.fim + 12 + folga);
      for (final s in f.pisos) {
        if (s.tipo != TipoPiso.chao || !aqui(s.x, s.fim)) continue;
        final r = Random(s.x.toInt() + 31);
        for (var x = max(30.0, s.x + 44); x < min(s.fim - 40, f.largura); x += 120 + r.nextDouble() * 130) {
          final z = .85 + r.nextDouble() * .4, sorte = r.nextInt(3);
          if (!aqui(x, x) || !livre(x, 16)) continue;
          if (f.agua) {
            sorte == 0 ? _alga(p, x, s.y + 2, z) : _coral(p, x, s.y + 2, z, const [0xFF7B8A, 0xFF9D4D, 0xC77BEA][r.nextInt(3)]);
            continue;
          }
          switch (f.mundo) {
            case 0:
              _arvore(p, x, s.y + 2, z);
            case 1:
              _cristal(p, x, s.y + 2, z * (sorte == 0 ? 1.1 : .7), const [0x5FD3E8, 0xB27BF0, 0xF07BC8][sorte]);
            case 2:
              sorte < 2 ? _palmeira(p, x, s.y + 2, z, 0xB98A5A, 0x43B37E) : _coral(p, x, s.y + 2, z * .6, 0xFF8A7B);
            case 3:
              _pinheiro(p, x, s.y + 2, z * 1.15, 0x4E8F8A, 0xFFFFFF);
            case 4:
              _cogumelo(p, x, s.y + 2, z * (sorte == 0 ? 1.7 : 1), const [0x7BE0FF, 0xF07BD8, 0x9BF08A][sorte]);
            default:
              // colunas do castelo
              p
                ..luz(Path()..addRect(Rect.fromLTWH(x - 10, s.y - 74 * z, 20, 76 * z)), 0xFFF9F2, 0xEBC9DB)
                ..risco('M${x - 4} ${s.y - 64 * z}V${s.y - 8}M${x + 4} ${s.y - 64 * z}V${s.y - 8}', 0xD9AEC8, 2)
                ..caixa(x - 16, s.y - 80 * z, 32, 9, 0xFFE2A6, 3)
                ..caixa(x - 16, s.y - 7, 32, 9, 0xFFE2A6, 3);
          }
        }
      }
      for (final s in f.pisos) {
        if ((s.tipo == TipoPiso.chao || s.tipo == TipoPiso.bloco || s.tipo == TipoPiso.ponte) && aqui(s.x, s.fim)) _piso(p, s, f.mundo, f.agua, m);
      }
      if (f.agua) return;
      // enfeites pequenos na frente
      const flores = [0xFF7EB6, 0x8B7CF6, 0xFF9D4D, 0xFFFFFF, 0xFF5A7A];
      for (final s in f.pisos) {
        if (s.tipo != TipoPiso.chao || !aqui(s.x, s.fim)) continue;
        final r = Random(s.x.toInt() + 7);
        for (var x = max(20.0, s.x + 22); x < min(s.fim - 18, f.largura); x += 46 + r.nextDouble() * 80) {
          final z = .8 + r.nextDouble() * .35, q = r.nextInt(5);
          if (!aqui(x, x) || !livre(x, 0)) continue;
          switch (f.mundo) {
            case 0:
              _flor(p, x, s.y + 1, flores[q], z);
            case 1:
              _cristal(p, x, s.y + 2, .24 * z, const [0x5FD3E8, 0xB27BF0][q % 2]);
            case 2:
              p
                ..luz(Path()..moveTo(x - 8, s.y)..quadraticBezierTo(x - 9, s.y - 13, x, s.y - 13)..quadraticBezierTo(x + 9, s.y - 13, x + 8, s.y)..close(), 0xFFFFFF, flores[q])
                ..risco('M${x - 3} ${s.y - 2}L${x - 4} ${s.y - 9}M${x + 3} ${s.y - 2}L${x + 4} ${s.y - 9}', fundo(flores[q], .2), 1.2, .6);
            case 3:
              p.esfera(x, s.y + 1, 13 * z, 7 * z, 0xFFFFFF, .1);
            case 4:
              p.tracos(Path()..moveTo(x, s.y)..quadraticBezierTo(x - 3, s.y - 9, x - 8, s.y - 13)..moveTo(x, s.y)..quadraticBezierTo(x + 2, s.y - 10, x + 7, s.y - 16), 0x4FC79A, 2.6);
            default:
              p.esfera(x, s.y + 2, 15 * z, 8 * z, 0xFFFFFF, .08);
          }
        }
      }
    });

/// Pétalas, faíscas, bolhas, neve, folhas ou brilhos que passeiam pelo ar.
void desenharAr(Canvas c, Fase f, double camX, double l, double h, double t) {
  final p = Lapis(c), topo = 390 - h;
  for (var k = 0; k < 26; k++) {
    final s = .6 + (k * 37 % 50) / 60, sobe = f.agua || f.mundo == 1 || f.mundo == 4;
    final anda = t * (14 + k % 5 * 7) * (sobe ? -1 : 1);
    final x = (k * 173.3 - camX * (.5 + s * .5) + sin(t * .8 + k) * 22 + (f.mundo == 5 ? t * 40 : 0)) % (l + 40) - 20;
    final y = topo + (k * 97.7 + anda) % (h + 30) - 15;
    if (f.agua) {
      p
        ..bola(x, y, 4 * s, 0xE6FAFF, .22)
        ..bola(x - 1, y - 1.4, 1.3 * s, 0xFFFFFF, .7);
    } else {
      switch (f.mundo) {
        case 0:
          p.oval(x, y, 4.4 * s, 2.6 * s, const [0xFFC1DA, 0xFFFFFF, 0xFFE08A][k % 3], a: .75, gira: t * 70 + k * 40);
        case 3:
          p.bola(x, y, 2.7 * s, 0xFFFFFF, .85);
        case 2:
          if (k < 8) p.bola(x, y, 2 * s, 0xFFFFFF, .5);
        case 5:
          p.bola(x, y, 1.9 * s, 0xFFF3B8, .5 + .4 * sin(t * 3 + k));
        default:
          final a = .35 + .35 * sin(t * 2 + k * 1.7), cor = f.mundo == 1 ? 0xB9F4FF : 0xE9FF9A;
          p
            ..bola(x, y, 5 * s, cor, a * .3)
            ..bola(x, y, 1.9 * s, cor, a + .2);
      }
    }
  }
}

/// A parede da torre, com janelinhas acesas, atrás dos degraus.
void desenharTorre(Canvas c, Fase f, double camY, double h, double t) {
  final p = Lapis(c), m = paletaDe(f), topo = f.altoMastro! - 250, de = max(topo, camY + 390 - h - 20), ate = min(304.0, camY + 410);
  if (ate <= de) return;
  final cor = mistura(m.terra, m.meio, .3);
  p
    ..c.drawRect(Rect.fromLTRB(96, de, 804, ate), Paint()..shader = LinearGradient(colors: [Color(0xFF000000 | fundo(cor, .22)), Color(0xFF000000 | claro(cor, .22)), Color(0xFF000000 | fundo(cor, .22))]).createShader(const Rect.fromLTRB(96, 0, 804, 1)))
    ..caixa(84, de, 20, ate - de, fundo(cor, .32))
    ..caixa(796, de, 20, ate - de, fundo(cor, .32));
  for (var k = (de / 46).floor(); k * 46 < ate; k++) {
    for (var i = 0; i < 4; i++) {
      final x = 130 + i * 180 + (k.isEven ? 0 : 84) + (k * 37 % 20), y = k * 46.0 + 8;
      if (y > de && y + 20 < ate) p.caixa(x.toDouble(), y, 62, 20, fundo(cor, .16), 6, .35);
    }
  }
  for (var k = (de / 260).floor(); k * 260 < ate; k++) {
    final y = k * 260.0 + 70;
    if (y < topo + 60 || y > 190) continue;
    for (final x in const [245.0, 655.0]) {
      final j = Path()..addRRect(RRect.fromRectAndCorners(Rect.fromCenter(center: Offset(x, y), width: 62, height: 92), topLeft: const Radius.circular(31), topRight: const Radius.circular(31), bottomLeft: const Radius.circular(6), bottomRight: const Radius.circular(6)));
      p
        ..brilho(x, y, 90, 0xFFE08A, .32 + .05 * sin(t * 2 + k + x))
        ..luz(j, 0xFFF3C0, 0xFFC069, .8)
        ..tracos(j, fundo(cor, .36), 7)
        ..risco('M$x ${y - 44}V${y + 44}M${x - 29} ${y}H${x + 29}', fundo(cor, .36), 4);
    }
  }
  // as ameias lá no alto
  if (de <= topo + 1) {
    for (var x = 88.0; x < 800; x += 76) {
      p.caixa(x, topo - 26, 48, 34, fundo(cor, .2), 7);
    }
  }
}
