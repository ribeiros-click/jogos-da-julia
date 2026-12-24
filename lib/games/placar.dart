import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../i18n.dart';
import '../nomes.dart';

/// Contador de pontos para brincadeiras fora do celular.
/// Os pontos ficam salvos mesmo se o app fechar.
class Placar extends StatefulWidget {
  const Placar({super.key});
  @override
  State<Placar> createState() => _PlacarState();
}

class _PlacarState extends State<Placar> {
  late final pontos = [for (var i = 0; i < 2; i++) Store.prefs.getInt('placar_$i') ?? 0];

  void _definir(int i, int v) {
    setState(() => pontos[i] = v.clamp(0, 9999));
    Store.prefs.setInt('placar_$i', pontos[i]);
  }

  Future<void> _zerar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(tr('zerar_pergunta'), style: fonte(22)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('nao'), style: fonte(18, color: Cores.ink2))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('zerar'), style: fonte(18, color: Cores.pinkDark))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    _definir(0, 0);
    _definir(1, 0);
  }

  @override
  Widget build(BuildContext context) => TelaJogo(
        titulo: '🏆 ${tr('placar')}',
        child: Column(children: [
          for (var i = 0; i < 2; i++) ...[
            Expanded(child: _jogador(i)),
            const SizedBox(height: 14),
          ],
          BotaoFofo(
            onTap: pontos[0] == 0 && pontos[1] == 0 ? null : _zerar,
            child: Center(child: Text('🔄 ${tr('zerar')}', style: fonte(19))),
          ),
        ]),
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
            if (mounted) setState(() {});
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
