import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../i18n.dart';
import '../nomes.dart';
import '../recompensas/recompensas.dart';
import 'distancia.dart';
import 'velha/regras.dart' show Marca, NivelVelha;

enum ModoDupla {
  dupla(null),
  distante(null),
  facil(NivelVelha.facil),
  medio(NivelVelha.medio),
  dificil(NivelVelha.dificil);

  final NivelVelha? nivel;
  const ModoDupla(this.nivel);
}

/// O que os jogos de tabuleiro para dois têm em comum: escolher contra quem,
/// alternar a vez, chamar o computador, jogar à distância, contar vitórias e
/// mostrar o resultado.
/// O papai (jogador 0) é o O e a Julia (1) é o X; o computador é o O.
mixin Dupla<T extends StatefulWidget> on State<T> {
  ModoDupla? modo;
  Marca vez = Marca.x, comeca = Marca.x;
  final vitorias = {Marca.x: 0, Marca.o: 0};
  Timer? _timer;
  PartidaDistante? distante;
  final _querDeNovo = <int>{}; // quem já pediu outra partida à distância

  // ----- cada jogo diz -----
  String get titulo;
  String get comoJogar; // chave do texto lido em voz alta
  String get evento; // contado nas missões e figurinhas
  String get textoEmpate;
  Duration get pausaComputador => const Duration(milliseconds: 700);
  bool get acabou;
  Marca? get vencedor;
  void limpar();

  /// Nome do jogo no servidor; null se ele não tem partida à distância.
  String? get jogoDistante => null;

  /// Faz no tabuleiro a jogada que chegou do outro aparelho.
  void receber(int lance) {}
  void jogadaDoComputador(NivelVelha nivel);
  Widget simbolo(Marca m);
  Widget partida();
  Color cor(Marca m) => Jogadores.cores[jogador(m)];
  Color corTexto(Marca m) => cor(m);

  bool get contraComputador => modo?.nivel != null;
  bool get vezDoComputador => contraComputador && vez == Marca.o;

  /// Quem está com o aparelho na mão pode jogar agora?
  bool get podeJogar => !vezDoComputador && (distante == null || (vez == _minha && !distante!.saiu && !_esperandoOutra));
  Marca get _minha => distante!.eu == 0 ? Marca.x : Marca.o;
  bool get _esperandoOutra => _querDeNovo.contains(distante?.eu);

  static int jogador(Marca m) => m == Marca.x ? 1 : 0;
  String nome(Marca m) => distante != null
      ? tr(m == _minha ? 'voce' : 'outro_jogador')
      : contraComputador ? tr(m == Marca.x ? 'voce' : 'computador') : Jogadores.nome(jogador(m));
  String _icone(Marca m) => distante != null
      ? (m == _minha ? '😊' : '📱')
      : contraComputador && m == Marca.o ? '🤖' : Jogadores.icones[jogador(m)];

  @override
  void dispose() {
    _timer?.cancel();
    distante?.dispose();
    super.dispose();
  }

  void _escolher(ModoDupla m) {
    vitorias.updateAll((_, _) => 0);
    comeca = Marca.x;
    modo = m;
    m == ModoDupla.distante ? setState(() {}) : _novaPartida();
  }

  void _comecarDistante(PartidaDistante p) {
    _querDeNovo.clear();
    distante = p
      ..aoLance = _lance
      ..addListener(_redesenhar);
    _novaPartida();
  }

  void _redesenhar() => setState(() {});

  /// Um lance confirmado pelo servidor. Os meus já estão no tabuleiro.
  void _lance(int quem, int lance) {
    if (lance == PartidaDistante.querDeNovo) {
      _querDeNovo.add(quem);
      if (_querDeNovo.length == 2) {
        _querDeNovo.clear();
        _novaPartida();
      }
    } else if (quem != distante!.eu && !acabou && vez != _minha) {
      receber(lance);
    }
  }

  void _novaPartida() {
    _timer?.cancel();
    setState(() {
      limpar();
      vez = comeca;
      comeca = comeca.outra; // na próxima, quem começa é o outro
      distante?.esperando = vez != _minha;
    });
    _computador();
  }

  void _menu() {
    _timer?.cancel();
    distante?.dispose();
    setState(() => modo = distante = null);
  }

  void _computador() {
    if (!vezDoComputador || acabou) return;
    _timer = Timer(pausaComputador, () => jogadaDoComputador(modo!.nivel!));
  }

  /// Chamado depois de cada jogada feita no tabuleiro.
  void jogou(int lance) {
    final d = distante, foiMinha = d != null && vez == _minha;
    setState(() {
      final v = vencedor;
      if (v != null) vitorias[v] = vitorias[v]! + 1;
      if (!acabou) vez = vez.outra;
    });
    d?.esperando = acabou || vez != _minha;
    if (foiMinha) d.mandar(lance);
    if (acabou) {
      Store.addEstrelas(modo == ModoDupla.dupla ? 1 : _estrelas); // guarda já, mesmo que voltem ao menu
      Recompensas.registrar(evento);
      _timer = Timer(const Duration(milliseconds: 1000), _fim);
    } else {
      _computador();
    }
  }

  /// Empatar com o computador no difícil também é um feito: vale 2.
  int get _estrelas {
    final v = vencedor;
    if (distante != null) return v == _minha ? 2 : 1;
    if (v == null) return modo == ModoDupla.dificil ? 2 : 1;
    if (!contraComputador) return 3;
    return v == Marca.o ? 0 : modo!.nivel!.index + 1;
  }

  Future<void> _fim() async {
    final v = vencedor;
    final perdeu = distante != null ? v == _minha.outra : contraComputador && v == Marca.o;
    final deNovo = await mostrarResultado(
      context,
      titulo: v == null
          ? textoEmpate
          : perdeu
              ? tr(distante != null ? 'dist_perdeu' : 'velha_perdeu')
              : contraComputador || distante != null
                  ? tr('velha_ganhou')
                  : tr('velha_venceu', {'n': nome(v)}),
      msg: '${nome(Marca.x)} ${vitorias[Marca.x]} × ${vitorias[Marca.o]} ${nome(Marca.o)}',
      estrelas: _estrelas,
      ganhar: 0,
      vitoria: !perdeu,
    );
    if (!mounted) return;
    if (!deNovo) return _menu();
    if (distante case final d?) {
      d.mandar(PartidaDistante.querDeNovo);
      return setState(() {});
    }
    _novaPartida();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: modo == null,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) _menu();
        },
        child: TelaJogo(titulo: titulo, fala: tr(modo == ModoDupla.distante && distante == null ? 'dist_como' : comoJogar), child: _corpo()),
      );

  Widget _corpo() => switch (modo) {
        null => _escolha(),
        ModoDupla.distante when distante == null => SalaDistante(jogo: jogoDistante!, aoComecar: _comecarDistante),
        _ => _telaPartida(),
      };

  Widget _escolha() => Escolha<ModoDupla>(
        titulo: tr('velha_contra'),
        opcoes: [
          Opcao(tr('velha_dupla'), '🧔👧', ModoDupla.dupla, sub: '${Jogadores.nome(0)} × ${Jogadores.nome(1)}', larga: jogoDistante == null),
          if (jogoDistante != null) Opcao(tr('outro_jogador'), '📱📱', ModoDupla.distante, sub: tr('dist_sub')),
          Opcao(tr('computador'), '🤖🌱', ModoDupla.facil, sub: tr('facil')),
          Opcao(tr('computador'), '🤖🌼', ModoDupla.medio, sub: tr('medio')),
          Opcao(tr('computador'), '🤖🔥', ModoDupla.dificil, sub: tr('dificil'), larga: true),
        ],
        onEscolha: _escolher,
      );

  String? get _avisoDistante {
    final d = distante;
    if (d == null) return null;
    if (d.saiu) return '👋 ${tr('dist_saiu')}';
    if (d.semInternet) return '📶 ${tr('dist_erro_semInternet')}';
    if (_esperandoOutra) return '⏳ ${tr('dist_esperando')}';
    if (d.quieto) return '⏳ ${tr('dist_quieto')}';
    return null;
  }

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
        if (_avisoDistante case final a?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(a, key: const Key('dist_aviso'), textAlign: TextAlign.center, style: fonte(17, w: FontWeight.w500, color: Cores.ink2)),
          ),
        if (distante?.saiu ?? false)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: BotaoFofo(
              key: const Key('dist_fim'),
              onTap: _menu,
              child: Text(tr('voltar'), style: fonte(19)),
            ),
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
