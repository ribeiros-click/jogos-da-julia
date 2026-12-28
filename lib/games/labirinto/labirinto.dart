import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import 'regras.dart';

class _Mundo {
  final String icone, nome;
  final Color chao, parede, topo;
  const _Mundo(this.icone, this.nome, this.chao, this.parede, this.topo);
}

const _mundos = [
  _Mundo('🏡', 'lab_mundo1', Color(0xFFF7E9C4), Color(0xFF4A9A5A), Color(0xFF6BBD77)),
  _Mundo('🌙', 'lab_mundo2', Color(0xFFE3DDF8), Color(0xFFB5533C), Color(0xFFDC7A5C)),
  _Mundo('🌲', 'lab_mundo3', Color(0xFFE9E0C0), Color(0xFF2F6B4F), Color(0xFF4B9470)),
];

/// Cada chave ou botão tem cor e desenho iguais aos da sua porta ou portão.
const _pares = [
  (Color(0xFFD23C7C), Icons.favorite_rounded),
  (Color(0xFFB87900), Icons.star_rounded),
  (Color(0xFF2B6FC0), Icons.water_drop_rounded),
  (Color(0xFF7A3FB5), Icons.local_florist_rounded),
];

/// Labirinto do Gatinho: arraste o gatinho até a mamãe.
class LabirintoDoGatinho extends StatefulWidget {
  const LabirintoDoGatinho({super.key});

  static int estrelas(int n) => Store.prefs.getInt('lab_$n') ?? 0;
  static bool liberada(int n) => n == 1 || estrelas(n - 1) > 0;

  @override
  State<LabirintoDoGatinho> createState() => _LabirintoDoGatinhoState();
}

class _LabirintoDoGatinhoState extends State<LabirintoDoGatinho> {
  Labirinto? jogo;
  List<int> _dica = [];

  void _comecar(FaseLabirinto f) => setState(() {
        jogo = Labirinto(f);
        _dica = [];
      });

  void _sair() => setState(() => jogo = null);

  void _ir(int destino) {
    final j = jogo!;
    if (j.chegou || destino == j.casa) return;
    final caminho = j.caminhoAte(destino);
    if (caminho.isEmpty) return;
    for (final c in caminho) {
      if (j.andar(c)) j.fase.casas[c] == 'F' ? Sfx.coin() : Sfx.ok();
      // A dica some conforme ela anda por cima.
      final k = _dica.indexOf(c);
      if (k >= 0) _dica = _dica.sublist(k + 1);
    }
    setState(() {});
    if (j.chegou) _fim(j);
  }

