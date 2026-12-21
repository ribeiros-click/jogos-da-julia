import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/particles.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

import '../../common.dart' show Sfx, rng;
import 'fases.dart';
import 'tabuleiro.dart';

Future<void> _esperar(double s) => Future.delayed(Duration(milliseconds: (s * 1000).round()));

/// O tabuleiro do Jardim Encantado, desenhado com o Flame.
class JardimGame extends FlameGame {
  final Fase fase;
  final void Function() onMudou;
  final void Function(bool venceu, int estrelas) onFim;

  late final Tabuleiro tab = Tabuleiro(fase);
  late int jogadas = fase.jogadas;
  late final Map<int, int> faltam = Map.of(fase.coletar);
  int pontos = 0;

  bool ocupado = false, acabou = false;
  double ocioso = 0;
  late double cel;
  late Vector2 origem;
  late FundoTabuleiro fundo;
  late ClipComponent clip;
  final comps = <int, _PecaComp>{};
  final sprites = <int, ui.Image>{};
  int? selecionada;

  JardimGame({required this.fase, required this.onMudou, required this.onFim}) {
    // as animações seguem o relógio da jogada; sem frames (app em segundo plano) nada se move mesmo
    pauseWhenBackgrounded = false;
  }

  @override
  Color backgroundColor() => const Color(0x00000000);

  bool get venceu => faltam.values.every((v) => v <= 0) && tab.geloRestante == 0;

  int get estrelasAgora {
    final f = jogadas / fase.jogadas;
    return f >= .3 ? 3 : f >= .12 ? 2 : 1;
  }

  @override
  Future<void> onLoad() async {
    cel = min(size.x / tab.colunas, size.y / tab.linhas).floorToDouble();
    final larg = cel * tab.colunas, alt = cel * tab.linhas;
    origem = Vector2(((size.x - larg) / 2).floorToDouble(), ((size.y - alt) / 2).floorToDouble());
    _criarSprites();
    // Na web as fontes de emoji chegam aos poucos: redesenha quando chegar uma nova.
    PaintingBinding.instance.systemFonts.addListener(_criarSprites);
    fundo = FundoTabuleiro(this)
      ..position = origem
      ..size = Vector2(larg, alt);
    clip = ClipComponent.rectangle(position: origem, size: Vector2(larg, alt), priority: 1);
    add(fundo);
    add(clip);
    for (var i = 0; i < tab.pecas.length; i++) {
      final p = tab.pecas[i];
      if (p == null) continue;
      final c = _PecaComp(this, p)..position = _rel(tab.lin(i), tab.col(i));
      comps[p.id] = c;
      clip.add(c);
      // entrada: as peças caem do alto
      c.position.y -= alt;
      c.add(MoveByEffect(Vector2(0, alt), EffectController(duration: .45 + tab.lin(i) * .03, curve: Curves.easeOutBack)));
    }
  }

  @override
  void onRemove() {
    PaintingBinding.instance.systemFonts.removeListener(_criarSprites);
    super.onRemove();
  }

  void _criarSprites() {
    final s = (cel * .74).ceilToDouble();
    ui.Image emoji(String e) {
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec);
      final tp = TextPainter(
        text: TextSpan(text: e, style: TextStyle(fontSize: s * .8, height: 1)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset((s - tp.width) / 2, (s - tp.height) / 2));
      return rec.endRecording().toImageSync(s.toInt(), s.toInt());
    }

    for (var t = 0; t < pecasEmoji.length; t++) {
      sprites[t] = emoji(pecasEmoji[t]);
    }
    sprites[-1] = emoji('🌈');
  }

  Vector2 _rel(int r, int c) => Vector2((c + .5) * cel, (r + .5) * cel);
  Vector2 _abs(int i) => origem + _rel(tab.lin(i), tab.col(i));

