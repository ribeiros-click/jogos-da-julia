import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../conforto.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import '../mapa_fases.dart';
import 'regras.dart';

const _trechos = [
  TrechoMapa('🥕', 'lag_trecho1', 1, 10, Color(0xFFE6F5E3), Color(0xFF3F8A55)),
  TrechoMapa('🍎', 'lag_trecho2', 11, 20, Color(0xFFFFF4DA), Color(0xFFB07A12)),
  TrechoMapa('🍄', 'lag_trecho3', 21, 30, Color(0xFFE1F1FB), Color(0xFF2F7FB8)),
];
const _frutas = ['🍎', '🍓', '🍐', '🍇', '🍊'], _pedras = ['🪨', '🍄', '🌳'];

/// Lagarta Comilona: comer frutas, crescer e virar borboleta.
class LagartaComilona extends StatefulWidget {
  const LagartaComilona({super.key});
  @override
  State<LagartaComilona> createState() => LagartaComilonaState();
}

class LagartaComilonaState extends State<LagartaComilona> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _antes = Duration.zero;
  double _t = 0; // quanto da casa ela já andou, de 0 a 1
  List<int> _de = const []; // corpo no passo anterior
  bool _mapa = false;
  JogoLagarta? jogo;
  String? _aviso;
  Offset _dedo = Offset.zero;

  int get recorde => Store.prefs.getInt('lagarta_recorde') ?? 0;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_tecla);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_tecla);
    _ticker.dispose();
    super.dispose();
  }

  bool _tecla(KeyEvent e) {
    final d = [LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.arrowLeft].indexOf(e.logicalKey);
    if (jogo == null || d < 0) return false;
    if (e is KeyDownEvent) virar(d);
    return true;
  }

  void _comecar(int fase) {
    setState(() {
      jogo = JogoLagarta(fase, fase == 0 ? rng.nextInt(1 << 30) : null);
      _de = jogo!.corpo;
      _t = 1;
      _aviso = null;
    });
    _antes = Duration.zero;
    if (_ticker.isActive) _ticker.stop();
    _ticker.start();
  }

  void _voltar() {
    final j = jogo;
    if (j != null && j.fase == 0) _guardarRecorde(j);
    _ticker.stop();
    setState(() {
      _mapa = j != null && j.fase > 0;
      jogo = null;
    });
  }

  bool _guardarRecorde(JogoLagarta j) {
    if (j.comidas <= recorde) return false;
    Store.prefs.setInt('lagarta_recorde', j.comidas);
    return true;
  }

  void virar(int d) {
    final j = jogo!, estava = j.parada;
    if (j.virar(d) && estava) {
      setState(() {
        _aviso = null;
        _t = 1; // sai já
      });
    }
  }

  void _tick(Duration agora) {
    final dt = min(.05, (agora - _antes).inMicroseconds / 1e6);
    _antes = agora;
    final j = jogo;
    if (j == null || j.acabou || j.parada) return;
    setState(() {
      _t += dt / j.ritmo;
      if (_t < 1) return;
      _t = min(_t - 1, .5);
      _de = j.corpo;
      switch (j.andar()) {
        case Passo.comeu:
          Sfx.coin();
          Recompensas.registrar('lagarta_fruta');
          _aviso = null;
        case Passo.esbarrou:
          Sfx.bad();
          _aviso = 'lag_esbarrou';
          _t = 1;
        case Passo.enrolou:
          Sfx.bad();
          _aviso = 'lag_enrolou';
          _de = j.corpo;
          _t = 1;
        default:
      }
      if (j.acabou) {
        _t = 1;
        _fim(j);
      }
    });
  }

  Future<void> _fim(JogoLagarta j) async {
    _ticker.stop();
    final n = j.fase, est = j.estrelas;
    if (est > 0) MapaFases.guardar('lagarta', n, est);
    final novo = n == 0 && _guardarRecorde(j);
    await Future<void>.delayed(const Duration(milliseconds: 1100)); // tempo de virar borboleta
    if (!mounted || jogo != j) return;
    final temProxima = j.venceu && n < fasesLagarta;
    final continuar = await mostrarResultado(
      context,
      titulo: tr(novo ? 'novo_recorde' : (j.venceu ? 'lag_virou' : 'lag_livre_fim')),
      msg: n == 0 ? tr('lag_frutas', {'a': j.comidas, 'b': recorde}) : tr(est == 3 ? 'bor_perfeito' : (est == 2 ? 'bor_quase' : 'bor_esbarrou')),
      estrelas: est,
      ganhar: 0,
      vitoria: j.venceu || novo,
      textoDeNovo: temProxima ? tr('proxima_fase') : null,
    );
    if (!mounted || jogo != j) return;
    continuar ? _comecar(temProxima ? n + 1 : n) : _voltar();
  }

  @override
  Widget build(BuildContext context) {
    final j = jogo, inicio = j == null && !_mapa;
    return PopScope(
      canPop: inicio,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) _voltar();
      },
      child: TelaJogo(
        titulo: j != null && j.fase > 0 ? tr('lag_fase_n', {'n': j.fase}) : '🐛 ${tr('lagarta')}',
        fala: tr('como_lagarta'),
        onVoltar: inicio ? null : _voltar,
        child: j != null
            ? _partida(j)
            : _mapa
                ? MapaFases(prefixo: 'lagarta', trechos: _trechos, onEscolha: _comecar)
                : Escolha<bool>(
                    titulo: tr('blo_escolha'),
                    opcoes: [
                      Opcao(tr('doc_fases'), '🦋', true, sub: tr('estrelas_corrida', {'a': MapaFases.total('lagarta', fasesLagarta), 'b': fasesLagarta * 3})),
                      Opcao(tr('blo_livre'), '🐛', false, sub: '${tr('lag_livre_sub')}\n${tr('blo_recorde', {'n': recorde})}'),
                    ],
                    onEscolha: (fases) => fases ? setState(() => _mapa = true) : _comecar(0),
                  ),
      ),
    );
  }

  Widget _partida(JogoLagarta j) => GestureDetector(
        key: const Key('lag_area'),
        behavior: HitTestBehavior.opaque,
        onPanStart: (d) => _dedo = d.localPosition,
        onPanUpdate: (d) {
          // vira assim que o dedo anda um pouco, sem precisar soltar
          final v = d.localPosition - _dedo;
          if (v.distance < 22) return;
          _dedo = d.localPosition;
          virar(v.dx.abs() > v.dy.abs() ? (v.dx > 0 ? 1 : 3) : (v.dy > 0 ? 2 : 0));
        },
        child: Column(children: [
          Hud(children: [
            Text(j.fase == 0 ? '🍎 ${j.comidas}' : '🍎 ${j.comidas}/${j.meta}', key: const Key('lag_frutas'), style: fonte(18)),
            Text(j.fase == 0 ? '💚' * (3 - j.esbarroes) : estrelinhas(j.esbarroes == 0 ? 3 : (j.esbarroes <= 2 ? 2 : 1)), style: fonte(18)),
          ]),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Center(
                child: AspectRatio(
                  aspectRatio: largura / altura,
                  child: Stack(fit: StackFit.expand, children: [
                    CustomPaint(painter: _CampoPainter(j, _de, Conforto.calmo && _t < 1 ? 1 : min(_t, 1))),
                    if (j.venceu)
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: Conforto.calmo ? 1 : 0, end: 1),
                        duration: const Duration(milliseconds: 900),
                        builder: (_, t, _) => Center(child: Transform.scale(scale: .3 + t, child: const Text('🦋', style: TextStyle(fontSize: 96)))),
                      ),
                  ]),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: Center(
              child: Text(
                  _aviso != null
                      ? tr(_aviso!)
                      : j.parada
                          ? tr('lag_comece')
                          : j.fase == 0
                              ? tr('blo_recorde', {'n': recorde})
                              : tr('lag_faltam', {'n': j.meta - j.comidas}),
                  key: const Key('lag_aviso'),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: fonte(16, w: FontWeight.w500, color: _aviso == null ? Cores.ink2 : const Color(0xFFB03A74)).copyWith(height: 1.2)),
            ),
          ),
        ]),
      );
}

