import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../conforto.dart';
import '../../estatisticas.dart';
import '../../i18n.dart';
import '../../recompensas/telas.dart';
import 'desenho.dart';
import 'gestos.dart';
import 'palco.dart';
import 'regras.dart';

const duracaoTruque = 1.9;

/// Desenha os extras de um truque: bola na cabeça, estrelas, coração.
void extrasDoTruque(Canvas c, Size s, int i, double p) {
  final (pe, e) = lugarDoFilhote(s);
  if (i == 9) emoji(c, '⚽', pe + Offset(.25 * (p * 6 % 1 - .5), -3.25) * e, e * .6);
  if (i == 10) {
    for (var k = 0; k < 7; k++) {
      emoji(c, '✨', pe + Offset(0, -1.5) * e + Offset.fromDirection(k * .9 + p * 4, e * (.5 + p * 1.1)), e * .45, opaco: 1 - p * .7);
    }
  }
  if (i == 11 && p > .4) emoji(c, '💗', pe + Offset(.5 + (p - .4) * 1.2, -2 - (p - .4) * 1.6) * e, e * (.3 + p * .6), opaco: (1.3 - p).clamp(0, 1));
}

/// Ensinar um truque: o dedo repete o desenho, três vezes.
class Treino extends StatefulWidget {
  final Bichinhos b;
  final int truque;
  final VoidCallback onVoltar;
  const Treino(this.b, this.truque, this.onVoltar, {super.key});
  @override
  State<Treino> createState() => _TreinoState();
}

class _TreinoState extends PalcoState<Treino> {
  final List<Offset> _traco = [];
  double _mostrou = -9, _errou = -9;
  bool _aprendeu = false;
  Filhote get _f => widget.b.filhote!;

  void _soltou() {
    final certo = acertou(_traco, widget.truque);
    _traco.clear();
    if (!certo) {
      Sfx.pop();
      _errou = tempo;
      return;
    }
    _mostrou = tempo;
    Conforto.acerto();
    if (!widget.b.ensinar(widget.truque)) {
      Sfx.ok();
      return;
    }
    Sfx.win();
    brilhar('⭐');
    Estatisticas.faseConcluida();
    _aprendeu = true;
    Future<void>.delayed(const Duration(milliseconds: 1600), () => mounted ? mostrarNovidades(context) : null);
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.truque, p = (tempo - _mostrou) / duracaoTruque, fazendo = p >= 0 && p < 1;
    final pose = fazendo ? poseTruque(i, p) : (tempo - _errou < 1 ? const Pose(cabeca: .28, esquerdo: .5) : parado);
    final palcoDele = palco(widget.b, pose, frente: fazendo ? (c, s) => extrasDoTruque(c, s, i, p) : null);
    final quadro = Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
      child: GestureDetector(
        key: const Key('bic_quadro'),
        behavior: HitTestBehavior.opaque,
        onPanStart: (d) => _traco
          ..clear()
          ..add(d.localPosition),
        onPanUpdate: (d) => _traco.add(d.localPosition),
        onPanEnd: (_) => _soltou(),
        onPanCancel: _traco.clear,
        child: CustomPaint(size: Size.infinite, painter: _Quadro(desenhosTruque[i], [..._traco], tempo, fazendo)),
      ),
    );
    return Column(children: [
      Recado(_aprendeu
          ? tr('bic_aprendeu', {'b': _f.nome, 't': nomeTruque(i)})
          : tempo - _errou < 2.2
              ? tr('bic_quase')
              : tr('bic_treino', {'t': nomeTruque(i)})),
      Expanded(
        child: LayoutBuilder(
          builder: (_, b) => b.maxWidth > b.maxHeight
              ? Row(spacing: 12, children: [Expanded(child: palcoDele), Expanded(child: quadro)])
              : Column(spacing: 10, children: [Expanded(child: palcoDele), Expanded(child: quadro)]),
        ),
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 60,
        child: _aprendeu
            ? BotaoFofo(
                key: const Key('bic_mais_truques'),
                cor: Cores.pink,
                sombra: Cores.pinkDark,
                padding: const EdgeInsets.symmetric(vertical: 10),
                onTap: widget.onVoltar,
                child: Center(child: Text(tr('bic_outro'), style: fonte(20, color: Colors.white))),
              )
            : Center(child: Text('🐾' * _f.truques[i] + '·' * (vezesParaAprender - _f.truques[i]), key: const Key('bic_patas'), style: fonte(28).copyWith(letterSpacing: 8))),
      ),
    ]);
  }
}

class _Quadro extends CustomPainter {
  final List<Offset> modelo, traco;
  final double tempo;
  final bool quieto;
  _Quadro(this.modelo, this.traco, this.tempo, this.quieto);

  @override
  void paint(Canvas c, Size s) {
    final lado = s.shortestSide * .62, o = Offset((s.width - lado) / 2, (s.height - lado) / 2);
    final pontos = [for (final p in modelo) o + p * lado];
    Path linha(List<Offset> l) {
      final r = Path()..moveTo(l.first.dx, l.first.dy);
      for (final p in l.skip(1)) {
        r.lineTo(p.dx, p.dy);
      }
      return r;
    }

    Paint l(Color cor, double w) => Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final guia = linha(pontos);
    c.drawPath(guia, l(const Color(0xFFEDE8FF), 26));
    c.drawPath(guia, l(const Color(0xFFB3A8FB), 4));
    c.drawCircle(pontos.first, 15, Paint()..color = const Color(0xFF6BCB77));
    if (traco.length > 1) {
      c.drawPath(linha(traco), l(Cores.pink, 12));
    } else if (!quieto) {
      // o dedinho mostra o caminho
      final m = guia.computeMetrics().first, t = min1(tempo % 2.6 / 2);
      final onde = m.getTangentForOffset(m.length * t)!.position;
      emoji(c, '👆', onde + const Offset(4, 22), 42);
    }
  }

  static double min1(double x) => x > 1 ? 1 : x;

  @override
  bool shouldRepaint(_Quadro o) => true;
}
