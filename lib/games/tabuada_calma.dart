import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../conforto.dart';
import '../familia/diario.dart';
import '../i18n.dart';
import '../recompensas/recompensas.dart';
import 'horta.dart';

const frutas = ['🍉', '🍎', '🍊', '🍋', '🍓', '🍑', '🍍', '🥝', '🍇', '🍒', '🍐', '🥭'];

/// Quatro respostas parecidas, uma delas certa.
List<int> opcoesDaConta(int a, int b) {
  final resp = a * b, op = <int>{resp};
  for (var k = 0; op.length < 4 && k < 100; k++) {
    final um = pick(const [-1, 1]);
    final c = pick([resp + rand(-3, 3), a * (b + um), (a + um) * b, resp + 10 * um]);
    if (c > 0) op.add(c);
  }
  return shuffled(op);
}

/// As contas de uma partida: a tabuada inteira ou, na misturada, metade do que
/// ela ainda precisa treinar e metade sorteada.
List<(int, int)> contasDaPartida(int tab) {
  if (tab > 0) return shuffled([for (var b = 1; b <= 10; b++) (tab, b)]);
  final t = Diario.tabuada(Store.prefs);
  final treino = shuffled([for (final e in t.entries) if (e.value == Dominio.treinar || e.value == Dominio.quase) e.key]).take(5);
  return shuffled({...treino, ...shuffled(t.keys)}.take(10));
}

int estrelasTabuada(int dePrimeira) => dePrimeira >= 9 ? 3 : (dePrimeira >= 6 ? 2 : 1);

/// Tabuada sem relógio e sem vidas: o erro vira explicação e a conta volta.
class TabuadaCalma extends StatefulWidget {
  final int tab;
  final VoidCallback onSair;
  const TabuadaCalma({super.key, required this.tab, required this.onSair});
  @override
  State<TabuadaCalma> createState() => TabuadaCalmaState();
}

class TabuadaCalmaState extends State<TabuadaCalma> with SingleTickerProviderStateMixin {
  static const total = 10, _volta = 3;
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  final fila = <(int, int)>[];
  final _erradas = <(int, int)>{};
  List<(String, int)> opcoes = [];
  int feitas = 0;
  int? _tocada;
  bool explicando = false, _certa = false;
  Timer? _timer;

  int get a => fila.first.$1;
  int get b => fila.first.$2;

