import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../common.dart' show rng;
import '../../conforto.dart';
import 'cenario.dart';
import 'chefe.dart';
import 'personagens.dart';
import 'pincel.dart';
import 'regras.dart';

/// O que só existe no desenho: câmera, cabelo, poeirinhas, brilhos e tremidas.
class Cena {
  Partida partida;
  final _pedacos = <int, ui.Picture>{};
  final pose = PoseJulia();
  double camX = 0, camY = 0, t = 0, bandeira = 0, acende = 0, treme = 0, claroTela = 0, bolaY = 300, giro = 0;

  /// Onde a Julia estava no passo anterior: o desenho passa por entre os dois.
  double antesX = 0, antesY = 0, meio = 1;
  double _cvx = 0, _cvy = 0, _base = 300, _ultimo = 0;
  final molas = <int, double>{}, batidas = <int, double>{}, felizes = <int, double>{};
  final poeiras = <_Poeira>[], rastro = <Offset>[];
  bool _pular = true; // a câmera começa já no lugar

  Cena(this.partida) {
    _zerar();
  }

  void _zerar() {
    antesX = partida.x;
    antesY = partida.y;
    _base = partida.y;
    bolaY = 300;
    bandeira = acende = treme = claroTela = 0;
    pose
      ..passada = 0
      ..aperto = 0
      ..caboX = 0
      ..caboY = 0
      ..feliz = false;
    molas.clear();
    batidas.clear();
    felizes.clear();
    poeiras.clear();
    rastro.clear();
    _pular = true;
  }

  void trocar(Partida p) {
    if (p.fase != partida.fase) _soltarPedacos();
    partida = p;
    _zerar();
  }

  void _soltarPedacos() {
    for (final q in _pedacos.values) {
      q.dispose();
    }
    _pedacos.clear();
  }

  void dispose() => _soltarPedacos();

  ui.Picture pedacoDe(int k) => _pedacos[k] ??= gravarPedaco(partida.fase, k);

  void passo(double dt, bool pausado) {
    if (pausado) return;
    t += dt;
    final p = partida, j = pose;
    if (p.noChao) j.passada += p.vx * p.lado * dt / 15.5;
    j.aperto = max(0, j.aperto - dt * 6);
    // o cabelo é uma molinha puxada pelo vento da corrida e do pulo
    final ax = (-(p.vx * p.lado) / 16 - j.caboX) * 120 - _cvx * 11, ay = (-p.vy / 30 - j.caboY) * 120 - _cvy * 11;
    _cvx += ax * dt;
    _cvy += ay * dt;
    j.caboX += _cvx * dt;
    j.caboY += _cvy * dt;
    j
      ..correr += ((p.vx.abs() / Pulo.anda).clamp(0.0, 1.0) - j.correr) * min(1, dt * 16)
      ..vy = p.vy
      ..lado = p.lado
      ..noAr = !p.noChao || p.emBolha
      ..agua = p.fase.agua
      ..planando = p.planando
      ..freio = p.noChao && p.vx * p.lado < -30
      ..feliz = p.fim || (p.chefe?.vida == 0)
      ..poder = p.poder
      ..estrela = p.estrela
      ..t = t;
    if (p.fase.jeito == Jeito.fuga) {
      final y = p.fase.sob(p.bola, 0)?.y ?? bolaY;
      bolaY += (y - bolaY) * min(1, dt * 9);
      giro = p.bola / Partida.raioBola;
      if (p.bola > p.x - 300 && !Conforto.calmo) treme = max(treme, .16);
    }
    if (p.naBandeira) bandeira = min(1, bandeira + dt * 3);
    if (p.fim) acende = min(1, acende + dt * 2);
    treme = max(0, treme - dt * 3.2);
    claroTela = max(0, claroTela - dt * 2.6);
    molas.updateAll((_, v) => max(0, v - dt * 4));
    batidas.updateAll((_, v) => max(0, v - dt * 5));
    felizes.updateAll((_, v) => v + dt / 1.3);
    for (final q in poeiras) {
      q.passo(dt);
    }
    poeiras.removeWhere((q) => q.vida <= 0);
    if (Conforto.calmo) return;
    if (p.estrela > 0) {
      rastro.add(Offset(p.x, p.y - 30));
      if (rastro.length > 14) rastro.removeAt(0);
    } else if (rastro.isNotEmpty) {
      rastro.removeAt(0);
    }
    // poeirinha do passo
    if (p.noChao && p.vx.abs() > 180 && rng.nextDouble() < dt * 9) _soltar(1, p.x - p.lado * 8, p.y, 0xFFFFFF, 34);
    if (p.fase.agua && rng.nextDouble() < dt * 2.5) poeiras.add(_Poeira(p.x + p.lado * 10, p.y - 52, 0, -50, 0xDDF6FF, g: -40, r: 3.4));
  }

