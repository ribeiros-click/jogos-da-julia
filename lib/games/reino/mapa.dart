import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../i18n.dart';
import '../../voz.dart';
import 'cena.dart';
import 'cenario.dart';
import 'chefe.dart';
import 'fases.dart';
import 'personagens.dart';
import 'pincel.dart';
import 'regras.dart';

/// O que ela já conseguiu em cada fase: 16 por terminar, 1, 2 e 4 pelas lanternas e 8 pelo gatinho.
abstract final class SaveReino {
  static int valor(int n) => Store.prefs.getInt('reino_$n') ?? 0;
  static bool liberada(int n) => n == 1 || valor(n - 1) > 0;
  static int estrelasDe(int v) => v & 16 == 0 ? 0 : 1 + (v & 7 == 7 ? 1 : 0) + (v & 8 != 0 ? 1 : 0);
  static int estrelas(int n) => estrelasDe(valor(n));
  static int get total => [for (var n = 1; n <= totalReino; n++) estrelas(n)].fold(0, (a, b) => a + b);

  /// A próxima fase para terminar, ou a última.
  static int get vez => [for (var n = 1; n <= totalReino; n++) if (valor(n) == 0) n].firstOrNull ?? totalReino;

  /// Junta o que pegou agora com o que já tinha. Devolve quantas estrelas são novas.
  static int guardar(Partida p) {
    final n = p.fase.numero, antes = valor(n);
    final v = antes | 16 | [for (final i in p.lanternas) 1 << i].fold(0, (a, b) => a | b) | (p.comGatinho ? 8 : 0);
    if (v != antes) Store.prefs.setInt('reino_$n', v);
    return estrelasDe(v) - estrelasDe(antes);
  }

  static bool get calmo => Store.prefs.getBool('reino_calmo') ?? true;
  static set calmo(bool v) => Store.prefs.setBool('reino_calmo', v);
}

const _larg = 1120.0;

/// Onde fica cada fase dentro do pedaço do mundo dela.
Offset lugarNoMapa(int n) {
  final k = (n - 1) % fasesPorMundo, m = (n - 1) ~/ fasesPorMundo;
  return Offset(m * _larg + 110 + k * 112, k == 8 ? 212 : 232 + 46 * sin(k * 1.25 + m * .9));
}

/// O mapa anda para o lado: um caminho só, atravessando os seis mundos.
class MapaReino extends StatefulWidget {
  final ValueChanged<int> onEscolha;
  final VoidCallback onSair;
  final double margem;
  const MapaReino({super.key, required this.onEscolha, required this.onSair, required this.margem});
  @override
  State<MapaReino> createState() => _MapaReinoState();
}

class _MapaReinoState extends State<MapaReino> with SingleTickerProviderStateMixin {
  late final _anda = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
  final _vez = SaveReino.vez;
  ScrollController? _rolo;

