import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../games/atelie/atelie.dart';
import '../games/atelie/pecas.dart' show Atelie;
import '../i18n.dart';
import '../recompensas/recompensas.dart';
import '../recompensas/telas.dart' show mostrarNovidades;
import 'desenhos.dart';
import 'itens.dart';

/// Aba "Quarto": ela troca estrelas por móveis e arruma tudo do jeito dela.
class TelaQuarto extends StatefulWidget {
  const TelaQuarto({super.key});
  @override
  State<TelaQuarto> createState() => TelaQuartoState();
}

class TelaQuartoState extends State<TelaQuarto> {
  final quarto = Quarto.ler();
  Aba _aba = Aba.moveis;
  Item? escolhido;
  bool _ela = false; // a personagem está escolhida
  Offset _pega = Offset.zero;

  bool get _algo => _ela || escolhido != null;

  void _escolher(Offset p) {
    for (final i in quarto.ordem.reversed) {
      if (!quarto.area(i).inflate(5).contains(p)) continue;
      setState(() {
        escolhido = i;
        _ela = i == null;
        _pega = (i == null ? quarto.ela : quarto.postos[i]!).pe - p;
      });
      return;
    }
    if (_algo) _soltar();
  }

  void _soltar() => setState(() {
        escolhido = null;
        _ela = false;
      });

  void _arrastar(Offset p) {
    if (!_algo) return;
    setState(() {
      if (escolhido case final i?) {
        quarto.postos[i] = Posto(Quarto.prender(p + _pega, i.tam, i.lugar), quarto.postos[i]!.virado);
      } else {
        quarto.ela = Posto(Quarto.prender(p + _pega, Quarto.tamEla, Lugar.chao), quarto.ela.virado);
      }
    });
  }

  void _virar() {
    setState(() {
      if (escolhido case final i?) {
        final p = quarto.postos[i]!;
        quarto.postos[i] = Posto(p.pe, !p.virado);
      } else {
        quarto.ela = Posto(quarto.ela.pe, !quarto.ela.virado);
      }
    });
    quarto.salvar();
  }

