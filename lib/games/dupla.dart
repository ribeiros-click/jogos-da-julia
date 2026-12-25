import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../i18n.dart';
import '../nomes.dart';
import '../recompensas/recompensas.dart';
import 'velha/regras.dart' show Marca, NivelVelha;

enum ModoDupla {
  dupla(null),
  facil(NivelVelha.facil),
  medio(NivelVelha.medio),
  dificil(NivelVelha.dificil);

  final NivelVelha? nivel;
  const ModoDupla(this.nivel);
}

/// O que os jogos de tabuleiro para dois têm em comum: escolher contra quem,
/// alternar a vez, chamar o computador, contar vitórias e mostrar o resultado.
/// O papai (jogador 0) é o O e a Julia (1) é o X; o computador é o O.
mixin Dupla<T extends StatefulWidget> on State<T> {
  ModoDupla? modo;
  Marca vez = Marca.x, comeca = Marca.x;
  final vitorias = {Marca.x: 0, Marca.o: 0};
  Timer? _timer;

  // ----- cada jogo diz -----
  String get titulo;
  String get evento; // contado nas missões e figurinhas
  String get textoEmpate;
  Duration get pausaComputador => const Duration(milliseconds: 700);
  bool get acabou;
  Marca? get vencedor;
  void limpar();
  void jogadaDoComputador(NivelVelha nivel);
  Widget simbolo(Marca m);
  Widget partida();
  Color cor(Marca m) => Jogadores.cores[jogador(m)];
  Color corTexto(Marca m) => cor(m);

  bool get contraComputador => modo?.nivel != null;
  bool get vezDoComputador => contraComputador && vez == Marca.o;

  static int jogador(Marca m) => m == Marca.x ? 1 : 0;
  String nome(Marca m) => contraComputador ? tr(m == Marca.x ? 'voce' : 'computador') : Jogadores.nome(jogador(m));
  String _icone(Marca m) => contraComputador && m == Marca.o ? '🤖' : Jogadores.icones[jogador(m)];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _escolher(ModoDupla m) {
    vitorias.updateAll((_, _) => 0);
    comeca = Marca.x;
    modo = m;
    _novaPartida();
  }

  void _novaPartida() {
    _timer?.cancel();
    setState(() {
      limpar();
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
    if (!vezDoComputador || acabou) return;
    _timer = Timer(pausaComputador, () => jogadaDoComputador(modo!.nivel!));
  }

  /// Chamado depois de cada jogada feita no tabuleiro.
  void jogou() {
    setState(() {
      final v = vencedor;
      if (v != null) vitorias[v] = vitorias[v]! + 1;
      if (!acabou) vez = vez.outra;
    });
    if (acabou) {
      Recompensas.registrar(evento);
      _timer = Timer(const Duration(milliseconds: 1000), _fim);
    } else {
      _computador();
    }
  }

  Future<void> _fim() async {
    final v = vencedor;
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
          ? textoEmpate
          : perdeu
              ? tr('velha_perdeu')
              : contraComputador
                  ? tr('velha_ganhou')
                  : tr('velha_venceu', {'n': nome(v)}),
      msg: '${nome(Marca.x)} ${vitorias[Marca.x]} × ${vitorias[Marca.o]} ${nome(Marca.o)}',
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
        child: TelaJogo(titulo: titulo, child: modo == null ? _escolha() : _telaPartida()),
      );

  Widget _escolha() => Escolha<ModoDupla>(
        titulo: tr('velha_contra'),
        opcoes: [
          Opcao(tr('velha_dupla'), '🧔👧', ModoDupla.dupla, sub: '${Jogadores.nome(0)} × ${Jogadores.nome(1)}', larga: true),
          Opcao(tr('computador'), '🤖🌱', ModoDupla.facil, sub: tr('facil')),
          Opcao(tr('computador'), '🤖🌼', ModoDupla.medio, sub: tr('medio')),
          Opcao(tr('computador'), '🤖🔥', ModoDupla.dificil, sub: tr('dificil'), larga: true),
        ],
        onEscolha: _escolher,
      );

  Widget _telaPartida() => Column(children: [
        Row(children: [
          Expanded(child: _selo(Marca.x)),
          const SizedBox(width: 12),
          Expanded(child: _selo(Marca.o)),
        ]),
        const SizedBox(height: 14),
        SizedBox(
          height: 32,
          child: FittedBox(child: Text(acabou ? '' : tr('vez_de', {'n': nome(vez)}), style: fonte(22, color: corTexto(vez)))),
        ),
        Expanded(child: Center(child: partida())),
      ]);

  Widget _selo(Marca m) {
    final ativo = !acabou && vez == m;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: ativo ? 1 : .6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ativo ? cor(m) : Colors.transparent, width: 3),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(children: [
          Text('${_icone(m)} ${nome(m)}', style: fonte(17)),
          Row(children: [
            SizedBox.square(dimension: 22, child: simbolo(m)),
            const SizedBox(width: 10),
            Text('${vitorias[m]}', style: fonte(26, w: FontWeight.w700, color: corTexto(m))),
          ]),
        ]),
      ),
    );
  }
}
