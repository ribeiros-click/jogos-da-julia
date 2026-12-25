import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../recompensas/recompensas.dart';
import '../../i18n.dart';
import '../../nomes.dart';
import 'regras.dart';

/// Jogo da velha para duas pessoas no mesmo celular ou contra o computador.
class JogoDaVelha extends StatefulWidget {
  const JogoDaVelha({super.key});
  @override
  State<JogoDaVelha> createState() => _JogoDaVelhaState();
}

enum _Modo {
  dupla(null),
  facil(NivelVelha.facil),
  medio(NivelVelha.medio),
  dificil(NivelVelha.dificil);

  final NivelVelha? nivel;
  const _Modo(this.nivel);
}

class _JogoDaVelhaState extends State<JogoDaVelha> {
  _Modo? modo;
  var t = TabuleiroVelha();
  // Papai (0) é o O e a Julia (1) é o X; contra o computador, ele é o O.
  Marca vez = Marca.x, comeca = Marca.x;
  final vitorias = {Marca.x: 0, Marca.o: 0};
  Timer? _timer;

  bool get contraComputador => modo?.nivel != null;
  bool get vezDoComputador => contraComputador && vez == Marca.o;

  static int _jogador(Marca m) => m == Marca.x ? 1 : 0;
  static Color _cor(Marca m) => Jogadores.cores[_jogador(m)];

  String _nome(Marca m) => contraComputador ? tr(m == Marca.x ? 'voce' : 'computador') : Jogadores.nome(_jogador(m));
  String _icone(Marca m) => contraComputador && m == Marca.o ? '🤖' : Jogadores.icones[_jogador(m)];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _escolher(_Modo m) {
    vitorias.updateAll((_, _) => 0);
    comeca = Marca.x;
    modo = m;
    _novaPartida();
  }

  void _novaPartida() {
    _timer?.cancel();
    setState(() {
      t = TabuleiroVelha();
      vez = comeca;
      comeca = comeca.outra; // na próxima, quem começa é o outro
    });
    _computador();
  }

  void _menu() {
    _timer?.cancel();
    setState(() => modo = null);
  }

  void _computador() {
    if (!vezDoComputador || t.acabou) return;
    _timer = Timer(const Duration(milliseconds: 700), () => _marcar(t.jogadaComputador(Marca.o, modo!.nivel!, rng)));
  }

  void _tocar(int i) {
    if (!vezDoComputador) _marcar(i);
  }

  void _marcar(int i) {
    if (t.acabou || t.casas[i] != null) return;
    vez == Marca.x ? Sfx.tap() : Sfx.pop();
    setState(() {
      t.casas[i] = vez;
      final v = t.vencedor;
      if (v != null) vitorias[v] = vitorias[v]! + 1;
      if (!t.acabou) vez = vez.outra;
    });
    if (t.acabou) {
      Recompensas.registrar('velha_partida');
      _timer = Timer(const Duration(milliseconds: 1000), _fim);
    } else {
      _computador();
    }
  }

