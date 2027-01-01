import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../junta/bichos.dart' show desenharBicho;
import 'regras.dart';

const _tinta = Color(0xFF4A2C5A);

/// Como o corpo está. Tudo no zero (ou no um) é o filhote em pé, de frente.
class Pose {
  /// Para o lado e para cima, em cabeças.
  final double x, alto;

  /// Quanto rodou, e quanto está largo e comprido.
  final double giro, largura, altura;

  /// Inclinação da cabeça e dos braços (0 para baixo, perto de 3 para cima).
  final double cabeca, esquerdo, direito;

  /// Olhos abertos de 0 a 1.
  final double olhos;
  const Pose({this.x = 0, this.alto = 0, this.giro = 0, this.largura = 1, this.altura = 1, this.cabeca = 0, this.esquerdo = 0, this.direito = 0, this.olhos = 1});
}

/// Parado, respirando e piscando de vez em quando.
Pose poseParado(double t, {bool calmo = false}) => calmo
    ? const Pose()
    : Pose(altura: 1 + .018 * sin(t * 2.6), cabeca: .05 * sin(t * 1.1), esquerdo: .12 + .06 * sin(t * 2.6), direito: .12 + .06 * sin(t * 2.6), olhos: t % 4.3 < .14 ? 0 : 1);

Pose poseFeliz(double t) =>
    Pose(alto: .35 * sin(t * 9).abs(), esquerdo: 2.2 + .3 * sin(t * 18), direito: 2.2 - .3 * sin(t * 18), cabeca: .08 * sin(t * 9));

/// O truque [i] no momento [p], de 0 a 1.
Pose poseTruque(int i, double p) {
  final meio = (sin(pi * p) * 1.8).clamp(0.0, 1.0); // vai, fica e volta
  return switch (i) {
    0 => Pose(alto: 1.1 * sin(2 * pi * p).abs(), esquerdo: 2.4 * meio, direito: 2.4 * meio),
    1 => Pose(altura: 1 - .3 * meio, largura: 1 + .1 * meio, esquerdo: .5 * meio, direito: .5 * meio),
    2 => Pose(direito: meio * (1.5 + .2 * sin(p * 30)), cabeca: .12 * meio),
    3 => Pose(giro: 4 * pi * p, x: .9 * sin(2 * pi * p), esquerdo: 1.2 * meio, direito: 1.2 * meio),
    4 => Pose(largura: cos(6 * pi * p), esquerdo: 1.3 * meio, direito: 1.3 * meio),
    5 => Pose(direito: meio * (2.5 + .4 * sin(p * 40)), cabeca: -.1 * meio),
    6 => Pose(
        x: .45 * sin(p * 6 * pi), alto: .2 * sin(p * 12 * pi).abs(), cabeca: .18 * sin(p * 6 * pi), //
        esquerdo: meio * (1.6 + sin(p * 6 * pi)), direito: meio * (1.6 - sin(p * 6 * pi))),
    7 => Pose(giro: pi / 2 * meio, alto: -.15 * meio, olhos: p > .25 && p < .75 ? 0 : 1),
    8 => Pose(giro: .22 * meio, altura: 1 - .1 * meio, cabeca: .3 * meio, direito: 1.1 * meio, olhos: p > .25 && p < .75 ? 0 : 1),
    9 => Pose(giro: .12 * sin(p * 6 * pi), esquerdo: 1.6 * meio, direito: 1.6 * meio),
    10 => Pose(largura: 1 - .98 * meio, altura: 1 - .98 * meio, esquerdo: 2, direito: 2),
    _ => Pose(direito: p < .45 ? 2.7 * meio : 1.5 * meio, cabeca: .15 * meio, olhos: p > .1 && p < .45 ? 0 : 1),
  };
}

/// Cor do corpo, da barriga, das patas e a borda.
(Color, Color, Color, Color) _cores(Especie e) => switch (e) {
      Especie.panda => (const Color(0xFFFCFCFF), const Color(0xFFFFFFFF), const Color(0xFF3B3448), const Color(0xFFB9B9CC)),
      Especie.gato => (const Color(0xFFA9A3BE), const Color(0xFFEFECF8), const Color(0xFFA9A3BE), const Color(0xFF7D769A)),
      Especie.cachorro => (const Color(0xFFC98D5B), const Color(0xFFFFEBD2), const Color(0xFFC98D5B), const Color(0xFF93602F)),
      Especie.coelho => (const Color(0xFFFFF6F2), const Color(0xFFFFFFFF), const Color(0xFFFFF6F2), const Color(0xFFE0BFC9)),
      Especie.raposa => (const Color(0xFFFF8E3C), const Color(0xFFFFF6EA), const Color(0xFF5A3A33), const Color(0xFFCF6217)),
      Especie.coruja => (const Color(0xFF9C7BD1), const Color(0xFFF3E8FF), const Color(0xFFFFB03B), const Color(0xFF6E4FA6)),
    };

