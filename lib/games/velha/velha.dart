import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../i18n.dart';
import '../../nomes.dart';
import '../dupla.dart';
import 'regras.dart';

/// Jogo da velha para duas pessoas no mesmo celular ou contra o computador.
class JogoDaVelha extends StatefulWidget {
  const JogoDaVelha({super.key});
  @override
  State<JogoDaVelha> createState() => _JogoDaVelhaState();
}

class _JogoDaVelhaState extends State<JogoDaVelha> with Dupla {
  var t = TabuleiroVelha();

  @override
  String get titulo => '⭕ ${tr('velha')}';
  @override
  String get comoJogar => 'como_velha';
  @override
  String get evento => 'velha_partida';
  @override
  String get textoEmpate => tr('velha_empate');
  @override
  bool get acabou => t.acabou;
  @override
  Marca? get vencedor => t.vencedor;
  @override
  void limpar() => t = TabuleiroVelha();
  @override
  void jogadaDoComputador(NivelVelha nivel) => _marcar(t.jogadaComputador(Marca.o, nivel, rng));
  @override
  Widget simbolo(Marca m) => CustomPaint(painter: _MarcaPainter(m, 1));

  @override
  String get jogoDistante => 'velha';
  @override
  void receber(int lance) {
    if (lance >= 0 && lance < t.casas.length) _marcar(lance);
  }

  void _tocar(int i) {
    if (podeJogar) _marcar(i);
  }

  void _marcar(int i) {
    if (t.acabou || t.casas[i] != null) return;
    vez == Marca.x ? Sfx.tap() : Sfx.pop();
    t.casas[i] = vez;
    jogou(i);
  }

  @override
  Widget partida() {
    final linha = t.linhaVencedora;
    return AspectRatio(
      aspectRatio: 1,
      child: Column(children: [
        for (var r = 0; r < 3; r++)
          Expanded(
            child: Row(children: [
              for (var c = 0; c < 3; c++) Expanded(child: _casa(r * 3 + c, linha?.contains(r * 3 + c) ?? false)),
            ]),
          ),
      ]),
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
      ..color = Jogadores.cores[Dupla.jogador(m)]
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
