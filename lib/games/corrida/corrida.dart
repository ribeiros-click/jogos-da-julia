import 'dart:math';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../recompensas/recompensas.dart';
import '../../i18n.dart';
import 'corredora.dart';
import 'fases.dart';
import 'jogo_corrida.dart';

/// Dados salvos da corrida: estrelas por fase, moedas e compras da loja.
class SaveCorrida {
  static int estrelas(int n) => Store.prefs.getInt('corrida_$n') ?? 0;
  static bool liberada(int n) => n == 1 || estrelas(n - 1) > 0;
  static int get moedas => Store.prefs.getInt('corrida_moedas') ?? 0;
  static set moedas(int v) => Store.prefs.setInt('corrida_moedas', v);
  static int get frutaComprada => Store.prefs.getInt('corrida_fruta') ?? 0; // maior fruta comprada
  static set frutaComprada(int v) => Store.prefs.setInt('corrida_fruta', v);
  static int get fruta => min(Store.prefs.getInt('corrida_fruta_usar') ?? frutaComprada, frutaComprada);
  static set fruta(int v) => Store.prefs.setInt('corrida_fruta_usar', v);
  static int get cesta => Store.prefs.getInt('corrida_cesta') ?? 0;
  static set cesta(int v) => Store.prefs.setInt('corrida_cesta', v);
  static int get vestido => (Store.prefs.getInt('corrida_vestido') ?? 0).clamp(0, vestidos.length - 1);
  static set vestido(int v) => Store.prefs.setInt('corrida_vestido', v);
  static bool temVestido(int i) => i == 0 || (Store.prefs.getInt('corrida_vestidos') ?? 0) & (1 << i) != 0;
  static void ganharVestido(int i) => Store.prefs.setInt('corrida_vestidos', (Store.prefs.getInt('corrida_vestidos') ?? 0) | (1 << i));
  static int get frutasNoComeco => frutasIniciais + cesta * frutasPorCesta;
}

class CorridaDasFrutas extends StatefulWidget {
  const CorridaDasFrutas({super.key});
  @override
  State<CorridaDasFrutas> createState() => _CorridaDasFrutasState();
}

class _CorridaDasFrutasState extends State<CorridaDasFrutas> {
  FaseCorrida? fase;
  CorridaGame? jogo;
  int rodada = 0;

  void comecar(FaseCorrida f) {
    setState(() {
      fase = f;
      rodada++;
      jogo = CorridaGame(
        fase: f,
        fruta: frutas[SaveCorrida.fruta],
        frutasNoComeco: SaveCorrida.frutasNoComeco,
        dica: tr('arraste_lados'),
        onFim: _fim,
        vestido: vestidos[SaveCorrida.vestido],
      );
    });
  }

  void sair() {
    // Já cruzou a chegada: a fase está ganha, mesmo que ela não espere o bichinho comer.
    final total = jogo?.totalSemAviso;
    if (total != null) _guardar(jogo!.fase, total);
    setState(() {
      fase = null;
      jogo = null;
    });
  }

  /// Guarda estrelas e moedas da fase. Devolve as duas.
  (int, int) _guardar(FaseCorrida f, int entregues) {
    final est = f.estrelas(entregues), antes = SaveCorrida.estrelas(f.numero);
    if (est > antes) Store.prefs.setInt('corrida_${f.numero}', est);
    if (est > 0) Recompensas.registrar('corrida_fase');
    Store.addEstrelas(max(0, est - antes));
    final moedas = entregues + est * 5 + (jogo?.moedas ?? 0);
    SaveCorrida.moedas = SaveCorrida.moedas + moedas;
    return (est, moedas);
  }

  Future<void> _fim(int entregues) async {
    if (!mounted) return;
    final f = fase!;
    final (est, moedas) = _guardar(f, entregues);
    final temProxima = f.numero < fasesCorrida.length;
    final continuar = await mostrarResultado(
      context,
      titulo: tr('bocao_comeu', {'n': entregues}),
      msg: tr('ganhou_moedas', {'n': moedas}),
      estrelas: est,
      ganhar: 0,
      textoDeNovo: temProxima ? tr('proxima_fase') : tr('jogar_de_novo'),
    );
    if (!mounted) return;
    if (continuar) {
      comecar(temProxima ? fasesCorrida[f.numero] : f);
    } else {
      sair();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: fase == null,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) sair();
        },
        child: TelaJogo(
          titulo: fase == null ? '🍅 ${tr('corrida')}' : tr('fase_corrida_n', {'n': fase!.numero}),
          fala: tr('como_corrida'),
          onVoltar: fase == null ? null : sair,
          child: fase == null
              ? _MapaCorrida(onEscolha: comecar, onLoja: _abrirLoja)
              : Proporcao(
                  vezes: 1, // numa pista larga demais, a menina cobriria o caminho
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: GameWidget(key: ValueKey(rodada), game: jogo!),
                  ),
                ),
        ),
      );

  Future<void> _abrirLoja() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _Loja(),
    );
    if (mounted) setState(() {});
  }
}

