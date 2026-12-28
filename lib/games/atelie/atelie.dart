import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import 'boneca.dart';
import 'pecas.dart';

enum _Tela { menu, desafios, editor, looks }

class AtelieDeModa extends StatefulWidget {
  final bool abrirLooks; // vindo do quartinho
  const AtelieDeModa({super.key, this.abrirLooks = false});
  @override
  State<AtelieDeModa> createState() => AtelieDeModaState();
}

class AtelieDeModaState extends State<AtelieDeModa> {
  late _Tela _tela = widget.abrirLooks ? _Tela.looks : _Tela.menu;
  Desafio? desafio; // null no modo livre
  Look look = Look.inicial;
  Lugar? _sel; // peça que recebe a cor e a estampa
  Gaveta _gaveta = Gaveta.vestidos;
  final _antes = <Look>[];
  final _usadas = <Peca, Vestida>{}; // cor e estampa que ela já escolheu

  void _livre([Look? l]) {
    Look? salvo;
    try {
      salvo = Look.ler(jsonDecode(Store.prefs.getString('moda_livre') ?? 'null'));
    } catch (_) {} // rascunho estragado: começa do look inicial
    _editar(null, l ?? salvo ?? Look.inicial);
  }

  void _editar(Desafio? d, Look l) => setState(() {
        desafio = d;
        look = l;
        _sel = null;
        _gaveta = Gaveta.vestidos;
        _antes.clear();
        _usadas.clear();
        for (final v in l.roupa.values) {
          _usadas[v.peca] = v;
        }
        _tela = _Tela.editor;
      });

  void _mudar(Look novo) {
    setState(() {
      _antes.add(look);
      look = novo;
    });
    _guardarRascunho();
  }

  void _guardarRascunho() {
    if (desafio == null) Store.prefs.setString('moda_livre', jsonEncode(look.toJson()));
  }

  void tocarPeca(Peca p) {
    Sfx.pop();
    if (!look.usa(p)) {
      _sel = p.lugar;
      _mudar(look.vestir(_usadas[p] ?? Vestida(p, p.corInicial)));
    } else if (_sel == p.lugar) {
      _sel = null;
      _mudar(look.tirar(p.lugar));
    } else {
      setState(() => _sel = p.lugar); // já veste: escolhe para trocar a cor
    }
  }

  void _pintar({int? cor, Estampa? estampa}) {
    final v = look.roupa[_sel];
    if (v == null) {
      Sfx.tap();
      avisar(context, tr('moda_toque_peca'), noAlto: true);
      return;
    }
    if (estampa != null && !v.peca.estampavel) {
      Sfx.tap();
      avisar(context, tr('moda_sem_estampa'), noAlto: true);
      return;
    }
    Sfx.pop();
    final nova = v.com(cor: cor, estampa: estampa);
    _usadas[v.peca] = nova;
    _mudar(look.vestir(nova));
  }

  void _guardar() {
    if (!Atelie.guardar(look)) {
      Sfx.bad();
      avisar(context, tr('moda_cheio', {'n': Atelie.maximo}), noAlto: true);
      return;
    }
    Sfx.ok();
    Recompensas.registrar('moda_look');
    avisar(context, tr('moda_guardado'), noAlto: true);
  }

  Future<void> _pronto() async {
    final d = desafio!;
    final falta = [for (var i = 0; i < d.pede.length; i++) if (!d.tem(i, look)) i];
    if (falta.isNotEmpty) {
      Sfx.bad();
      avisar(context, tr('moda_falta', {'p': _nomes(d.pede[falta.first])}), noAlto: true);
      return;
    }
    final primeira = Atelie.concluir(d.id);
    Recompensas.registrar('moda_look');
    final outro = await mostrarResultado(context,
        titulo: tr('moda_lindo'),
        msg: tr(primeira ? 'ganhou_3' : 'moda_de_novo'),
        estrelas: 3,
        ganhar: primeira ? 3 : 0,
        textoDeNovo: tr('moda_outro'));
    if (mounted) setState(() => _tela = outro ? _Tela.desafios : _Tela.menu);
  }

  static String _nomes(List<Peca> ps) => ps.map((p) => tr(p.chave)).join(' / ');