Paint _p(Color c) => Paint()..color = c;
Paint _l(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void _oval(Canvas c, double x, double y, double rx, double ry, Color cor, [double a = 0]) {
  c.save();
  c.translate(x, y);
  c.rotate(a);
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2), _p(cor));
  c.restore();
}

/// Desenha o filhote em pé com o chão no zero. A cabeça tem raio 1 e ele
/// inteiro mede perto de 3,3.
void desenharFilhote(Canvas c, Especie e, {Pose pose = const Pose(), Iterable<Enfeite> usando = const []}) {
  final (corpo, barriga, pata, borda) = _cores(e);
  final no = {for (final x in usando) x.onde: x};
  if (no[Onde.cama] case final cama?) _cama(c, cama);
  c.save();
  c.translate(pose.x, -pose.alto);
  c.translate(0, -1.3);
  c.rotate(pose.giro);
  c.translate(0, 1.3);
  c.scale(pose.largura, pose.altura);

  // cauda
  switch (e) {
    case Especie.gato:
      c.drawPath(Path()..moveTo(.5, -.35)..cubicTo(1.3, -.2, 1.35, -.9, 1.0, -1.25), _l(borda, .26));
      c.drawPath(Path()..moveTo(.5, -.35)..cubicTo(1.3, -.2, 1.35, -.9, 1.0, -1.25), _l(corpo, .17));
    case Especie.raposa:
      _oval(c, .95, -.75, .36, .68, borda, .5);
      _oval(c, .95, -.75, .3, .62, corpo, .5);
      _oval(c, 1.16, -1.12, .2, .28, const Color(0xFFFFF6EA), .5);
    case Especie.cachorro:
      c.drawLine(const Offset(.55, -.5), const Offset(1.0, -.85), _l(borda, .24));
      c.drawLine(const Offset(.55, -.5), const Offset(1.0, -.85), _l(corpo, .15));
    case Especie.coelho:
      c.drawCircle(const Offset(.68, -.4), .24, _p(borda));
      c.drawCircle(const Offset(.68, -.4), .19, _p(Colors.white));
    default:
  }
  for (final s in const [-1.0, 1.0]) {
    _oval(c, s * .36, -.13, .31, .17, borda);
    _oval(c, s * .36, -.14, .27, .13, pata);
  }
  _oval(c, 0, -.72, .76, .72, borda);
  _oval(c, 0, -.72, .7, .66, corpo);
  _oval(c, 0, -.6, .44, .46, barriga);
  if (e == Especie.coruja) {
    for (final (x, y) in const [(-.18, -.72), (.0, -.72), (.18, -.72), (-.09, -.52), (.09, -.52)]) {
      c.drawArc(Rect.fromCircle(center: Offset(x, y), radius: .08), 0, pi, false, _l(const Color(0xFFBFA0E8), .045));
    }
  }
  // braços, presos no ombro; erguidos, passam na frente da cabeça
  void bracos(bool erguidos) {
    for (final (s, a) in [(-1.0, pose.esquerdo), (1.0, pose.direito)]) {
      if ((a > 1.3) != erguidos) continue;
      c.save();
      c.translate(s * (erguidos ? .62 : .56), -1.02);
      c.rotate(-s * (.35 + a));
      final asa = e == Especie.coruja;
      _oval(c, 0, .33, asa ? .27 : .22, .42, borda);
      _oval(c, 0, .33, asa ? .22 : .17, .37, asa ? const Color(0xFF8765BF) : pata);
      c.restore();
    }
  }

  bracos(false);
  // cabeça
  c.save();
  c.translate(0, -1.12);
  c.rotate(pose.cabeca);
  c.translate(0, -.86);
  if (e == Especie.coruja) {
    _coruja(c, corpo, borda);
  } else {
    desenharBicho(c, switch (e) { Especie.coelho => 3, Especie.gato => 4, Especie.cachorro => 5, Especie.raposa => 6, _ => 7 });
  }
  if (pose.olhos < .5) _dormindo(c, e);
  if (no[Onde.olhos] case final x?) _olhos(c, x, e);
  if (no[Onde.cabeca] case final x?) _cabeca(c, x);
  if (no[Onde.pescoco] case final x?) _pescoco(c, x);
  c.restore();
  bracos(true);
  c.restore();
}