class _MapaCorrida extends StatefulWidget {
  final ValueChanged<FaseCorrida> onEscolha;
  final VoidCallback onLoja;
  const _MapaCorrida({required this.onEscolha, required this.onLoja});
  @override
  State<_MapaCorrida> createState() => _MapaCorridaState();
}

class _MapaCorridaState extends State<_MapaCorrida> {
  final _atual = GlobalKey();

  /// A próxima fase para ganhar, ou a última.
  late final int _vez = [for (var n = 1; n <= totalFases; n++) if (SaveCorrida.estrelas(n) == 0) n].firstOrNull ?? totalFases;

  @override
  void initState() {
    super.initState();
    // o mapa abre onde ela parou
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _atual.currentContext;
      if (c != null && _vez > 2) Scrollable.ensureVisible(c, alignment: .5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = [for (final f in fasesCorrida) SaveCorrida.estrelas(f.numero)].fold(0, (a, b) => a + b);
    // as estrelas e a loja ficam sempre à vista; só o caminho rola
    return Column(children: [
      Row(children: [
          Expanded(
            child: Text(tr('estrelas_corrida', {'a': total, 'b': fasesCorrida.length * 3}),
                style: fonte(16, w: FontWeight.w500, color: Cores.ink2)),
          ),
          BotaoFofo(
            sombra: Cores.goldDark,
            cor: Cores.gold,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            onTap: widget.onLoja,
            child: Text('🛒 ${tr('loja')}  🟡 ${SaveCorrida.moedas}', style: fonte(17, color: Colors.white)),
          ),
      ]),
      const SizedBox(height: 6),
      Expanded(child: SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 4),
        for (var m = 0; m < mundosCorrida.length; m++) ...[
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: Color(mundosCorrida[m].ceu),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Color(mundosCorrida[m].chao), width: 3),
            ),
            child: Center(
              child: Text('${mundosCorrida[m].icone} ${tr(mundosCorrida[m].nome)}  ${mundosCorrida[m].bichos.map((b) => b.emoji).join()}',
                  style: fonte(19)),
            ),
          ),
          for (var n = m * fasesPorMundo + 1; n <= (m + 1) * fasesPorMundo; n++) _no(context, fasesCorrida[n - 1], n - m * fasesPorMundo - 1),
        ],
      ]),
      )),
    ]);
  }

  Widget _no(BuildContext context, FaseCorrida f, int k) {
    final liberada = SaveCorrida.liberada(f.numero);
    final est = SaveCorrida.estrelas(f.numero);
    final x = sin(k * 1.15) * .62;
    final enfeite = f.mundo.enfeites[f.numero % f.mundo.enfeites.length];
    return SizedBox(
      key: f.numero == _vez ? _atual : null,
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
                sombra: liberada ? (est > 0 ? Cores.green : const Color(0xFFE0623A)) : Cores.lilac,
                gradiente: liberada && est == 0 ? const LinearGradient(colors: [Color(0xFFFFB38A), Color(0xFFFF8A5B)]) : null,
                onTap: () => liberada ? widget.onEscolha(f) : avisar(context, tr('termine_fase', {'n': f.numero - 1})),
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
                for (var i = 1; i <= 3; i++) Icon(Icons.star_rounded, size: 20, color: i <= est ? Cores.gold : const Color(0x33B993D6)),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Loja extends StatefulWidget {
  const _Loja();
  @override
  State<_Loja> createState() => _LojaState();
}

class _LojaState extends State<_Loja> {
  bool _pagar(int preco) {
    if (SaveCorrida.moedas < preco) {
      Sfx.bad();
      avisar(context, tr('faltam_moedas', {'n': preco - SaveCorrida.moedas}));
      return false;
    }
    SaveCorrida.moedas = SaveCorrida.moedas - preco;
    Sfx.coin();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final cesta = SaveCorrida.cesta;
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .85),
      decoration: const BoxDecoration(
        color: Color(0xFFFFF5FA),
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          children: [
            Row(children: [
              Expanded(child: Text('🛒 ${tr('loja')}', style: fonte(26))),
              Text('🟡 ${SaveCorrida.moedas}', style: fonte(24, color: const Color(0xFFB7791F))),
            ]),
            const SizedBox(height: 4),
            Text(tr('loja_dica'), style: fonte(15, w: FontWeight.w400, color: Cores.ink2)),
            const SizedBox(height: 12),
            for (var i = 0; i < frutas.length; i++) _itemFruta(i),
            const SizedBox(height: 6),
            _item(
              icone: '🧺',
              nome: tr('cesta'),
              sub: tr('cesta_sub', {'n': SaveCorrida.frutasNoComeco}),
              botao: cesta >= precosCesta.length ? tr('cesta_max') : '🟡 ${precosCesta[cesta]}',
              ativo: cesta < precosCesta.length,
              destaque: false,
              onTap: () {
                if (cesta < precosCesta.length && _pagar(precosCesta[cesta])) setState(() => SaveCorrida.cesta = cesta + 1);
              },
            ),
            const SizedBox(height: 6),
            Text(tr('corrida_vestidos'), style: fonte(20)),
            const SizedBox(height: 8),
            Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 12, children: [for (var i = 0; i < vestidos.length; i++) _vestido(i)]),
          ],
        ),
      ),
    );
  }

  Widget _vestido(int i) {
    final tem = SaveCorrida.temVestido(i), usando = SaveCorrida.vestido == i;
    return Semantics(
      button: true,
      selected: usando,
      label: '${tr('corrida_vestidos')} ${i + 1}',
      child: GestureDetector(
        key: Key('corrida_vestido_$i'),
        onTap: () {
          if (usando || (!tem && !_pagar(vestidos[i].preco))) return;
          if (tem) Sfx.tap();
          setState(() {
            SaveCorrida.ganharVestido(i);
            SaveCorrida.vestido = i;
          });
        },
        child: Container(
          width: 92,
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: usando ? Cores.green : Colors.transparent, width: 3),
            boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 4))],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(width: 74, height: 84, child: CustomPaint(painter: _VestidoPainter(vestidos[i]))),
            const SizedBox(height: 4),
            FittedBox(child: Text(usando ? tr('usando') : tem ? tr('usar') : '🟡 ${vestidos[i].preco}', style: fonte(16))),
          ]),
        ),
      ),
    );
  }

  Widget _itemFruta(int i) {
    final f = frutas[i];
    final tem = SaveCorrida.frutaComprada >= i;
    final usando = SaveCorrida.fruta == i;
    return _item(
      icone: f.emoji,
      nome: tr(f.nome),
      sub: tr('fruta_vale', {'n': f.valor}),
      botao: usando ? tr('usando') : tem ? tr('usar') : '🟡 ${f.preco}',
      ativo: !usando,
      destaque: usando,
      onTap: () {
        if (usando) return;
        if (tem) {
          setState(() => SaveCorrida.fruta = i);
        } else if (i == SaveCorrida.frutaComprada + 1) {
          if (_pagar(f.preco)) {
            setState(() {
              SaveCorrida.frutaComprada = i;
              SaveCorrida.fruta = i;
            });
          }
        } else {
          avisar(context, tr('compre_antes', {'f': tr(frutas[i - 1].nome)}));
        }
      },
    );
  }

  Widget _item({
    required String icone,
    required String nome,
    required String sub,
    required String botao,
    required bool ativo,
    required bool destaque,
    required VoidCallback onTap,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: destaque ? Cores.green : Colors.transparent, width: 3),
          boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 4))],
        ),
        child: Row(children: [
          Text(icone, style: const TextStyle(fontSize: 40)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(nome, style: fonte(20)),
              Text(sub, style: fonte(14, w: FontWeight.w400, color: Cores.ink2)),
            ]),
          ),
          BotaoFofo(
            cor: ativo ? Cores.pink : const Color(0xFFD8F5E3),
            sombra: ativo ? Cores.pinkDark : Cores.green,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            onTap: onTap,
            child: Text(botao, style: fonte(16, color: ativo ? Colors.white : const Color(0xFF1E8449))),
          ),
        ]),
      );
}

class _VestidoPainter extends CustomPainter {
  final Vestido v;
  _VestidoPainter(this.v);
  @override
  void paint(Canvas canvas, Size size) => corredora(canvas, Offset(size.width * .42, size.height - 4), size.height - 6, v);
  @override
  bool shouldRepaint(_VestidoPainter old) => old.v != v;
}
