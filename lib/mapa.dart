import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'conforto.dart';
import 'games/atelie/boneca.dart';
import 'games/atelie/pecas.dart' show Atelie, Look;
import 'i18n.dart';
import 'recompensas/recompensas.dart';

/// Grupos da tela inicial, na ordem em que aparecem.
enum Grupo { pensar, aprender, criar, aventura }

const _tinta = Color(0xFF4A2C5A);

Paint _p(Color c) => Paint()..color = c;
Paint _l(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

enum Ceu { dia, tarde, noite }

/// O céu do mapa acompanha a hora do aparelho.
Ceu get ceuDeAgora {
  final h = Recompensas.agora().hour;
  return h < 6 || h >= 19 ? Ceu.noite : (h >= 17 ? Ceu.tarde : Ceu.dia);
}

/// Onde fica cada coisa. O mapa é pensado com 360 de largura e cresce junto com
/// a tela; em telas altas, sobra mais campo entre as áreas.
class _Lugares {
  static const larg = 136.0, alt = 126.0, base = 94.0, pe = 46.0;
  final double e, w, h;
  late final double cx = w / 2, dx = min(w * .26, 210);
  late final double _sobra = h - pe - alt * 2;
  late final double y1 = _sobra * .32, y2 = y1 + alt + _sobra * .4;
  late final double rio = (y1 + alt + y2) / 2;

  _Lugares._(this.e, this.w, this.h);
  factory _Lugares(Size s) {
    final e = min(s.width / 360, s.height / 340);
    return _Lugares._(e, s.width / e, s.height / e);
  }

  /// O meio do chão da construção.
  Offset area(Grupo g) => Offset(cx + (g.index.isEven ? -dx : dx), (g.index < 2 ? y1 : y2) + base);
  Offset get ponte => Offset(cx, rio + 4);

  /// Onde a personagem espera, ao lado da construção.
  Offset aoLado(Grupo? g) => g == null ? ponte : area(g) + Offset(g.index.isEven ? 58 : -58, 3);

  double yRio(double x) => rio + sin((x - cx) / 62) * 9 * min(1, _sobra / 90);
}

/// O Mapa da Julia: cada construção leva a um grupo de jogos.
class MapaDaJulia extends StatefulWidget {
  final void Function(Grupo) abrir;
  final VoidCallback verLista;
  final Set<Grupo> novidades;
  final int Function(Grupo) quantos;
  const MapaDaJulia({super.key, required this.abrir, required this.verLista, required this.novidades, required this.quantos});
  @override
  State<MapaDaJulia> createState() => _MapaDaJuliaState();
}

class _MapaDaJuliaState extends State<MapaDaJulia> with TickerProviderStateMixin {
  static Grupo? _onde; // ela fica onde foi por último
  late final _vento = AnimationController(vsync: this, duration: const Duration(seconds: 48));
  late final _passeio = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  Grupo? _vai;
  late final Look _look = Atelie.doQuarto();
  late final ui.Picture _boneca = _gravar();

  ui.Picture _gravar() {
    final r = ui.PictureRecorder();
    pintarBoneca(Canvas(r), _look);
    return r.endRecording();
  }

  @override
  void initState() {
    super.initState();
    if (!Conforto.calmo) _vento.repeat();
  }

  @override
  void dispose() {
    _vento.dispose();
    _passeio.dispose();
    _boneca.dispose();
    super.dispose();
  }

  Future<void> _ir(Grupo g) async {
    if (_vai != null) return;
    Sfx.tap();
    if (!Conforto.calmo && _onde != g) {
      setState(() => _vai = g);
      try {
        await _passeio.forward(from: 0).orCancel;
      } on TickerCanceled {
        return; // saiu do mapa no meio do caminho
      }
    }
    if (!mounted) return;
    setState(() {
      _onde = g;
      _vai = null;
    });
    widget.abrir(g);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, box) {
        final m = _Lugares(box.biggest), ceu = ceuDeAgora;
        return FittedBox(
          child: SizedBox(
            width: m.w,
            height: m.h,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: RepaintBoundary(child: CustomPaint(painter: _Cenario(m, ceu))),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(child: CustomPaint(painter: _Vento(m, ceu, _vento))),
              ),
              for (final g in Grupo.values) _area(m, g, ceu),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _Passeio(m, _boneca, _onde, _vai, _passeio)),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 5,
                child: Center(
                  child: BotaoFofo(
                    key: const Key('ver_lista'),
                    raio: 99,
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                    onTap: widget.verLista,
                    child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
                      const Icon(Icons.view_list_rounded, color: Cores.purple, size: 21),
                      Text(tr('ver_lista'), style: fonte(15, w: FontWeight.w500)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        );
      });

  Widget _area(_Lugares m, Grupo g, Ceu ceu) {
    final o = m.area(g), nome = tr('grupo_${g.name}');
    return Positioned(
      left: o.dx - _Lugares.larg / 2,
      top: o.dy - _Lugares.base,
      width: _Lugares.larg,
      height: _Lugares.alt,
      child: _Construcao(
        key: Key('area_${g.name}'),
        nome: '$nome, ${tr('mapa_jogos', {'n': widget.quantos(g)})}',
        onTap: () => _ir(g),
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(child: CustomPaint(painter: PredioPainter(g, noite: ceu == Ceu.noite))),
          Positioned(
            left: 0,
            right: 0,
            top: _Lugares.base + 3,
            height: 27,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [BoxShadow(color: coresDoGrupo[g]!, offset: const Offset(0, 3))],
                ),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(nome, style: fonte(18))),
              ),
            ),
          ),
          if (widget.novidades.contains(g))
            Positioned(
              left: g.index.isEven ? 0 : null,
              right: g.index.isEven ? null : 0,
              top: -11,
              child: Container(
                key: Key('novo_${g.name}'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                decoration: BoxDecoration(color: Cores.pinkDark, borderRadius: BorderRadius.circular(99)),
                child: Text(tr('novo'), style: fonte(12, w: FontWeight.w700, color: Colors.white)),
              ),
            ),
        ]),
      ),
    );
  }
}

