import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';

import '../../common.dart' show Sfx;
import '../../conforto.dart';
import 'corredora.dart';
import 'fases.dart';

/// A corrida em "falso 3D": tudo fica maior conforme chega perto.
class CorridaGame extends FlameGame {
  final FaseCorrida fase;
  final Fruta fruta;
  final int frutasNoComeco;
  final String dica;
  final Vestido vestido;
  final void Function(int entregues) onFim;

  CorridaGame({
    required this.fase,
    required this.fruta,
    required this.frutasNoComeco,
    required this.dica,
    required this.onFim,
    this.vestido = vestidoRosa,
  }) {
    pauseWhenBackgrounded = true;
  }

  // ---------- estado ----------
  double get velMax => fase.mundo.vel;
  double dist = 0, vel = 0, tempo = 0;
  double px = 0, alvoX = 0;
  late int cesta = frutasNoComeco;
  int entregues = 0;
  int moedas = 0; // pegas na trilha
  int seguidas = 0; // bichinhos alimentados sem tropeçar
  double ima = 0; // segundos que ainda puxa
  Estado estado = Estado.correndo;
  double espera = 0, recarga = 0, tremor = 0;

  late final List<_Obj> _objs = [
    for (final e in fase.eventos)
      switch (e) {
        Portais() => _Portal(e),
        Bicho() => _BichoVivo(e),
        Fruteira() => _Monte(e),
        Moeda() => _MoedaNaTrilha(e),
        Tropeco() => _Perigo(e),
        Ima() => _ImaNaTrilha(e),
      },
  ];
  final tiros = <_Tiro>[];
  final textos = <_Texto>[];
  final imagens = <String, ui.Image>{};

  double get fim => fase.comprimento;
  double get zBocao => fim + 2.5;

  @override
  Color backgroundColor() => Color(fase.mundo.ceu);

  @override
  Future<void> onLoad() async {
    for (final e in {
      fruta.emoji, '🪙', '🧲', '🐝', bocao.emoji,
      ...fase.mundo.enfeites,
      ...fase.mundo.bichos.map((b) => b.emoji),
    }) {
      imagens[e] = _emoji(e);
    }
    // Na web as fontes de emoji chegam aos poucos: quando uma nova termina de
    // baixar, desenha de novo o que pode ter saído como quadradinho.
    PaintingBinding.instance.systemFonts.addListener(_fontesMudaram);
    add(_Controle(this));
  }

  void _fontesMudaram() {
    for (final e in imagens.keys.toList()) {
      imagens[e] = _emoji(e);
    }
    _cache.clear();
  }

  @override
  void onRemove() {
    PaintingBinding.instance.systemFonts.removeListener(_fontesMudaram);
    super.onRemove();
  }

  /// Moeda dourada: a do emoji é prateada em alguns celulares e some na neve.
  static void _moeda(Canvas c, Offset o, double r) {
    c
      ..drawCircle(o, r, Paint()..color = const Color(0xFFD98E12))
      ..drawCircle(o.translate(0, -r * .07), r * .9, Paint()..color = const Color(0xFFFFCB3D))
      ..drawCircle(o.translate(0, -r * .07), r * .64, Paint()..color = const Color(0xFFF2AC22))
      ..drawOval(Rect.fromCenter(center: o.translate(-r * .3, -r * .48), width: r * .5, height: r * .24), Paint()..color = const Color(0xB3FFFFFF));
    _forma(c, o.translate(0, -r * .07), r * .44, const Color(0xFFFFF0B0));
  }

  static void _forma(Canvas c, Offset o, double r, Color cor) {
    final p = Path()..addPolygon([for (var i = 0; i < 10; i++) o + Offset.fromDirection(-pi / 2 + i * pi / 5, i.isEven ? r : r * .48)], true);
    c.drawPath(p, Paint()..color = cor);
  }