  @override
  void dispose() {
    _anda.dispose();
    _rolo?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final esc = box.maxHeight / 390, total = _larg * 6 * esc;
        final aqui = lugarNoMapa(_vez) * esc;
        _rolo ??= ScrollController(initialScrollOffset: (aqui.dx - box.maxWidth / 2).clamp(0, max(0, total - box.maxWidth)));
        return Stack(children: [
          Positioned.fill(
            child: SingleChildScrollView(
              key: const Key('reino_mapa'),
              controller: _rolo,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: SizedBox(
                width: total,
                height: box.maxHeight,
                child: Stack(clipBehavior: Clip.none, children: [
                  for (var m = 0; m < 6; m++)
                    Positioned(
                      left: m * _larg * esc,
                      width: _larg * esc + 1,
                      top: 0,
                      bottom: 0,
                      child: RepaintBoundary(child: CustomPaint(painter: _PintorMundo(m, _vez))),
                    ),
                  // a emenda entre dois mundos some atrás de uma névoa
                  for (var m = 1; m < 6; m++)
                    Positioned(
                      left: (m * _larg - 120) * esc,
                      width: 240 * esc,
                      top: 0,
                      bottom: 0,
                      child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: Figura((p) => p.em(0, 0, sx: esc, () => _nevoa(p)))))),
                    ),
                  for (var n = 1; n <= totalReino; n++) _bolinha(n, esc),
                  Positioned(
                    left: aqui.dx - 50 * esc,
                    top: aqui.dy - (_vez % fasesPorMundo == 0 ? 122 : 108) * esc,
                    width: 100 * esc,
                    height: 90 * esc,
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _anda,
                          builder: (_, _) => CustomPaint(painter: Figura((p) => p.em(50 * esc, 86 * esc, sx: esc, () {
                                final t = _anda.value * 2 * pi;
                                julia(p, PoseJulia()
                                  ..t = _anda.value * 2
                                  ..y = -sin(t).abs() * 7
                                  ..feliz = cos(t / 2) > .2
                                  ..caboY = sin(t * 2) * 4);
                              }))),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          Positioned(left: widget.margem, right: widget.margem, top: 12, child: _topo(box.maxWidth - widget.margem * 2 > 700)),
        ]);
      });

  Widget _topo(bool largo) => Row(spacing: 10, children: [
        BotaoFofo(
          key: const Key('reino_sair'),
          nome: tr('voltar'),
          raio: 99,
          padding: const EdgeInsets.all(8),
          onTap: widget.onSair,
          child: const Icon(Icons.arrow_back_rounded, color: Cores.ink, size: 28),
        ),
        BotaoVoz(tr('como_reino')),
        selo(Text('⭐ ${SaveReino.total}/${totalReino * 3}', style: fonte(18))),
        if (largo)
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: selo(Text('🏮 ${tr('reino')}', style: fonte(20, color: Cores.pinkDark)))))
        else
          const Spacer(),
        Flexible(flex: largo ? 1 : 12, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Row(mainAxisSize: MainAxisSize.min, spacing: 10, children: [for (final c in const [true, false])
          Semantics(
            selected: SaveReino.calmo == c,
            child: BotaoFofo(
              key: Key('reino_${c ? 'calmo' : 'aventura'}'),
              raio: 99,
              cor: SaveReino.calmo == c ? Cores.purpleDark : Colors.white,
              sombra: SaveReino.calmo == c ? const Color(0xFF4A3DA8) : Cores.lilac,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
              onTap: () => setState(() => SaveReino.calmo = c),
              child: Text('${c ? '🌼' : '❤️'} ${tr(c ? 'reino_calmo' : 'reino_aventura')}', style: fonte(16, color: SaveReino.calmo == c ? Colors.white : Cores.ink)),
            ),
          )]))),
      ]);

  static void _nevoa(Lapis p) {
    p.c.clipRect(const Rect.fromLTWH(0, 0, 240, 390));
    for (var k = 0; k < 9; k++) {
      p.brilho(120 + (k.isEven ? -14 : 14), k * 49.0, 104, 0xFFFFFF, .95);
    }
  }

  Widget _bolinha(int n, double esc) {
    final o = lugarNoMapa(n) * esc, livre = SaveReino.liberada(n), v = SaveReino.estrelas(n), chefao = n % fasesPorMundo == 0;
    final d = (chefao ? 78.0 : 56.0) * esc, m = (n - 1) ~/ fasesPorMundo;
    return Positioned(
      left: o.dx - d / 2,
      top: o.dy - d / 2,
      width: d,
      height: d + 20 * esc,
      child: Semantics(
        button: true,
        enabled: livre,
        label: '${tr('reino_fase_n', {'n': n})}, ${tr('reino_j_${receitas[n - 1].$1.name}')}',
        excludeSemantics: true,
        child: GestureDetector(
          key: Key('reino_fase_$n'),
          behavior: HitTestBehavior.opaque,
          onTap: livre
              ? () {
                  Sfx.tap();
                  widget.onEscolha(n);
                }
              : null,
          child: CustomPaint(
            painter: Figura((p) => p.em(d / 2, d / 2, sx: esc, () => _botao(p, n, m, livre, v, chefao))),
          ),
        ),
      ),
    );
  }

  void _botao(Lapis p, int n, int m, bool livre, int v, bool chefao) {
    final r = chefao ? 38.0 : 26.0;
    final cor = !livre ? 0xB9AECB : v > 0 ? 0xFFB52E : 0xFF5D9E;
    p
      ..oval(0, r + 4, r * .9, 7, 0x3A2547, a: .2)
      ..bola(0, 5, r, fundo(cor, .35))
      ..bola(0, 0, r, 0xFFFFFF)
      ..esfera(0, 0, r - 4, r - 4, cor, .12)
      ..oval(-r * .3, -r * .5, r * .34, r * .15, 0xFFFFFF, a: .6, gira: -20);
    if (chefao && livre) {
      p.em(0, 23, sx: .68, () => chefe(p, Chefe(m, const Arena(-400, 400, 0))..x = 0..y = 0..lado = -1..gesto = v > 0 ? Gesto.feliz : Gesto.espera, 0));
    } else if (!livre) {
      p
        ..tracos(Path()..addArc(const Rect.fromLTWH(-6, -12, 12, 14), pi, pi), 0xFFFFFF, 3.4)
        ..caixa(-9, -5, 18, 14, 0xFFFFFF, 4);
    } else {
      final t = TextPainter(text: TextSpan(text: '$n', style: fonte(23, color: Colors.white)), textDirection: TextDirection.ltr)..layout();
      t.paint(p.c, Offset(-t.width / 2, -t.height / 2));
    }
    if (!chefao) {
      // que brincadeira é, antes mesmo de abrir
      p
        ..bola(20, -20, 14.5, 0x3A2547, .18)
        ..bola(20, -21, 14, 0xFFFFFF, livre ? 1 : .8);
      final i = TextPainter(text: TextSpan(text: receitas[n - 1].$1.icone, style: TextStyle(fontSize: 16, color: Colors.black.withValues(alpha: livre ? 1 : .6))), textDirection: TextDirection.ltr)..layout();
      i.paint(p.c, Offset(20 - i.width / 2, -21 - i.height / 2));
    }
    if (v == 0) return;
    for (var k = 0; k < 3; k++) {
      final x = (k - 1) * 17.0, y = r + (k == 1 ? 8 : 4);
      estrela(p, x, y, 8.4, 0xFFFFFF);
      estrela(p, x, y, 6.2, k < v ? 0xFFC01F : 0xD9CFE6);
    }
  }
}

