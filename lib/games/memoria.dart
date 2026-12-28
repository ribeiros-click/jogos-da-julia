import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../recompensas/recompensas.dart';
import '../i18n.dart';

/// 3 estrelas até o dobro de jogadas do número de pares: quem lembra bem consegue.
int estrelasMemoria(int jogadas, int pares) => jogadas <= pares * 2 ? 3 : jogadas <= pares * 3 ? 2 : 1;

class Memoria extends StatefulWidget {
  const Memoria({super.key});
  @override
  State<Memoria> createState() => _MemoriaState();
}

class _Carta {
  final String e;
  bool aberta = false, achada = false;
  _Carta(this.e);
}

class _MemoriaState extends State<Memoria> {
  static const bichos = ['🐶', '🐱', '🐰', '🦊', '🐼', '🐨', '🦁', '🐸', '🐵', '🦄', '🐧', '🐢', '🐙', '🦋', '🐞', '🐳'];
  int? pares;
  List<_Carta> cartas = [];
  _Carta? primeira;
  bool trava = false;
  int jogadas = 0, achados = 0, rodada = 0;
  final timers = <Timer>[];

  @override
  void dispose() {
    _pararTimers();
    super.dispose();
  }

  void _pararTimers() {
    for (final t in timers) {
      t.cancel();
    }
    timers.clear();
  }

  void _sair() {
    _pararTimers();
    setState(() => pares = null);
  }

  void comecar(int p) {
    _pararTimers();
    setState(() {
      pares = p;
      cartas = shuffled(shuffled(bichos).take(p).expand((e) => [_Carta(e), _Carta(e)]));
      primeira = null;
      trava = false;
      jogadas = 0;
      achados = 0;
      rodada++;
    });
  }

  void virar(_Carta c) {
    if (trava || c.aberta) return;
    Sfx.tap();
    setState(() => c.aberta = true);
    if (primeira == null) {
      primeira = c;
      return;
    }
    jogadas++;
    final a = primeira!;
    primeira = null;
    if (a.e == c.e) {
      achados++;
      Recompensas.registrar('memoria_par');
      timers.add(Timer(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        Sfx.ok();
        setState(() => a.achada = c.achada = true);
      }));
      if (achados == pares) {
        final n = estrelasMemoria(jogadas, pares!);
        // Guarda já: quem volta antes da janela não perde a vitória.
        Store.addEstrelas(n);
        Recompensas.registrar('memoria_fim');
        timers.add(Timer(const Duration(milliseconds: 900), () async {
          if (!mounted) return;
          final deNovo = await mostrarResultado(context,
              titulo: tr('memoria_fim'), msg: tr('memoria_fim_msg', {'n': jogadas}), estrelas: n, ganhar: 0);
          if (!mounted) return;
          deNovo ? comecar(pares!) : _sair();
        }));
      }
    } else {
      trava = true;
      timers.add(Timer(const Duration(milliseconds: 850), () {
        if (!mounted) return;
        setState(() {
          a.aberta = c.aberta = false;
          trava = false;
        });
      }));
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: pares == null,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) _sair();
        },
        child: TelaJogo(
          titulo: '🃏 ${tr('memoria')}',
          fala: tr('como_memoria'),
          child: pares == null
              ? Escolha<int>(
                  titulo: tr('escolha_nivel'),
                  opcoes: [
                    Opcao(tr('facil'), '🌱', 6, sub: tr('n_pares', {'n': 6})),
                    Opcao(tr('medio'), '🌼', 8, sub: tr('n_pares', {'n': 8})),
                    Opcao(tr('dificil'), '🌈', 10, sub: tr('n_pares', {'n': 10}), larga: true),
                  ],
                  onEscolha: comecar,
                )
              : _tabuleiro(),
        ),
      );

  Widget _tabuleiro() {
    final cols = pares == 6 ? 3 : 4;
    final linhas = (cartas.length / cols).ceil();
    return Column(children: [
      Hud(children: [
        Text(tr('jogadas_n', {'n': jogadas}), style: fonte(17, w: FontWeight.w500)),
        Text(tr('pares_n', {'a': achados, 'b': pares}), style: fonte(17, w: FontWeight.w500)),
      ]),
      Expanded(
        child: LayoutBuilder(builder: (_, box) {
          const gap = 10.0;
          final w = min((box.maxWidth - gap * (cols - 1)) / cols, ((box.maxHeight - gap * (linhas - 1)) / linhas) * .75);
          return Center(
            child: Wrap(
              spacing: gap,
              runSpacing: gap,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < cartas.length; i++)
                  Entrada(
                    key: ValueKey('$rodada-$i'),
                    atraso: i * 25,
                    child: SizedBox(
                      key: Key('carta_$i'),
                      width: w,
                      height: w / .75,
                      child: _CartaVirando(carta: cartas[i], onTap: () => virar(cartas[i])),
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    ]);
  }
}

class _CartaVirando extends StatelessWidget {
  final _Carta carta;
  final VoidCallback onTap;
  const _CartaVirando({required this.carta, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: carta.aberta ? pi : 0),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeInOut,
          builder: (_, a, _) {
            final frente = a < pi / 2;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .0015)
                ..rotateY(a),
              child: frente
                  ? _face(
                      gradiente: const LinearGradient(colors: [Color(0xFFB9A8FF), Cores.purple], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      sombra: Cores.purpleDark,
                      child: const Text('✨', style: TextStyle(fontSize: 28)),
                    )
                  : Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(pi),
                      child: AnimatedScale(
                        scale: carta.achada ? 1.06 : 1,
                        duration: const Duration(milliseconds: 250),
                        child: _face(
                          cor: carta.achada ? const Color(0xFFE8FFF4) : Colors.white,
                          sombra: carta.achada ? const Color(0xFF8FE0B8) : Cores.lilac,
                          child: LayoutBuilder(
                            builder: (_, b) => Text(carta.e, style: TextStyle(fontSize: b.maxWidth * .55)),
                          ),
                        ),
                      ),
                    ),
            );
          },
        ),
      );

  Widget _face({Color? cor, Gradient? gradiente, required Color sombra, required Widget child}) => Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: cor,
          gradient: gradiente,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: sombra, offset: const Offset(0, 5))],
        ),
        child: child,
      );
}
