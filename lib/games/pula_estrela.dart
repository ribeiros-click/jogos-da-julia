import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../recompensas/recompensas.dart';
import '../i18n.dart';

class PulaEstrela extends StatefulWidget {
  const PulaEstrela({super.key});
  @override
  State<PulaEstrela> createState() => PulaEstrelaState();
}

class _Nuvem {
  double x, y, w, vx;
  _Nuvem(this.x, this.y, this.w, this.vx);
}

class _Coracao {
  double x, y, t;
  bool pego = false;
  _Coracao(this.x, this.y, this.t);
}

class _Brilho {
  double x, y, vx, vy, vida;
  final bool rosa;
  _Brilho(this.x, this.y, this.vx, this.vy, this.vida, this.rosa);
}

class _Mundo {
  double px = 0, py = 0, vx = 0, vy = 0, rot = 0, camY = 0, inicioY = 0;
  final r = 18.0;
  List<_Nuvem> nuvens = [];
  List<_Coracao> coracoes = [];
  List<_Brilho> brilhos = [];
  int altura = 0, pegos = 0;
}

class PulaEstrelaState extends State<PulaEstrela> with SingleTickerProviderStateMixin {
  static const g = 1500.0, pulo = -760.0, vel = 320.0;
  late final Ticker _ticker = createTicker(_tick);
  Duration _ultimo = Duration.zero;
  final m = _Mundo();
  Size tam = Size.zero;

  @visibleForTesting
  double get x => m.px;
  @visibleForTesting
  set x(double v) => m
    ..px = v
    ..vx = 0;
  @visibleForTesting
  int get altura => m.altura;

  /// Meio da nuvem mais alta em que ainda dá para cair.
  @visibleForTesting
  double? proximaNuvem() {
    final pico = m.vy < 0 ? m.py - m.vy * m.vy / (2 * g) : m.py;
    final boas = m.nuvens.where((n) => n.y > pico + m.r + 8).toList()..sort((a, b) => a.y.compareTo(b.y));
    return boas.isEmpty ? null : boas.first.x + boas.first.w / 2;
  }

  bool jogando = false;
  /// Dedos na tela e setas apertadas, na ordem: vale o mais recente. Soltar um
  /// dedo devolve o comando ao que continua na tela.
  /// Guarda para onde ir: a posição do dedo, ou sem fim para as setas.
  final _toques = <Object, double>{};

  /// Velocidade pedida agora. A estrelinha vai até o dedo e para embaixo dele.
  double get _querVx {
    if (_toques.isEmpty) return 0;
    final alvo = _toques.values.last;
    if (alvo.isInfinite) return alvo.sign * vel;
    final maxima = max(440.0, tam.width * .9);
    return ((alvo.clamp(m.r, max(m.r, tam.width - m.r)) - m.px) * 10).clamp(-maxima, maxima);
  }

  int get dir => _querVx.sign.toInt();
  int recorde = 0;

