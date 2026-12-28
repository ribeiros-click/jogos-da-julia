import 'dart:math';

import 'package:flutter/rendering.dart';

import 'pecas.dart';

/// Espaço do desenho: x de -100 a 100 e y de -56 a 226, com os pés em y = 218.
const areaBoneca = Rect.fromLTRB(-100, -56, 100, 226);

const _peles = [Color(0xFFF2C09D), Color(0xFF9A6243), Color(0xFFFFDCC2)];
const _cabelos = [Color(0xFF6D4030), Color(0xFF33252B), Color(0xFFD98A3D)];

Paint _p(Color c) => Paint()..color = c;
Paint _linha(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;
Color _escura(Color c, [double q = .22]) => Color.lerp(c, const Color(0xFF3A1F4A), q)!;
Color _clara(Color c, [double q = .45]) => Color.lerp(c, const Color(0xFFFFFFFF), q)!;

Path _poli(List<double> v) {
  final p = Path()..moveTo(v[0], v[1]);
  for (var i = 2; i < v.length; i += 2) {
    p.lineTo(v[i], v[i + 1]);
  }
  return p..close();
}

Path _ret(double e, double t, double d, double b, [double r = 0]) =>
    Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(e, t, d, b), Radius.circular(r)));

/// Une uma forma da direita com o seu espelho.
Path _par(Path p) => Path()
  ..addPath(p, Offset.zero)
  ..addPath(p.transform(Matrix4.diagonal3Values(-1, 1, 1).storage), Offset.zero);

/// Manga dos dois lados, do ombro até a fração [t] do braço.
Path _mangas(double t, double larg) {
  const o = Offset(21, 82), m = Offset(41, 130);
  final f = Offset.lerp(o, m, t)!, d = (m - o) / (m - o).distance, n = Offset(-d.dy, d.dx) * larg;
  return _par(Path()
    ..moveTo(o.dx + n.dx * .8, o.dy + n.dy * .8)
    ..quadraticBezierTo(o.dx + 2, o.dy - 10, o.dx - n.dx, o.dy - n.dy)
    ..lineTo(f.dx - n.dx, f.dy - n.dy)
    ..quadraticBezierTo(f.dx + d.dx * 3, f.dy + d.dy * 3, f.dx + n.dx, f.dy + n.dy)
    ..close());
}

Path get _tronco => Path()
  ..moveTo(-12, 70)
  ..quadraticBezierTo(0, 79, 12, 70)
  ..quadraticBezierTo(24, 71, 27, 79)
  ..quadraticBezierTo(23, 96, 23, 112)
  ..lineTo(26, 128)
  ..lineTo(-26, 128)
  ..lineTo(-23, 112)
  ..quadraticBezierTo(-23, 96, -27, 79)
  ..quadraticBezierTo(-24, 71, -12, 70)
  ..close();

Path get _troncoSemManga => Path()
  ..moveTo(-15, 70)
  ..lineTo(-10, 70)
  ..quadraticBezierTo(0, 88, 10, 70)
  ..lineTo(15, 70)
  ..quadraticBezierTo(15, 86, 24, 90)
  ..lineTo(23, 112)
  ..lineTo(26, 128)
  ..lineTo(-26, 128)
  ..lineTo(-23, 112)
  ..lineTo(-24, 90)
  ..quadraticBezierTo(-15, 86, -15, 70)
  ..close();

Path _saia(double topo, double fim, double cintura, double barra, [double onda = 8]) => Path()
  ..moveTo(-cintura, topo)
  ..lineTo(cintura, topo)
  ..quadraticBezierTo(cintura + 5, (topo + fim) / 2, barra, fim)
  ..quadraticBezierTo(0, fim + onda * 2, -barra, fim)
  ..quadraticBezierTo(-cintura - 5, (topo + fim) / 2, -cintura, topo)
  ..close();

Path _calcas(double fim, double fora, double dentro) => _poli([
      -24, 114, 24, 114, 26, 130, fora, fim, dentro, fim, 1.5, 144, -1.5, 144, -dentro, fim, -fora, fim, -26, 130, //
    ]);

Path _coracao(Offset o, double r) => Path()
  ..moveTo(o.dx, o.dy + r)
  ..cubicTo(o.dx - r * 1.9, o.dy - r * .2, o.dx - r * .8, o.dy - r * 1.4, o.dx, o.dy - r * .4)
  ..cubicTo(o.dx + r * .8, o.dy - r * 1.4, o.dx + r * 1.9, o.dy - r * .2, o.dx, o.dy + r)
  ..close();