const coresDoGrupo = {
  Grupo.pensar: Color(0xFF8B7CF6),
  Grupo.aprender: Color(0xFF2EC4A0),
  Grupo.criar: Color(0xFFFF9F43),
  Grupo.aventura: Color(0xFFFF7EB6),
};

/// Encolhe um pouquinho quando o dedo encosta.
class _Construcao extends StatefulWidget {
  final String nome;
  final VoidCallback onTap;
  final Widget child;
  const _Construcao({super.key, required this.nome, required this.onTap, required this.child});
  @override
  State<_Construcao> createState() => _ConstrucaoState();
}

class _ConstrucaoState extends State<_Construcao> {
  bool _dedo = false;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.nome,
        excludeSemantics: true,
        onTap: widget.onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _dedo = true),
          onTapCancel: () => setState(() => _dedo = false),
          onTapUp: (_) => setState(() => _dedo = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _dedo ? .93 : 1,
            alignment: const Alignment(0, .5),
            duration: const Duration(milliseconds: 110),
            child: widget.child,
          ),
        ),
      );
}

// ----- o cenário parado -----

class _Cenario extends CustomPainter {
  final _Lugares m;
  final Ceu ceu;
  _Cenario(this.m, this.ceu);

  Color _g(int dia, int noite) => Color(ceu == Ceu.noite ? noite : dia);

  @override
  void paint(Canvas c, Size s) {
    final w = m.w, h = m.h, cx = m.cx, hz = m.y1 + 48;
    // o céu sobe por trás do título até o alto da tela
    final topo = Rect.fromLTRB(-4, -900, w + 4, hz + 60);
    c.drawRect(
        topo,
        Paint()
          ..shader = ui.Gradient.linear(
              Offset(0, -210),
              Offset(0, hz + 10),
              switch (ceu) {
                Ceu.dia => const [Color(0xFF9FD8FF), Color(0xFFD3EFFF), Color(0xFFFFF3E2)],
                Ceu.tarde => const [Color(0xFFB7A6F2), Color(0xFFFFB9C4), Color(0xFFFFE0A8)],
                Ceu.noite => const [Color(0xFF3A3578), Color(0xFF6A5FB5), Color(0xFFB6A0DE)],
              },
              const [0, .62, 1]));
    if (ceu == Ceu.noite) {
      final r = Random(4);
      for (var i = 0; i < 46; i++) {
        c.drawCircle(Offset(r.nextDouble() * w, -250 + r.nextDouble() * (hz + 240)), .6 + r.nextDouble() * 1.1, _p(Colors.white.withValues(alpha: .8)));
      }
    }
    _astro(c, Offset(cx, hz - 26));

    // montanhas ao longe
    void monte(double x, double alto, double larg, Color a, Color neve) {
      final pico = Offset(x, hz - alto);
      c.drawPath(
          Path()
            ..moveTo(x - larg, hz + 30)
            ..lineTo(pico.dx - 5, pico.dy + 5)
            ..quadraticBezierTo(pico.dx, pico.dy - 2, pico.dx + 5, pico.dy + 5)
            ..lineTo(x + larg, hz + 30)
            ..close(),
          _p(a));
      final k = 17 / (alto + 30), l = larg * k;
      c.drawPath(
          Path()
            ..moveTo(x - l, hz - alto + 18)
            ..lineTo(pico.dx - 5, pico.dy + 5)
            ..quadraticBezierTo(pico.dx, pico.dy - 2, pico.dx + 5, pico.dy + 5)
            ..lineTo(x + l, hz - alto + 18)
            ..lineTo(x + l * .45, hz - alto + 13)
            ..lineTo(x, hz - alto + 20)
            ..lineTo(x - l * .45, hz - alto + 13)
            ..close(),
          _p(neve));
    }

    final longe = _g(0xFFB9CDF2, 0xFF8478C4), perto = _g(0xFFA3BDEB, 0xFF7468B6), neve = _g(0xFFFFFFFF, 0xFFE3DCFA);
    monte(cx - w * .43, 52, 74, longe, neve);
    monte(cx + w * .4, 58, 82, longe, neve);
    monte(cx - w * .17, 40, 62, perto, neve);
    monte(cx + w * .17, 34, 56, perto, neve);

    // colinas, de trás para a frente
    void colina(double y, double onda, double fase, Color cor) {
      final p = Path()..moveTo(-4, h + 300);
      for (var x = -4.0; x <= w + 8; x += 6) {
        p.lineTo(x, y + sin(x / 58 + fase) * onda + sin(x / 23 + fase * 2) * onda * .16);
      }
      c.drawPath(p..lineTo(w + 8, h + 300)..close(), _p(cor));
    }

    colina(hz + 4, 11, 1.2, _g(0xFFC3E8A4, 0xFF7FA78C));
    _bosque(c, hz);
    colina(hz + 26, 9, 3.6, _g(0xFFAEDD8E, 0xFF6F9A7E));
    colina(m.rio - 6, 8, .4, _g(0xFF9DD47F, 0xFF639073));
    _rio(c);
    colina(m.y2 + 84, 9, 2.4, _g(0xFF8DC970, 0xFF578568));
    _flores(c);
    _caminhos(c);
    _ponte(c);
    _arvores(c);
  }