  ui.Image _emoji(String e) {
    const s = 128.0;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    if (e == '🪙') {
      _moeda(canvas, const Offset(s / 2, s / 2), s * .42);
      return rec.endRecording().toImageSync(s.toInt(), s.toInt());
    }
    final tp = TextPainter(
      text: TextSpan(text: e, style: const TextStyle(fontSize: s * .82, height: 1)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((s - tp.width) / 2, (s - tp.height) / 2));
    return rec.endRecording().toImageSync(s.toInt(), s.toInt());
  }

  // ---------- regras ----------
  bool _avisou = false;

  /// Frutas que valem se ela sair entre a chegada e o [onFim]; senão, null.
  int? get totalSemAviso =>
      estado == Estado.correndo || _avisou ? null : entregues + cesta + tiros.fold<int>(0, (s, t) => t.alvo == null ? s + t.valor : s);

  @override
  void update(double dt) {
    super.update(dt);
    dt = min(dt, 1 / 20);
    tempo += dt;
    tremor = max(0, tremor - dt);
    ima = max(0, ima - dt);
    px += (alvoX - px) * min(1, dt * 12);

    switch (estado) {
      case Estado.correndo:
        vel = min(velMax, vel + dt * 4);
        dist += vel * dt;
        _eventos();
        _jogar(dt);
        if (dist >= fim) {
          estado = Estado.chegando;
        }
      case Estado.chegando:
        vel = max(0, vel - dt * 8);
        dist += vel * dt;
        alvoX = 0;
        if (vel == 0) {
          estado = Estado.entregando;
          espera = .4;
        }
      case Estado.entregando:
        espera -= dt;
        if (cesta > 0 && espera <= 0) {
          final passo = max(1, cesta ~/ 25);
          cesta -= passo;
          tiros.add(_Tiro(px, dist + .3, null, passo));
          espera = .07;
        } else if (cesta == 0 && tiros.isEmpty) {
          estado = Estado.fim;
          espera = 1.2;
          Sfx.win();
        }
      case Estado.fim:
        espera -= dt;
        if (espera <= 0 && espera > -1) {
          espera = -9;
          _avisou = true;
          onFim(entregues);
        }
    }

    for (final o in _objs) {
      o.update(dt, this);
    }
    _moverTiros(dt);
    for (final t in textos) {
      t.vida -= dt;
    }
    textos.removeWhere((t) => t.vida <= 0);
  }

  void _eventos() {
    for (final o in _objs) {
      final rel = o.z - dist;
      switch (o) {
        case _Portal p when !p.usado && rel <= 0:
          p.usado = true;
          final op = p.movel
              ? ((px - p.x).abs() < .5 ? p.e.esq : null)
              : (px < 0 ? p.e.esq : p.e.dir!);
          if (op != null) {
            p.escolhido = op == p.e.esq ? -1 : 1;
            final antes = cesta;
            cesta = min(999, op.aplicar(cesta));
            _texto(op.boa ? '+${cesta - antes}' : '-${antes - cesta}', px, op.boa ? 0xFF2ECC71 : 0xFFFF6B6B);
            op.boa ? Sfx.coin() : Sfx.bad();
          }
        case _Monte m when !m.pego && rel <= .3 && rel > -.6 && (px - m.x).abs() < .38:
          m.pego = true;
          cesta += m.e.qtd;
          _texto('+${m.e.qtd}', px, 0xFF2ECC71);
          Sfx.coin();
        case _MoedaNaTrilha m when !m.pego && rel <= .3 && rel > -.6 && (px - m.x).abs() < .32:
          m.pego = true;
          moedas++;
          Sfx.coin();
        case _ImaNaTrilha m when !m.pego && rel <= .3 && rel > -.6 && (px - m.e.x).abs() < .36:
          m.pego = true;
          ima = Ima.dura;
          _texto('🧲', px, 0xFFFF6B6B);
          Sfx.ok();
        case _Perigo p when !p.usado && rel <= .2 && rel > -.4 && (px - p.x).abs() < p.meio:
          p.usado = true;
          final cai = Tropeco.perde(cesta);
          cesta -= cai;
          seguidas = 0;
          vel *= .45;
          tremor = .3;
          _texto(cai > 0 ? '-$cai' : '💦', px, 0xFFFF6B6B);
          Sfx.bad();
        case _BichoVivo b when b.fome > 0 && rel <= .25 && rel > -.6 && (px - b.x).abs() < b.e.especie.tamanho / 2 + .12:
          // esbarrou com fome: ele pega um punhado da cesta
          final tira = min(cesta, (b.fome / fruta.valor).ceil() * 2);
          cesta -= tira;
          b.comeu(this);
          seguidas = 0;
          tremor = .3;
          _texto(tira > 0 ? '-$tira' : '😋', px, 0xFFFF6B6B);
          Sfx.bad();
        default:
      }
    }
  }

  void _jogar(double dt) {
    recarga -= dt;
    if (recarga > 0 || cesta <= 0) return;
    _BichoVivo? alvo;
    for (final o in _objs) {
      if (o is! _BichoVivo || o.fome - o.pendente <= 0) continue;
      final rel = o.z - dist;
      if (rel < .6 || rel > 7.5) continue;
      if ((o.x - px).abs() > o.e.especie.tamanho / 2 + .15) continue;
      if (alvo == null || o.z < alvo.z) alvo = o;
    }
    if (alvo == null) return;
    cesta--;
    alvo.pendente += fruta.valor;
    tiros.add(_Tiro(px, dist + .3, alvo, fruta.valor));
    recarga = .065;
  }

  void _moverTiros(double dt) {
    for (final t in tiros) {
      final alvoZ = t.alvo?.z ?? zBocao;
      final alvoX = t.alvo?.x ?? 0;
      t.z += 24 * dt;
      t.x += (alvoX - t.x) * min(1, dt * 10);
      t.giro += dt * 9;
      if (t.z >= alvoZ) {
        t.chegou = true;
        final b = t.alvo;
        if (b == null) {
          entregues += t.valor;
          if (entregues % 3 == 0) Sfx.pop();
        } else {
          b.pendente -= t.valor;
          if (b.fome > 0) {
            b.fome -= t.valor;
            b.pulo = .25;
            if (b.fome <= 0) {
              b.comeu(this);
              Sfx.ok();
              if (++seguidas % 3 == 0) {
                moedas += 3;
                _texto('🔥$seguidas  +3', px, 0xFFB77900);
              }
            } else {
              Sfx.pop();
            }
          }
        }
      }
    }
    tiros.removeWhere((t) => t.chegou);
  }

  void _texto(String s, double x, int cor) => textos.add(_Texto(s, x, cor));

  // ---------- desenho ----------
  late double _yh, _yp, _meia, _cx;
  static const _d = 5.0;
  double _s(double z) => _d / (_d + z);
  double _y(double z) => _yh + (_yp - _yh) * _s(z);
  double _x(double x, double z) => _cx + x * _meia * _s(z);
  double _u(double z) => _meia * _s(z);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _yh = size.y * .2;
    _yp = size.y * .8;
    _meia = size.x * .44;
    _cx = size.x / 2;
    if (tremor > 0 && !Conforto.calmo) canvas.translate(sin(tempo * 60) * 5 * tremor / .3, 0);
    _cenario(canvas);

    final coisas = <(double, void Function())>[];
    // enfeites dos lados
    final base = (dist / 4).floor();
    for (var k = base - 1; k < base + 14; k++) {
      final z = k * 4.0 - dist;
      if (z < -1.5) continue;
      final lado = k.isEven ? -1 : 1;
      final e = fase.mundo.enfeites[(k * 7 + 3).abs() % fase.mundo.enfeites.length];
      final xx = lado * (1.45 + (k * 13 % 5) * .12);
      coisas.add((z, () => _img(canvas, e, xx, z, .7)));
    }
    for (final o in _objs) {
      final z = o.z - dist;
      if (z < -1.8 || z > 40) continue;
      coisas.add((z, () => o.render(canvas, this, z)));
    }
    final zb = zBocao - dist;
    if (zb < 40) coisas.add((zb, () => _bocao(canvas, zb)));
    for (final t in tiros) {
      final z = t.z - dist;
      coisas.add((z, () => _img(canvas, fruta.emoji, t.x, z, .22, alto: .25, giro: t.giro)));
    }
    coisas.add((0, () => _jogadora(canvas)));
    coisas.sort((a, b) => b.$1.compareTo(a.$1));
    for (final c in coisas) {
      c.$2();
    }
    for (final t in textos) {
      final p = 1 - t.vida / _Texto.duracao;
      _txt(canvas, t.s, _x(t.x, 0), _yp - size.x * .32 - p * 50, 30, Color(t.cor).withValues(alpha: 1 - p * p), borda: true);
    }
    _hud(canvas);
  }

