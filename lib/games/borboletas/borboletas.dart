import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../conforto.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import '../mapa_fases.dart';
import 'regras.dart';

const _trechos = [
  TrechoMapa('🦋', 'bor_trecho1', 1, 15, Color(0xFFE6F5E3), Color(0xFF3F8A55)),
  TrechoMapa('🌸', 'bor_trecho2', 16, 30, Color(0xFFFDEAF3), Color(0xFFCB5590)),
  TrechoMapa('💤', 'bor_trecho3', 31, 45, Color(0xFFE9E5FB), Color(0xFF6658C8)),
  TrechoMapa('💨', 'bor_trecho4', 46, 60, Color(0xFFE1F1FB), Color(0xFF2F7FB8)),
  TrechoMapa('🪨', 'bor_trecho5', 61, 75, Color(0xFFF1ECE4), Color(0xFF8A6D4B)),
  TrechoMapa('🏆', 'bor_trecho6', 76, 90, Color(0xFFFFF3D0), Color(0xFFB77900)),
];

const _asas = [
  (Color(0xFFF590BE), Color(0xFFD0508C)),
  (Color(0xFF958BF0), Color(0xFF5E50C4)),
  (Color(0xFFF7BB5E), Color(0xFFDB8432)),
  (Color(0xFF6DB6EE), Color(0xFF3C80C2)),
];

/// Uma borboleta em movimento: saindo do jardim ou esbarrando e voltando.
class _Voando {
  final Key chave = UniqueKey();
  final Borboleta b;
  final List<Offset> pontos; // centros, em casas
  final List<int> lados; // direção em cada trecho
  final bool volta;
  _Voando(this.b, this.pontos, this.lados, this.volta);
}

/// Solta as Borboletas: cada uma só voa para onde a cabeça aponta.
class SoltaAsBorboletas extends StatefulWidget {
  const SoltaAsBorboletas({super.key});
  @override
  State<SoltaAsBorboletas> createState() => SoltaAsBorboletasState();
}

class SoltaAsBorboletasState extends State<SoltaAsBorboletas> {
  Jardim? jogo;
  final _voando = <_Voando>[];
  Object? _dica; // número da borboleta (id) ou o vento
  bool _dicaVento = false;
  String? _aviso;

  void _comecar(int n) => setState(() {
        jogo = Jardim(fasesBorboletas[n - 1]);
        _voando.clear();
        _limpar();
      });

  void _limpar() {
    _dica = _aviso = null;
    _dicaVento = false;
  }

  void _sair() => setState(() => jogo = null);

  Offset _centro(int casa) {
    final l = jogo!.fase.lado;
    return Offset(casa % l + .5, casa ~/ l + .5);
  }

  static const _passo = [Offset(0, -1), Offset(1, 0), Offset(0, 1), Offset(-1, 0)];

  void _tocar(Borboleta b) {
    final j = jogo!;
    if (_voando.any((v) => v.volta && v.b.id == b.id)) return;
    if (b.dorme) {
      Sfx.pop();
      setState(() {
        _limpar();
        _aviso = 'bor_dormindo';
      });
      return;
    }
    final v = j.voo(b), saiu = j.soltar(b);
    final pontos = [_centro(b.casa), for (final c in v.casas) _centro(c)], lados = <int>[];
    var d = b.direcao;
    for (final c in v.casas) {
      lados.add(d);
      final f = j.fase.flor(c);
      if (f >= 0) d = f;
    }
    // para fora do jardim, ou só uma encostadinha em quem está na frente
    lados.add(d);
    pontos.add(pontos.last + _passo[d] * (saiu ? 1.6 : .35));
    saiu ? Sfx.ok() : Sfx.bad();
    setState(() {
      _limpar();
      if (!Conforto.calmo) _voando.add(_Voando(b, pontos, lados, !saiu));
      if (!saiu) _aviso = 'bor_ocupado';
    });
    if (!saiu) return;
    Recompensas.registrar('borboletas_solta');
    if (j.acabou) _fim(j);
  }

  void _soprar(int i) {
    final ok = jogo!.soprar(i);
    ok ? Sfx.jump() : Sfx.bad();
    setState(() {
      _limpar();
      if (!ok) _aviso = 'bor_vento_nao';
    });
  }