  int? celulaEm(Vector2 local) {
    final c = (local.x / cel).floor(), r = (local.y / cel).floor();
    if (!tab.dentro(r, c)) return null;
    final i = tab.idx(r, c);
    return tab.jogavel[i] ? i : null;
  }

  // ---------- jogadas ----------

  void tocar(int i) {
    if (ocupado || acabou) return;
    ocioso = 0;
    if (selecionada == null) {
      selecionada = i;
      Sfx.tap();
    } else if (selecionada == i) {
      selecionada = null;
    } else if (tab.adjacentes(selecionada!, i)) {
      final a = selecionada!;
      selecionada = null;
      tentar(a, i);
    } else {
      selecionada = i;
      Sfx.tap();
    }
  }

  void arrastar(int i, Vector2 dir) {
    final r = tab.lin(i), c = tab.col(i);
    final (dr, dc) = dir.x.abs() > dir.y.abs() ? (0, dir.x.sign.toInt()) : (dir.y.sign.toInt(), 0);
    if (!tab.dentro(r + dr, c + dc)) return;
    final j = tab.idx(r + dr, c + dc);
    if (!tab.jogavel[j]) return;
    selecionada = null;
    tentar(i, j);
  }

  Future<void> tentar(int a, int b) async {
    if (ocupado || acabou) return;
    final pa = tab.pecas[a], pb = tab.pecas[b];
    if (pa == null || pb == null) return;
    final ca = comps[pa.id], cb = comps[pb.id];
    if (ca == null || cb == null) return;
    ocupado = true;
    ocioso = 0;
    _mover(ca, _rel(tab.lin(b), tab.col(b)), .14);
    _mover(cb, _rel(tab.lin(a), tab.col(a)), .14);
    await _esperar(.16);
    final j = tab.jogar(a, b);
    if (j == null) {
      Sfx.bad();
      _mover(ca, _rel(tab.lin(a), tab.col(a)), .14);
      _mover(cb, _rel(tab.lin(b), tab.col(b)), .14);
      await _esperar(.16);
      ocupado = false;
      return;
    }
    jogadas--;
    onMudou();
    for (final passo in j.passos) {
      await _animarPasso(passo);
    }
    if (j.embaralhou) {
      await _esperar(.2);
      for (var i = 0; i < tab.pecas.length; i++) {
        final p = tab.pecas[i];
        if (p != null) _mover(comps[p.id]!, _rel(tab.lin(i), tab.col(i)), .35);
      }
      await _esperar(.4);
    }
    _sincronizar();
    ocupado = false;
    onMudou();
    if (venceu) {
      acabou = true;
      await _esperar(.3);
      onFim(true, estrelasAgora);
    } else if (jogadas <= 0) {
      acabou = true;
      await _esperar(.3);
      onFim(false, 0);
    }
  }

  void _mover(_PecaComp c, Vector2 para, double dur, {Curve curve = Curves.easeInOut}) {
    c.children.whereType<MoveToEffect>().toList().forEach((e) => e.removeFromParent());
    c.add(MoveToEffect(para, EffectController(duration: dur, curve: curve)));
  }