  @override
  void initState() {
    super.initState();
    recorde = Store.prefs.getInt('pula_recorde') ?? 0;
    HardwareKeyboard.instance.addHandler(_tecla);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_tecla);
    _ticker.dispose();
    super.dispose();
  }

  bool _tecla(KeyEvent e) {
    final k = e.logicalKey;
    if (k != LogicalKeyboardKey.arrowLeft && k != LogicalKeyboardKey.arrowRight) return false;
    if (e is KeyUpEvent) {
      _toques.remove(k);
    } else {
      _toques[k] = k == LogicalKeyboardKey.arrowLeft ? double.negativeInfinity : double.infinity;
    }
    return true;
  }

  void _addNuvem(double y) {
    final w = rand(70, 95).toDouble();
    final alto = -y / 10;
    final vx = (alto > 150 && rng.nextDouble() < .35) ? pick([-1, 1]) * rand(40, 90).toDouble() : 0.0;
    // nunca longe demais da nuvem de baixo: no tablet não daria para alcançar
    final fim = max(10.0, tam.width - w - 10), antes = m.nuvens.last.x;
    final de = (antes - 250).clamp(10.0, fim), ate = (antes + 250).clamp(10.0, fim);
    final n = _Nuvem(de + rng.nextDouble() * (ate - de), y, w, vx);
    m.nuvens.add(n);
    if (rng.nextDouble() < .3) m.coracoes.add(_Coracao(n.x + n.w / 2, y - 28, rng.nextDouble() * 6));
  }

  void comecar() {
    final W = tam.width, H = tam.height;
    m
      ..px = W / 2
      ..py = H - 120
      ..vx = 0
      ..vy = pulo
      ..camY = 0
      ..altura = 0
      ..pegos = 0
      ..nuvens = [_Nuvem(W / 2 - 45, H - 60, 90, 0)]
      ..coracoes = []
      ..brilhos = [];
    m.inicioY = m.py;
    var y = H - 60;
    while (y > -H) {
      y -= rand(70, 110);
      _addNuvem(y);
    }
    setState(() => jogando = true);
    _ultimo = Duration.zero;
    if (!_ticker.isActive) _ticker.start();
  }

  void _tick(Duration el) {
    final dt = ((el - _ultimo).inMicroseconds / 1e6).clamp(0.0, .033);
    _ultimo = el;
    if (!jogando) return;
    final W = tam.width, H = tam.height;
    m.vx += (_querVx - m.vx) * min(1, dt * (_toques.isEmpty ? 10 : 18));
    m.px += m.vx * dt;
    // para na borda: aparecer do outro lado confundia quem estava com o dedo na tela
    if (m.px < m.r || m.px > W - m.r) {
      m.px = m.px.clamp(m.r, max(m.r, W - m.r));
      m.vx = 0;
    }
    final baseAntes = m.py + m.r;
    m.vy += g * dt;
    m.py += m.vy * dt;
    m.rot += m.vx * dt * .02;
    for (final n in m.nuvens) {
      if (n.vx != 0) {
        n.x += n.vx * dt;
        if (n.x < 5 || n.x + n.w > W - 5) n.vx *= -1;
      }
      if (m.vy > 0 && baseAntes <= n.y + 6 && m.py + m.r >= n.y && m.px > n.x - 8 && m.px < n.x + n.w + 8) {
        m.vy = pulo;
        m.py = n.y - m.r;
        Sfx.jump();
        for (var i = 0; i < 6; i++) {
          m.brilhos.add(_Brilho(m.px, n.y, rand(-80, 80).toDouble(), rand(-80, -20).toDouble(), .5, false));
        }
      }
    }
    for (final c in m.coracoes) {
      c.t += dt;
      if (!c.pego && (Offset(c.x, c.y) - Offset(m.px, m.py)).distance < m.r + 16) {
        c.pego = true;
        m.pegos++;
        Sfx.coin();
        for (var i = 0; i < 10; i++) {
          m.brilhos.add(_Brilho(c.x, c.y, rand(-120, 120).toDouble(), rand(-120, 60).toDouble(), .6, true));
        }
      }
    }
    for (final b in m.brilhos) {
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.vida -= dt;
    }
    m.brilhos.removeWhere((b) => b.vida <= 0);
    if (m.py < m.camY + H * .4) m.camY = m.py - H * .4;
    m.nuvens.removeWhere((n) => n.y > m.camY + H + 60);
    m.coracoes.removeWhere((c) => c.pego || c.y > m.camY + H + 60);
    var topo = m.nuvens.map((n) => n.y).reduce(min);
    while (topo > m.camY - 120) {
      topo -= min(150, rand(70, 110) + (-topo / 10) * .03);
      _addNuvem(topo);
    }
    m.altura = max(m.altura, ((m.inicioY - m.py) / 10).floor());
    if (m.py - m.camY > H + 60) {
      _fim();
      return;
    }
    setState(() {});
  }

  int get _estrelas => m.altura >= 400 ? 3 : m.altura >= 200 ? 2 : m.altura >= 60 ? 1 : 0;

  /// Encerra a subida e guarda recorde, corações e estrelas, caindo ou saindo no
  /// meio. Devolve se foi recorde.
  bool _guardar() {
    jogando = false;
    _ticker.stop();
    _toques.clear();
    final novo = m.altura > recorde;
    if (novo) {
      recorde = m.altura;
      Store.prefs.setInt('pula_recorde', recorde);
    }
    Recompensas.registrar('pula_coracao', m.pegos);
    Store.addEstrelas(_estrelas);
    return novo;
  }

  Future<void> _fim() async {
    final novo = _guardar();
    setState(() {});
    final n = _estrelas;
    final deNovo = await mostrarResultado(context,
        titulo: novo ? tr('novo_recorde') : (n > 0 ? tr('muito_bem_estrela') : tr('caiu')),
        msg: tr('pula_msg', {'a': m.altura, 'c': m.pegos}),
        estrelas: n,
        ganhar: 0,
        vitoria: n > 0);
    if (!mounted) return;
    if (deNovo) {
      comecar();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        onPopInvokedWithResult: (pop, _) {
          if (pop && jogando) _guardar();
        },
        child: _tela(),
      );

  Widget _tela() => TelaJogo(
        titulo: '⭐ ${tr('pula')}',
        fala: tr('pula_instr'),
        child: Column(children: [
          Hud(children: [
            Text('💖 ${m.pegos}', style: fonte(17, w: FontWeight.w500)),
            Text(tr('altura_n', {'n': m.altura}), style: fonte(17, w: FontWeight.w500)),
            Text('🏆 $recorde', style: fonte(17, w: FontWeight.w500)),
          ]),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: LayoutBuilder(builder: (_, box) {
                tam = box.biggest;
                return Listener(
                  onPointerDown: (e) => _toques[e.pointer] = e.localPosition.dx,
                  onPointerMove: (e) {
                    if (_toques.containsKey(e.pointer)) _toques[e.pointer] = e.localPosition.dx;
                  },
                  onPointerUp: (e) => _toques.remove(e.pointer),
                  onPointerCancel: (e) => _toques.remove(e.pointer),
                  child: Stack(children: [
                    Positioned.fill(child: CustomPaint(painter: _CeuPainter(m, jogando))),
                    if (!jogando && m.nuvens.isEmpty) Positioned.fill(child: _inicio()),
                  ]),
                );
              }),
            ),
          ),
        ]),
      );

  Widget _inicio() => Container(
        color: Colors.white.withValues(alpha: .55),
        alignment: Alignment.center,
        child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('⭐', style: TextStyle(fontSize: tam.height < 460 ? 44 : 80)),
          const SizedBox(height: 10),
          Text(tr('pula_instr'),
              textAlign: TextAlign.center, style: fonte(19, w: FontWeight.w500)),
          const SizedBox(height: 18),
          BotaoFofo(
            cor: Cores.pink,
            sombra: Cores.pinkDark,
            onTap: comecar,
            child: Text(tr('comecar'), style: fonte(20, color: Colors.white)),
          ),
        ])),
      );
}