void _coruja(Canvas c, Color cor, Color borda) {
  for (final s in const [-1.0, 1.0]) {
    c.drawPath(
        Path()
          ..moveTo(s * .3, -.85)
          ..quadraticBezierTo(s * .8, -1.35, s * .95, -1.2)
          ..quadraticBezierTo(s * .98, -.7, s * .86, -.4)
          ..close(),
        _p(borda));
  }
  c.drawCircle(Offset.zero, 1, _p(borda));
  c.drawCircle(Offset.zero, .94, _p(cor));
  for (final s in const [-1.0, 1.0]) {
    c.drawCircle(Offset(s * .38, .02), .45, _p(const Color(0xFFF3E8FF)));
    c.drawCircle(Offset(s * .36, .02), .23, _p(const Color(0xFF33213F)));
    c.drawCircle(Offset(s * .36 - .08, -.07), .09, _p(Colors.white));
    _oval(c, s * .68, .42, .13, .08, const Color(0xA6FF8FA8));
  }
  c.drawPath(Path()..moveTo(-.13, .22)..lineTo(.13, .22)..lineTo(0, .48)..close(), _p(const Color(0xFFFFB03B)));
  c.drawArc(Rect.fromCircle(center: Offset.zero, radius: .76), pi * 1.12, pi * .22, false, _l(Colors.white54, .09));
}

/// Onde ficam os olhos, e a cor que os cobre quando fecham.
(double, double, double, Color, Color) _rosto(Especie e) => switch (e) {
      Especie.panda => (.38, -.04, .2, const Color(0xFF3B3448), const Color(0xFF3B3448)),
      Especie.coruja => (.36, .02, .26, const Color(0xFFF3E8FF), const Color(0xFFF3E8FF)),
      Especie.gato => (.42, -.06, .17, const Color(0xFFA9A3BE), const Color(0xFFA9A3BE)),
      Especie.cachorro => (.42, -.06, .17, const Color(0xFFC98D5B), const Color(0xFFA86C3B)),
      Especie.coelho => (.42, -.06, .17, const Color(0xFFFFF6F2), const Color(0xFFFFF6F2)),
      Especie.raposa => (.42, -.06, .17, const Color(0xFFFF8E3C), const Color(0xFFFF8E3C)),
    };

void _dormindo(Canvas c, Especie e) {
  final (x, y, r, a, b) = _rosto(e);
  for (final (s, cor) in [(-1.0, a), (1.0, b)]) {
    c.drawCircle(Offset(s * x, y), r, _p(cor));
    c.drawArc(Rect.fromCircle(center: Offset(s * x, y - .04), radius: .14), .25, pi - .5, false, _l(e == Especie.panda ? Colors.white : _tinta, .06));
  }
}

Path _coracao(double x, double y, double s) => Path()
  ..moveTo(x, y + s)
  ..cubicTo(x - s * 1.9, y - s * .2, x - s * .8, y - s * 1.4, x, y - s * .4)
  ..cubicTo(x + s * .8, y - s * 1.4, x + s * 1.9, y - s * .2, x, y + s);

void _olhos(Canvas c, Enfeite x, Especie e) {
  final (ex, ey, _, _, _) = _rosto(e);
  final cor = x == Enfeite.oculos ? const Color(0xFFD9478A) : (x == Enfeite.sol ? const Color(0xFF2F2A4A) : const Color(0xFFFF4F8F));
  final ponte = x == Enfeite.oculos ? ex - .29 : ex;
  c.drawLine(Offset(-ponte, ey), Offset(ponte, ey), _l(cor, .07));
  for (final s in const [-1.0, 1.0]) {
    c.drawLine(Offset(s * (ex + .25), ey), Offset(s * .95, ey - .08), _l(cor, .07));
    final o = Offset(s * ex, ey);
    switch (x) {
      case Enfeite.oculos:
        c.drawCircle(o, .29, _p(const Color(0x40FFFFFF)));
        c.drawCircle(o, .29, _l(cor, .08));
      case Enfeite.sol:
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: .62, height: .46), const Radius.circular(.18)), _p(cor));
        c.drawLine(o + const Offset(-.15, .06), o + const Offset(.02, -.12), _l(Colors.white54, .06));
      default:
        c.drawPath(_coracao(o.dx, o.dy, .27), _p(cor));
        c.drawCircle(o + const Offset(-.11, -.1), .05, _p(Colors.white));
    }
  }
}