  void aviso(Aviso a) {
    final p = partida, f = p.fase;
    switch (a) {
      case Aviso.pousou:
        pose.aperto = 1;
        _soltar(6, p.x, p.y, 0xFFFFFF, 60);
      case Aviso.pulou:
        _soltar(4, p.x, p.y, 0xFFFFFF, 45);
      case Aviso.asas:
        _soltar(10, p.x, p.y - 30, 0xFFB3E3, 110);
      case Aviso.mola:
        for (final (i, m) in f.molas.indexed) {
          if ((m.dx - p.x).abs() < 40) molas[i] = 1;
        }
        _soltar(10, p.x, p.y, 0xFFE27A, 140);
      case Aviso.vagalume:
        _soltar(5, p.x, p.y - 30, 0xFFE27A, 90);
      case Aviso.lanterna || Aviso.gatinho || Aviso.resgatou || Aviso.bandeira || Aviso.chegou:
        _soltar(20, p.x, p.y - 40, 0xFFC93C, 190, brilha: true);
        claroTela = .5;
      case Aviso.feliz:
        for (final i in p.felizes.keys) {
          felizes.putIfAbsent(i, () => 0);
        }
        _soltar(12, p.x, p.y, 0xFF7EB6, 150);
      case Aviso.caixa:
        for (final i in p.caixas) {
          batidas.putIfAbsent(i, () => 1);
        }
        _soltar(8, p.x, p.y - 62, 0xFFE27A, 130);
      case Aviso.poder:
        _soltar(18, p.x, p.y - 40, 0xFFB3E3, 170, brilha: true);
        claroTela = .35;
      case Aviso.tocou:
        treme = .6;
        _soltar(8, p.x, p.y - 30, 0xFF8DBB, 150);
      case Aviso.chefeTocado:
        treme = .8;
        _soltar(20, p.x, p.y, 0xFFD93C, 220, brilha: true);
      case Aviso.chefeFeliz:
        treme = 1;
        claroTela = 1;
        _soltar(40, p.chefe!.x, p.chefe!.y - 40, 0xFF7EB6, 260, brilha: true);
      case Aviso.chefeChao:
        treme = .7;
        _soltar(12, p.chefe!.x, p.chefe!.y, 0xFFFFFF, 160);
      case Aviso.tremeu || Aviso.falta || Aviso.bolha || Aviso.semPoder:
    }
  }

  void _soltar(int n, double x, double y, int cor, double v, {bool brilha = false}) {
    if (Conforto.calmo) return;
    for (var i = 0; i < n; i++) {
      final a = -pi * rng.nextDouble();
      poeiras.add(_Poeira(x, y, cos(a) * v * (.4 + rng.nextDouble()), sin(a) * v * (.3 + rng.nextDouble()), cor, brilha: brilha, r: 2.5 + rng.nextDouble() * 3.5));
    }
  }

  /// Segue a Julia com calma, olhando para a frente. Na arena ela para no meio.
  void camera(double l, double h) {
    final p = partida, dt = min(.05, t - _ultimo), a = p.fase.arena;
    _ultimo = t;
    // um pulinho não mexe a câmera para cima e para baixo
    if (p.noChao || p.y < _base - 150 || p.y > _base) _base = p.y;
    final double limite = max<double>(0, p.fase.largura - l);
    final double alvoX = a != null && p.trancada ? ((a.de + a.ate) / 2 - l / 2).clamp(0.0, limite) : (p.x - l * (p.fase.jeito.sozinha ? .36 : p.fase.jeito == Jeito.fuga ? .5 : .42) + p.lado * 50).clamp(0.0, limite);
    final double alvoY = p.fase.agua || p.fase.jeito == Jeito.voo ? 0 : min(0.0, _base - 195.0);
    if (_pular) {
      camX = alvoX;
      camY = alvoY;
      _pular = false;
      return;
    }
    camX += (alvoX - camX) * (1 - exp(-4.2 * dt));
    camY += (alvoY - camY) * (1 - exp(-3.4 * dt));
  }
}

class _Poeira {
  double x, y, vx, vy, vida = 1;
  final int cor;
  final double g, r;
  final bool brilha;
  _Poeira(this.x, this.y, this.vx, this.vy, this.cor, {this.g = 260, this.r = 4, this.brilha = false});
  void passo(double dt) {
    x += vx * dt;
    y += vy * dt;
    vy += g * dt;
    vida -= dt * (brilha ? 1.3 : 2);
  }
}

class PintorReino extends CustomPainter {
  final Cena cena;
  PintorReino(this.cena, Listenable quadro) : super(repaint: quadro);