  Future<void> _animarPasso(Passo p) async {
    // efeitos dos especiais
    for (final d in p.disparos) {
      final pos = _abs(d.indice);
      switch (d.esp) {
        case Especial.linhaH:
          add(_Feixe(Vector2(origem.x, pos.y - cel * .35), Vector2(cel * tab.colunas, cel * .7)));
        case Especial.linhaV:
          add(_Feixe(Vector2(pos.x - cel * .35, origem.y), Vector2(cel * .7, cel * tab.linhas)));
        case Especial.bomba:
          add(_Anel(pos, cel * 1.6));
        case Especial.arcoIris:
          add(_Anel(pos, cel * 3, arcoIris: true));
        case Especial.nenhum:
          break;
      }
    }
    if (p.disparos.isNotEmpty) {
      Sfx.coin();
    } else {
      Sfx.pop();
    }
    if (p.criadas.isNotEmpty) Future.delayed(const Duration(milliseconds: 120), Sfx.ok);

    // peças que somem
    for (final e in p.removidas.entries) {
      final peca = e.value;
      final c = comps.remove(peca.id);
      final cor = Color(peca.tipo >= 0 ? pecasCor[peca.tipo] : 0xFFFFFFFF);
      _estourar(_abs(e.key), cor);
      if (faltam.containsKey(peca.tipo) && faltam[peca.tipo]! > 0) faltam[peca.tipo] = faltam[peca.tipo]! - 1;
      if (c != null) {
        c.add(ScaleEffect.to(Vector2.zero(), EffectController(duration: .18, curve: Curves.easeIn),
            onComplete: c.removeFromParent));
      }
    }
    // gelo
    for (final e in p.gelo.entries) {
      fundo.gelo[e.key] = e.value;
      _estourar(_abs(e.key), const Color(0xFFBFE6FF), n: 6);
    }
    // novos especiais
    for (final e in p.criadas.entries) {
      final c = comps[e.value.id];
      if (c == null) continue;
      c
        ..tipo = e.value.tipo
        ..esp = e.value.esp;
      c.add(ScaleEffect.to(Vector2.all(1.3), EffectController(duration: .12, reverseDuration: .12)));
    }
    pontos += p.pontos;
    onMudou();
    await _esperar(.22);

    // quedas
    var maior = 0.0;
    for (final q in p.quedas) {
      final destino = _rel(tab.lin(q.para), tab.col(q.para));
      var c = comps[q.peca.id];
      if (q.nova || c == null) {
        c = _PecaComp(this, q.peca)..position = _rel(q.deLinha, q.coluna);
        comps[q.peca.id] = c;
        clip.add(c);
      }
      final dist = (destino.y - c.position.y).abs() / cel;
      final dur = .08 + dist * .06;
      maior = max(maior, dur);
      _mover(c, destino, dur, curve: Curves.easeIn);
    }
    await _esperar(maior + .04);
  }

  /// Garante que a tela bate com a lógica (rede de segurança).
  void _sincronizar() {
    final vivos = <int>{};
    for (var i = 0; i < tab.pecas.length; i++) {
      final p = tab.pecas[i];
      if (p == null) continue;
      vivos.add(p.id);
      var c = comps[p.id];
      if (c == null) {
        c = _PecaComp(this, p);
        comps[p.id] = c;
        clip.add(c);
      }
      c
        ..tipo = p.tipo
        ..esp = p.esp
        ..scale = Vector2.all(1);
      final alvo = _rel(tab.lin(i), tab.col(i));
      if (c.position.distanceTo(alvo) > 1) c.position = alvo;
    }
    for (final id in comps.keys.where((k) => !vivos.contains(k)).toList()) {
      comps.remove(id)?.removeFromParent();
    }
    for (var i = 0; i < tab.gelo.length; i++) {
      fundo.gelo[i] = tab.gelo[i];
    }
  }

  void _estourar(Vector2 pos, Color cor, {int n = 9}) {
    add(ParticleSystemComponent(
      position: pos,
      priority: 5,
      particle: Particle.generate(
        count: n,
        lifespan: .55,
        generator: (_) {
          final ang = rng.nextDouble() * 2 * pi;
          final vel = cel * (1.5 + rng.nextDouble() * 2.5);
          return AcceleratedParticle(
            acceleration: Vector2(0, cel * 9),
            speed: Vector2(cos(ang), sin(ang)) * vel,
            child: CircleParticle(radius: cel * (.05 + rng.nextDouble() * .06), paint: Paint()..color = cor),
          );
        },
      ),
    ));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (ocupado || acabou) return;
    ocioso += dt;
    if (ocioso > 6) {
      ocioso = 0;
      final d = tab.dica();
      if (d == null) return;
      for (final i in [d.$1, d.$2]) {
        final c = comps[tab.pecas[i]?.id];
        c?.add(ScaleEffect.to(
          Vector2.all(1.18),
          EffectController(duration: .25, reverseDuration: .25, repeatCount: 3),
        ));
      }
    }
  }
}