class _CeuPainter extends CustomPainter {
  final _Mundo m;
  final bool jogando;
  _CeuPainter(this.m, this.jogando);

  static final _coracao = TextPainter(text: const TextSpan(text: '💖', style: TextStyle(fontSize: 26)), textDirection: TextDirection.ltr)..layout();

  @override
  void paint(Canvas c, Size s) {
    final t = min(1.0, m.altura / 600);
    final ceu = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(const Color(0xFFFFD6EC), const Color(0xFF2E2A6B), t)!,
          Color.lerp(const Color(0xFFE6F4FF), Cores.purple, t)!,
        ],
      ).createShader(Offset.zero & s);
    c.drawRect(Offset.zero & s, ceu);
    if (t > .3) {
      final p = Paint()..color = Colors.white.withValues(alpha: min(1, t - .3));
      for (var i = 0; i < 40; i++) {
        final sx = (i * 97) % s.width, sy = ((i * 53 - m.camY * .2) % s.height + s.height) % s.height;
        c.drawRect(Rect.fromLTWH(sx, sy, 2, 2), p);
      }
    }
    if (m.nuvens.isEmpty) return;
    c.save();
    c.translate(0, -m.camY);
    final branco = Paint()..color = Colors.white;
    final borda = Paint()
      ..color = Cores.purple.withValues(alpha: .35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final n in m.nuvens) {
      c.drawCircle(Offset(n.x + n.w * .25, n.y + 6), 13, branco);
      c.drawCircle(Offset(n.x + n.w * .5, n.y + 2), 17, branco);
      c.drawCircle(Offset(n.x + n.w * .75, n.y + 6), 13, branco);
      final base = RRect.fromRectAndRadius(Rect.fromLTWH(n.x, n.y + 4, n.w, 16), const Radius.circular(8));
      c.drawRRect(base, branco);
      c.drawRRect(base, borda);
      if (n.vx != 0) c.drawCircle(Offset(n.x + n.w / 2, n.y + 12), 3, Paint()..color = Cores.gold);
    }
    for (final h in m.coracoes) {
      _coracao.paint(c, Offset(h.x - _coracao.width / 2, h.y + sin(h.t * 3) * 4 - _coracao.height / 2));
    }
    for (final b in m.brilhos) {
      c.drawCircle(Offset(b.x, b.y), 3,
          Paint()..color = (b.rosa ? Cores.pink : Cores.gold).withValues(alpha: (b.vida * 2).clamp(0.0, 1.0)));
    }
    // estrelinha
    c.save();
    c.translate(m.px, m.py);
    c.rotate(sin(m.rot) * .3);
    final estrela = Path();
    for (var i = 0; i < 10; i++) {
      final a = -pi / 2 + i * pi / 5, rr = i.isOdd ? m.r * .55 : m.r + 6;
      final p = Offset(cos(a) * rr, sin(a) * rr);
      i == 0 ? estrela.moveTo(p.dx, p.dy) : estrela.lineTo(p.dx, p.dy);
    }
    estrela.close();
    c.drawPath(estrela, Paint()..color = Cores.gold);
    c.drawPath(
        estrela,
        Paint()
          ..color = Cores.goldDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round);
    final tinta = Paint()..color = Cores.ink;
    c.drawCircle(const Offset(-5, -1), 2.4, tinta);
    c.drawCircle(const Offset(5, -1), 2.4, tinta);
    c.drawArc(Rect.fromCircle(center: const Offset(0, 3), radius: 4), .2, pi - .4, false,
        Paint()
          ..color = Cores.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    final bochecha = Paint()..color = Cores.pink.withValues(alpha: .6);
    c.drawCircle(const Offset(-9, 4), 2.5, bochecha);
    c.drawCircle(const Offset(9, 4), 2.5, bochecha);
    c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(_CeuPainter o) => true;
}