  void _pedirDica() {
    final s = jogo!.solucao();
    setState(() {
      _limpar();
      if (s == null) {
        _aviso = 'bor_volte';
      } else if (s.isNotEmpty) {
        final x = s.first;
        _dicaVento = x is int;
        _dica = x is Borboleta ? x.id : x;
      }
    });
  }

  Future<void> _fim(Jardim j) async {
    final n = j.fase.numero, est = j.estrelas;
    MapaFases.guardar('borboletas', n, est); // guarda já, mesmo que ela volte antes da janela
    Recompensas.registrar('borboletas_fase');
    await Future<void>.delayed(const Duration(milliseconds: 750));
    if (!mounted || jogo != j) return;
    final temProxima = n < fasesBorboletas.length;
    final continuar = await mostrarResultado(
      context,
      titulo: tr('bor_fim'),
      msg: tr(est == 3 ? 'bor_perfeito' : (est == 2 ? 'bor_quase' : 'bor_esbarrou'), {'n': j.esbarroes}),
      estrelas: est,
      ganhar: 0,
      textoDeNovo: temProxima ? tr('proxima_fase') : null,
    );
    if (!mounted || jogo != j) return;
    continuar ? _comecar(temProxima ? n + 1 : n) : _sair();
  }

  static String _ajuda(FaseBorboletas f) => f.casas.contains('#')
      ? 'bor_ajuda_pedra'
      : f.ventos.isNotEmpty
      ? 'bor_ajuda_vento'
      : f.casas.contains(RegExp('[nesw]'))
          ? 'bor_ajuda_sono'
          : f.casas.contains(RegExp('[1-4]'))
              ? 'bor_ajuda_flor'
              : 'bor_ajuda';

