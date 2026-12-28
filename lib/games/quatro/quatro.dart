import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../i18n.dart';
import '../dupla.dart';
import '../velha/regras.dart' show Marca, NivelVelha;
import 'regras.dart';

/// Quatro em Linha: as fichas caem na coluna e vence quem juntar quatro.
class QuatroEmLinha extends StatefulWidget {
  const QuatroEmLinha({super.key});
  @override
  State<QuatroEmLinha> createState() => _QuatroEmLinhaState();
}

class _QuatroEmLinhaState extends State<QuatroEmLinha> with SingleTickerProviderStateMixin, Dupla {
  var t = TabuleiroQuatro();
  int? _ultima; // casa da ficha que está caindo
  late final AnimationController _queda = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));

  @override
  void dispose() {
    _queda.dispose();
    super.dispose();
  }

  @override
  String get titulo => '🔴 ${tr('quatro')}';
  @override
  String get comoJogar => 'como_quatro';
  @override
  String get evento => 'quatro_partida';
  @override
  String get textoEmpate => tr('quatro_empate');
  @override
  Duration get pausaComputador => const Duration(milliseconds: 950); // a ficha termina de cair
  @override
  bool get acabou => t.acabou;
  @override
  Marca? get vencedor => t.vencedor;
  @override
  void limpar() {
    t = TabuleiroQuatro();
    _ultima = null;
  }

  @override
  void jogadaDoComputador(NivelVelha nivel) => _soltar(t.jogadaComputador(Marca.o, nivel, rng));
  @override
  Color cor(Marca m) => m == Marca.x ? Cores.pink : Cores.gold;
  @override
  Color corTexto(Marca m) => m == Marca.x ? Cores.pinkDark : const Color(0xFF9A6A00);
  @override
  Widget simbolo(Marca m) => CustomPaint(painter: _FichaPainter(m));

  void _tocar(int c) {
    if (podeJogar) _soltar(c);
  }

  void _soltar(int c) {
    final i = t.queda(c);
    if (t.acabou || i == null) return;
    vez == Marca.x ? Sfx.tap() : Sfx.pop();
    t.casas[i] = vez;
    _ultima = i;
    _queda.forward(from: 0);
    jogou(c);
  }

  @override
  Widget partida() => AspectRatio(
        aspectRatio: colunas / linhas,
        child: Stack(children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _queda,
              builder: (_, _) => CustomPaint(
                painter: _TabuleiroPainter(
                  [...t.casas],
                  _ultima,
                  Curves.bounceOut.transform(_queda.value),
                  _queda.isCompleted ? t.casasVencedoras : const {},
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(children: [
              for (var c = 0; c < colunas; c++)
                Expanded(
                  child: Semantics(
                    button: true,
                    label: '${tr('coluna')} ${c + 1}',
                    child: GestureDetector(
                      key: Key('coluna_$c'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _tocar(c),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
            ]),
          ),
        ]),
      );
}

/// Ficha com um desenho dentro, para não depender só da cor.
void _pintarFicha(Canvas c, Offset o, double r, Marca m) {
  final (clara, escura) = m == Marca.x ? (Cores.pink, Cores.pinkDark) : (Cores.gold, Cores.goldDark);
  c.drawCircle(o, r, Paint()..color = escura);
  c.drawCircle(o.translate(0, -r * .06), r * .86, Paint()..color = clara);
  final icone = m == Marca.x ? Icons.favorite_rounded : Icons.star_rounded;
  final p = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: String.fromCharCode(icone.codePoint),
      style: TextStyle(fontFamily: icone.fontFamily, fontSize: r * 1.05, color: escura.withValues(alpha: .75)),
    ),
  )..layout();
  p.paint(c, o - Offset(p.width / 2, p.height / 2));
  p.dispose();
}

class _FichaPainter extends CustomPainter {
  final Marca m;
  _FichaPainter(this.m);
  @override
  void paint(Canvas c, Size s) => _pintarFicha(c, s.center(Offset.zero), s.width / 2, m);
  @override
  bool shouldRepaint(_FichaPainter o) => o.m != m;
}

class _TabuleiroPainter extends CustomPainter {
  final List<Marca?> casas;
  final int? ultima;
  final double p; // quanto a última ficha já caiu, de 0 a 1
  final Set<int> venceram;
  _TabuleiroPainter(this.casas, this.ultima, this.p, this.venceram);

  @override
  void paint(Canvas c, Size s) {
    final lado = min(s.width / colunas, s.height / linhas), r = lado * .4;
    Offset centro(int i) => Offset((i % colunas + .5) * lado, (linhas - i ~/ colunas - .5) * lado);
    final placa = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(lado * .4));

    // As fichas ficam atrás da placa e aparecem pelos furos.
    c.save();
    c.clipRRect(placa);
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFE6E0FF));
    for (var i = 0; i < casas.length; i++) {
      final m = casas[i];
      if (m == null) continue;
      final fim = centro(i);
      _pintarFicha(c, i == ultima ? Offset(fim.dx, -r + (fim.dy + r) * p) : fim, r * 1.04, m);
    }
    c.restore();

    // Par-ímpar em vez de Path.combine, que no navegador ignora os furos.
    Path menosFuros(RRect a) {
      final p = Path()
        ..fillType = PathFillType.evenOdd
        ..addRRect(a);
      for (var i = 0; i < casas.length; i++) {
        p.addOval(Rect.fromCircle(center: centro(i), radius: r));
      }
      return p;
    }

    c.drawPath(menosFuros(placa), Paint()..color = Cores.purpleDark);
    c.drawPath(menosFuros(placa.deflate(lado * .06)), Paint()..color = Cores.purple);

    final aro = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = lado * .09;
    for (final i in venceram) {
      c.drawCircle(centro(i), r, aro);
    }
  }

  @override
  bool shouldRepaint(_TabuleiroPainter o) => true;
}