  void _astro(Canvas c, Offset o) {
    if (ceu == Ceu.noite) {
      c.drawCircle(o, 30, _p(const Color(0x33FFF3C4)));
      c.drawCircle(o, 19, _p(const Color(0xFFFFF3C4)));
      for (final (x, y, r) in const [(-6.0, -4.0, 4.0), (6.0, 5.0, 3.0), (5.0, -8.0, 2.0)]) {
        c.drawCircle(o + Offset(x, y), r, _p(const Color(0xFFF0DD9C)));
      }
      return;
    }
    final cor = ceu == Ceu.dia ? const Color(0xFFFFD84F) : const Color(0xFFFF9F6B);
    c.drawCircle(o, 42, _p(cor.withValues(alpha: .16)));
    c.drawCircle(o, 32, _p(cor.withValues(alpha: .25)));
    c.drawCircle(o, 22, _p(cor));
  }

  void _bosque(Canvas c, double hz) {
    final r = Random(11);
    for (var x = 4.0; x < m.w; x += 9 + r.nextDouble() * 9) {
      final y = hz + 4 + sin(x / 58 + 1.2) * 11 + 3, t = 6 + r.nextDouble() * 5;
      if ((x - m.cx).abs() > 30) {
        c.drawCircle(Offset(x, y - t * .7), t, _p(r.nextBool() ? _g(0xFF9CCF87, 0xFF5F8A74) : _g(0xFF8AC47A, 0xFF557F6B)));
      }
    }
  }

  void _rio(Canvas c) {
    Path faixa(double de, double ate) {
      final p = Path()..moveTo(-6, m.yRio(-6) + de);
      for (var x = -6.0; x <= m.w + 6; x += 6) {
        p.lineTo(x, m.yRio(x) + de);
      }
      for (var x = m.w + 6; x >= -6; x -= 6) {
        p.lineTo(x, m.yRio(x) + ate);
      }
      return p..close();
    }

    c.drawPath(faixa(-16, 19), _p(_g(0xFFF3E3B4, 0xFF9A93A8)));
    c.drawPath(faixa(-13, 15), _p(_g(0xFF6CC3F0, 0xFF4B5FAE)));
    c.drawPath(faixa(-13, -5), _p(_g(0xFF93D8F8, 0xFF6277C6)));
    final r = Random(3);
    for (var i = 0; i < 13; i++) {
      final x = r.nextDouble() * m.w, y = m.yRio(x) - 3 + r.nextDouble() * 13;
      c.drawLine(Offset(x, y), Offset(x + 7 + r.nextDouble() * 9, y), _l(Colors.white.withValues(alpha: .55), 1.6));
    }
    for (final x in [m.w * .1, m.w * .155, m.w * .39]) {
      final o = Offset(x, m.yRio(x) + 7);
      c.drawArc(Rect.fromCenter(center: o, width: 15, height: 8), .3, 5.6, true, _p(_g(0xFF5DB36A, 0xFF3F7A62)));
      if (x < m.w * .12) {
        for (final a in [-.5, 0.0, .5]) {
          c.drawOval(Rect.fromCenter(center: o + Offset(a * 7, -4), width: 5, height: 7), _p(const Color(0xFFFFA8CF)));
        }
      }
    }
  }

  /// Caminho de terra que liga tudo à ponte.
  Path get _trilhas {
    final p = Path(), b = m.ponte;
    for (final g in Grupo.values) {
      final a = m.area(g) + const Offset(0, 2), cima = g.index < 2;
      final meio = Offset(m.cx, cima ? b.dy - 14 : b.dy + 14);
      p
        ..moveTo(meio.dx, meio.dy)
        ..cubicTo(m.cx, cima ? a.dy + 14 : a.dy - 26, m.cx + (a.dx - m.cx) * .35, a.dy + 6, a.dx, a.dy);
    }
    return p
      ..moveTo(m.cx, b.dy + 14)
      ..cubicTo(m.cx - 26, m.y2 + 60, m.cx + 26, m.y2 + 110, m.cx, m.h + 4);
  }