Path _estrela(Offset o, double r) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final a = i * pi / 5 - pi / 2, k = i.isEven ? r : r * .48;
    final q = o + Offset(cos(a), sin(a)) * k;
    i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
  }
  return p..close();
}

/// Pinta o tecido com a cor e a estampa e faz o contorno.
void _tecido(Canvas c, Path p, Vestida v, {Color? cor}) {
  final base = cor ?? coresRoupa[v.cor];
  c.drawPath(p, _p(base));
  if (v.estampa != Estampa.liso) {
    c.save();
    c.clipPath(p);
    pintarEstampa(c, p.getBounds(), v.estampa, base);
    c.restore();
  }
  c.drawPath(p, _linha(_escura(base, .3), 1.6));
}

void pintarEstampa(Canvas c, Rect b, Estampa e, Color base) {
  final claro = base.computeLuminance() > .55;
  final cor = claro ? const Color(0xFFFF7EB6) : const Color(0xFFFFFFFF);
  final t = _p(cor.withValues(alpha: claro ? .85 : .9));
  final x0 = (b.left / 14).floor() * 14.0, y0 = (b.top / 12).floor() * 12.0;
  switch (e) {
    case Estampa.liso:
      break;
    case Estampa.listras:
      for (var y = y0; y < b.bottom + 12; y += 9) {
        c.drawRect(Rect.fromLTRB(b.left, y, b.right, y + 3.6), t);
      }
    case Estampa.xadrez:
      final x = _p(cor.withValues(alpha: .5));
      for (var y = y0; y < b.bottom + 12; y += 12) {
        c.drawRect(Rect.fromLTRB(b.left, y, b.right, y + 5), x);
      }
      for (var k = x0; k < b.right + 14; k += 12) {
        c.drawRect(Rect.fromLTRB(k, b.top, k + 5, b.bottom), x);
      }
    case Estampa.bolinhas || Estampa.coracoes || Estampa.estrelas:
      var linha = 0;
      for (var y = y0; y < b.bottom + 12; y += 12, linha++) {
        for (var k = x0 + (linha.isOdd ? 7 : 0); k < b.right + 14; k += 14) {
          final o = Offset(k, y);
          switch (e) {
            case Estampa.coracoes:
              c.drawPath(_coracao(o, 3.4), t);
            case Estampa.estrelas:
              c.drawPath(_estrela(o, 4.2), t);
            default:
              c.drawCircle(o, 2.8, t);
          }
        }
      }
  }
}

/// Desenha a personagem vestida, no espaço de [areaBoneca].
void pintarBoneca(Canvas c, Look look) {
  final r = look.roupa, pele = _peles[look.quem.index], cabelo = _cabelos[look.quem.index];
  final sombra = _escura(pele, .12);
  c.drawOval(Rect.fromCenter(center: const Offset(0, 219), width: 104, height: 13), _p(const Color(0x224A2C5A)));
  if (r[Lugar.mao] case final v? when v.peca == Peca.guardaChuva || v.peca == Peca.balao) pintarPeca(c, v);
  if (r[Lugar.casaco] case final v? when v.peca == Peca.capaChuva) {
    c.drawPath(Path()..addOval(const Rect.fromLTRB(-43, -18, 43, 84)), _p(_escura(coresRoupa[v.cor])));
  }
  _cabeloDeTras(c, look.quem, cabelo);

  // Pernas, tronco e braços, com um body claro por baixo de tudo.
  c.drawPath(_par(_ret(4, 118, 17, 212, 6)), _p(pele));
  c.drawPath(_par(_ret(3, 203, 21, 216, 6)), _p(pele));
  c.drawPath(_ret(-8, 52, 8, 78, 5), _p(sombra));
  final braco = _linha(pele, 11);
  c.drawLine(const Offset(22, 84), const Offset(41, 130), braco);
  c.drawLine(const Offset(-22, 84), const Offset(-41, 130), braco);
  c.drawPath(_tronco, _p(pele));
  const linho = Color(0xFFFFF3FA);
  c.drawPath(_troncoSemManga, _p(linho));
  c.drawPath(_calcas(140, 21, 2), _p(linho));

  final ordem = [Lugar.sapato, Lugar.baixo, Lugar.blusa, Lugar.vestido, Lugar.pescoco, Lugar.casaco];
  // Botas ficam por cima da calça; a barra da calça larga cobre o sapato baixo.
  final botas = const [Peca.bota, Peca.galocha].contains(r[Lugar.sapato]?.peca);
  final longa = const [Peca.saiaRodada, Peca.saiaReta, Peca.pantalona].contains(r[Lugar.baixo]?.peca) || r.containsKey(Lugar.vestido);
  if (botas && !longa) ordem..remove(Lugar.sapato)..insert(1, Lugar.sapato);
  // O cachecol aparece por cima do casaco.
  if (r[Lugar.pescoco]?.peca == Peca.cachecol) ordem..remove(Lugar.pescoco)..add(Lugar.pescoco);
  for (final l in ordem) {
    if (r[l] case final v?) pintarPeca(c, v);
  }
  c.drawCircle(const Offset(41, 130), 6.5, _p(pele));
  c.drawCircle(const Offset(-41, 130), 6.5, _p(pele));
  if (r[Lugar.mao] case final v? when v.peca == Peca.bolsa || v.peca == Peca.varinha) pintarPeca(c, v);

  // Cabeça
  c.drawPath(_par(Path()..addOval(const Rect.fromLTRB(28, 24, 39, 38))), _p(sombra));
  c.drawOval(const Rect.fromLTRB(-33, -5, 33, 60), _p(pele));
  _franja(c, look.quem, cabelo);
  const tinta = Color(0xFF4A2C5A);
  for (final x in const [-12.0, 12.0]) {
    c.drawOval(Rect.fromCenter(center: Offset(x, 32), width: 7.4, height: 9), _p(tinta));
    c.drawCircle(Offset(x + 1.3, 30), 1.5, _p(const Color(0xFFFFFFFF)));
    c.drawOval(Rect.fromCenter(center: Offset(x * 1.7, 42), width: 10, height: 6), _p(const Color(0x55FF6F91)));
  }
  c.drawPath(Path()..moveTo(-8, 44)..quadraticBezierTo(0, 53, 8, 44), _linha(const Color(0xFFC93A5E), 2.8));
  for (final l in [Lugar.rosto, Lugar.cabeca]) {
    if (r[l] case final v?) pintarPeca(c, v);
  }
}