/// Fundo do tabuleiro: casas, gelo e entrada de toques/arrastos.
class FundoTabuleiro extends PositionComponent with TapCallbacks, DragCallbacks {
  final JardimGame g;
  late final List<int> gelo = List.of(g.tab.gelo);
  int? _inicio;
  Vector2 _arrasto = Vector2.zero();
  FundoTabuleiro(this.g);

  @override
  void render(Canvas canvas) {
    final cel = g.cel;
    final casa = Paint()..color = const Color(0x99FFFFFF);
    final borda = Paint()
      ..color = const Color(0x55B993D6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final gelo1 = Paint()..color = const Color(0xAA9AD8FF);
    final gelo2 = Paint()..color = const Color(0xDD5FB6F2);
    final brilho = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < g.tab.jogavel.length; i++) {
      if (!g.tab.jogavel[i]) continue;
      final r = g.tab.lin(i), c = g.tab.col(i);
      final rect = Rect.fromLTWH(c * cel + 1.5, r * cel + 1.5, cel - 3, cel - 3);
      final rr = RRect.fromRectAndRadius(rect, Radius.circular(cel * .2));
      canvas.drawRRect(rr, casa);
      if (gelo[i] > 0) {
        canvas.drawRRect(rr, gelo[i] >= 2 ? gelo2 : gelo1);
        // floquinho no canto
        final o = rect.topLeft + Offset(cel * .2, cel * .2);
        final t = cel * .09;
        for (var k = 0; k < 3; k++) {
          final a = k * pi / 3;
          canvas.drawLine(o + Offset(cos(a) * t, sin(a) * t), o - Offset(cos(a) * t, sin(a) * t), brilho);
        }
      }
      canvas.drawRRect(rr, borda);
    }
    final sel = g.selecionada;
    if (sel != null) {
      final r = g.tab.lin(sel), c = g.tab.col(sel);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(c * cel + 1, r * cel + 1, cel - 2, cel - 2), Radius.circular(cel * .22)),
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    final i = g.celulaEm(event.localPosition);
    if (i != null) g.tocar(i);
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _inicio = g.celulaEm(event.localPosition);
    _arrasto = Vector2.zero();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    if (_inicio == null) return;
    _arrasto += event.localDelta;
    if (_arrasto.length > g.cel * .3) {
      g.arrastar(_inicio!, _arrasto);
      _inicio = null;
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _inicio = null;
  }
}

/// Uma peça do jardim.
class _PecaComp extends PositionComponent {
  final JardimGame g;
  int tipo;
  Especial esp;
  double _t = rng.nextDouble() * 10;
  _PecaComp(this.g, Peca p)
      : tipo = p.tipo,
        esp = p.esp,
        super(anchor: Anchor.center, size: Vector2.all(g.cel));

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
  }