  Future<void> _roupa() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AtelieDeModa(abrirLooks: true)));
    if (!mounted) return;
    await mostrarNovidades(context);
    if (mounted) setState(() {});
  }

  Future<void> _tocarItem(Item i) async {
    Sfx.tap();
    if (quarto.meus.contains(i)) {
      setState(() {
        if (!i.solto) {
          quarto.usar(i);
        } else {
          if (!quarto.emUso(i)) quarto.usar(i);
          escolhido = i; // já está no quarto: mostra onde
          _ela = false;
        }
      });
      return;
    }
    switch (quarto.podeComprar(i, Recompensas.nivel)) {
      case Compra.semNivel:
        avisar(context, i.premio ? tr(i == Item.filhote ? 'bic_item' : 'jun_item') : tr('quarto_nivel', {'n': i.nivel}), noAlto: true);
      case Compra.semEstrelas:
        avisar(context, tr('quarto_faltam', {'n': i.preco - Store.estrelas.value}), noAlto: true);
      default:
        await _comprar(i);
    }
  }

  Future<void> _comprar(Item i) async {
    final sim = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: 130, height: 120, child: CustomPaint(painter: ItemPainter(i))),
          const SizedBox(height: 12),
          Text(tr(i.chave), textAlign: TextAlign.center, style: fonte(21)),
          Text(tr('quarto_trocar', {'n': i.preco}),
              textAlign: TextAlign.center, style: fonte(17, w: FontWeight.w400, color: Cores.ink2)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('nao'), style: fonte(18, color: Cores.ink2))),
          TextButton(
              key: const Key('comprar_sim'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('quarto_quero'), style: fonte(18, color: Cores.pinkDark))),
        ],
      ),
    );
    if (sim != true || !mounted) return;
    if (quarto.comprar(i, Recompensas.nivel) != Compra.feita) return;
    Sfx.coin();
    setState(() {
      _ela = false;
      escolhido = i.solto ? i : null;
    });
    await mostrarNovidades(context);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: LayoutBuilder(builder: (_, box) {
          final alt = (box.maxHeight * .15).clamp(74.0, 116.0);
          return Column(children: [
            Row(children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('🛏️ ${tr('quarto')}', style: fonte(26, w: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 10),
              const SeloEstrelas(tamanho: 17),
            ]),
            const SizedBox(height: 8),
            Expanded(child: Center(child: _palco())),
            const SizedBox(height: 6),
            SizedBox(height: 46, child: _algo ? _acoes() : _dica()),
            const SizedBox(height: 6),
            _abas(),
            const SizedBox(height: 6),
            SizedBox(height: alt, child: _loja(alt)),
          ]);
        }),
      );

  Widget _palco() => AspectRatio(
        aspectRatio: quartoL / quartoA,
        child: LayoutBuilder(builder: (_, b) {
          final k = quartoL / b.maxWidth;
          return Semantics(
            image: true,
            label: [tr('quarto'), for (final i in quarto.postos.keys) tr(i.chave)].join(', '),
            child: GestureDetector(
              key: const Key('quarto_palco'),
              onTapDown: (d) => _escolher(d.localPosition * k),
              onPanDown: (d) => _escolher(d.localPosition * k),
              onPanUpdate: (d) => _arrastar(d.localPosition * k),
              onPanEnd: (_) => quarto.salvar(),
              onPanCancel: quarto.salvar,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(22)),
                foregroundDecoration:
                    BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.white, width: 4)),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: QuartoPainter(quarto, Atelie.doQuarto(), escolhido: escolhido, elaEscolhida: _ela),
                ),
              ),
            ),
          );
        }),
      );

  Widget _dica() => Center(
        child: Text(tr('quarto_dica'),
            maxLines: 2, textAlign: TextAlign.center, style: fonte(15, w: FontWeight.w400, color: Cores.ink2).copyWith(height: 1.15)),
      );

  Widget _acoes() => Row(children: [
        for (final (id, texto, acao) in [
          ('virar', '🔄 ${tr('quarto_virar')}', _virar),
          if (_ela)
            ('roupa', '👗 ${tr('quarto_roupa')}', _roupa)
          else
            (
              'guardar',
              '📦 ${tr('quarto_guardar')}',
              () {
                quarto.guardar(escolhido!);
                _soltar();
              }
            ),
          ('soltar', '✅ ${tr('quarto_pronto')}', _soltar),
        ])
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: BotaoFofo(
                key: Key('quarto_$id'),
                raio: 16,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                onTap: acao,
                child: SizedBox(
                  height: 24,
                  child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(texto, style: fonte(15)))),
                ),
              ),
            ),
          ),
      ]);

  Widget _abas() => Row(children: [
        for (final a in Aba.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: a == _aba,
              label: tr('quarto_aba_${a.name}'),
              child: GestureDetector(
                key: Key('quarto_aba_${a.name}'),
                onTap: () {
                  Sfx.tap();
                  setState(() => _aba = a);
                },
                child: Container(
                  height: 42,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: a == _aba ? Cores.purple : Colors.white.withValues(alpha: .8),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ExcludeSemantics(child: Text(a.icone, style: const TextStyle(fontSize: 21))),
                ),
              ),
            ),
          ),
      ]);

  Widget _loja(double alt) => LayoutBuilder(builder: (_, b) {
        final w = (b.maxWidth / 3.6).clamp(84.0, 130.0);
        return ListView(key: PageStorageKey(_aba), scrollDirection: Axis.horizontal, children: [
          for (final i in Item.values)
            if (i.aba == _aba) _cartao(i, w),
        ]);
      });

  Widget _cartao(Item i, double w) {
    final meu = quarto.meus.contains(i), uso = quarto.emUso(i);
    final fechado = !meu && (i.premio || Recompensas.nivel < i.nivel);
    final texto = meu
        ? tr(uso ? 'quarto_no_quarto' : 'quarto_por')
        : fechado
            ? (i.premio ? (i == Item.filhote ? '🔒 🐾' : '🔒 🐼') : '🔒 ${tr('quarto_nivel_n', {'n': i.nivel})}')
            : '⭐ ${i.preco}';
    return Semantics(
      button: true,
      selected: uso,
      label: '${tr(i.chave)}, $texto',
      child: GestureDetector(
        key: Key('item_${i.name}'),
        onTap: () => _tocarItem(i),
        child: Container(
          width: w - 8,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
          decoration: BoxDecoration(
            color: uso ? const Color(0xFFEDE8FF) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: uso ? Cores.purple : Colors.white, width: 2.5),
          ),
          child: ExcludeSemantics(
            child: Column(children: [
              Expanded(
                child: Opacity(
                  opacity: fechado ? .4 : 1,
                  child: CustomPaint(size: Size.infinite, painter: ItemPainter(i)),
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 20,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(texto, style: fonte(15, color: meu ? Cores.ink2 : const Color(0xFF8F5D12))),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