void _cabeloDeTras(Canvas c, Personagem q, Color cor) {
  final t = _p(_escura(cor, .15));
  switch (q) {
    case Personagem.luna: // comprido e liso
      c.drawPath(Path()
        ..moveTo(-39, 28)
        ..cubicTo(-48, -34, 48, -34, 39, 28)
        ..quadraticBezierTo(39, 70, 45, 98)
        ..quadraticBezierTo(0, 108, -45, 98)
        ..quadraticBezierTo(-39, 70, -39, 28)
        ..close(), t);
    case Personagem.maya: // dois pompons cacheados
      for (final s in const [-1.0, 1.0]) {
        for (var k = 0; k < 8; k++) {
          final a = k * pi / 4;
          c.drawCircle(Offset(s * 37 + cos(a) * 12, -4 + sin(a) * 12), 9, t);
        }
        c.drawCircle(Offset(s * 37, -4), 14, _p(cor));
      }
      c.drawOval(const Rect.fromLTRB(-37, -15, 37, 50), t);
    case Personagem.sofi: // duas tranças
      c.drawOval(const Rect.fromLTRB(-38, -15, 38, 52), t);
      for (final s in const [-1.0, 1.0]) {
        for (var k = 0; k < 4; k++) {
          c.drawOval(Rect.fromCenter(center: Offset(s * (38 + k * 1.5), 48 + k * 13), width: 19 - k * 1.5, height: 17), _p(k.isEven ? cor : _escura(cor, .12)));
        }
        c.drawCircle(Offset(s * 43, 96), 4.5, _p(const Color(0xFFFF7EB6)));
        c.drawOval(Rect.fromCenter(center: Offset(s * 43, 104), width: 11, height: 14), _p(cor));
      }
  }
}

void _franja(Canvas c, Personagem q, Color cor) {
  final p = switch (q) {
    Personagem.luna => Path()
      ..moveTo(-35, 28)
      ..cubicTo(-38, -26, 38, -26, 35, 28)
      ..quadraticBezierTo(16, 16, 4, -1)
      ..quadraticBezierTo(-10, 18, -35, 28)
      ..close(),
    Personagem.maya => Path()
      ..moveTo(-34, 24)
      ..cubicTo(-38, -24, 38, -24, 34, 24)
      ..quadraticBezierTo(26, 6, 0, 5)
      ..quadraticBezierTo(-26, 6, -34, 24)
      ..close(),
    Personagem.sofi => Path()
      ..moveTo(-35, 28)
      ..cubicTo(-38, -26, 38, -26, 35, 28)
      ..quadraticBezierTo(28, 18, 26, 14)
      ..quadraticBezierTo(14, 20, 9, 14)
      ..quadraticBezierTo(0, 21, -9, 14)
      ..quadraticBezierTo(-14, 20, -26, 14)
      ..quadraticBezierTo(-28, 18, -35, 28)
      ..close(),
  };
  c.drawPath(p, _p(cor));
  c.drawPath(Path()..moveTo(-20, -4)..quadraticBezierTo(-8, -13, 8, -12), _linha(_clara(cor, .25), 3));
}