final _escritos = <String, TextPainter>{};

class _CampoPainter extends CustomPainter {
  final JogoLagarta j;
  final List<int> de;
  final double t;
  _CampoPainter(this.j, this.de, this.t);

  void _emoji(Canvas c, String e, Offset o, double lado) {
    final p = _escritos[e] ??= TextPainter(text: TextSpan(text: e, style: const TextStyle(fontSize: 40)), textDirection: TextDirection.ltr)..layout();
    c.save();
    c.translate(o.dx, o.dy);
    c.scale(lado / 50);
    p.paint(c, Offset(-p.width / 2, -p.height / 2));
    c.restore();
  }

  @override
  void paint(Canvas c, Size s) {
    final l = s.width / largura;
    Offset centro(int k) => Offset((k % largura + .5) * l, (k ~/ largura + .5) * l);
    c.drawRRect(RRect.fromRectAndRadius((Offset.zero & s).inflate(5), const Radius.circular(18)), Paint()..color = const Color(0xFF6FB36F));
    for (var k = 0; k < largura * altura; k++) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: centro(k), width: l, height: l), Radius.circular(l * .2)),
          Paint()..color = (k % largura + k ~/ largura).isEven ? const Color(0xFFCBE9B4) : const Color(0xFFD8F0C4));
    }
    for (final p in j.pedras) {
      _emoji(c, _pedras[p % _pedras.length], centro(p), l);
    }
    for (final MapEntry(key: k, value: v) in j.frutas.entries) {
      c.drawCircle(centro(k), l * .47, Paint()..color = Colors.white.withValues(alpha: .65));
      _emoji(c, _frutas[v], centro(k), l * .92);
    }
    if (j.venceu) return;
    for (var i = j.corpo.length - 1; i >= 0; i--) {
      final o = Offset.lerp(centro(i < de.length ? de[i] : j.corpo[i]), centro(j.corpo[i]), t)!;
      final r = l * (i == 0 ? .54 : max(.36, .47 - i * .008));
      c.drawCircle(o + Offset(0, l * .08), r, Paint()..color = const Color(0x553F7D3A));
      c.drawCircle(o, r, Paint()..color = i == 0 ? const Color(0xFFFF8F5A) : (i.isOdd ? const Color(0xFF8BD05A) : const Color(0xFFFFD04F)));
      if (i > 0) c.drawCircle(o - Offset(r * .25, r * .3), r * .22, Paint()..color = Colors.white.withValues(alpha: .55));
    }
    // carinha e antenas
    final o = Offset.lerp(centro(de.first), centro(j.corpo.first), t)!, tinta = Paint()..color = Cores.ink;
    c.save();
    c.translate(o.dx, o.dy);
    c.scale(l / 36);
    final fio = Paint()
      ..color = Cores.ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.8;
    for (final x in const [-1.0, 1.0]) {
      c.drawPath(Path()..moveTo(x * 6, -17)..quadraticBezierTo(x * 9, -26, x * 15, -28), fio);
      c.drawCircle(Offset(x * 15, -28), 3.4, tinta);
      c.drawCircle(Offset(x * 7, -4), 5, Paint()..color = Colors.white);
      c.drawCircle(Offset(x * 7 + passos[j.direcao].$1 * 1.8, -4 + passos[j.direcao].$2 * 1.8), 2.8, tinta);
    }
    c.drawPath(Path()..moveTo(-5, 6)..quadraticBezierTo(0, 12, 5, 6), fio);
    c.restore();
  }

  @override
  bool shouldRepaint(_CampoPainter o) => true;
}