  void _cenario(Canvas c) {
    final m = fase.mundo;
    c.drawRect(Rect.fromLTWH(0, _yh, size.x, size.y), Paint()..color = Color(m.chao));
    final longe = 60.0, perto = -2.0;
    final trilha = Path()
      ..moveTo(_x(-1, longe), _y(longe))
      ..lineTo(_x(1, longe), _y(longe))
      ..lineTo(_x(1, perto), _y(perto))
      ..lineTo(_x(-1, perto), _y(perto))
      ..close();
    c.drawPath(trilha, Paint()..color = Color(m.trilha));
    // bordinhas
    final borda = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 3;
    c.drawLine(Offset(_x(-1, longe), _y(longe)), Offset(_x(-1, perto), _y(perto)), borda);
    c.drawLine(Offset(_x(1, longe), _y(longe)), Offset(_x(1, perto), _y(perto)), borda);
    // faixas que passam (dão a sensação de correr)
    final faixa = Paint()..color = Color(m.faixa);
    final off = dist % 3;
    for (var k = 0; k < 20; k++) {
      final z0 = k * 3 - off - 1.5, z1 = z0 + 1.4;
      if (z1 < perto) continue;
      final a = max(z0, perto);
      final p = Path()
        ..moveTo(_x(-.04, z1), _y(z1))
        ..lineTo(_x(.04, z1), _y(z1))
        ..lineTo(_x(.04, a), _y(a))
        ..lineTo(_x(-.04, a), _y(a))
        ..close();
      c.drawPath(p, faixa);
    }
    // nuvens
    final nuvem = Paint()..color = const Color(0xCCFFFFFF);
    for (var i = 0; i < 3; i++) {
      final x = ((i * 157 + tempo * 8) % (size.x + 120)) - 60;
      final y = _yh * (.25 + i * .22);
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 70, height: 22), nuvem);
      c.drawOval(Rect.fromCenter(center: Offset(x + 14, y - 8), width: 40, height: 22), nuvem);
    }
  }

  /// Desenha um emoji em pé na trilha. [larg] em unidades da trilha.
  void _img(Canvas c, String e, double x, double z, double larg, {double alto = 0, double giro = 0, double alpha = 1, bool virar = false}) {
    final im = imagens[e];
    if (im == null) return;
    final u = _u(z), w = larg * u;
    final cx = _x(x, z), base = _y(z) - alto * u;
    c.save();
    c.translate(cx, base - w / 2);
    if (giro != 0) c.rotate(giro);
    if (virar) c.scale(-1, 1);
    c.drawImageRect(im, const Rect.fromLTWH(0, 0, 128, 128), Rect.fromCenter(center: Offset.zero, width: w, height: w),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, alpha));
    c.restore();
  }

  void _jogadora(Canvas c) {
    final u = _u(0), corre = estado == Estado.correndo || estado == Estado.chegando;
    final pulo = estado == Estado.fim ? sin(tempo * 9).abs() * .14 : (corre ? sin(tempo * 14).abs() * .04 : 0.0);
    final pe = Offset(_x(px, 0), _yp);
    if (ima > 0) {
      // o ímã aparece em volta dela e pisca quando está acabando
      final forte = ima > 1.5 || (tempo * 8).floor().isEven ? .35 : .12;
      for (final k in const [.42, .56]) {
        c.drawOval(Rect.fromCenter(center: pe, width: u * k * 2, height: u * k * .7),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4
              ..color = const Color(0xFFFF5A7A).withValues(alpha: forte));
      }
    }
    corredora(c, pe, u * .62, vestido,
        passo: corre ? tempo * 14 : 0, pulo: pulo * u, inclina: ((alvoX - px) * .5).clamp(-.18, .18), frutas: cesta, fruta: imagens[fruta.emoji]);
    _bolha(c, '${fruta.emoji} $cesta', pe.dx, _yp - u * .74 - pulo * u, 22);
  }

  void _bocao(Canvas c, double z) {
    final u = _u(z);
    // toalha de piquenique
    final toalha = Path()
      ..moveTo(_x(-1.1, z - .8), _y(z - .8))
      ..lineTo(_x(1.1, z - .8), _y(z - .8))
      ..lineTo(_x(1.1, z + .6), _y(z + .6))
      ..lineTo(_x(-1.1, z + .6), _y(z + .6))
      ..close();
    c.drawPath(toalha, Paint()..color = const Color(0xFFFF9AA8));
    final boca = estado == Estado.entregando ? sin(tempo * 20).abs() * .05 : 0.0;
    _img(c, bocao.emoji, 0, z, bocao.tamanho + boca);
    if (estado == Estado.entregando || estado == Estado.fim) {
      _bolha(c, '😋 $entregues', _x(0, z), _y(z) - u * 1.8, 26);
    }
  }

  void _hud(Canvas c) {
    // barra de progresso até o Bocão
    final p = (dist / fim).clamp(0.0, 1.0);
    final r = Rect.fromLTWH(18, 14, size.x - 76, 16);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)), Paint()..color = const Color(0xCCFFFFFF));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left, r.top, r.width * p, r.height), const Radius.circular(8)),
        Paint()..color = const Color(0xFFFF7EB6));
    final im = imagens[bocao.emoji]!;
    c.drawImageRect(im, const Rect.fromLTWH(0, 0, 128, 128), Rect.fromLTWH(size.x - 52, 4, 38, 38), Paint());
    // as estrelas acendem conforme o que ela já tem para levar
    final tem = entregues + cesta + tiros.fold<int>(0, (s, t) => t.alvo == null ? s + t.valor : s);
    final acesas = tem == 0 ? 0 : fase.estrelas(tem);
    for (var i = 0; i < 3; i++) {
      _estrela(c, Offset(32 + i * 27, 50), 12, i < acesas);
    }
    if (acesas < 3) _txt(c, '$tem/${acesas < 2 ? fase.meta2 : fase.meta3}', 132, 50, 17, const Color(0xFF4A2C5A), borda: true);
    _bolha(c, '      $moedas', size.x - 44, 58, 17);
    _moeda(c, Offset(size.x - 56 - '$moedas'.length * 4.5, 58), 10);
    if (tempo < 3.5 && estado == Estado.correndo) {
      _bolha(c, dica, size.x / 2, size.y * .58, 20, alpha: (3.5 - tempo).clamp(0.0, 1.0));
    }
  }

  void _estrela(Canvas c, Offset o, double r, bool acesa) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final q = o + Offset.fromDirection(-pi / 2 + i * pi / 5, i.isEven ? r : r * .48);
      i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    }
    p.close();
    c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 5
          ..color = const Color(0xFFFFFFFF));
    c.drawPath(p, Paint()..color = acesa ? const Color(0xFFFFB800) : const Color(0xFFCFC3D8));
  }

  void _bolha(Canvas c, String s, double x, double y, double tam, {double alpha = 1}) {
    final tp = _tp(s, tam, const Color(0xFF4A2C5A));
    final r = Rect.fromCenter(center: Offset(x, y), width: tp.width + 22, height: tp.height + 8);
    c.drawRRect(RRect.fromRectAndRadius(r.shift(const Offset(0, 3)), const Radius.circular(99)),
        Paint()..color = Color.fromRGBO(226, 207, 233, alpha));
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(99)), Paint()..color = Color.fromRGBO(255, 255, 255, alpha));
    if (alpha < 1) {
      c.saveLayer(r.inflate(4), Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
      tp.paint(c, Offset(x - tp.width / 2, y - tp.height / 2));
      c.restore();
    } else {
      tp.paint(c, Offset(x - tp.width / 2, y - tp.height / 2));
    }
  }

  void _txt(Canvas c, String s, double x, double y, double tam, Color cor, {bool borda = false}) {
    if (borda) {
      final b = _tp(s, tam, const Color(0xFFFFFFFF), contorno: true);
      b.paint(c, Offset(x - b.width / 2, y - b.height / 2));
    }
    final tp = _tp(s, tam, cor);
    tp.paint(c, Offset(x - tp.width / 2, y - tp.height / 2));
  }

  final _cache = <String, TextPainter>{};
  TextPainter _tp(String s, double tam, Color cor, {bool contorno = false}) {
    final chave = '$s|${tam.round()}|${cor.toARGB32()}|$contorno';
    if (_cache.length > 300) _cache.clear();
    return _cache.putIfAbsent(chave, () {
      final estilo = TextStyle(
        fontFamily: 'Fredoka',
        fontSize: tam.roundToDouble(),
        fontWeight: FontWeight.w700,
        color: contorno ? null : cor,
        foreground: contorno
            ? (Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..color = cor)
            : null,
      );
      return TextPainter(text: TextSpan(text: s, style: estilo), textDirection: TextDirection.ltr)..layout();
    });
  }
}