  @override
  Widget build(BuildContext context) {
    final j = jogo;
    return PopScope(
      canPop: j == null,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) _sair();
      },
      child: TelaJogo(
        titulo: j == null ? '🦋 ${tr('borboletas')}' : tr('bor_fase_n', {'n': j.fase.numero}),
        fala: tr(j == null ? 'como_borboletas' : _ajuda(j.fase)),
        onVoltar: j == null ? null : _sair,
        child: j == null ? MapaFases(prefixo: 'borboletas', trechos: _trechos, onEscolha: _comecar) : _partida(j),
      ),
    );
  }

  Widget _partida(Jardim j) => Column(children: [
        Hud(children: [
          Text('🦋 ${j.em.length}', key: const Key('bor_faltam'), style: fonte(18)),
          Text(estrelinhas(j.estrelas), style: fonte(18)),
        ]),
        Expanded(child: Center(child: LayoutBuilder(builder: (_, box) => _jardim(j, box)))),
        const SizedBox(height: 10),
        SizedBox(
          height: 46,
          child: Center(
            child: Text(tr(_aviso ?? _ajuda(j.fase)),
                key: const Key('bor_aviso'),
                textAlign: TextAlign.center,
                maxLines: 2,
                style: fonte(16, w: FontWeight.w500, color: _aviso == null ? Cores.ink2 : const Color(0xFFB03A74)).copyWith(height: 1.2)),
          ),
        ),
        const SizedBox(height: 8),
        Row(spacing: 12, children: [
          Expanded(
            child: BotaoFofo(
              key: const Key('bor_desfazer'),
              onTap: j.podeDesfazer && !j.acabou
                  ? () => setState(() {
                        j.desfazer();
                        _voando.clear();
                        _limpar();
                      })
                  : null,
              child: Center(
                child: Opacity(
                  opacity: j.podeDesfazer && !j.acabou ? 1 : .45,
                  child: FittedBox(child: Text('↩️ ${tr('moda_desfazer')}', style: fonte(18))),
                ),
              ),
            ),
          ),
          Expanded(
            child: BotaoFofo(
              key: const Key('bor_dica'),
              cor: Cores.gold,
              sombra: Cores.goldDark,
              onTap: j.acabou ? null : _pedirDica,
              child: Center(child: FittedBox(child: Text('💡 ${tr('dica')}', style: fonte(18)))),
            ),
          ),
        ]),
      ]);

  Widget _jardim(Jardim j, BoxConstraints box) {
    final f = j.fase, comVento = f.ventos.isNotEmpty, direita = comVento && f.ventos.first.direita;
    final casa = min(min((box.maxWidth - 12) / (f.lado + (comVento ? 1 : 0)), (box.maxHeight - 12) / f.lado), 76.0), lado = casa * f.lado;
    final mapa = Container(
      width: lado + 12,
      height: lado + 12,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3FBEA),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0xFFB9D9B0), offset: Offset(0, 5))],
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(child: CustomPaint(painter: _ChaoPainter(f))),
        for (final b in j.em.values)
          AnimatedPositioned(
            key: ValueKey(b.id),
            duration: Duration(milliseconds: Conforto.calmo ? 0 : 260),
            left: b.casa % f.lado * casa,
            top: b.casa ~/ f.lado * casa,
            width: casa,
            height: casa,
            child: Semantics(
              button: true,
              label: '${tr('bor_dir_${b.direcao}')}${b.dorme ? ', ${tr('bor_sono')}' : ''}',
              child: GestureDetector(
                key: Key('bor_${b.casa}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _tocar(b),
                child: Container(
                  margin: const EdgeInsets.all(1),
                  decoration: !_dicaVento && _dica == b.id
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFFFF3C4),
                          border: Border.all(color: const Color(0xFFD79A00), width: 3),
                        )
                      : null,
                  child: Opacity(
                    opacity: _voando.any((v) => v.volta && v.b.id == b.id) ? 0 : 1,
                    child: CustomPaint(painter: _BorboletaPainter(b.id, b.direcao, b.dorme)),
                  ),
                ),
              ),
            ),
          ),
        for (final v in _voando) _voo(v, casa),
      ]),
    );
    if (!comVento) return mapa;
    final ventos = SizedBox(
      width: casa,
      height: lado,
      child: Stack(children: [
        for (final (i, v) in f.ventos.indexed)
          Positioned(top: v.linha * casa, left: 0, width: casa, height: casa, child: _botaoVento(j, i, v)),
      ]),
    );
    return Row(mainAxisSize: MainAxisSize.min, children: direita ? [ventos, mapa] : [mapa, ventos]);
  }

  Widget _botaoVento(Jardim j, int i, Vento v) {
    final usado = j.ventosUsados.contains(i);
    return Semantics(
      button: true,
      enabled: !usado,
      label: tr('bor_vento'),
      child: GestureDetector(
        key: Key('bor_vento_$i'),
        behavior: HitTestBehavior.opaque,
        onTap: usado || j.acabou ? null : () => _soprar(i),
        child: Container(
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: usado ? const Color(0xFFD9DEE6) : const Color(0xFF2F7FB8),
            border: _dicaVento && _dica == i ? Border.all(color: const Color(0xFFFFC93C), width: 4) : null,
          ),
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(v.direita ? Icons.keyboard_double_arrow_right_rounded : Icons.keyboard_double_arrow_left_rounded,
                  color: usado ? const Color(0xFF8E97A5) : Colors.white),
            ),
          ),
        ),
      ),
    );
  }

  Widget _voo(_Voando v, double casa) => Positioned.fill(
        key: v.chave,
        child: IgnorePointer(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: v.volta ? 260 + 70 * v.pontos.length : 200 + 80 * v.pontos.length),
            onEnd: () => mounted ? setState(() => _voando.remove(v)) : null,
            builder: (_, t, _) {
              final ida = v.volta ? 1 - (2 * t - 1).abs() : Curves.easeIn.transform(t);
              final onde = ida * (v.pontos.length - 1), k = min(onde.floor(), v.pontos.length - 2);
              final p = Offset.lerp(v.pontos[k], v.pontos[k + 1], onde - k)! * casa;
              return Stack(clipBehavior: Clip.none, children: [
                Positioned(
                  left: p.dx - casa / 2,
                  top: p.dy - casa / 2,
                  width: casa,
                  height: casa,
                  child: CustomPaint(painter: _BorboletaPainter(v.b.id, v.lados[k], false, bater: sin(t * 22))),
                ),
              ]);
            },
          ),
        ),
      );
}