  @override
  void render(Canvas canvas) {
    final cel = g.cel;
    final centro = Offset(cel / 2, cel / 2);
    final cor = Color(tipo >= 0 ? pecasCor[tipo] : 0xFFFFFFFF);
    // bolinha colorida de fundo
    canvas.drawCircle(centro, cel * .4, Paint()..color = cor.withValues(alpha: .22));

    switch (esp) {
      case Especial.linhaH:
      case Especial.linhaV:
        final h = esp == Especial.linhaH;
        final faixa = Paint()..color = cor.withValues(alpha: .55);
        final r = h
            ? Rect.fromCenter(center: centro, width: cel * .92, height: cel * .3)
            : Rect.fromCenter(center: centro, width: cel * .3, height: cel * .92);
        canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(cel * .15)), faixa);
        final seta = Paint()..color = const Color(0xFFFFFFFF);
        final d = cel * .4 + sin(_t * 8) * cel * .03;
        for (final s in [-1.0, 1.0]) {
          final p = h ? centro + Offset(s * d, 0) : centro + Offset(0, s * d);
          final path = Path();
          final k = cel * .09;
          if (h) {
            path
              ..moveTo(p.dx + s * k, p.dy)
              ..lineTo(p.dx - s * k, p.dy - k)
              ..lineTo(p.dx - s * k, p.dy + k);
          } else {
            path
              ..moveTo(p.dx, p.dy + s * k)
              ..lineTo(p.dx - k, p.dy - s * k)
              ..lineTo(p.dx + k, p.dy - s * k);
          }
          canvas.drawPath(path..close(), seta);
        }
      case Especial.bomba:
        final pulso = 1 + sin(_t * 6) * .06;
        canvas.drawCircle(
          centro,
          cel * .44 * pulso,
          Paint()
            ..color = const Color(0xFFFFC93C)
            ..style = PaintingStyle.stroke
            ..strokeWidth = cel * .08,
        );
        for (var k = 0; k < 4; k++) {
          final a = _t * 2 + k * pi / 2;
          canvas.drawCircle(centro + Offset(cos(a), sin(a)) * cel * .44 * pulso, cel * .05, Paint()..color = const Color(0xFFFFFFFF));
        }
      case Especial.arcoIris:
        canvas.save();
        canvas.translate(centro.dx, centro.dy);
        canvas.rotate(_t * 2);
        canvas.drawCircle(
          Offset.zero,
          cel * .42,
          Paint()
            ..shader = ui.Gradient.sweep(Offset.zero, const [
              Color(0xFFFF6B6B), Color(0xFFFFC93C), Color(0xFF2ECC71), Color(0xFF48A9F0), Color(0xFF9B6CF6), Color(0xFFFF6B6B),
            ]),
        );
        canvas.restore();
        canvas.drawCircle(centro, cel * .3, Paint()..color = const Color(0xFFFFFFFF));
      case Especial.nenhum:
        break;
    }

    final img = g.sprites[tipo];
    if (img != null) {
      final s = img.width.toDouble() * (esp == Especial.arcoIris ? .75 : 1);
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromCenter(center: centro, width: s, height: s),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
  }
}

/// Raio de luz do foguete.
class _Feixe extends PositionComponent {
  double vida = 0;
  _Feixe(Vector2 pos, Vector2 tam) : super(position: pos, size: tam, priority: 4);

  @override
  void update(double dt) {
    vida += dt;
    if (vida > .35) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final a = (1 - vida / .35).clamp(0.0, 1.0);
    final r = RRect.fromRectAndRadius(size.toRect(), Radius.circular(min(size.x, size.y) / 2));
    canvas.drawRRect(r, Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: .85 * a));
    canvas.drawRRect(r.deflate(min(size.x, size.y) * .3), Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: a));
  }
}

/// Onda de explosão da bomba e do arco-íris.
class _Anel extends PositionComponent {
  final double raio;
  final bool arcoIris;
  double vida = 0;
  _Anel(Vector2 pos, this.raio, {this.arcoIris = false}) : super(position: pos, priority: 4);

  @override
  void update(double dt) {
    vida += dt;
    if (vida > .45) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final f = (vida / .45).clamp(0.0, 1.0);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10 * (1 - f) + 2;
    if (arcoIris) {
      paint.shader = ui.Gradient.sweep(Offset.zero, const [
        Color(0xFFFF6B6B), Color(0xFFFFC93C), Color(0xFF2ECC71), Color(0xFF48A9F0), Color(0xFF9B6CF6), Color(0xFFFF6B6B),
      ]);
    } else {
      paint.color = const Color(0xFFFFC93C).withValues(alpha: 1 - f);
    }
    canvas.drawCircle(Offset.zero, raio * (.2 + f), paint);
  }
}