/// Desenha uma peça sozinha, no mesmo lugar em que fica no corpo.
void pintarPeca(Canvas c, Vestida v) {
  final cor = coresRoupa[v.cor], esc = _escura(cor), contorno = _linha(_escura(cor, .3), 1.6);
  void tec(Path p, [Color? outra]) => _tecido(c, p, v, cor: outra);
  void liso(Path p, Color x) {
    c.drawPath(p, _p(x));
    c.drawPath(p, _linha(_escura(x, .3), 1.6));
  }

  switch (v.peca) {
    // ----- vestidos -----
    case Peca.rodado:
      tec(_mangas(.32, 8));
      tec(_saia(112, 166, 22, 50));
      tec(_tronco);
      liso(_ret(-24, 109, 24, 117, 3), esc);
    case Peca.longo:
      tec(_saia(110, 211, 22, 58, 5));
      tec(_troncoSemManga);
      liso(_ret(-24, 107, 24, 114, 3), esc);
      c.drawCircle(const Offset(0, 110.5), 4.5, _p(const Color(0xFFFFC93C)));
    case Peca.tutu:
      for (final (i, l) in const [(0, 60.0), (1, 56.0), (2, 50.0)]) {
        final y = 141.0 - i * 6;
        c.drawPath(_saia(112, y, 20, l, 10), _p(_clara(cor, .55 - i * .12).withValues(alpha: .85)));
        c.drawPath(_saia(112, y, 20, l, 10), _linha(_clara(cor, .15), 1.2));
      }
      tec(_troncoSemManga);
    case Peca.jardineira:
      final blusa = Vestida(v.peca, 10);
      _tecido(c, _mangas(.35, 8), blusa);
      _tecido(c, _tronco, blusa);
      tec(_calcas(200, 21, 3));
      tec(_ret(-16, 90, 16, 120, 4));
      c.drawPath(_par(_poli([12, 92, 18, 73, 22, 74, 16, 94])), _p(esc));
      for (final x in const [-12.0, 12.0]) {
        c.drawCircle(Offset(x, 94), 2.6, _p(const Color(0xFFFFC93C)));
      }
      liso(_ret(-8, 99, 8, 112, 3), esc);
    case Peca.maio:
      tec(Path()
        ..addPath(_troncoSemManga, Offset.zero)
        ..addPath(_poli([-26, 126, 26, 126, 21, 134, 3, 146, -3, 146, -21, 134]), Offset.zero));
      c.drawPath(_saia(120, 132, 25, 31, 5), _p(esc));
    case Peca.pijama:
      tec(_mangas(.92, 8));
      tec(_calcas(203, 23, 2));
      tec(Path()..addPath(_tronco, Offset.zero)..addPath(_ret(-26, 120, 26, 136, 5), Offset.zero));
      _botoes(c, 84, 128, const Color(0xFFFFFFFF));
    // ----- blusas -----
    case Peca.camiseta:
      tec(_mangas(.38, 8));
      tec(_tronco);
    case Peca.regata:
      tec(_troncoSemManga);
    case Peca.camisa:
      tec(_mangas(.62, 8));
      tec(_tronco);
      liso(_par(_poli([0, 78, 13, 68, 17, 78, 8, 86])), _clara(cor, .35));
      _botoes(c, 90, 122, esc);
    case Peca.sueter:
      tec(_mangas(.94, 8.5));
      tec(_tronco);
      liso(_ret(-27, 122, 27, 131, 4), esc);
      liso(_ret(-13, 67, 13, 76, 4), esc);
    case Peca.moletom:
      c.drawPath(Path()..addOval(const Rect.fromLTRB(-24, 56, 24, 84)), _p(esc));
      tec(_mangas(.94, 9));
      tec(_tronco);
      liso(_poli([-13, 122, -10, 106, 10, 106, 13, 122]), esc);
      c.drawLine(const Offset(-6, 77), const Offset(-7, 92), _linha(const Color(0xFFFFFFFF), 2));
      c.drawLine(const Offset(6, 77), const Offset(7, 92), _linha(const Color(0xFFFFFFFF), 2));
    case Peca.bata:
      tec(_mangas(.5, 11));
      tec(_saia(94, 134, 23, 36, 5));
      tec(_poli([-27, 79, -12, 70, 0, 77, 12, 70, 27, 79, 24, 98, -24, 98]));
    // ----- parte de baixo -----
    case Peca.saiaRodada:
      tec(_saia(116, 158, 24, 47));
      liso(_ret(-25, 113, 25, 120, 3), esc);
    case Peca.saiaReta:
      tec(_poli([-24, 116, 24, 116, 28, 162, -28, 162]));
      liso(_ret(-25, 113, 25, 120, 3), esc);
      _botoes(c, 127, 154, const Color(0xFFFFC93C));
    case Peca.short:
      tec(_calcas(150, 25, 1.5));
      liso(_ret(-25, 113, 25, 119, 3), esc);
    case Peca.calca:
      tec(_calcas(203, 21, 2.5));
      liso(_ret(-25, 113, 25, 119, 3), esc);
      c.drawPath(_par(Path()..moveTo(11, 119)..quadraticBezierTo(13, 128, 25, 128)), contorno);
    case Peca.legging:
      tec(_calcas(200, 18.5, 3.5));
    case Peca.pantalona:
      tec(_calcas(210, 33, 1.5));
      liso(_ret(-25, 112, 25, 119, 3), esc);
    // ----- casacos -----
    case Peca.jaqueta:
      tec(_mangas(.92, 9.5));
      tec(_par(_poli([5, 86, 13, 69, 28, 78, 25, 112, 28, 126, 8, 126])));
      liso(_par(_poli([5, 86, 13, 69, 19, 74, 14, 92])), _clara(cor, .25));
      c.drawPath(_par(Path()..moveTo(13, 112)..lineTo(23, 112)), contorno);
    case Peca.sobretudo:
      tec(_mangas(.94, 10));
      tec(_par(_poli([4, 90, 13, 69, 29, 78, 26, 112, 38, 176, 9, 178])));
      liso(_par(_poli([4, 90, 13, 69, 20, 74, 14, 98])), esc);
      liso(_par(_poli([7, 114, 27, 114, 28, 121, 8, 121])), esc);
    case Peca.capaChuva:
      tec(_mangas(.94, 11));
      tec(_poli([-28, 78, -12, 68, 12, 68, 28, 78, 27, 112, 40, 164, -40, 164, -27, 112]));
      c.drawLine(const Offset(0, 72), const Offset(0, 163), contorno);
      for (final y in const [86.0, 106.0, 126.0, 146.0]) {
        c.drawCircle(Offset(5, y), 2.8, _p(_escura(cor, .4)));
      }
    case Peca.cardiga:
      tec(_mangas(.94, 9));
      tec(_par(Path()
        ..moveTo(12, 70)
        ..lineTo(28, 78)
        ..lineTo(25, 112)
        ..lineTo(31, 142)
        ..quadraticBezierTo(18, 146, 12, 132)
        ..close()));
    // ----- sapatos -----
    case Peca.tenis:
      liso(_par(Path()..moveTo(3, 200)..lineTo(17, 200)..quadraticBezierTo(26, 206, 26, 215)..lineTo(3, 215)..close()), cor);
      c.drawPath(_par(_ret(2, 212, 27, 218, 3)), _p(const Color(0xFFFFFFFF)));
      c.drawPath(_par(_ret(2, 212, 27, 218, 3)), _linha(const Color(0xFFB9A6C6), 1.2));
      c.drawPath(_par(Path()..moveTo(8, 204)..lineTo(16, 204)..moveTo(9, 208)..lineTo(18, 208)), _linha(const Color(0xFFFFFFFF), 1.8));
    case Peca.sapatilha:
      liso(_par(Path()..moveTo(3, 207)..quadraticBezierTo(10, 212, 17, 206)..quadraticBezierTo(25, 209, 25, 217)..lineTo(3, 217)..close()), cor);
      c.drawPath(_par(Path()..moveTo(4, 206)..lineTo(17, 192)..moveTo(17, 206)..lineTo(4, 192)), _linha(cor, 2.2));
    case Peca.sandalia:
      liso(_par(_ret(2, 213, 25, 218, 2.5)), cor);
      c.drawPath(_par(Path()..moveTo(4, 214)..quadraticBezierTo(12, 200, 21, 214)..moveTo(4, 203)..lineTo(17, 203)), _linha(cor, 3.4));
    case Peca.bota:
      liso(_par(Path()..moveTo(2, 168)..lineTo(19, 168)..lineTo(19, 202)..quadraticBezierTo(27, 206, 27, 217)..lineTo(2, 217)..close()), cor);
      liso(_par(_ret(1, 166, 20, 174, 3)), _clara(cor, .4));
      c.drawPath(_par(_ret(2, 214, 28, 218, 1.5)), _p(_escura(cor, .5)));
    case Peca.galocha:
      liso(_par(Path()..moveTo(1, 176)..lineTo(20, 176)..lineTo(20, 202)..quadraticBezierTo(29, 205, 28, 217)..lineTo(2, 217)..close()), cor);
      liso(_par(_ret(1, 174, 21, 181, 2)), esc);
      c.drawPath(_par(Path()..moveTo(15, 186)..lineTo(15, 200)), _linha(_clara(cor, .7), 2.6));
    case Peca.patins:
      liso(_par(Path()..moveTo(2, 180)..lineTo(18, 180)..lineTo(18, 198)..quadraticBezierTo(26, 200, 26, 209)..lineTo(2, 209)..close()), cor);
      c.drawPath(_par(_ret(2, 207, 27, 211, 1)), _p(const Color(0xFF6E6480)));
      for (final x in const [6.0, 14.5, 23.0]) {
        c.drawPath(_par(Path()..addOval(Rect.fromCircle(center: Offset(x, 214), radius: 4))), _p(const Color(0xFFFFC93C)));
      }
      c.drawPath(_par(Path()..moveTo(6, 187)..lineTo(15, 187)..moveTo(6, 193)..lineTo(15, 193)), _linha(const Color(0xFFFFFFFF), 1.8));
    // ----- cabeça -----
    case Peca.laco:
      liso(_poli([17, -13, 37, -28, 40, 0]), cor);
      liso(_poli([17, -13, -2, -29, -5, -1]), cor);
      liso(Path()..addOval(const Rect.fromLTRB(11, -20, 24, -7)), esc);
    case Peca.coroa:
      liso(_poli([-25, -8, -30, -37, -14, -23, 0, -44, 14, -23, 30, -37, 25, -8]), cor);
      for (final (x, y) in const [(-30.0, -38.0), (0.0, -45.0), (30.0, -38.0)]) {
        c.drawCircle(Offset(x, y), 3.6, _p(const Color(0xFFFF7EB6)));
      }
      for (final x in const [-13.0, 0.0, 13.0]) {
        c.drawCircle(Offset(x, -14), 3.2, _p(const Color(0xFF8FD3FF)));
      }
    case Peca.bone:
      liso(Path()..moveTo(-37, 5)..cubicTo(-38, -44, 38, -44, 37, 5)..close(), cor);
      liso(Path()..moveTo(-30, 2)..quadraticBezierTo(0, -10, 30, 2)..quadraticBezierTo(34, 14, 26, 14)..quadraticBezierTo(0, 4, -26, 14)..quadraticBezierTo(-34, 14, -30, 2)..close(), esc);
      c.drawCircle(const Offset(0, -32), 3.4, _p(esc));
      c.drawPath(_estrela(const Offset(0, -16), 8), _p(const Color(0xFFFFFFFF)));
    case Peca.chapeuSol:
      liso(Path()..addOval(const Rect.fromLTRB(-62, -14, 62, 14)), cor);
      liso(Path()..moveTo(-33, -2)..cubicTo(-32, -46, 32, -46, 33, -2)..quadraticBezierTo(0, 8, -33, -2)..close(), cor);
      c.drawPath(Path()..moveTo(-33, -9)..quadraticBezierTo(0, 2, 33, -9), _linha(const Color(0xFFE8505B), 6));
    case Peca.gorro:
      liso(Path()..moveTo(-37, 4)..cubicTo(-36, -46, 36, -46, 37, 4)..close(), cor);
      liso(_ret(-39, -5, 39, 10, 7), _clara(cor, .5));
      for (var x = -30.0; x <= 30; x += 10) {
        c.drawLine(Offset(x, -2), Offset(x, 7), _linha(_clara(cor, .15), 2));
      }
      liso(Path()..addOval(const Rect.fromLTRB(-11, -51, 11, -29)), _clara(cor, .6));
    case Peca.flores:
      c.drawPath(Path()..moveTo(-34, 6)..quadraticBezierTo(0, -28, 34, 6), _linha(const Color(0xFF4AA957), 4));
      for (final (i, (x, y)) in const [(-31.0, 2.0), (-17.0, -7.0), (0.0, -11.0), (17.0, -7.0), (31.0, 2.0)].indexed) {
        final petala = i.isEven ? cor : const Color(0xFFFFFFFF);
        for (var k = 0; k < 5; k++) {
          final a = k * 2 * pi / 5 - pi / 2;
          c.drawCircle(Offset(x + cos(a) * 5, y + sin(a) * 5), 4.4, _p(petala));
        }
        c.drawCircle(Offset(x, y), 3.4, _p(i.isEven ? const Color(0xFFFFF1A8) : const Color(0xFFFFC93C)));
      }
    case Peca.chapeuFesta:
      final cone = _poli([-23, -4, 0, -50, 23, -4]);
      liso(cone, cor);
      c.save();
      c.clipPath(cone);
      for (final (x, y) in const [(-9.0, -12.0), (6.0, -14.0), (-2.0, -27.0), (15.0, -5.0), (3.0, -39.0)]) {
        c.drawCircle(Offset(x, y), 3.4, _p(v.cor == 10 ? const Color(0xFFFF7EB6) : const Color(0xFFFFFFFF)));
      }
      c.restore();
      c.drawCircle(const Offset(0, -49), 6, _p(const Color(0xFFFFC93C)));
    // ----- extras -----
    case Peca.oculosSol:
      c.drawPath(_par(_ret(2.5, 24, 23, 41, 8)), _p(cor));
      c.drawPath(_par(_ret(2.5, 24, 23, 41, 8)), _linha(esc, 2));
      c.drawPath(Path()..moveTo(-3, 30)..lineTo(3, 30)..moveTo(-23, 30)..lineTo(-33, 27)..moveTo(23, 30)..lineTo(33, 27), _linha(esc, 3));
      c.drawPath(Path()..moveTo(-18, 34)..lineTo(-13, 28)..moveTo(7, 34)..lineTo(12, 28), _linha(const Color(0xAAFFFFFF), 2.4));
    case Peca.oculos:
      c.drawPath(_par(Path()..addOval(const Rect.fromLTRB(2.5, 22, 22.5, 42))), _p(const Color(0x44FFFFFF)));
      c.drawPath(_par(Path()..addOval(const Rect.fromLTRB(2.5, 22, 22.5, 42))), _linha(cor == const Color(0xFFFFFFFF) ? const Color(0xFFCDB6DA) : cor, 3));
      c.drawPath(Path()..moveTo(-3, 31)..lineTo(3, 31)..moveTo(-23, 30)..lineTo(-33, 27)..moveTo(23, 30)..lineTo(33, 27), _linha(cor == const Color(0xFFFFFFFF) ? const Color(0xFFCDB6DA) : cor, 3));
    case Peca.cachecol:
      liso(_poli([6, 72, 20, 72, 23, 112, 9, 113]), esc);
      c.drawPath(Path()..moveTo(11, 113)..lineTo(11, 119)..moveTo(16, 113)..lineTo(16, 119)..moveTo(21, 112)..lineTo(21, 118), _linha(esc, 2.2));
      liso(_ret(-24, 60, 24, 78, 9), cor);
      c.drawPath(Path()..moveTo(-13, 61)..lineTo(-10, 77)..moveTo(2, 61)..lineTo(5, 77), _linha(_clara(cor, .5), 3));
    case Peca.colar:
      for (var k = 0; k < 9; k++) {
        final a = pi * (.08 + k * .105);
        c.drawCircle(Offset(cos(a) * 15, 70 + sin(a) * 17), 3, _p(cor));
        c.drawCircle(Offset(cos(a) * 15, 70 + sin(a) * 17), 3, _linha(_escura(cor, .3), .8));
      }
      liso(_coracao(const Offset(0, 92), 5), const Color(0xFFFF7EB6));
    case Peca.guardaChuva:
      c.drawLine(const Offset(42, 136), const Offset(58, -34), _linha(const Color(0xFF8A5E42), 4));
      final copa = Path()
        ..moveTo(12, -12)
        ..cubicTo(20, -66, 92, -62, 100, -2)
        ..quadraticBezierTo(87, -14, 78, -4)
        ..quadraticBezierTo(66, -18, 55, -7)
        ..quadraticBezierTo(43, -20, 33, -9)
        ..quadraticBezierTo(24, -19, 12, -12)
        ..close();
      liso(copa, cor);
      c.drawPath(Path()..moveTo(59, -50)..quadraticBezierTo(38, -34, 33, -9)..moveTo(59, -50)..quadraticBezierTo(80, -32, 78, -4), contorno);
    case Peca.bolsa:
      c.drawPath(Path()..moveTo(36, 150)..cubicTo(34, 126, 58, 126, 56, 150), _linha(esc, 3.4));
      liso(_ret(28, 147, 64, 175, 7), cor);
      liso(Path()..moveTo(28, 154)..quadraticBezierTo(28, 147, 35, 147)..lineTo(57, 147)..quadraticBezierTo(64, 147, 64, 154)..quadraticBezierTo(46, 170, 28, 154)..close(), esc);
      c.drawCircle(const Offset(46, 162), 3.2, _p(const Color(0xFFFFC93C)));
    case Peca.balao:
      c.drawPath(Path()..moveTo(41, 132)..quadraticBezierTo(76, 90, 70, 36), _linha(const Color(0xFF7A5A8A), 1.8));
      liso(_poli([64, 40, 76, 40, 70, 32]), esc);
      liso(Path()..addOval(const Rect.fromLTRB(44, -30, 96, 35)), cor);
      c.drawOval(const Rect.fromLTRB(54, -20, 63, -4), _p(const Color(0x99FFFFFF)));
    case Peca.varinha:
      c.drawLine(const Offset(39, 138), const Offset(57, 92), _linha(const Color(0xFF8B7CF6), 4));
      liso(_estrela(const Offset(60, 82), 16), cor);
  }
}

