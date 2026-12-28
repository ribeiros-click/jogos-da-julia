import 'dart:math';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../recompensas/recompensas.dart';
import '../../i18n.dart';
import 'fases.dart';
import 'jogo_flame.dart';
import 'tabuleiro.dart';

int estrelasDaFase(int n) => Store.prefs.getInt('jardim_$n') ?? 0;
bool faseLiberada(int n) => n == 1 || estrelasDaFase(n - 1) > 0;

class JardimEncantado extends StatefulWidget {
  const JardimEncantado({super.key});
  @override
  State<JardimEncantado> createState() => _JardimEncantadoState();
}

class _JardimEncantadoState extends State<JardimEncantado> {
  Fase? fase;
  JardimGame? jogo;
  int rodada = 0;

  void comecar(Fase f) {
    setState(() {
      fase = f;
      rodada++;
      late final JardimGame g;
      g = jogo = JardimGame(
        fase: f,
        onMudou: () {
          if (mounted) setState(() {});
        },
        onFim: (venceu, estrelas) => _fim(g, venceu, estrelas),
      );
    });
  }

  void sair() => setState(() {
        fase = null;
        jogo = null;
      });

  /// A fase vem do próprio jogo [g]: as últimas peças podem terminar de cair
  /// depois que ela voltou ao mapa ou abriu outra fase.
  Future<void> _fim(JardimGame g, bool venceu, int estrelas) async {
    final f = g.fase;
    if (venceu) {
      final antes = estrelasDaFase(f.numero);
      if (estrelas > antes) Store.prefs.setInt('jardim_${f.numero}', estrelas);
      Store.addEstrelas(max(0, estrelas - antes));
      Recompensas.registrar('jardim_fase');
    }
    if (!mounted) return;
    if (jogo != g) return setState(() {}); // o mapa mostra a fase vencida
    if (venceu) {
      final temProxima = f.numero < fases.length;
      final sobrou = g.jogadas;
      final continuar = await mostrarResultado(
        context,
        titulo: tr('fase_completa', {'n': f.numero}),
        msg: sobrou == 1 ? tr('sobrou_1') : tr('sobraram_n', {'n': sobrou}),
        estrelas: estrelas,
        ganhar: 0,
        textoDeNovo: temProxima ? tr('proxima_fase') : tr('jogar_de_novo'),
      );
      if (!mounted) return;
      if (continuar) {
        comecar(temProxima ? fases[f.numero] : f);
      } else {
        sair();
      }
    } else {
      final deNovo = await mostrarResultado(
        context,
        titulo: tr('quase_broto'),
        msg: tr('jogadas_acabaram'),
        vitoria: false,
        textoDeNovo: tr('tentar_de_novo'),
      );
      if (!mounted) return;
      deNovo ? comecar(f) : sair();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: fase == null,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) sair();
        },
        child: TelaJogo(
          titulo: fase == null ? '🌻 ${tr('jardim')}' : tr('fase_n', {'n': fase!.numero}),
          fala: tr('como_jardim'),
          onVoltar: fase == null ? null : sair,
          child: fase == null ? _MapaFases(onEscolha: comecar) : _partida(),
        ),
      );

  Widget _partida() {
    final g = jogo!;
    return Column(children: [
      Row(children: [
        _Bolha(
          cor: g.jogadas <= 5 ? Cores.red : Cores.purple,
          child: Column(children: [
            Text('${g.jogadas}', style: fonte(26, w: FontWeight.w700, color: Colors.white)),
            Text(tr('jogadas'), style: fonte(12, w: FontWeight.w500, color: Colors.white)),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .85), borderRadius: BorderRadius.circular(18)),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                for (final e in g.faltam.entries) _Meta(pecasEmoji[e.key], e.value),
                if (g.fase.temGelo) _Meta('🧊', g.tab.geloRestante),
              ],
            ),
          ),
        ),
      ]),
      const SizedBox(height: 6),
      Text(tr('pontos_n', {'n': g.pontos}), style: fonte(15, w: FontWeight.w500, color: Cores.ink2)),
      const SizedBox(height: 6),
      Expanded(child: GameWidget(key: ValueKey(rodada), game: g)),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(tr('arraste_peca'), style: fonte(13, w: FontWeight.w400, color: Cores.ink2)),
      ),
    ]);
  }
}

class _Bolha extends StatelessWidget {
  final Color cor;
  final Widget child;
  const _Bolha({required this.cor, required this.child});
  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 76,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: cor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: cor.withValues(alpha: .5), offset: const Offset(0, 4))],
        ),
        child: child,
      );
}

class _Meta extends StatelessWidget {
  final String icone;
  final int falta;
  const _Meta(this.icone, this.falta);
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Text(icone, style: const TextStyle(fontSize: 26)),
        const SizedBox(width: 4),
        falta <= 0
            ? const Icon(Icons.check_circle_rounded, color: Cores.green, size: 24)
            : Text('$falta', style: fonte(20, w: FontWeight.w700)),
      ]);
}

/// Mapa com as 20 fases em caminho de zigue-zague.
class _MapaFases extends StatelessWidget {
  final ValueChanged<Fase> onEscolha;
  const _MapaFases({required this.onEscolha});

  @override
  Widget build(BuildContext context) {
    final total = [for (final f in fases) estrelasDaFase(f.numero)].fold(0, (a, b) => a + b);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Center(
          child: Text(tr('estrelas_jardim', {'a': total, 'b': fases.length * 3}),
              style: fonte(16, w: FontWeight.w500, color: Cores.ink2)),
        ),
        const SizedBox(height: 8),
        for (final m in mundos) ...[
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFB8F2D8), Color(0xFFFFD6EC)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(child: Text('${m.icone} ${tr(m.nome)}', style: fonte(21))),
          ),
          for (var n = m.primeira; n <= m.ultima; n++) _no(context, fases[n - 1], n - m.primeira),
        ],
      ],
    );
  }

  Widget _no(BuildContext context, Fase f, int k) {
    final liberada = faseLiberada(f.numero);
    final est = estrelasDaFase(f.numero);
    final x = sin(k * 1.15) * .62;
    final enfeite = ['🌱', '🌷', '🍄', '🌿', '🌻', '🐞', '🦋'][f.numero % 7];
    return SizedBox(
      height: 104,
      child: Stack(children: [
        Align(
          alignment: Alignment(x > 0 ? -.85 : .85, .2),
          child: Opacity(opacity: .7, child: Text(enfeite, style: const TextStyle(fontSize: 28))),
        ),
        Align(
          alignment: Alignment(x, 0),
          child: Entrada(
            atraso: k * 50,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              BotaoFofo(
                raio: 99,
                padding: EdgeInsets.zero,
                cor: liberada ? Colors.white : const Color(0xFFEDE5F2),
                sombra: liberada ? (est > 0 ? Cores.green : Cores.pinkDark) : Cores.lilac,
                gradiente: liberada && est == 0
                    ? const LinearGradient(colors: [Color(0xFFFFA8CF), Color(0xFFFF7EB6)])
                    : null,
                onTap: () => liberada ? onEscolha(f) : avisar(context, tr('termine_fase', {'n': f.numero - 1})),
                child: SizedBox(
                  width: 66,
                  height: 66,
                  child: Center(
                    child: liberada
                        ? Text('${f.numero}', style: fonte(28, w: FontWeight.w700, color: est > 0 ? Cores.ink : Colors.white))
                        : const Text('🔒', style: TextStyle(fontSize: 26)),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Row(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 1; i <= 3; i++)
                  Icon(Icons.star_rounded, size: 20, color: i <= est ? Cores.gold : const Color(0x33B993D6)),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