void _cabeca(Canvas c, Enfeite x) {
  void laco(Color cor, Color escura) {
    c.save();
    c.translate(.52, -.82);
    c.rotate(.4);
    for (final s in const [-1.0, 1.0]) {
      c.drawPath(
          Path()
            ..moveTo(0, 0)
            ..cubicTo(s * .25, -.42, s * .62, -.34, s * .56, 0)
            ..cubicTo(s * .62, .34, s * .25, .42, 0, 0),
          _p(cor));
    }
    c.drawCircle(Offset.zero, .14, _p(escura));
    c.restore();
  }

  switch (x) {
    case Enfeite.lacoRosa:
      laco(const Color(0xFFFF6FA9), const Color(0xFFD9478A));
    case Enfeite.lacoAzul:
      laco(const Color(0xFF5CB6F2), const Color(0xFF2F82C4));
    case Enfeite.flor:
      for (var i = 0; i < 5; i++) {
        final o = Offset.fromDirection(i * 2 * pi / 5, .2);
        c.drawCircle(const Offset(.55, -.8) + o, .17, _p(const Color(0xFFFFFFFF)));
        c.drawCircle(const Offset(.55, -.8) + o, .13, _p(const Color(0xFFFFB3D1)));
      }
      c.drawCircle(const Offset(.55, -.8), .13, _p(const Color(0xFFFFC93C)));
    case Enfeite.bone:
      c.drawPath(Path()..moveTo(-.74, -.62)..quadraticBezierTo(-.7, -1.32, 0, -1.34)..quadraticBezierTo(.7, -1.32, .74, -.62)..quadraticBezierTo(0, -.9, -.74, -.62), _p(const Color(0xFF3FA66B)));
      _oval(c, 0, -.66, .7, .13, const Color(0xFF2B8050));
      c.drawCircle(const Offset(0, -1.34), .08, _p(const Color(0xFF2B8050)));
    case Enfeite.festa:
      c.drawPath(Path()..moveTo(-.42, -.84)..lineTo(0, -1.78)..lineTo(.42, -.84)..quadraticBezierTo(0, -.7, -.42, -.84), _p(const Color(0xFF8B7CF6)));
      for (final (a, b, cor) in const [(-.12, -1.0, Color(0xFFFFE08A)), (.15, -1.12, Color(0xFFFF9CC8)), (-.02, -1.38, Color(0xFF9BE0FF))]) {
        c.drawCircle(Offset(a, b), .08, _p(cor));
      }
      c.drawCircle(const Offset(0, -1.78), .14, _p(const Color(0xFFFFC93C)));
    default: // coroa
      c.drawPath(
          Path()..moveTo(-.52, -.8)..lineTo(-.6, -1.36)..lineTo(-.28, -1.1)..lineTo(0, -1.5)..lineTo(.28, -1.1)..lineTo(.6, -1.36)..lineTo(.52, -.8)..quadraticBezierTo(0, -.96, -.52, -.8),
          _p(const Color(0xFFFFC93C)));
      for (final (a, b) in const [(-.3, -.98), (0.0, -1.06), (.3, -.98)]) {
        c.drawCircle(Offset(a, b), .07, _p(const Color(0xFFFF4F8F)));
      }
  }
}

void _pescoco(Canvas c, Enfeite x) {
  switch (x) {
    case Enfeite.gravata:
      for (final s in const [-1.0, 1.0]) {
        c.drawPath(Path()..moveTo(0, 1.02)..lineTo(s * .4, .84)..lineTo(s * .4, 1.2)..close(), _p(const Color(0xFFE8506A)));
      }
      c.drawCircle(const Offset(0, 1.02), .1, _p(const Color(0xFFB5323C)));
    case Enfeite.cachecol:
      c.drawPath(Path()..moveTo(.28, .95)..lineTo(.4, 1.6), _l(const Color(0xFF2F82C4), .28));
      c.drawArc(const Rect.fromLTRB(-.66, .48, .66, 1.1), .2, pi - .4, false, _l(const Color(0xFF5CB6F2), .28));
    default: // medalha
      c.drawPath(Path()..moveTo(-.4, .88)..lineTo(0, 1.3)..lineTo(.4, .88), _l(const Color(0xFFD9478A), .1));
      c.drawCircle(const Offset(0, 1.42), .2, _p(const Color(0xFFE0A21B)));
      c.drawCircle(const Offset(0, 1.42), .15, _p(const Color(0xFFFFD84F)));
  }
}