  @override
  void initState() {
    super.initState();
    if (!Conforto.calmo) _anim.repeat();
    _comecar();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  void _comecar() {
    fila
      ..clear()
      ..addAll(contasDaPartida(widget.tab));
    _erradas.clear();
    feitas = 0;
    _preparar();
  }

  void _preparar() {
    final f = shuffled(frutas);
    opcoes = [for (final (i, v) in opcoesDaConta(a, b).indexed) (f[i], v)];
    _tocada = null;
    explicando = _certa = false;
  }

  void tocar(int i) {
    if (_tocada != null) return;
    final certa = opcoes[i].$2 == a * b;
    Diario.conta(a, b, certa);
    setState(() {
      _tocada = i;
      _certa = certa;
    });
    if (!certa) {
      Sfx.bad();
      _erradas.add((a, b));
      _timer = Timer(const Duration(milliseconds: 700), () => setState(() => explicando = true));
      return;
    }
    Sfx.ok();
    Recompensas.registrar('tabuada_conta');
    feitas++;
    if (feitas == total) {
      final est = estrelasTabuada(total - _erradas.length);
      Store.addEstrelas(est); // guarda já, mesmo que ela volte antes da janela
      _timer = Timer(const Duration(milliseconds: 1000), () => _fim(est));
    } else {
      _timer = Timer(const Duration(milliseconds: 1000), () {
        fila.removeAt(0);
        setState(_preparar);
      });
    }
  }

  /// A conta errada volta depois de algumas outras.
  void entendi() {
    if (!explicando) return;
    final c = fila.removeAt(0);
    fila.insert(min(_volta, fila.length), c);
    setState(_preparar);
  }

  Future<void> _fim(int est) async {
    final deNovo = await mostrarResultado(context,
        titulo: tr(est == 3 ? 'tabuada_ninja' : 'muito_bem'),
        msg: tr('pizza_primeira', {'a': total - _erradas.length, 'b': total}),
        estrelas: est,
        ganhar: 0);
    if (!mounted) return;
    deNovo ? setState(_comecar) : widget.onSair();
  }

  @override
  Widget build(BuildContext context) => TelaJogo(
        titulo: '🍉 ${tr('tabuada')}',
        fala: explicando ? '${tr('tab_fileiras', {'a': a, 'b': b})}. $a × $b = ${a * b}' : '$a × $b',
        child: Column(children: [
          Hud(children: [
            Text('🐢 ${tr('tab_calma')}', style: fonte(17, w: FontWeight.w500)),
            Text(tr('acertos_n', {'a': feitas, 'b': total}), style: fonte(17, w: FontWeight.w500)),
          ]),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [BoxShadow(color: Color(0xFFFFD0A8), offset: Offset(0, 5))],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _certa
                    ? '$a × $b = ${a * b} ${Horta.planta(Diario.tabuada(Store.prefs)[(a, b)]!)}'
                    : (explicando ? '$a × $b = ${a * b}' : '$a × $b = ?'),
                key: const Key('conta_calma'),
                style: fonte(40, w: FontWeight.w700, color: const Color(0xFFC94A08)),
              ),
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF7E6), Color(0xFFFFE3D1)]),
              ),
              child: explicando ? _explicacao() : _frutas(),
            ),
          ),
        ]),
      );

  Widget _frutas() => Column(children: [
        for (var l = 0; l < opcoes.length; l += 2)
          Expanded(
            child: Row(children: [
              for (var i = l; i < min(l + 2, opcoes.length); i++)
                Expanded(
                  child: GestureDetector(
                    key: Key('fruta_$i'),
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => tocar(i),
                    child: AnimatedBuilder(
                      animation: _anim,
                      builder: (_, c) => Transform.translate(offset: Offset(0, sin(_anim.value * 2 * pi + i * 1.7) * 8), child: c),
                      child: Center(
                        child: FrutaNumero(opcoes[i].$1, opcoes[i].$2, cortada: _tocada == i && _certa, erro: _tocada == i && !_certa ? 1 : 0),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
      ]);

  /// A conta desenhada: uma fileira de frutas por vez, somando até a resposta.
  Widget _explicacao() => Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Text(tr('tab_fileiras', {'a': a, 'b': b}), textAlign: TextAlign.center, style: fonte(19)),
          const SizedBox(height: 8),
          Expanded(
            child: FittedBox(
              child: Column(children: [
                for (var l = 1; l <= a; l++)
                  Row(children: [
                    for (var k = 0; k < b; k++)
                      SizedBox(width: 32, height: 32, child: Center(child: Text(opcoes[_tocada!].$1, style: const TextStyle(fontSize: 24, height: 1.1)))),
                    const SizedBox(width: 8),
                    SizedBox(width: 48, child: Text('${b * l}', style: fonte(l == a ? 26 : 20, w: l == a ? FontWeight.w700 : FontWeight.w500, color: l == a ? const Color(0xFFC94A08) : Cores.ink2))),
                  ]),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          BotaoFofo(
            key: const Key('entendi'),
            cor: Cores.pink,
            sombra: Cores.pinkDark,
            onTap: entendi,
            child: Center(child: Text(tr('entendi'), style: fonte(20, color: Colors.white))),
          ),
        ]),
      );
}

/// Uma fruta com um número; treme quando está errada e some quando é cortada.
class FrutaNumero extends StatelessWidget {
  final String fruta;
  final int numero, erro;
  final bool cortada;
  const FrutaNumero(this.fruta, this.numero, {super.key, this.cortada = false, this.erro = 0});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        key: ValueKey(erro),
        tween: Tween(begin: erro > 0 ? 1 : 0, end: 0),
        duration: const Duration(milliseconds: 400),
        builder: (_, s, child) => Transform.translate(offset: Offset(sin(s * pi * 4) * 10, 0), child: child),
        child: SizedBox(
          width: 84,
          height: 90,
          child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
            AnimatedScale(
              scale: cortada ? 1.5 : 1,
              duration: const Duration(milliseconds: 300),
              child: AnimatedOpacity(
                opacity: cortada ? 0 : 1,
                duration: const Duration(milliseconds: 300),
                child: AnimatedRotation(
                  turns: cortada ? .12 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: Text(fruta, style: const TextStyle(fontSize: 60)),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
                decoration: BoxDecoration(
                  color: cortada ? Cores.green : (erro > 0 ? Cores.red : Colors.white),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .12), offset: const Offset(0, 3))],
                ),
                child: Text('$numero',
                    style: fonte(22, w: FontWeight.w700, color: (cortada || erro > 0) ? Colors.white : Cores.ink)),
              ),
            ),
          ]),
        ),
      );
}