  Future<void> _fim(Labirinto j) async {
    final f = j.fase, est = j.estrelas, antes = LabirintoDoGatinho.estrelas(f.numero);
    if (est > antes) Store.prefs.setInt('lab_${f.numero}', est);
    Store.addEstrelas(max(0, est - antes));
    Recompensas.registrar('lab_fase');
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted || jogo != j) return; // voltou ao mapa: já está guardado
    final temProxima = f.numero < fasesLabirinto.length;
    final continuar = await mostrarResultado(
      context,
      titulo: tr('lab_chegou'),
      msg: switch (est) {
        1 => tr('lab_falta_peixe'),
        2 => tr('lab_menos_passos', {'n': f.limite}),
        _ => tr('lab_passos_n', {'n': j.passos}),
      },
      estrelas: est,
      ganhar: 0,
      textoDeNovo: temProxima ? tr('proxima_fase') : tr('jogar_de_novo'),
    );
    if (!mounted || jogo != j) return;
    continuar ? _comecar(temProxima ? fasesLabirinto[f.numero] : f) : _sair();
  }

  @override
  Widget build(BuildContext context) {
    final j = jogo;
    return PopScope(
      canPop: j == null,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) _sair();
      },
      child: TelaJogo(
        titulo: j == null ? '🐱 ${tr('lab')}' : tr('lab_fase_n', {'n': j.fase.numero}),
        fala: tr(j == null ? 'como_lab' : _ajuda(j.fase)),
        onVoltar: j == null ? null : _sair,
        child: j == null ? _mapa() : _partida(j),
      ),
    );
  }

  static String _ajuda(FaseLabirinto f) => f.numero <= 2
      ? 'lab_ajuda'
      : f.casas.contains('o')
          ? 'lab_ajuda_botao'
          : f.casas.contains('k')
              ? 'lab_ajuda_chave'
              : 'lab_ajuda_peixe';

  Widget _partida(Labirinto j) {
    final f = j.fase;
    return Column(children: [
      Hud(children: [
        Text('🐟 ${j.peixes}/${f.peixes.length}', key: const Key('lab_peixes'), style: fonte(18)),
        Text('👣 ${j.passos}/${f.limite}', key: const Key('lab_passos'), style: fonte(18)),
      ]),
      Expanded(child: Center(child: _Tabuleiro(jogo: j, dica: _dica.take(6).toList(), onIr: _ir))),
      const SizedBox(height: 10),
      SizedBox(
        height: 42,
        child: Center(
          child: Text(tr(_ajuda(f)), textAlign: TextAlign.center, maxLines: 2, style: fonte(15, w: FontWeight.w500, color: Cores.ink2)),
        ),
      ),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(
          child: BotaoFofo(
            key: const Key('lab_dica'),
            cor: Cores.gold,
            sombra: Cores.goldDark,
            onTap: () => setState(() => _dica = j.dica()),
            child: Center(child: Text('💡 ${tr('lab_dica')}', style: fonte(18))),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: BotaoFofo(
            key: const Key('lab_recomecar'),
            onTap: () => j.chegou ? null : _comecar(f),
            child: Center(
              child: FittedBox(child: Text('🔄 ${tr('lab_recomecar')}', style: fonte(18))),
            ),
          ),
        ),
      ]),
    ]);
  }

  Widget _mapa() {
    final total = [for (final f in fasesLabirinto) LabirintoDoGatinho.estrelas(f.numero)].fold(0, (a, b) => a + b);
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Text(tr('estrelas_corrida', {'a': total, 'b': fasesLabirinto.length * 3}),
          textAlign: TextAlign.center, style: fonte(17, w: FontWeight.w500, color: Cores.ink2)),
      for (final (m, mundo) in _mundos.indexed)
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          decoration: BoxDecoration(
            color: mundo.chao,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: mundo.topo, width: 3),
          ),
          child: Column(children: [
            Text('${mundo.icone} ${tr(mundo.nome)}', style: fonte(20)),
            const SizedBox(height: 8),
            for (var l = 0; l < 2; l++)
              Row(children: [
                for (var c = 0; c < 4; c++) Expanded(child: _no(fasesLabirinto[m * fasesPorMundoLab + l * 4 + c], mundo)),
              ]),
          ]),
        ),
    ]);
  }

  Widget _no(FaseLabirinto f, _Mundo mundo) {
    final liberada = LabirintoDoGatinho.liberada(f.numero), est = LabirintoDoGatinho.estrelas(f.numero);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
      child: Column(children: [
        BotaoFofo(
          key: Key('lab_fase_${f.numero}'),
          raio: 18,
          padding: EdgeInsets.zero,
          cor: !liberada ? const Color(0xFFEDE5F2) : (est > 0 ? Colors.white : mundo.parede),
          sombra: liberada ? mundo.topo : Cores.lilac,
          onTap: () => liberada ? _comecar(f) : avisar(context, tr('termine_fase', {'n': f.numero - 1})),
          child: SizedBox(
            height: 50,
            width: double.infinity,
            child: Center(
              child: liberada
                  ? Text('${f.numero}', style: fonte(24, w: FontWeight.w700, color: est > 0 ? Cores.ink : Colors.white))
                  : const Icon(Icons.lock_rounded, color: Cores.ink2, size: 22),
            ),
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 1; i <= 3; i++) Icon(Icons.star_rounded, size: 17, color: i <= est ? Cores.goldDark : const Color(0x337A5A8A)),
        ]),
      ]),
    );
  }
}

class _Tabuleiro extends StatelessWidget {
  final Labirinto jogo;
  final List<int> dica;
  final ValueChanged<int> onIr;
  const _Tabuleiro({required this.jogo, required this.dica, required this.onIr});