  void _voltar() {
    if (_tela == _Tela.menu || (widget.abrirLooks && _tela == _Tela.looks)) {
      Navigator.of(context).maybePop();
    } else {
      setState(() => _tela = _tela == _Tela.editor && desafio != null
          ? _Tela.desafios
          : widget.abrirLooks
              ? _Tela.looks
              : _Tela.menu);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _tela == _Tela.menu || (widget.abrirLooks && _tela == _Tela.looks),
        onPopInvokedWithResult: (pop, _) {
          if (!pop) _voltar();
        },
        child: TelaJogo(
          titulo: '👗 ${tr('moda')}',
          onVoltar: _voltar,
          child: switch (_tela) {
            _Tela.menu => _menu(),
            _Tela.desafios => _listaDesafios(),
            _Tela.editor => _editor(),
            _Tela.looks => _album(),
          },
        ),
      );

  Widget _menu() => Escolha<_Tela>(
        titulo: tr('moda_vamos'),
        opcoes: [
          Opcao(tr('moda_desafios'), '🎯', _Tela.desafios,
              sub: tr('moda_feitos', {'a': Atelie.feitos, 'b': desafios.length}), larga: true),
          Opcao(tr('moda_livre'), '🎨', _Tela.editor, sub: tr('moda_livre_sub'), larga: true),
          Opcao(tr('moda_looks'), '📒', _Tela.looks,
              sub: tr('moda_guardados', {'a': Atelie.looks().length, 'b': Atelie.maximo}), larga: true),
        ],
        onEscolha: (t) => t == _Tela.editor ? _livre() : setState(() => _tela = t),
      );

  Widget _listaDesafios() => Escolha<Desafio>(
        titulo: tr('moda_onde'),
        opcoes: [
          for (final d in desafios) Opcao(tr('moda_d_${d.id}'), d.icone, d, sub: Atelie.feito(d.id) ? '⭐⭐⭐' : null),
        ],
        // Começa só com a camiseta e a saia: ela procura o que falta.
        onEscolha: (d) => _editar(d, Look(look.quem, Look.inicial.roupa).tirar(Lugar.sapato)),
      );

  // ----- provador -----
  Widget _editor() => LayoutBuilder(builder: (_, box) {
        final alt = (box.maxHeight * .135).clamp(62.0, 104.0);
        return Column(children: [
          if (desafio case final d?) _pedido(d),
          Expanded(child: _espelho()),
          const SizedBox(height: 6),
          _cores(),
          const SizedBox(height: 6),
          _abas(),
          const SizedBox(height: 6),
          SizedBox(height: alt, child: _pecas(alt)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: BotaoFofo(
                key: const Key('moda_guardar'),
                cor: desafio == null ? Cores.pink : Colors.white,
                sombra: desafio == null ? Cores.pinkDark : Cores.lilac,
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                onTap: _guardar,
                child: _rotulo('📒 ${tr('moda_guardar')}', desafio == null ? Colors.white : Cores.ink),
              ),
            ),
            if (desafio != null) ...[
              const SizedBox(width: 10),
              Expanded(
                child: BotaoFofo(
                  key: const Key('moda_pronto'),
                  cor: Cores.pink,
                  sombra: Cores.pinkDark,
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                  onTap: _pronto,
                  child: _rotulo(tr('moda_pronto'), Colors.white),
                ),
              ),
            ],
          ]),
        ]);
      });

  Widget _rotulo(String s, Color cor) =>
      Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(s, style: fonte(17, color: cor))));

  Widget _pedido(Desafio d) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .85), borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          Expanded(
            child: Text('${d.icone} ${tr('moda_d_${d.id}')}', maxLines: 2, style: fonte(16).copyWith(height: 1.1)),
          ),
          for (final (i, op) in d.pede.indexed)
            Semantics(
              label: '${_nomes(op)}${d.tem(i, look) ? ' ✓' : ''}',
              child: Container(
                key: Key('moda_pede_$i'),
                width: 46,
                height: 42,
                margin: const EdgeInsets.only(left: 6),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: d.tem(i, look) ? const Color(0xFFDDF6D8) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: d.tem(i, look) ? Cores.green : Cores.lilac, width: 2),
                ),
                child: Stack(fit: StackFit.expand, children: [
                  CustomPaint(painter: PecaPainter(Vestida(op.first, op.first.corInicial))),
                  if (d.tem(i, look))
                    const Align(alignment: Alignment.bottomRight, child: Icon(Icons.check_circle, size: 17, color: Color(0xFF3E9E4F))),
                ]),
              ),
            ),
        ]),
      );

  Widget _espelho() => Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 50,
          child: Column(children: [
            for (final q in Personagem.values)
              Expanded(
                child: _bolinha(
                  key: Key('moda_quem_${q.name}'),
                  rotulo: q.nome,
                  marcada: look.quem == q,
                  onTap: () {
                    Sfx.pop();
                    _mudar(look.trocarQuem(q));
                  },
                  child: ClipOval(child: CustomPaint(size: Size.infinite, painter: _RostoPainter(q))),
                ),
              ),
            Expanded(
              child: Opacity(
                opacity: _antes.isEmpty ? .35 : 1,
                child: _bolinha(
                  key: const Key('moda_desfazer'),
                  rotulo: tr('moda_desfazer'),
                  onTap: () {
                    if (_antes.isEmpty) return;
                    Sfx.tap();
                    setState(() {
                      look = _antes.removeLast();
                      _sel = null;
                    });
                    _guardarRascunho();
                  },
                  child: const FittedBox(child: Padding(padding: EdgeInsets.all(5), child: Icon(Icons.undo_rounded, color: Cores.ink))),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(90), bottom: Radius.circular(22)),
              border: Border.all(color: const Color(0xFFFFC2DD), width: 4),
            ),
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
            child: Semantics(
              image: true,
              label: [look.quem.nome, for (final v in look.roupa.values) tr(v.peca.chave)].join(', '),
              child: CustomPaint(size: Size.infinite, painter: BonecaPainter(look)),
            ),
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 50,
          child: Column(children: [
            for (final e in Estampa.values)
              Expanded(
                child: _bolinha(
                  key: Key('moda_estampa_${e.name}'),
                  rotulo: tr('estampa_${e.name}'),
                  marcada: look.roupa[_sel]?.estampa == e && look.roupa[_sel]!.peca.estampavel,
                  onTap: () => _pintar(estampa: e),
                  child: CustomPaint(size: Size.infinite, painter: EstampaPainter(e, coresRoupa[look.roupa[_sel]?.cor ?? 5])),
                ),
              ),
          ]),
        ),
      ]);

  Widget _bolinha({required Key key, required String rotulo, required VoidCallback onTap, required Widget child, bool marcada = false}) =>
      Semantics(
        button: true,
        selected: marcada,
        label: rotulo,
        child: GestureDetector(
          key: key,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 46, maxHeight: 46),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: marcada ? Cores.ink : Cores.lilac, width: marcada ? 3 : 1.5),
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _cores() => SizedBox(
        height: 44,
        child: LayoutBuilder(builder: (_, b) {
          final w = max(44.0, b.maxWidth / coresRoupa.length);
          return ListView(scrollDirection: Axis.horizontal, children: [
            for (final (i, cor) in coresRoupa.indexed)
              Semantics(
                button: true,
                label: '${tr('moda_cor')} ${i + 1}',
                child: GestureDetector(
                  key: Key('moda_cor_$i'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _pintar(cor: i),
                  child: SizedBox(
                    width: w,
                    child: Center(
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: cor,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: look.roupa[_sel]?.cor == i ? Cores.ink : Colors.white, width: 3),
                          boxShadow: const [BoxShadow(color: Color(0x33000000), offset: Offset(0, 2))],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]);
        }),
      );

  Widget _abas() => Row(children: [
        for (final g in Gaveta.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: g == _gaveta,
              label: tr('gaveta_${g.name}'),
              child: GestureDetector(
                key: Key('moda_gaveta_${g.name}'),
                onTap: () {
                  Sfx.tap();
                  setState(() => _gaveta = g);
                },
                child: Container(
                  height: 42,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: g == _gaveta ? Cores.purple : Colors.white.withValues(alpha: .8),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: ExcludeSemantics(child: Text(g.icone, style: const TextStyle(fontSize: 21))),
                ),
              ),
            ),
          ),
      ]);

  Widget _pecas(double alt) => LayoutBuilder(builder: (_, b) {
        final ps = _gaveta.pecas;
        // Quando não cabem todas, a última aparece cortada: dá para ver que rola.
        final w = max(b.maxWidth / ps.length, b.maxWidth / 4.5);
        return ListView(key: PageStorageKey(_gaveta), scrollDirection: Axis.horizontal, children: [
          for (final p in ps)
            Semantics(
              button: true,
              selected: look.usa(p),
              label: tr(p.chave),
              child: GestureDetector(
                key: Key('moda_${p.name}'),
                onTap: () => tocarPeca(p),
                child: Container(
                  width: w - 6,
                  height: alt,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: look.usa(p) ? const Color(0xFFEDE8FF) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: look.usa(p) ? (_sel == p.lugar ? Cores.ink : Cores.purple) : Colors.white, width: 3),
                  ),
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: PecaPainter(look.usa(p) ? look.roupa[p.lugar]! : _usadas[p] ?? Vestida(p, p.corInicial)),
                  ),
                ),
              ),
            ),
        ]);
      });

  // ----- álbum de looks -----
  Widget _album() {
    final todos = Atelie.looks();
    if (todos.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(width: 150, height: 210, child: CustomPaint(painter: BonecaPainter(Look.inicial))),
            const SizedBox(height: 12),
            Text(tr('moda_vazio'), textAlign: TextAlign.center, style: fonte(18)),
            const SizedBox(height: 16),
            BotaoFofo(
              cor: Cores.pink,
              sombra: Cores.pinkDark,
              onTap: _livre,
              child: Text(tr('moda_livre'), style: fonte(18, color: Colors.white)),
            ),
          ]),
        ),
      );
    }
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 170, childAspectRatio: .72, crossAxisSpacing: 10, mainAxisSpacing: 10),
      itemCount: todos.length,
      itemBuilder: (_, i) => Semantics(
        button: true,
        label: '${tr('moda_looks')} ${i + 1}',
        child: GestureDetector(
          key: Key('moda_look_$i'),
          onTap: () => _verLook(i, todos[i]),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 4))],
            ),
            child: CustomPaint(size: Size.infinite, painter: BonecaPainter(todos[i])),
          ),
        ),
      ),
    );
  }

  Future<void> _verLook(int i, Look l) async {
    Sfx.tap();
    final acao = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        backgroundColor: Colors.white,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                child: AspectRatio(
                    aspectRatio: areaBoneca.width / areaBoneca.height,
                    child: CustomPaint(painter: BonecaPainter(l))),
              ),
              const SizedBox(height: 12),
              for (final (id, texto, cor, sombra, letra) in [
                ('quarto', '🛏️ ${tr('moda_ao_quarto')}', Cores.purple, Cores.purpleDark, Colors.white),
                ('mudar', '🎨 ${tr('moda_mudar')}', Colors.white, Cores.lilac, Cores.ink),
                ('apagar', '🗑️ ${tr('apagar')}', Colors.white, Cores.lilac, Cores.ink),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: BotaoFofo(
                    key: Key('look_$id'),
                    cor: cor,
                    sombra: sombra,
                    padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
                    onTap: () => Navigator.of(ctx).pop(id),
                    child: _rotulo(texto, letra),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (acao) {
      case 'quarto':
        Atelie.levarAoQuarto(l);
        Sfx.ok();
        if (widget.abrirLooks) {
          Navigator.of(context).pop();
        } else {
          avisar(context, tr('moda_no_quarto'), noAlto: true);
        }
      case 'mudar':
        _livre(l);
      case 'apagar':
        final sim = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text(tr('moda_apagar'), style: fonte(21)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('nao'), style: fonte(18, color: Cores.ink2))),
              TextButton(
                  key: const Key('apagar_sim'),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(tr('apagar'), style: fonte(18, color: Cores.pinkDark))),
            ],
          ),
        );
        if (sim != true || !mounted) return;
        Atelie.excluir(i);
        setState(() {});
    }
  }
}

class _RostoPainter extends CustomPainter {
  final Personagem q;
  const _RostoPainter(this.q);
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFFFE4F1));
    c.scale(s.width / 104);
    c.translate(52, 28);
    pintarBoneca(c, Look(q, const {}));
  }

  @override
  bool shouldRepaint(_RostoPainter o) => o.q != q;
}
