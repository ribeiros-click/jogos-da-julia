import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import 'regras.dart';

/// Cores de cada lugar: grama, quadradinho mais claro, beirada e enfeites de fora.
const _lugares = [
  (Color(0xFF63BF74), Color(0xFF72CB82), Color(0xFFA8743F), ['🌷', '🌼', '🌳']),
  (Color(0xFF5FC29B), Color(0xFF70CEA9), Color(0xFFD9A766), ['🌴', '🐚', '⛱️']),
  (Color(0xFF8CCBB8), Color(0xFF9AD6C4), Color(0xFF6F8FB8), ['🌲', '⛄', '❄️']),
  (Color(0xFF7FCB8F), Color(0xFF8FD79E), Color(0xFFD9508F), ['🍭', '🧁', '🍬']),
];

const _coresBola = [Color(0xFF8B7CF6), Color(0xFFFF7EB6)];

class CampoPainter extends CustomPainter {
  final Campo c;
  final List<Bolinha> bolas;
  final int vez;
  final (double, double)? mira;
  final bool pronta;
  CampoPainter(this.c, this.bolas, this.vez, this.mira, this.pronta);

  /// O que não se mexe é gravado uma vez só por buraco.
  static (int, ui.Picture)? _fundo;

  static Path _forma(String l, double x, double y) {
    final a = Offset(x, y), b = Offset(x + 1, y), d = Offset(x, y + 1), e = Offset(x + 1, y + 1);
    return Path()
      ..addPolygon(switch (l) { '1' => [b, e, d], '2' => [a, e, d], '3' => [a, b, e], '4' => [a, b, d], _ => [a, b, e, d] }, true);
  }

  static void _emoji(Canvas k, String s, Offset o, double tam) {
    final tp = TextPainter(text: TextSpan(text: s, style: const TextStyle(fontSize: 40)), textDirection: TextDirection.ltr)..layout();
    k.save();
    k.translate(o.dx, o.dy);
    k.scale(tam / 40);
    tp.paint(k, Offset(-tp.width / 2, -tp.height / 2));
    k.restore();
    tp.dispose();
  }

  ui.Picture _gravar() {
    final g = ui.PictureRecorder(), k = Canvas(g);
    final (grama, clara, beira, enfeites) = _lugares[c.lugar];
    final paredes = Path();
    for (final p in c.paredes) {
      paredes
        ..moveTo(p.a.x, p.a.y)
        ..lineTo(p.b.x, p.b.y);
    }
    Paint traco(Color cor, double w) => Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    k.drawPath(paredes.shift(const Offset(0, .1)), traco(const Color(0x334A2C5A), .34));
    k.drawPath(paredes, traco(beira, .3)); // metade fica embaixo da grama
    final sorte = Random(c.numero);
    for (var y = 0; y < c.altura; y++) {
      for (var x = 0; x < c.largura; x++) {
        final l = c.em(x, y);
        if (l == '#') {
          if (sorte.nextDouble() < .45) _emoji(k, enfeites[sorte.nextInt(3)], Offset(x + .5, y + .5), .55);
          continue;
        }
        final f = _forma(l, x.toDouble(), y.toDouble());
        k.drawPath(f, Paint()..color = (x + y).isEven ? grama : clara);
      }
    }
    void mancha(String l, Color cor, Color borda) {
      var todo = Path();
      for (var y = 0; y < c.altura; y++) {
        for (var x = 0; x < c.largura; x++) {
          if (c.em(x, y) == l) todo = Path.combine(PathOperation.union, todo, Path()..addRect(Rect.fromLTWH(x - .001, y - .001, 1.002, 1.002)));
        }
      }
      k.drawPath(todo, Paint()..color = cor);
      k.drawPath(todo, traco(borda, .08));
    }

    mancha('a', const Color(0xFFF6DDA0), const Color(0xFFE0BC6C));
    mancha('w', const Color(0xFF5DB7EE), const Color(0xFFBFE6FF));
    mancha('g', const Color(0xFFDDF4FF), const Color(0xFFFFFFFF));
    for (var y = 0; y < c.altura; y++) {
      for (var x = 0; x < c.largura; x++) {
        final o = Offset(x + .5, y + .5);
        switch (c.em(x, y)) {
          case 'a':
            for (final (a, b) in const [(-.25, -.2), (.2, .05), (-.1, .28)]) {
              k.drawCircle(o + Offset(a, b), .045, Paint()..color = const Color(0xFFD9B462));
            }
          case 'w':
            k.drawArc(Rect.fromCircle(center: o + const Offset(-.15, .12), radius: .17), pi, pi, false, traco(Colors.white70, .06));
            k.drawArc(Rect.fromCircle(center: o + const Offset(.19, .12), radius: .17), pi, pi, false, traco(Colors.white70, .06));
          case 'g':
            k.drawLine(o + const Offset(-.25, .2), o + const Offset(.1, -.2), traco(const Color(0xFFB6E0F5), .06));
            k.drawLine(o + const Offset(.05, .25), o + const Offset(.28, -.02), traco(const Color(0xFFB6E0F5), .06));
          case final l when '<>^v'.contains(l):
            k.save();
            k.translate(o.dx, o.dy);
            k.rotate(switch (l) { '>' => 0.0, 'v' => pi / 2, '<' => pi, _ => -pi / 2 });
            k.drawPath(
                Path()
                  ..moveTo(-.12, -.24)
                  ..lineTo(.14, 0)
                  ..lineTo(-.12, .24),
                traco(Colors.white.withValues(alpha: .75), .11));
            k.restore();
        }
      }
    }
    // buraco
    final h = Offset(c.copo.x, c.copo.y);
    k.drawCircle(h, Bolinha.raioCopo, Paint()..color = const Color(0xFF24452F));
    k.drawArc(Rect.fromCircle(center: h, radius: Bolinha.raioCopo), .2, pi - .4, false, traco(Colors.white54, .05));
    return g.endRecording();
  }