enum Estado { correndo, chegando, entregando, fim }

/// Pega o arrastar do dedo na tela toda.
class _Controle extends PositionComponent with DragCallbacks, TapCallbacks {
  final CorridaGame g;
  _Controle(this.g);

  @override
  void onGameResize(Vector2 s) {
    super.onGameResize(s);
    size = s;
  }

  void _ir(double xTela) => g.alvoX = ((xTela - g.size.x / 2) / (g.size.x * .44)).clamp(-.82, .82);

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _ir(event.localPosition.x);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) => _ir(event.localEndPosition.x);

  @override
  void onTapDown(TapDownEvent event) => _ir(event.localPosition.x);
}

// ---------- objetos da trilha ----------

sealed class _Obj {
  double get z;
  void update(double dt, CorridaGame g) {}
  void render(Canvas c, CorridaGame g, double z);
}

class _Portal extends _Obj {
  final Portais e;
  bool usado = false;
  int escolhido = 0;
  double x = 0;
  _Portal(this.e);
  @override
  double get z => e.z;
  bool get movel => e.movel;

  @override
  void update(double dt, CorridaGame g) {
    if (movel && !usado) x = sin(g.tempo * 1.6 + e.z) * .5;
  }

  @override
  void render(Canvas c, CorridaGame g, double z) {
    if (movel) {
      _porta(c, g, z, x - .5, x + .5, e.esq, escolhido != 0);
    } else {
      _porta(c, g, z, -1, 0, e.esq, escolhido == -1);
      _porta(c, g, z, 0, 1, e.dir!, escolhido == 1);
    }
  }