  void _caminhos(Canvas c) {
    final t = _trilhas;
    c.drawPath(t, _l(_g(0xFFD9BE82, 0xFF8C8398), 19));
    c.drawPath(t, _l(_g(0xFFF6E5B8, 0xFFB5ABBE), 14));
    final r = Random(8);
    for (final k in t.computeMetrics()) {
      for (var d = 8.0; d < k.length - 4; d += 15) {
        final o = k.getTangentForOffset(d)!.position + Offset(r.nextDouble() * 8 - 4, r.nextDouble() * 6 - 3);
        c.drawOval(Rect.fromCenter(center: o, width: 4.2, height: 2.6), _p(_g(0xFFE2CB93, 0xFF9C92A8)));
      }
    }
  }

  void _ponte(Canvas c) {
    final o = m.ponte;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: o + const Offset(0, 3), width: 40, height: 46), const Radius.circular(5)), _p(_g(0xFF8A5530, 0xFF5B4358)));
    for (var i = 0; i < 6; i++) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(o.dx - 19, o.dy - 20 + i * 7.2, 38, 6), const Radius.circular(2)),
          _p(i.isEven ? _g(0xFFD49A62, 0xFF8D6C7E) : _g(0xFFC98B52, 0xFF806073)));
    }
    for (final x in [-21.0, 21.0]) {
      c.drawLine(o + Offset(x, -26), o + Offset(x, 26), _l(_g(0xFFA46B3E, 0xFF6B4F62), 3.4));
      for (final y in [-26.0, 0.0, 26.0]) {
        c.drawCircle(o + Offset(x, y), 3.2, _p(_g(0xFFE8B981, 0xFFA68497)));
      }
    }
  }

  void _flores(Canvas c) {
    final r = Random(21);
    const cores = [Color(0xFFFFFFFF), Color(0xFFFF9CC6), Color(0xFFFFD84F), Color(0xFFC3A5FF), Color(0xFFFF9F6B)];
    for (var i = 0; i < 90; i++) {
      final x = r.nextDouble() * m.w, y = m.y1 + 86 + r.nextDouble() * (m.h - m.y1 - 80);
      if ((y - m.yRio(x)).abs() < 25) continue;
      if (i.isOdd) {
        final v = _l(_g(0xFF72B25A, 0xFF46705A), 1.5);
        c.drawLine(Offset(x, y), Offset(x - 2.4, y - 5), v);
        c.drawLine(Offset(x, y), Offset(x + 2.4, y - 5), v);
        continue;
      }
      for (var k = 0; k < 5; k++) {
        c.drawCircle(Offset(x, y) + Offset.fromDirection(k * pi * .4 - pi / 2, 2.3), 1.6, _p(cores[i ~/ 2 % cores.length]));
      }
      c.drawCircle(Offset(x, y), 1.3, _p(const Color(0xFFFFB52E)));
    }
  }

  void _arvores(Canvas c) {
    void redonda(double x, double y, double t, [bool fruta = false]) {
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: t * 1.9, height: t * .5), _p(const Color(0x223A2A44)));
      c.drawRRect(RRect.fromLTRBR(x - t * .15, y - t, x + t * .15, y, Radius.circular(t * .08)), _p(_g(0xFF9A6A42, 0xFF5E4658)));
      final a = _g(0xFF55A655, 0xFF36695A), b = _g(0xFF72C06A, 0xFF4A8069), l = _g(0xFF95D786, 0xFF63997E);
      c.drawCircle(Offset(x - t * .5, y - t * 1.15), t * .55, _p(a));
      c.drawCircle(Offset(x + t * .5, y - t * 1.15), t * .55, _p(a));
      c.drawCircle(Offset(x, y - t * 1.55), t * .7, _p(b));
      c.drawCircle(Offset(x - t * .2, y - t * 1.78), t * .3, _p(l));
      if (!fruta) return;
      for (final (fx, fy) in const [(-.45, -1.1), (.42, -1.25), (.05, -1.4), (.28, -1.85)]) {
        c.drawCircle(Offset(x + fx * t, y + fy * t), t * .12, _p(const Color(0xFFFF5D6C)));
      }
    }

    final w = m.w, n = m.y1 + 126, f = m.h - _Lugares.pe;
    redonda(13, n + 2, 17);
    redonda(w - 12, n - 2, 19, true);
    redonda(10, m.y2 + 40, 14);
    redonda(w - 8, m.y2 + 34, 15);
    redonda(m.cx, m.y1 + 52, 11);
    if (f - m.y2 > 136) {
      redonda(26, m.h - 12, 21, true);
      redonda(w - 30, m.h - 8, 23);
      redonda(66, m.h - 2, 14);
    }
    // cogumelos e pedras
    for (final (x, y) in [(m.cx + 27, m.h - 56), (m.cx - 34, m.h - 60)]) {
      c.drawRRect(RRect.fromLTRBR(x - 2, y - 5, x + 2, y + 1, const Radius.circular(2)), _p(const Color(0xFFFFF3E0)));
      c.drawArc(Rect.fromCenter(center: Offset(x, y - 4), width: 13, height: 12), pi, pi, true, _p(const Color(0xFFF2585B)));
      for (final d in [-3.0, 1.0]) {
        c.drawCircle(Offset(x + d, y - 7), 1.2, _p(Colors.white));
      }
    }
  }

  @override
  bool shouldRepaint(_Cenario o) => o.m.w != m.w || o.m.h != m.h || o.ceu != ceu;
}