  void _moinho(Canvas k, P m, double tempo) {
    final o = Offset(m.x, m.y), a = Bolinha.giro(tempo), d = Offset(cos(a), sin(a)) * Bolinha.pa;
    Paint r(Color cor, double w) => Paint()
      ..color = cor
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    k.drawLine(o - d + const Offset(0, .1), o + d + const Offset(0, .1), r(const Color(0x404A2C5A), .22));
    k.drawLine(o - d, o + d, r(const Color(0xFF7C6CE0), .24));
    k.drawLine(o - d * .92, o + d * .92, r(const Color(0xFFFFFFFF), .07));
    k.drawCircle(o, .27, Paint()..color = const Color(0xFFD9478A));
    k.drawCircle(o, .13, Paint()..color = Cores.gold);
  }

  @override
  void paint(Canvas k, Size s) {
    final e = min(min(s.width / (c.largura + .5), s.height / (c.altura + .5)), 64.0);
    k.translate((s.width - c.largura * e) / 2, (s.height - c.altura * e) / 2);
    k.scale(e);
    if (_fundo?.$1 != c.numero) {
      _fundo?.$2.dispose();
      _fundo = (c.numero, _gravar());
    }
    k.drawPicture(_fundo!.$2);
    for (final g in c.gelatinas) {
      final o = Offset(g.x, g.y);
      k.drawCircle(o + const Offset(0, .07), .38, Paint()..color = const Color(0x404A2C5A));
      k.drawCircle(o, .37, Paint()..color = const Color(0xFFFF6FA9));
      k.drawCircle(o, .25, Paint()..color = const Color(0xFFFF9CC5));
      k.drawCircle(o + const Offset(-.11, -.13), .07, Paint()..color = Colors.white);
    }
    final m = mira;
    if (m != null) _linha(k, m);
    for (var i = 0; i < bolas.length; i++) {
      final b = bolas[i];
      if (b.dentro) continue;
      final o = Offset(b.pos.x, b.pos.y), minha = i == vez;
      if (pronta && minha && m == null) {
        final t = .5 + .5 * sin(b.tempo * 4);
        k.drawCircle(o, Bolinha.raio + .1 + .08 * t, Paint()..color = Colors.white.withValues(alpha: .35));
      }
      k.drawCircle(o + const Offset(.03, .06), Bolinha.raio, Paint()..color = const Color(0x554A2C5A));
      k.drawCircle(o, Bolinha.raio, Paint()..color = bolas.length == 1 ? Colors.white : _coresBola[i]);
      k.drawCircle(o + const Offset(-.06, -.07), .055, Paint()..color = bolas.length == 1 ? const Color(0xFFFFC2DC) : Colors.white);
    }
    for (final x in c.moinhos) {
      _moinho(k, x, bolas.first.tempo);
    }
    // bandeira por cima de tudo
    final h = Offset(c.copo.x, c.copo.y);
    k.drawLine(
        h,
        h - const Offset(0, .95),
        Paint()
          ..color = Colors.white
          ..strokeWidth = .08
          ..strokeCap = StrokeCap.round);
    k.drawPath(
        Path()
          ..moveTo(h.dx + .03, h.dy - .97)
          ..lineTo(h.dx + .55, h.dy - .76)
          ..lineTo(h.dx + .03, h.dy - .55)
          ..close(),
        Paint()..color = const Color(0xFFFF4F8F));
  }

  /// O começo do caminho, até a primeira parede, e o elástico para trás.
  void _linha(Canvas k, (double, double) m) {
    final (ang, forca) = m;
    final b = bolas[vez], o = Offset(b.pos.x, b.pos.y);
    final cor = Color.lerp(Cores.gold, Cores.red, forca)!;
    k.drawLine(
        o,
        o - Offset.fromDirection(ang, .35 + forca * 1.5),
        Paint()
          ..color = cor
          ..strokeWidth = .16
          ..strokeCap = StrokeCap.round);
    final f = Bolinha(c, onde: b.pos, tempo: b.tempo)..bater(ang, forca);
    for (var i = 1; i < 130; i++) {
      final l = f.andar();
      if (l != Lance.nada || f.parada) break;
      if (i % 9 == 0) k.drawCircle(Offset(f.pos.x, f.pos.y), .085 * (1 - i / 200), Paint()..color = Colors.white.withValues(alpha: 1 - i / 160));
    }
  }

  @override
  bool shouldRepaint(CampoPainter o) => true;
}