Widget selo(Widget c) => Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .9), borderRadius: BorderRadius.circular(99)),
      child: Center(widthFactor: 1, child: c),
    );

/// A paisagem de um mundo, o caminho pontilhado e a plaquinha com o nome.
class _PintorMundo extends CustomPainter {
  final int mundo, vez;
  const _PintorMundo(this.mundo, this.vez);

  @override
  void paint(Canvas c, Size size) {
    final esc = size.height / 390;
    c
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(esc);
    final p = Lapis(c), m = paletas[mundo], l = size.width / esc;
    desenharFundo(c, mundo, 0, 0, l, 390, mundo * 9.0);
    // o morro por onde passa o caminho
    final morro = Path()..moveTo(-2, 400);
    for (var x = -2.0; x <= l + 12; x += 10) {
      morro.lineTo(x, 292 + 13 * sin(x / _larg * 2 * pi * 3));
    }
    morro
      ..lineTo(l + 12, 400)
      ..close();
    p
      ..luz(morro, m.topoLuz, mundo == 5 ? 0xF6BBD6 : mundo == 3 ? 0xB9D2F4 : m.topo)
      ..tracos(Path()..addPath(morro, const Offset(0, 9)), 0xFFFFFF, 3, .22);
    Path trecho(int de, int ate) {
      final f = Path();
      for (var n = de; n <= ate; n++) {
        final o = lugarNoMapa(n) - Offset(mundo * _larg, 0);
        if (n == de) {
          f.moveTo(o.dx, o.dy);
        } else {
          final a = lugarNoMapa(n - 1) - Offset(mundo * _larg, 0), q = (a.dx + o.dx) / 2;
          f.cubicTo(q, a.dy, q, o.dy, o.dx, o.dy);
        }
      }
      return f;
    }

    final primeiro = mundo * fasesPorMundo + 1, ultimo = primeiro + fasesPorMundo - 1;
    final tudo = trecho(max(1, primeiro - 1), min(totalReino, ultimo + 1));
    p
      ..tracos(tudo.shift(const Offset(0, 5)), 0x3A2547, 17, .16)
      ..tracos(tudo, 0xFFF3DC, 16)
      ..tracos(tudo, 0xE6CDA2, 10, .55);
    if (vez > primeiro) p.tracos(trecho(max(1, primeiro - 1), min(vez, min(totalReino, ultimo + 1))), 0xFFC24A, 9);
    final nome = TextPainter(text: TextSpan(text: '${mundo + 1}. ${tr('reino_mundo${mundo + 1}')}', style: fonte(22, color: Colors.white)), textDirection: TextDirection.ltr)..layout();
    final placa = RRect.fromRectAndRadius(Rect.fromLTWH(78, 88, nome.width + 36, 40), const Radius.circular(20));
    p
      ..tracos(Path()..addRRect(placa.shift(const Offset(0, 4))), 0x3A2547, 1, .01)
      ..forma(Path()..addRRect(placa.shift(const Offset(0, 4))), 0x3A2547, .22)
      ..luz(Path()..addRRect(placa), 0xFF7EB6, 0xE0548F)
      ..tracos(Path()..addRRect(placa), 0xFFFFFF, 3);
    nome.paint(c, Offset(96, 108 - nome.height / 2));
    c.restore();
  }

  @override
  bool shouldRepaint(_PintorMundo antes) => antes.vez != vez;
}