void _cama(Canvas c, Enfeite x) {
  if (x == Enfeite.almofada) {
    c.drawRRect(RRect.fromLTRBR(-1.3, -.22, 1.3, .32, const Radius.circular(.27)), _p(const Color(0xFFD9478A)));
    c.drawRRect(RRect.fromLTRBR(-1.22, -.24, 1.22, .18, const Radius.circular(.22)), _p(const Color(0xFFFF9CC8)));
  } else {
    for (final cor in const [Color(0xFFA9CFF0), Color(0xFFFFFFFF)]) {
      final d = cor == Colors.white ? 0.0 : .09;
      for (final (a, b, r) in const [(-1.1, .06, .3), (-.6, -.02, .38), (0.0, .02, .42), (.6, -.02, .38), (1.1, .06, .3)]) {
        c.drawCircle(Offset(a, b + d), r + d * .6, _p(cor));
      }
    }
  }
}

/// Um emoji com o meio em [o].
void emoji(Canvas c, String s, Offset o, double tam, {double opaco = 1}) {
  final tp = TextPainter(text: TextSpan(text: s, style: TextStyle(fontSize: tam, color: Colors.black.withValues(alpha: opaco))), textDirection: TextDirection.ltr)..layout();
  tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
  tp.dispose();
}

/// O filhote parado, para botões e listas.
class FiguraFilhote extends StatelessWidget {
  final Especie especie;
  final double tamanho;
  final Iterable<Enfeite> usando;
  const FiguraFilhote(this.especie, {super.key, this.tamanho = 90, this.usando = const []});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(tamanho * .9, tamanho), painter: _Figura(especie, usando));
}

class _Figura extends CustomPainter {
  final Especie e;
  final Iterable<Enfeite> usando;
  _Figura(this.e, this.usando);
  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width / 2, s.height * .95);
    c.scale(s.height / 3.7);
    desenharFilhote(c, e, usando: usando);
  }

  @override
  bool shouldRepaint(_Figura o) => true;
}

/// Um enfeite sozinho, para a lojinha.
class FiguraEnfeite extends StatelessWidget {
  final Enfeite enfeite;
  final double tamanho;
  const FiguraEnfeite(this.enfeite, {super.key, this.tamanho = 56});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(tamanho), painter: _FiguraEnfeite(enfeite));
}

class _FiguraEnfeite extends CustomPainter {
  final Enfeite x;
  _FiguraEnfeite(this.x);
  @override
  void paint(Canvas c, Size s) {
    final (meio, raio) = switch (x) {
      Enfeite.lacoRosa || Enfeite.lacoAzul || Enfeite.flor => (const Offset(.53, -.8), .7),
      Enfeite.bone => (const Offset(0, -.95), .85),
      Enfeite.festa => (const Offset(0, -1.3), .75),
      Enfeite.coroa => (const Offset(0, -1.15), .75),
      Enfeite.oculos || Enfeite.sol || Enfeite.coracoes => (const Offset(0, -.04), 1.05),
      Enfeite.gravata => (const Offset(0, 1.02), .55),
      Enfeite.cachecol => (const Offset(0, 1.15), .85),
      Enfeite.medalha => (const Offset(0, 1.25), .55),
      _ => (const Offset(0, .03), 1.5),
    };
    c.translate(s.width / 2, s.height / 2);
    c.scale(s.width / 2 / raio);
    c.translate(-meio.dx, -meio.dy);
    switch (x.onde) {
      case Onde.cabeca:
        _cabeca(c, x);
      case Onde.olhos:
        _olhos(c, x, Especie.raposa);
      case Onde.pescoco:
        _pescoco(c, x);
      case Onde.cama:
        _cama(c, x);
    }
  }

  @override
  bool shouldRepaint(_FiguraEnfeite o) => o.x != x;
}