void _botoes(Canvas c, double de, double ate, Color cor) {
  for (var y = de; y <= ate; y += 11) {
    c.drawCircle(Offset(0, y), 2.2, _p(cor));
  }
}

/// Recorte de cada peça para os botões do guarda-roupa.
Rect recorteDe(Peca p) => switch (p.lugar) {
      Lugar.vestido => p == Peca.longo ? const Rect.fromLTRB(-76, 64, 76, 220) : const Rect.fromLTRB(-70, 64, 70, 206),
      Lugar.blusa => const Rect.fromLTRB(-52, 54, 52, 142),
      Lugar.baixo => const Rect.fromLTRB(-52, 106, 52, 214),
      Lugar.casaco => const Rect.fromLTRB(-62, 62, 62, 182),
      Lugar.sapato => const Rect.fromLTRB(-34, 162, 34, 222),
      Lugar.cabeca => switch (p) {
          Peca.laco => const Rect.fromLTRB(-12, -36, 47, 7),
          Peca.chapeuSol => const Rect.fromLTRB(-66, -46, 66, 20),
          Peca.flores => const Rect.fromLTRB(-46, -30, 46, 20),
          _ => const Rect.fromLTRB(-44, -58, 44, 18),
        },
      Lugar.rosto => const Rect.fromLTRB(-36, 12, 36, 52),
      Lugar.pescoco => const Rect.fromLTRB(-30, 58, 30, 122),
      Lugar.mao => switch (p) {
          Peca.guardaChuva => const Rect.fromLTRB(-28, -62, 128, 142),
          Peca.balao => const Rect.fromLTRB(-10, -34, 126, 138),
          Peca.bolsa => const Rect.fromLTRB(16, 122, 76, 182),
          _ => const Rect.fromLTRB(18, 60, 96, 144),
        },
    };