// ----- o que se mexe -----

class _Vento extends CustomPainter {
  final _Lugares m;
  final Ceu ceu;
  final Animation<double> a;
  _Vento(this.m, this.ceu, this.a) : super(repaint: a);

  @override
  void paint(Canvas c, Size s) {
    final t = a.value, w = m.w, nuvem = _p(Colors.white.withValues(alpha: ceu == Ceu.noite ? .22 : .82));
    for (final (x0, y, k, v) in [(.12, -112.0, 1.0, 1), (.62, -54.0, .8, 2), (.86, m.y1 - 2, .9, 1), (.3, m.y1 * .55, .65, 1)]) {
      final x = (x0 + t * v) % 1.0 * (w + 110) - 55;
      for (final (dx, dy, r) in const [(-17.0, 3.0, 9.0), (-5.0, -4.0, 12.0), (9.0, -1.0, 10.0), (20.0, 4.0, 7.0)]) {
        c.drawCircle(Offset(x + dx * k, y + dy * k), r * k, nuvem);
      }
      c.drawRRect(RRect.fromLTRBR(x - 25 * k, y + 3 * k, x + 26 * k, y + 12 * k, Radius.circular(6 * k)), nuvem);
    }

    // barquinho de papel
    final bx = w * .83 + sin(t * 2 * pi * 3) * w * .07, by = m.yRio(bx) + 1 + sin(t * 2 * pi * 16) * 1.1;
    c.save();
    c.translate(bx, by);
    c.rotate(sin(t * 2 * pi * 16) * .05);
    c.drawPath(Path()..moveTo(0, -17)..lineTo(-10, -2)..lineTo(10, -2)..close(), _p(const Color(0xFFFF9CC6)));
    c.drawPath(Path()..moveTo(-16, -4)..lineTo(16, -4)..lineTo(9, 6)..lineTo(-9, 6)..close(), _p(Colors.white));
    c.drawPath(Path()..moveTo(-16, -4)..lineTo(-9, 6)..lineTo(0, 6)..lineTo(-4, -4)..close(), _p(const Color(0xFFE3EAF7)));
    c.restore();

    if (ceu == Ceu.noite) {
      for (var i = 0; i < 9; i++) {
        final x = (i * .37 + .06) % 1 * w + sin(t * 2 * pi * 5 + i) * 9, y = m.y1 + 118 + (i * 53) % max(60, m.h - m.y1 - 150) + cos(t * 2 * pi * 4 + i * 2) * 8;
        final luz = .45 + .45 * sin(t * 2 * pi * 14 + i * 1.7);
        c.drawCircle(Offset(x, y), 5, _p(const Color(0xFFFFF08A).withValues(alpha: luz * .3)));
        c.drawCircle(Offset(x, y), 1.8, _p(const Color(0xFFFFF6B8).withValues(alpha: luz)));
      }
      return;
    }
    const cores = [Color(0xFFFF8FC0), Color(0xFF8B7CF6), Color(0xFFFFB52E)];
    for (var i = 0; i < 3; i++) {
      final f = t * 2 * pi * (4 + i) + i * 2;
      final o = Offset(m.cx + (const [-.36, .37, .06])[i] * w + sin(f) * 17, [m.rio - 30, m.rio + 34, m.h - 78][i] + sin(f * 2) * 8);
      final asa = .35 + .65 * sin(t * 2 * pi * 96 + i).abs();
      for (final s in [-1, 1]) {
        c.drawOval(Rect.fromCenter(center: o + Offset(s * 3.2 * asa, -1.6), width: 6 * asa, height: 7), _p(cores[i]));
        c.drawOval(Rect.fromCenter(center: o + Offset(s * 2.5 * asa, 2.8), width: 4.4 * asa, height: 5), _p(cores[i].withValues(alpha: .75)));
      }
      c.drawLine(o + const Offset(0, -3.4), o + const Offset(0, 4), _l(_tinta, 1.4));
    }
  }

  @override
  bool shouldRepaint(_Vento o) => o.m.w != m.w || o.m.h != m.h || o.ceu != ceu;
}

/// A personagem do Quartinho, com a roupa que está usando, andando pelo mapa.
class _Passeio extends CustomPainter {
  final _Lugares m;
  final ui.Picture boneca;
  final Grupo? onde, vai;
  final Animation<double> a;
  _Passeio(this.m, this.boneca, this.onde, this.vai, this.a) : super(repaint: a);

  @override
  void paint(Canvas c, Size s) {
    final de = m.aoLado(onde);
    var o = de, pulo = 0.0;
    if (vai != null) {
      final t = Curves.easeInOut.transform(a.value), ate = m.aoLado(vai), b = m.ponte;
      final k = 1 - t;
      // sai de onde está, passa perto da ponte e chega
      o = onde == null ? Offset.lerp(b, ate, t)! : de * (k * k) + b * (2 * k * t) + ate * (t * t);
      pulo = sin(a.value * pi * 4).abs() * 4;
    }
    c.save();
    c.translate(o.dx, o.dy - pulo);
    c.scale(.3);
    c.translate(0, -216);
    c.drawPicture(boneca);
    c.restore();
  }