class _ChaoPainter extends CustomPainter {
  final FaseBorboletas f;
  _ChaoPainter(this.f);
  @override
  void paint(Canvas c, Size s) {
    final l = s.width / f.lado;
    for (var k = 0; k < f.casas.length; k++) {
      final o = Offset((k % f.lado + .5) * l, (k ~/ f.lado + .5) * l);
      c.drawCircle(o, l * .44, Paint()..color = (k % f.lado + k ~/ f.lado).isEven ? const Color(0xFFE4F2D9) : const Color(0xFFD8ECCD));
      if (f.pedra(k)) _pedra(c, o, l);
      final flor = f.flor(k);
      if (flor < 0) continue;
      for (var i = 0; i < 6; i++) {
        c.drawCircle(o + Offset.fromDirection(i * pi / 3, l * .24), l * .15, Paint()..color = const Color(0xFFF7A6CB));
      }
      c.drawCircle(o, l * .23, Paint()..color = const Color(0xFFFFF3C4));
      // a seta mostra para onde a flor vira a borboleta
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(flor * pi / 2);
      final p = Paint()
        ..color = const Color(0xFF9A2F63)
        ..strokeWidth = max(2.5, l * .065)
        ..strokeCap = StrokeCap.round;
      c.drawLine(Offset(0, l * .13), Offset(0, -l * .13), p);
      c.drawLine(Offset(0, -l * .13), Offset(-l * .1, -l * .03), p);
      c.drawLine(Offset(0, -l * .13), Offset(l * .1, -l * .03), p);
      c.restore();
    }
  }

  void _pedra(Canvas c, Offset o, double l) {
    Rect oval(double x, double y, double w, double h) => Rect.fromCenter(center: o + Offset(x * l, y * l), width: w * l, height: h * l);
    c.drawOval(oval(0, .24, .84, .3), Paint()..color = const Color(0x33405030));
    c.drawOval(oval(.16, .1, .5, .46), Paint()..color = const Color(0xFF857F8C));
    c.drawOval(oval(-.07, .02, .66, .62), Paint()..color = const Color(0xFFA29CA9));
    c.drawOval(oval(-.14, -.1, .34, .24), Paint()..color = const Color(0xFFC6C1CB));
    c.drawOval(oval(-.24, .24, .2, .12), Paint()..color = const Color(0xFF7DB76A));
  }

  @override
  bool shouldRepaint(_ChaoPainter o) => o.f != f;
}

class _BorboletaPainter extends CustomPainter {
  final int id, direcao;
  final bool dorme;
  final double bater;
  _BorboletaPainter(this.id, this.direcao, this.dorme, {this.bater = 1});

  @override
  void paint(Canvas c, Size s) {
    final l = s.shortestSide;
    final (clara, escura) = _asas[id % _asas.length];
    c.save();
    c.translate(s.width / 2, s.height / 2);
    c.rotate(direcao * pi / 2);
    final abre = dorme ? .5 : .82 + .18 * bater;
    for (final lado in const [-1.0, 1.0]) {
      c.save();
      c.scale(lado * abre, 1);
      c.drawOval(Rect.fromLTWH(l * .02, l * .02, l * .28, l * .3), Paint()..color = dorme ? Color.lerp(escura, const Color(0xFF8C86A0), .55)! : escura);
      c.drawOval(Rect.fromLTWH(l * .03, -l * .3, l * .37, l * .38), Paint()..color = dorme ? Color.lerp(clara, const Color(0xFFB9B4C8), .6)! : clara);
      c.drawCircle(Offset(l * .24, -l * .13), l * .065, Paint()..color = Colors.white.withValues(alpha: .75));
      c.restore();
    }
    final corpo = Paint()..color = Cores.ink;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-l * .045, -l * .2, l * .045, l * .27), Radius.circular(l * .05)), corpo);
    c.drawCircle(Offset(0, -l * .24), l * .075, corpo);
    final antena = Paint()
      ..color = Cores.ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = max(1.6, l * .035);
    for (final x in const [-1.0, 1.0]) {
      c.drawPath(Path()..moveTo(0, -l * .27)..quadraticBezierTo(x * l * .02, -l * .38, x * l * .14, -l * .43), antena);
    }
    c.restore();
    if (!dorme) return;
    final tp = TextPainter(text: TextSpan(text: 'z z', style: fonte(l * .27, w: FontWeight.w700, color: const Color(0xFF5E50C4))), textDirection: TextDirection.ltr)..layout();
    final fundo = Rect.fromCenter(center: Offset(s.width * .73, s.height * (direcao == 0 ? .82 : .2)), width: tp.width + l * .1, height: tp.height * .85);
    c.drawRRect(RRect.fromRectAndRadius(fundo, Radius.circular(l * .12)), Paint()..color = Colors.white);
    tp.paint(c, fundo.center - Offset(tp.width / 2, tp.height / 2 + l * .02));
  }

  @override
  bool shouldRepaint(_BorboletaPainter o) => o.id != id || o.direcao != direcao || o.dorme != dorme || o.bater != bater;
}