  @override
  void paint(Canvas c, Size size) {
    // a altura vale 390; em telas mais quadradas aparece mais céu, para caber largura
    final esc = min(size.height / 390, size.width / 640), l = size.width / esc, h = size.height / esc;
    final pa = cena.partida, f = pa.fase, t = cena.t, tt = pa.tempo;
    cena.camera(l, h);
    final sacode = Conforto.calmo ? 0.0 : cena.treme * cena.treme * 7;
    c
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(esc)
      ..translate(0, h - 390);
    desenharFundo(c, f.mundo, cena.camX * (Conforto.calmo ? .4 : 1), cena.camY, l, h, t, agua: f.agua, jeito: f.jeito);
    c
      ..save()
      ..translate(-cena.camX + sin(t * 90) * sacode, -cena.camY + cos(t * 77) * sacode);
    final p = Lapis(c);
    if (f.torre) desenharTorre(c, f, cena.camY, h, t);
    final de = (cena.camX / pedaco).floor() - (cena.camX < 1 ? 1 : 0), ate = ((cena.camX + l) / pedaco).floor();
    for (var k = de; k <= ate; k++) {
      c.drawPicture(cena.pedacoDe(k));
    }
    // o próximo pedaço fica pronto antes de aparecer
    if (ate * pedaco < f.largura) cena.pedacoDe(ate + 1);
    bool visivel(double x, [double folga = 90]) => x > cena.camX - folga && x < cena.camX + l + folga;

    for (final v in f.ventos) {
      for (var k = 0; k < 16; k++) {
        final larg = v.ate - v.de, x = v.de + (k * 97.0 + t * v.forca * 5) % larg, y = cena.camY + 50 + (k * 61) % 250.0, q = 24.0 + k % 3 * 14;
        p.tracos(Path()..moveTo(x, y)..relativeQuadraticBezierTo(q / 2, sin(t * 3 + k) * 5, q, 0), 0xFFFFFF, 2.6, .5);
      }
    }
    for (final q in f.perigos) {
      if (q.tipo == TipoPerigo.peixe && visivel(q.x)) perigo(p, q, f, tt);
    }
    desenharOndas(c, f, cena.camX, l, t);
    bandeirinha(p, f.bandeira, f.pontoBandeira.dy, cena.bandeira, t);
    if (f.arena == null) mastro(p, f.mastro, f.pontoMastro.dy, cena.acende, t);
    for (final (i, s) in f.pisos.indexed) {
      if (s.parado && s.tipo != TipoPiso.caixa) continue;
      final d = pa.desvio(i);
      if (visivel(s.x + d.dx + s.l / 2, s.l)) pisoVivo(p, s, d, f, t, pisado: pa.pisadas[i], aberta: pa.caixas.contains(i), pulo: cena.batidas[i] ?? 0);
    }
    for (final (i, m) in f.molas.indexed) {
      if (visivel(m.dx)) florMola(p, m.dx, m.dy, cena.molas[i] ?? 0, t);
    }
    for (final q in f.perigos) {
      if (q.tipo != TipoPerigo.peixe && visivel(q.x + (q.tipo == TipoPerigo.espinhos ? q.tam / 2 : 0), q.tipo == TipoPerigo.lancador ? q.tam : 130)) perigo(p, q, f, tt);
    }
    if (!pa.comGatinho) gatinho(p, f.gatinho.dx, f.gatinho.dy, .62, t);
    for (final (i, o) in f.alvos.indexed) {
      if (!pa.resgatados.contains(i) && visivel(o.dx)) gatinho(p, o.dx, o.dy, .62, t + i);
    }
    for (final (i, b) in f.bichos.indexed) {
      final feliz = cena.felizes[i] ?? 0, o = pa.felizes[i] ?? b.em(tt);
      if (feliz < 1 && visivel(o.dx)) bicho(p, b.tipo, o.dx, o.dy, b.lado(tt), t, feliz: pa.felizes.containsKey(i) ? max(.01, feliz) : 0, mundo: f.mundo);
    }
    if (pa.chefe case final Chefe q) chefe(p, q, t);

    final x = cena.antesX + (pa.x - cena.antesX) * cena.meio, y = cena.antesY + (pa.y - cena.antesY) * cena.meio;
    if (f.escuro) _escuro(c, cena, x, y - 34, l, h);
    for (final (i, o) in f.lanternas.indexed) {
      if (!pa.lanternas.contains(i) && visivel(o.dx)) lanterna(p, o.dx, o.dy + sin(t * 2 + i) * 3, .85, t: t + i);
    }
    for (final (i, o) in f.vagalumes.indexed) {
      if (!pa.pegos.contains(i) && visivel(o.dx)) vagalume(p, o.dx, o.dy, t);
    }
    for (final (i, o) in cena.rastro.indexed) {
      final a = i / 14;
      p.bola(o.dx, o.dy, 9 + 14 * a, HSVColor.fromAHSV(1, (i * 26 + t * 200) % 360, .6, 1).toColor().toARGB32() & 0xFFFFFF, a * .4);
    }
    for (final q in cena.poeiras) {
      final a = q.vida.clamp(0.0, 1.0);
      q.brilha ? estrela(p, q.x, q.y, q.r * (.5 + a), q.cor, gira: t * 5, a: a) : p.bola(q.x, q.y, q.r * (.4 + a * .8), q.cor, a * .85);
    }
    // sombra no chão, para saber onde vai cair
    final chao = f.sob(x, y);
    if (chao != null && !pa.emBolha) {
      final longe = ((chao.y - y) / 190).clamp(0.0, 1.0);
      p.oval(x, chao.y + 1, 17 - 8 * longe, 4 - 1.6 * longe, 0x3A2547, a: .24 * (1 - longe * .6));
    }
    // protegida por um instante, ela pisca
    if (pa.emBolha || pa.protegida <= 0 || Conforto.calmo || (t * 9).floor().isEven) {
      cena.pose
        ..x = x
        ..y = y;
      if (f.jeito == Jeito.skate && !pa.emBolha) skate(p, x, y, pa.noChao ? 0 : (pa.vy / 30).clamp(-16.0, 14.0), cena.antesX / 7);
      if (f.jeito == Jeito.voo && !pa.emBolha) aviao(p, x, y, (pa.vy / 16).clamp(-16.0, 18.0), false);
      if (f.jeito == Jeito.skate) cena.pose.y -= 9;
      julia(p, cena.pose);
      if (f.jeito == Jeito.voo && !pa.emBolha) aviao(p, x, y, (pa.vy / 16).clamp(-16.0, 18.0), true);
    }
    if (f.jeito == Jeito.fuga) bolona(p, pa.bola, cena.bolaY - Partida.raioBola, Partida.raioBola, cena.giro, paletaDe(f).terra);
    if (pa.emBolha) bolha(p, x, y - 32, t);
    _setinha(p, cena, l, h, t);
    c.restore();
    desenharAr(c, f, cena.camX, l, h, t);
    if (cena.claroTela > 0 && !Conforto.calmo) c.drawRect(Rect.fromLTWH(0, 390 - h, l, h), Lapis.tinta(0xFFF6D8, cena.claroTela * .4));
    c.restore();
  }