  void _porta(Canvas c, CorridaGame g, double z, double x0, double x1, Op op, bool pego) {
    if (usado && !pego) return; // o portal que ficou para trás some
    final u = g._u(z), y = g._y(z), alto = .55 * u;
    final l = g._x(x0, z) + 3, r = g._x(x1, z) - 3;
    final cor = op.boa ? const Color(0xFF4CD964) : const Color(0xFFFF6B6B);
    final a = pego ? .25 : .62;
    c.drawRRect(RRect.fromLTRBR(l, y - alto, r, y, Radius.circular(u * .06)), Paint()..color = cor.withValues(alpha: a));
    final poste = Paint()..color = op.boa ? const Color(0xFF2E9E48) : const Color(0xFFD94B4B);
    c.drawRRect(RRect.fromLTRBR(l - u * .03, y - alto - u * .05, l + u * .03, y, Radius.circular(u * .03)), poste);
    c.drawRRect(RRect.fromLTRBR(r - u * .03, y - alto - u * .05, r + u * .03, y, Radius.circular(u * .03)), poste);
    if (!pego) g._txt(c, op.rotulo, (l + r) / 2, y - alto / 2, (u * .3).clamp(10, 60), const Color(0xFFFFFFFF));
  }
}

class _BichoVivo extends _Obj {
  final Bicho e;
  late double fome = e.fome.toDouble();
  double pendente = 0, pulo = 0, saida = 0, x;
  bool saindo = false;
  _BichoVivo(this.e) : x = e.x;
  @override
  double get z => e.z;

