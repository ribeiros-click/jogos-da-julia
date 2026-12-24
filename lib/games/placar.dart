import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../i18n.dart';
import '../nomes.dart';
import 'partidas.dart';

/// Contador de pontos para brincadeiras fora do celular.
/// Cada jogo tem um nome e fica salvo para continuar depois.
class Placar extends StatefulWidget {
  const Placar({super.key});
  @override
  State<Placar> createState() => _PlacarState();
}

class _PlacarState extends State<Placar> {
  final partidas = Partidas.ler();
  List<int> get pontos => partidas.atual.pontos;

  void _definir(int i, int v) {
    setState(() => pontos[i] = v.clamp(0, 9999));
    partidas.salvar();
  }

  Future<void> _zerar() async {
    if (!await _confirmar(context, tr('zerar_pergunta'), tr('zerar')) || !mounted) return;
    _definir(0, 0);
    _definir(1, 0);
  }

  Future<String?> _pedirNomeDoJogo(String atual) =>
      pedirNome(context, tr('nome_jogo'), atual, dica: tr('nome_jogo_dica'), max: 30);

  Future<void> _renomear() async {
    final nome = await _pedirNomeDoJogo(partidas.atual.nome);
    if (nome == null || !mounted) return;
    setState(() => partidas.atual.nome = nome.trim());
    partidas.salvar();
  }

  Future<void> _novo() async {
    final nome = await _pedirNomeDoJogo('');
    if (nome == null || !mounted) return;
    setState(() => partidas.nova(nome.trim()));
  }

  Future<void> _salvos() async {
    partidas.salvar();
    final escolhida = await showDialog<Partida>(context: context, builder: (_) => _JogosSalvos(partidas));
    if (!mounted) return;
    // Mesmo sem escolher, a partida da tela pode ter sido excluída.
    setState(() {
      if (escolhida != null) partidas.abrir(escolhida);
    });
  }

  @override
  Widget build(BuildContext context) => TelaJogo(
        titulo: '🏆 ${tr('placar')}',
        child: Column(children: [
          BotaoFofo(
            key: const Key('nome_jogo'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            onTap: _renomear,
            child: Row(children: [
              Expanded(
                child: Text('📍 ${partidas.atual.titulo}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: fonte(20)),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.edit_rounded, size: 20, color: Cores.ink2),
            ]),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < 2; i++) ...[
            Expanded(child: _jogador(i)),
            const SizedBox(height: 12),
          ],
          Row(children: [
            _acao('novo_jogo', '➕', tr('novo_jogo'), _novo),
            const SizedBox(width: 8),
            _acao('jogos_salvos', '📋', tr('jogos_salvos'), _salvos),
            const SizedBox(width: 8),
            _acao('zerar', '🔄', tr('zerar'), partidas.atual.zerada ? null : _zerar),
          ]),
        ]),
      );

  Widget _acao(String chave, String icone, String texto, VoidCallback? onTap) => Expanded(
        child: BotaoFofo(
          key: Key(chave),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          onTap: onTap,
          child: Column(children: [
            Text(icone, style: fonte(20)),
            FittedBox(fit: BoxFit.scaleDown, child: Text(texto, style: fonte(16))),
          ]),
        ),
      );

  Widget _jogador(int i) {
    final ganhando = pontos[i] > pontos[1 - i];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Jogadores.cores[i], width: 3),
      ),
      child: Column(children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            await editarNome(context, i);
            if (!mounted) return;
            setState(() {});
            partidas.salvar();
          },
          child: SizedBox(
            height: 44,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(children: [
                Text('${ganhando ? '👑' : Jogadores.icones[i]} ${Jogadores.nome(i)}', style: fonte(26, color: Jogadores.sombras[i])),
                const SizedBox(width: 8),
                const Icon(Icons.edit_rounded, size: 20, color: Cores.ink2),
              ]),
            ),
          ),
        ),
        Expanded(
          child: Row(children: [
            _botao(i, -1),
            Expanded(
              child: Center(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(pontos[i]),
                  tween: Tween(begin: 1.2, end: 1),
                  duration: const Duration(milliseconds: 250),
                  builder: (_, s, c) => Transform.scale(scale: s, child: c),
                  child: FittedBox(child: Text('${pontos[i]}', key: Key('pontos_$i'), style: fonte(120, w: FontWeight.w700))),
                ),
              ),
            ),
            _botao(i, 1),
          ]),
        ),
      ]),
    );
  }

  Widget _botao(int i, int passo) {
    final mais = passo > 0;
    final ativo = mais || pontos[i] > 0;
    return Semantics(
      button: true,
      label: '${mais ? '+1' : '-1'} ${Jogadores.nome(i)}',
      child: Opacity(
        opacity: ativo ? 1 : .4,
        child: BotaoFofo(
          key: Key('${mais ? 'mais' : 'menos'}_$i'),
          cor: mais ? Jogadores.cores[i] : const Color(0xFFF1E6F6),
          sombra: mais ? Jogadores.sombras[i] : Cores.lilac,
          padding: const EdgeInsets.all(16),
          somAoTocar: false,
          onTap: ativo
              ? () {
                  mais ? Sfx.coin() : Sfx.pop();
                  _definir(i, pontos[i] + passo);
                }
              : null,
          child: Icon(mais ? Icons.add_rounded : Icons.remove_rounded, size: 48, color: mais ? Colors.white : Cores.ink),
        ),
      ),
    );
  }
}

Future<bool> _confirmar(BuildContext context, String pergunta, String sim) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(pergunta, style: fonte(22)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('nao'), style: fonte(18, color: Cores.ink2))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(sim, style: fonte(18, color: Cores.pinkDark))),
        ],
      ),
    ) ??
    false;

/// Lista dos jogos salvos: tocar abre, a lixeira exclui.
class _JogosSalvos extends StatefulWidget {
  final Partidas partidas;
  const _JogosSalvos(this.partidas);
  @override
  State<_JogosSalvos> createState() => _JogosSalvosState();
}

class _JogosSalvosState extends State<_JogosSalvos> {
  Future<void> _excluir(Partida p) async {
    if (!await _confirmar(context, tr('excluir_jogo', {'n': p.titulo}), tr('excluir')) || !mounted) return;
    setState(() => widget.partidas.apagar(p));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.all(18),
        contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        title: Text('📋 ${tr('jogos_salvos')}', style: fonte(22)),
        content: SizedBox(
          width: 420,
          child: ListView(shrinkWrap: true, children: [for (final p in widget.partidas.lista) _linha(p)]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('voltar'), style: fonte(18, color: Cores.ink2))),
        ],
      );

  Widget _linha(Partida p) {
    String nome(int i) => p.jogadores[i] ?? tr('jogador_$i');
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      selected: p == widget.partidas.atual,
      selectedTileColor: const Color(0xFFF1E6F6),
      onTap: () => Navigator.pop(context, p),
      title: Text(p.titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: fonte(18)),
      subtitle: Text('${nome(0)} ${p.pontos[0]} × ${p.pontos[1]} ${nome(1)} · ${p.diaMes}', style: fonte(14, color: Cores.ink2)),
      trailing: IconButton(
        tooltip: tr('excluir'),
        icon: const Icon(Icons.delete_outline_rounded, color: Cores.ink2),
        onPressed: () => _excluir(p),
      ),
    );
  }
}