  /// Uma setinha na beirada aponta para o gatinho ou bicho que falta e está fora da tela.
  void _setinha(Lapis p, Cena cena, double l, double h, double t) {
    final pa = cena.partida, perto = [...pa.procurados]..sort((a, b) => (a.dx - pa.x).abs().compareTo((b.dx - pa.x).abs()));
    if (perto.isEmpty || perto.any((o) => o.dx > cena.camX && o.dx < cena.camX + l)) return;
    final v = perto.first.dx < pa.x ? -1.0 : 1.0, x = v < 0 ? cena.camX + 46 : cena.camX + l - 46;
    p.em(x + v * sin(t * 5) * 5, cena.camY + 390 - h + h * .42, () {
      p
        ..bola(0, 3, 25, 0x3A2547, .22)
        ..bola(0, 0, 25, 0xFFFFFF, .94)
        ..tracos(Path()..moveTo(-v * 6, -10)..lineTo(v * 7, 0)..lineTo(-v * 6, 10), 0xE0437F, 6);
    });
  }

  /// No Bosque da Noite a luz vem da Julia; lanternas e vaga-lumes brilham por cima do escuro.
  void _escuro(Canvas c, Cena cena, double x, double y, double l, double h) {
    final q = Rect.fromLTWH(cena.camX - 20, cena.camY + 390 - h - 20, l + 40, h + 40);
    final r = (cena.partida.trancada ? 430 : 280) + cena.partida.lanternas.length * 30 + (cena.partida.estrela > 0 ? 200 : 0) + (const {Jeito.skate, Jeito.voo, Jeito.lua, Jeito.fuga, Jeito.torre}.contains(cena.partida.fase.jeito) ? 190 : 0) + sin(cena.t * 2) * 5;
    c.drawRect(q, Paint()..shader = ui.Gradient.radial(Offset(x, y), r.toDouble(), const [Color(0x00090A2A), Color(0x1C090A2A), Color(0xA0090A2A)], const [0, .45, 1]));
  }

  @override
  bool shouldRepaint(PintorReino antes) => antes.cena != cena;
}

class Figura extends CustomPainter {
  final void Function(Lapis) desenho;
  const Figura(this.desenho);
  @override
  void paint(Canvas canvas, Size size) => desenho(Lapis(canvas));
  @override
  bool shouldRepaint(Figura antes) => true;
}