  Future<void> _fim() async {
    final v = t.vencedor;
    final perdeu = contraComputador && v == Marca.o;
    final estrelas = v == null
        ? 1
        : perdeu
            ? 0
            : contraComputador
                ? modo!.nivel!.index + 1
                : 3;
    final deNovo = await mostrarResultado(
      context,
      titulo: v == null
          ? tr('velha_empate')
          : perdeu
              ? tr('velha_perdeu')
              : contraComputador
                  ? tr('velha_ganhou')
                  : tr('velha_venceu', {'n': _nome(v)}),
      msg: '${_nome(Marca.x)} ${vitorias[Marca.x]} × ${vitorias[Marca.o]} ${_nome(Marca.o)}',
      estrelas: estrelas,
      ganhar: contraComputador ? estrelas : 1,
      vitoria: !perdeu,
    );
    if (!mounted) return;
    deNovo ? _novaPartida() : _menu();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: modo == null,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) _menu();
        },
        child: TelaJogo(
          titulo: '⭕ ${tr('velha')}',
          child: modo == null
              ? Escolha<_Modo>(
                  titulo: tr('velha_contra'),
                  opcoes: [
                    Opcao(tr('velha_dupla'), '🧔👧', _Modo.dupla, sub: '${Jogadores.nome(0)} × ${Jogadores.nome(1)}', larga: true),
                    Opcao(tr('computador'), '🤖🌱', _Modo.facil, sub: tr('facil')),
                    Opcao(tr('computador'), '🤖🌼', _Modo.medio, sub: tr('medio')),
                    Opcao(tr('computador'), '🤖🔥', _Modo.dificil, sub: tr('dificil'), larga: true),
                  ],
                  onEscolha: _escolher,
                )
              : _partida(),
        ),
      );

  Widget _partida() {
    final linha = t.linhaVencedora;
    return Column(children: [
      Row(children: [
        Expanded(child: _selo(Marca.x)),
        const SizedBox(width: 12),
        Expanded(child: _selo(Marca.o)),
      ]),
      const SizedBox(height: 14),
      SizedBox(
        height: 32,
        child: FittedBox(child: Text(t.acabou ? '' : tr('vez_de', {'n': _nome(vez)}), style: fonte(22, color: _cor(vez)))),
      ),
      Expanded(
        child: Center(
          child: AspectRatio(
            aspectRatio: 1,
            child: Column(children: [
              for (var r = 0; r < 3; r++)
                Expanded(
                  child: Row(children: [
                    for (var c = 0; c < 3; c++) Expanded(child: _casa(r * 3 + c, linha?.contains(r * 3 + c) ?? false)),
                  ]),
                ),
            ]),
          ),
        ),
      ),
    ]);
  }

  Widget _selo(Marca m) {
    final ativo = !t.acabou && vez == m;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: ativo ? 1 : .6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ativo ? _cor(m) : Colors.transparent, width: 3),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(children: [
          Text('${_icone(m)} ${_nome(m)}', style: fonte(17)),
          Row(children: [
            CustomPaint(size: const Size.square(22), painter: _MarcaPainter(m, 1)),
            const SizedBox(width: 10),
            Text('${vitorias[m]}', style: fonte(26, w: FontWeight.w700, color: _cor(m))),
          ]),
        ]),
      ),
    );
  }

  Widget _casa(int i, bool venceu) {
    final m = t.casas[i];
    return GestureDetector(
      key: Key('casa_$i'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _tocar(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: venceu ? const Color(0xFFFFF3C4) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: venceu ? Cores.gold : Cores.lilac, offset: const Offset(0, 5))],
        ),
        child: m == null
            ? null
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 300),
                builder: (_, p, _) => CustomPaint(size: Size.infinite, painter: _MarcaPainter(m, p)),
              ),
      ),
    );
  }
}

/// Desenha o X ou o O como se fosse a lápis, de 0 a 1.
class _MarcaPainter extends CustomPainter {
  final Marca m;
  final double p;
  _MarcaPainter(this.m, this.p);

  @override
  void paint(Canvas c, Size s) {
    final tinta = Paint()
      ..color = _JogoDaVelhaState._cor(m)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s.width * .13;
    final area = (Offset.zero & s).deflate(s.width * .24);
    if (m == Marca.o) {
      c.drawArc(area, -pi / 2, 2 * pi * p, false, tinta);
      return;
    }
    c.drawLine(area.topLeft, Offset.lerp(area.topLeft, area.bottomRight, min(1, p * 2))!, tinta);
    if (p > .5) c.drawLine(area.topRight, Offset.lerp(area.topRight, area.bottomLeft, p * 2 - 1)!, tinta);
  }

  @override
  bool shouldRepaint(_MarcaPainter o) => o.p != p || o.m != m;
}