  @override
  Widget build(BuildContext context) {
    final f = jogo.fase, mundo = _mundos[f.mundo];
    return LayoutBuilder(builder: (_, box) {
      final lado = min(min(box.maxWidth / f.colunas, box.maxHeight / f.linhas), 64.0);
      void tocou(Offset p) {
        final x = p.dx ~/ lado, y = p.dy ~/ lado;
        if (p.dx < 0 || p.dy < 0 || x >= f.colunas || y >= f.linhas) return;
        onIr(y * f.colunas + x);
      }

      Widget em(int casa, Widget filho, {Key? key, bool anda = false}) {
        final x = casa % f.colunas * lado, y = casa ~/ f.colunas * lado;
        return anda
            ? AnimatedPositioned(
                key: key, duration: const Duration(milliseconds: 110), left: x, top: y, width: lado, height: lado, child: filho)
            : Positioned(key: key, left: x, top: y, width: lado, height: lado, child: filho);
      }

      Widget emoji(String s) => Center(child: Text(s, style: TextStyle(fontSize: lado * .72, height: 1.1)));

      return Focus(
        autofocus: true,
        onKeyEvent: (_, e) {
          final d = {
            LogicalKeyboardKey.arrowUp: -f.colunas,
            LogicalKeyboardKey.arrowDown: f.colunas,
            LogicalKeyboardKey.arrowLeft: -1,
            LogicalKeyboardKey.arrowRight: 1,
          }[e.logicalKey];
          if (d == null) return KeyEventResult.ignored;
          // Só a casa ao lado: a seta não contorna paredes.
          if (e is! KeyUpEvent && !jogo.chegou && jogo.aberta(jogo.casa + d)) onIr(jogo.casa + d);
          return KeyEventResult.handled;
        },
        child: GestureDetector(
          key: const Key('labirinto'),
          onPanStart: (d) => tocou(d.localPosition),
          onPanUpdate: (d) => tocou(d.localPosition),
          onTapUp: (d) => tocou(d.localPosition),
          child: SizedBox(
            width: lado * f.colunas,
            height: lado * f.linhas,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(child: CustomPaint(painter: _ParedesPainter(f, mundo))),
              for (var c = 0; c < f.casas.length; c++) ...[
                if (fechados.contains(f.casas[c]))
                  em(c, _Porta(fechados.indexOf(f.casas[c]), aberta: jogo.aberta(c), lado: lado)),
                if (abridores.contains(f.casas[c])) em(c, _abridor(abridores.indexOf(f.casas[c]), jogo.pegou(c), lado)),
                if (f.casas[c] == 'F' && !jogo.pegou(c)) em(c, emoji('🐟')),
              ],
              for (final c in dica)
                em(
                  c,
                  Center(
                    child: Container(
                      width: lado * .34,
                      height: lado * .34,
                      decoration: BoxDecoration(
                        color: Cores.gold,
                        shape: BoxShape.circle,
                        border: Border.all(color: Cores.ink, width: 2),
                      ),
                    ),
                  ),
                ),
              em(f.mamae, emoji('🐈')),
              em(jogo.casa, emoji(jogo.chegou ? '😻' : '🐱'), key: const Key('gatinho'), anda: true),
            ]),
          ),
        ),
      );
    });
  }

  Widget _abridor(int i, bool pegou, double lado) {
    final (cor, desenho) = _pares[i];
    if (i < 2) {
      if (pegou) return const SizedBox();
      return Stack(alignment: Alignment.center, children: [
        Icon(Icons.vpn_key_rounded, size: lado * .82, color: cor),
        Align(alignment: Alignment.topRight, child: Icon(desenho, size: lado * .42, color: cor)),
      ]);
    }
    return Center(
      child: Container(
        width: lado * .78,
        height: lado * .78,
        decoration: BoxDecoration(
          color: pegou ? cor.withValues(alpha: .35) : cor,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [if (!pegou) BoxShadow(color: Cores.ink.withValues(alpha: .5), offset: Offset(0, lado * .09))],
        ),
        child: Icon(desenho, size: lado * .46, color: Colors.white),
      ),
    );
  }
}

/// Porta (inteira) ou portão (grade), com o desenho de quem abre.
class _Porta extends StatelessWidget {
  final int par;
  final bool aberta;
  final double lado;
  const _Porta(this.par, {required this.aberta, required this.lado});
  @override
  Widget build(BuildContext context) {
    final (cor, desenho) = _pares[par];
    return AnimatedOpacity(
      opacity: aberta ? .25 : 1,
      duration: const Duration(milliseconds: 250),
      child: Container(
        margin: EdgeInsets.all(lado * .05),
        decoration: BoxDecoration(
          color: par < 2 ? cor : Colors.white,
          borderRadius: BorderRadius.circular(lado * .16),
          border: Border.all(color: par < 2 ? Colors.white : cor, width: lado * .07),
        ),
        child: Stack(alignment: Alignment.center, children: [
          if (par >= 2)
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              for (var k = 0; k < 3; k++) Container(width: lado * .07, color: cor),
            ]),
          Icon(desenho, size: lado * .56, color: par < 2 ? Colors.white : cor, shadows: [
            if (par >= 2) const Shadow(color: Colors.white, blurRadius: 5),
          ]),
        ]),
      ),
    );
  }
}

class _ParedesPainter extends CustomPainter {
  final FaseLabirinto f;
  final _Mundo mundo;
  _ParedesPainter(this.f, this.mundo);

  @override
  void paint(Canvas c, Size s) {
    final lado = s.width / f.colunas, raio = Radius.circular(lado * .24);
    c.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, raio), Paint()..color = mundo.chao);
    final base = Paint()..color = mundo.parede, topo = Paint()..color = mundo.topo;
    for (var i = 0; i < f.casas.length; i++) {
      if (f.casas[i] != '#') continue;
      final o = Offset(i % f.colunas * lado, i ~/ f.colunas * lado);
      c.drawRRect(RRect.fromRectAndRadius(o & Size(lado + .5, lado + .5), raio), base);
      c.drawRRect(
          RRect.fromRectAndRadius((o + Offset(lado * .08, lado * .07)) & Size(lado * .84, lado * .54), raio), topo);
    }
  }

  @override
  bool shouldRepaint(_ParedesPainter o) => o.f != f;
}