void _caber(Canvas c, Size s, Rect area) {
  final k = min(s.width / area.width, s.height / area.height);
  c.translate(s.width / 2 - area.center.dx * k, s.height / 2 - area.center.dy * k);
  c.scale(k);
}

class BonecaPainter extends CustomPainter {
  final Look look;
  const BonecaPainter(this.look);
  @override
  void paint(Canvas c, Size s) {
    _caber(c, s, areaBoneca);
    pintarBoneca(c, look);
  }

  @override
  bool shouldRepaint(BonecaPainter o) => o.look != look;
}

class PecaPainter extends CustomPainter {
  final Vestida v;
  const PecaPainter(this.v);
  @override
  void paint(Canvas c, Size s) {
    _caber(c, s, recorteDe(v.peca));
    pintarPeca(c, v);
  }

  @override
  bool shouldRepaint(PecaPainter o) => o.v != v;
}

class EstampaPainter extends CustomPainter {
  final Estampa estampa;
  final Color cor;
  const EstampaPainter(this.estampa, this.cor);
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.clipPath(Path()..addOval(r));
    c.drawRect(r, _p(cor));
    pintarEstampa(c, r, estampa, cor);
  }

  @override
  bool shouldRepaint(EstampaPainter o) => o.estampa != estampa || o.cor != cor;
}