  @override
  bool shouldRepaint(_Passeio o) => true;
}

// ----- as construções -----

/// Desenha a construção do grupo. O chão fica a 3/4 da altura do quadro do mapa.
class PredioPainter extends CustomPainter {
  final Grupo g;
  final bool noite;
  const PredioPainter(this.g, {this.noite = false});

  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width / 2, _Lugares.base);
    c.drawOval(Rect.fromCenter(center: const Offset(0, 0), width: 122, height: 18), _p(const Color(0x2A3A2A44)));
    switch (g) {
      case Grupo.pensar:
        _castelo(c);
      case Grupo.aprender:
        _escola(c);
      case Grupo.criar:
        _atelie(c);
      case Grupo.aventura:
        _acampamento(c);
    }
  }

  Color get _vidro => noite ? const Color(0xFFFFE27A) : const Color(0xFFBDE9FF);

  void _r(Canvas c, double x, double y, double w, double h, Color k, [double raio = 0]) =>
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(raio)), _p(k));

  void _tri(Canvas c, double x, double y, double w, double h, Color k) => c.drawPath(
      Path()
        ..moveTo(x - w / 2, y)
        ..quadraticBezierTo(x - w * .1, y - h * .55, x, y - h)
        ..quadraticBezierTo(x + w * .1, y - h * .55, x + w / 2, y)
        ..quadraticBezierTo(x, y + 4, x - w / 2, y),
      _p(k));

  void _janela(Canvas c, double x, double y, double w, double h) {
    final f = Path()..addRRect(RRect.fromRectAndCorners(Rect.fromLTWH(x - w / 2, y, w, h), topLeft: Radius.circular(w / 2), topRight: Radius.circular(w / 2)));
    c.drawPath(f, _p(_vidro));
    c.drawPath(f, _l(Colors.white, 1.8));
  }

  void _porta(Canvas c, double x, double w, double h, Color k) {
    c.drawPath(Path()..addRRect(RRect.fromLTRBAndCorners(x - w / 2, -h, x + w / 2, 1, topLeft: Radius.circular(w / 2), topRight: Radius.circular(w / 2))), _p(k));
    c.drawPath(Path()..addRRect(RRect.fromLTRBAndCorners(x - w / 2, -h, x + w / 2, 1, topLeft: Radius.circular(w / 2), topRight: Radius.circular(w / 2))), _l(Colors.white.withValues(alpha: .8), 1.6));
    c.drawCircle(Offset(x + w * .24, -h * .4), 1.4, _p(const Color(0xFFFFD84F)));
  }

  void _bandeira(Canvas c, double x, double y, Color k) {
    c.drawLine(Offset(x, y), Offset(x, y - 13), _l(_tinta, 1.5));
    c.drawPath(Path()..moveTo(x, y - 13)..quadraticBezierTo(x + 6, y - 14, x + 13, y - 9)..quadraticBezierTo(x + 6, y - 8, x, y - 5)..close(), _p(k));
  }

  void _estrela(Canvas c, Offset o, double r, Color k) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final q = o + Offset.fromDirection(i * pi / 5 - pi / 2, i.isEven ? r : r * .48);
      i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    }
    c.drawPath(p..close(), _p(k));
  }

  void _castelo(Canvas c) {
    const claro = Color(0xFFE4DBFF), medio = Color(0xFFCDBFFB), telha = Color(0xFF8B7CF6), telhaE = Color(0xFF6A5BD6);
    for (final s in [-1.0, 1.0]) {
      // torres de trás e muros
      _r(c, s * 27 - 8, -56, 16, 40, medio);
      _tri(c, s * 27, -55, 23, 18, telhaE);
      _r(c, s * 46 - 11, -42, 22, 43, claro, 2);
      _r(c, s > 0 ? 52 : -57, -42, 5, 43, medio, 2);
      _tri(c, s * 46, -41, 31, 27, telha);
      _bandeira(c, s * 46, -66, const Color(0xFFFF7EB6));
      _janela(c, s * 46, -31, 8, 13);
    }
    _r(c, -37, -30, 74, 31, medio);
    for (var x = -36.0; x < 36; x += 10.4) {
      _r(c, x, -36, 6.4, 8, medio, 1);
    }
    _r(c, -19, -60, 38, 61, claro, 2);
    _r(c, 13, -60, 6, 61, medio, 2);
    _tri(c, 0, -58, 52, 29, telha);
    c.drawPath(Path()..moveTo(-11, -66)..quadraticBezierTo(0, -62, 11, -66), _l(telhaE, 1.6));
    _bandeira(c, 0, -85, const Color(0xFFFFC93C));
    _janela(c, -8, -46, 8, 13);
    _janela(c, 8, -46, 8, 13);
    _porta(c, 0, 17, 24, const Color(0xFF9A6A42));
    // pedrinhas
    for (final (x, y) in const [(-31.0, -10.0), (-26.0, -20.0), (29.0, -13.0), (25.0, -22.0), (-50.0, -8.0), (44.0, -7.0)]) {
      _r(c, x, y, 6, 3.4, const Color(0xFFB8A8EE), 1.4);
    }
    _estrela(c, const Offset(0, -28.5), 4.2, const Color(0xFFFFC93C));
  }

  void _escola(Canvas c) {
    const parede = Color(0xFFFFF4DF), sombra = Color(0xFFF2DDB8), telha = Color(0xFF2EC4A0), telhaE = Color(0xFF1F9A7C);
    _r(c, -50, -38, 100, 39, parede, 2);
    _r(c, -50, -6, 100, 7, sombra, 2);
    c.drawPath(Path()..moveTo(-57, -36)..lineTo(-45, -55)..lineTo(45, -55)..lineTo(57, -36)..close(), _p(telha));
    for (var x = -48.0; x < 50; x += 12) {
      c.drawArc(Rect.fromLTWH(x - 3, -42, 12, 8), 0, pi, false, _l(telhaE, 1.4));
    }
    // torre do relógio
    _r(c, -17, -68, 34, 69, parede, 2);
    _r(c, 12, -68, 5, 69, sombra, 2);
    _tri(c, 0, -66, 48, 24, telhaE);
    _bandeira(c, 0, -87, const Color(0xFFFF8A5B));
    c.drawCircle(const Offset(0, -50), 10.5, _p(telha));
    c.drawCircle(const Offset(0, -50), 8.4, _p(Colors.white));
    c.drawLine(const Offset(0, -50), const Offset(0, -56), _l(_tinta, 1.7));
    c.drawLine(const Offset(0, -50), const Offset(4.4, -48), _l(_tinta, 1.7));
    _porta(c, 0, 18, 25, const Color(0xFFFF8A5B));
    for (final x in [-39.0, -26.0, 26.0, 39.0]) {
      _r(c, x - 5, -30, 10, 13, _vidro, 2);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 5, -30, 10, 13), const Radius.circular(2)), _l(Colors.white, 1.6));
      c.drawLine(Offset(x, -30), Offset(x, -17), _l(Colors.white, 1.2));
      _r(c, x - 6, -16, 12, 3.4, const Color(0xFFFF9CC6), 1.6);
    }
    // livros e maçã
    _r(c, 38, -6, 22, 6, const Color(0xFF8B7CF6), 1.6);
    _r(c, 40, -12, 18, 6, const Color(0xFFFF7EB6), 1.6);
    _r(c, 43, -5, 15, 1.6, Colors.white);
    c.drawCircle(const Offset(48, -16), 4.2, _p(const Color(0xFFF2585B)));
    c.drawLine(const Offset(48, -20), const Offset(50, -23), _l(const Color(0xFF5DAE58), 1.6));
  }

  void _atelie(Canvas c) {
    const parede = Color(0xFFFFE9C7), sombra = Color(0xFFF5D29D), telha = Color(0xFFFF9F43), telhaE = Color(0xFFD9782A);
    // chaminé com notas de música
    _r(c, -36, -72, 11, 26, const Color(0xFFE58A6B), 1);
    _r(c, -38, -74, 15, 5, const Color(0xFFC96F50), 1.6);
    for (final (x, y, k) in const [(-29.0, -84.0, Color(0xFF8B7CF6)), (-44.0, -82.0, Color(0xFFFF7EB6))]) {
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 5, height: 4), _p(k));
      c.drawPath(Path()..moveTo(x + 2, y)..lineTo(x + 2, y - 9)..quadraticBezierTo(x + 6, y - 8, x + 6, y - 5), _l(k, 1.5));
    }
    _r(c, -47, -38, 80, 39, parede, 2);
    _r(c, -47, -6, 80, 7, sombra, 2);
    c.drawPath(Path()..moveTo(-55, -34)..quadraticBezierTo(-30, -52, -7, -72)..quadraticBezierTo(16, -52, 41, -34)..quadraticBezierTo(-7, -40, -55, -34), _p(telha));
    c.drawPath(Path()..moveTo(-55, -34)..quadraticBezierTo(-7, -40, 41, -34), _l(telhaE, 3));
    // respingos de tinta no telhado
    for (final (x, y, r, k) in const [
      (-24.0, -48.0, 4.2, Color(0xFFFF7EB6)), (-8.0, -61.0, 3.8, Color(0xFF48A9F0)), (9.0, -49.0, 4.6, Color(0xFF8B7CF6)), (-9.0, -46.0, 3.2, Color(0xFFFFE27A)), (22.0, -42.0, 3.2, Color(0xFF6BCB77)), //
    ]) {
      c.drawCircle(Offset(x, y), r, _p(k));
      c.drawCircle(Offset(x + r * 1.1, y + r * .8), r * .35, _p(k));
    }
    // vitrine com o vestido
    _r(c, -41, -31, 27, 24, _vidro, 3);
    c.drawPath(Path()..moveTo(-31, -28)..lineTo(-24, -28)..lineTo(-25, -21)..lineTo(-19, -10)..lineTo(-36, -10)..lineTo(-30, -21)..close(), _p(const Color(0xFFD24FB0)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-41, -31, 27, 24), const Radius.circular(3)), _l(Colors.white, 2));
    _porta(c, 2, 17, 25, const Color(0xFF8B7CF6));
    // paleta na parede
    c.drawOval(Rect.fromCenter(center: const Offset(23, -22), width: 16, height: 13), _p(const Color(0xFFC98B52)));
    c.drawCircle(const Offset(27, -19), 2, _p(parede));
    for (final (x, y, k) in const [(18.0, -23.0, Color(0xFFF2585B)), (22.0, -26.0, Color(0xFF48A9F0)), (27.0, -25.0, Color(0xFFFFD84F)), (20.0, -19.0, Color(0xFF6BCB77))]) {
      c.drawCircle(Offset(x, y), 1.8, _p(k));
    }
    // lápis gigante e potes
    _r(c, 41, -57, 13, 52, const Color(0xFFFFD84F));
    _r(c, 45.4, -57, 4.4, 52, const Color(0xFFFFE993));
    _r(c, 41, -7, 13, 4, const Color(0xFFC9C6D9));
    _r(c, 41, -4, 13, 6, const Color(0xFFFF9CC6), 2);
    c.drawPath(Path()..moveTo(41, -57)..lineTo(47.5, -76)..lineTo(54, -57)..close(), _p(const Color(0xFFFFE9C7)));
    c.drawPath(Path()..moveTo(45.1, -69)..lineTo(47.5, -76)..lineTo(49.9, -69)..close(), _p(const Color(0xFFF2585B)));
    _r(c, 29, -9, 10, 10, const Color(0xFF48A9F0), 2);
    c.drawOval(const Rect.fromLTWH(29, -11, 10, 4), _p(const Color(0xFFBDE6FF)));
  }

  void _acampamento(Canvas c) {
    void pinho(double x, double y, double t) {
      _r(c, x - 2.5, y - 8, 5, 9, const Color(0xFF8A5A38), 1);
      for (final (k, cor) in const [(0.0, Color(0xFF2F7F5B)), (1.0, Color(0xFF3B966A)), (2.0, Color(0xFF55AE7D))]) {
        _tri(c, x, y - 6 - k * t * .24, t * (.68 - k * .14), t * .42, cor);
      }
    }

    pinho(-42, 0, 74);
    pinho(44, -4, 82);
    pinho(20, -10, 62);
    pinho(-22, -8, 58);
    // barraca
    final frente = Path()..moveTo(-40, 1)..quadraticBezierTo(-16, -22, -4, -52)..quadraticBezierTo(8, -22, 30, 1)..close();
    c.drawPath(Path()..moveTo(-4, -52)..quadraticBezierTo(22, -48, 28, -46)..quadraticBezierTo(38, -20, 51, 0)..lineTo(30, 1)..close(), _p(const Color(0xFFE0548F)));
    c.drawPath(frente, _p(const Color(0xFFFF7EB6)));
    c.save();
    c.clipPath(frente);
    for (final x in [-34.0, 14.0]) {
      c.drawPath(Path()..moveTo(-4, -54)..lineTo(x, 4)..lineTo(x + 9, 4)..close(), _p(const Color(0xFFFFB3D4)));
    }
    c.restore();
    c.drawPath(Path()..moveTo(-18, 1)..quadraticBezierTo(-7, -14, -4, -34)..quadraticBezierTo(-1, -14, 9, 1)..close(), _p(noite ? const Color(0xFFFFD66B) : const Color(0xFF6A2B52)));
    c.drawPath(Path()..moveTo(-4, -34)..quadraticBezierTo(0, -14, 9, 1)..lineTo(15, 1)..quadraticBezierTo(4, -14, -4, -34), _p(const Color(0xFFFFD3E6)));
    _bandeira(c, -4, -50, const Color(0xFFFFC93C));
    // fogueira
    c.drawCircle(const Offset(-46, -6), 14, _p(const Color(0x33FFB52E)));
    c.drawLine(const Offset(-54, 1), const Offset(-39, -3), _l(const Color(0xFF8A5A38), 4));
    c.drawLine(const Offset(-53, -3), const Offset(-38, 1), _l(const Color(0xFFA46B3E), 4));
    c.drawPath(Path()..moveTo(-46, -22)..quadraticBezierTo(-36, -9, -41, -3)..quadraticBezierTo(-46, 0, -51, -3)..quadraticBezierTo(-55, -9, -46, -22), _p(const Color(0xFFFF8A2B)));
    c.drawPath(Path()..moveTo(-46, -14)..quadraticBezierTo(-41, -7, -43.5, -3.4)..quadraticBezierTo(-46, -2, -48.5, -3.4)..quadraticBezierTo(-51, -7, -46, -14), _p(const Color(0xFFFFE27A)));
    // baú do tesouro
    _r(c, 36, -12, 21, 13, const Color(0xFFB5733C), 2);
    c.drawPath(Path()..addRRect(RRect.fromLTRBAndCorners(35, -20, 58, -11, topLeft: const Radius.circular(8), topRight: const Radius.circular(8))), _p(const Color(0xFFC98B52)));
    _r(c, 35, -12.5, 23, 2.6, const Color(0xFFFFC93C));
    _r(c, 44, -14, 5, 6.5, const Color(0xFFFFC93C), 1.5);
  }

  @override
  bool shouldRepaint(PredioPainter o) => o.g != g || o.noite != noite;
}