  void comeu(CorridaGame g) {
    fome = 0;
    saindo = true;
    g.textos.add(_Texto('💖', x, 0xFFFF7EB6));
  }

  @override
  void update(double dt, CorridaGame g) {
    pulo = max(0, pulo - dt);
    if (saindo) {
      saida = min(1, saida + dt * .9);
    } else if (e.anda) {
      x = sin(g.tempo * 1.3 + e.z * .7) * .55;
    }
  }

  double get xTela => saindo ? x + (x >= 0 ? 1 : -1) * saida * 1.4 : x;

  @override
  void render(Canvas c, CorridaGame g, double z) {
    final esp = e.especie;
    final p = pulo > 0 ? sin(pulo / .25 * pi) * .08 : 0.0;
    final andando = saindo ? sin(saida * 30).abs() * .04 : 0.0;
    g._img(c, esp.emoji, xTela, z, esp.tamanho, alto: p + andando, alpha: 1 - saida * .6, virar: saindo && x < 0);
    if (!saindo && fome > 0) {
      final u = g._u(z);
      final falta = (fome / g.fruta.valor).ceil();
      g._bolha(c, '${g.fruta.emoji} $falta', g._x(xTela, z), g._y(z) - esp.tamanho * u - u * .12, (u * .16).clamp(11, 26));
    }
  }
}

/// O que o ímã puxa: chegando perto, vem para a frente dela.
mixin _Puxado on _Obj {
  abstract double x;
  bool pego = false;
  @override
  void update(double dt, CorridaGame g) {
    final rel = z - g.dist;
    if (g.ima > 0 && !pego && rel > -.5 && rel < 5) x += (g.px - x) * min(1, dt * 9);
  }
}

class _Monte extends _Obj with _Puxado {
  final Fruteira e;
  @override
  double x;
  _Monte(this.e) : x = e.x;
  @override
  double get z => e.z;

  @override
  void render(Canvas c, CorridaGame g, double z) {
    if (pego) return;
    for (var i = 0; i < e.qtd; i++) {
      final dx = (i - (e.qtd - 1) / 2) * .13;
      g._img(c, g.fruta.emoji, x + dx, z, .17, alto: (i.isOdd ? .06 : 0) + sin(g.tempo * 4 + i) * .02);
    }
  }
}

class _MoedaNaTrilha extends _Obj with _Puxado {
  final Moeda e;
  @override
  double x;
  _MoedaNaTrilha(this.e) : x = e.x;
  @override
  double get z => e.z;

  @override
  void render(Canvas c, CorridaGame g, double z) {
    if (!pego) g._img(c, '🪙', x, z, .2, alto: .05 + sin(g.tempo * 5 + e.z * 2) * .02);
  }
}

class _ImaNaTrilha extends _Obj {
  final Ima e;
  bool pego = false;
  _ImaNaTrilha(this.e);
  @override
  double get z => e.z;

  @override
  void render(Canvas c, CorridaGame g, double z) {
    if (pego) return;
    final o = Offset(g._x(e.x, z), g._y(z) - g._u(z) * .22);
    c.drawCircle(o, g._u(z) * .24, Paint()..color = const Color(0x99FFFFFF));
    g._img(c, '🧲', e.x, z, .3, alto: .07 + sin(g.tempo * 4) * .02);
  }
}

class _Perigo extends _Obj {
  final Tropeco e;
  bool usado = false;
  double x;
  _Perigo(this.e) : x = e.x;
  @override
  double get z => e.z;
  double get meio => e.abelha ? .25 : .3;

  @override
  void update(double dt, CorridaGame g) {
    if (e.abelha && !usado) x = sin(g.tempo * 1.5 + e.z) * .6;
  }

  @override
  void render(Canvas c, CorridaGame g, double z) {
    final u = g._u(z), o = Offset(g._x(x, z), g._y(z));
    if (e.abelha) {
      c.drawOval(Rect.fromCenter(center: o, width: u * .26, height: u * .07), Paint()..color = const Color(0x33000000));
      if (!usado) g._img(c, '🐝', x, z, .32, alto: .16 + sin(g.tempo * 9) * .03, virar: cos(g.tempo * 1.5 + e.z) > 0);
      return;
    }
    final cor = Color(g.fase.mundo.poca);
    Rect oval(double dx, double dy, double w, double h) => Rect.fromCenter(center: o + Offset(dx * u, dy * u), width: w * u, height: h * u);
    final p = Paint()..color = cor;
    c.drawOval(oval(0, 0, .56, .17), p);
    c.drawOval(oval(-.2, .03, .26, .1), p);
    c.drawOval(oval(.21, -.03, .24, .1), p);
    c.drawOval(oval(-.08, -.03, .2, .04), Paint()..color = Color.lerp(cor, const Color(0xFFFFFFFF), .5)!);
  }
}

class _Tiro {
  double x, z, giro = 0;
  final _BichoVivo? alvo; // null = vai para o Bocão
  final int valor;
  bool chegou = false;
  _Tiro(this.x, this.z, this.alvo, this.valor);
}

class _Texto {
  static const duracao = 1.0;
  final String s;
  final double x;
  final int cor;
  double vida = duracao;
  _Texto(this.s, this.x, this.cor);
}
