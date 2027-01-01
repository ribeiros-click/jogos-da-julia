import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../conforto.dart';
import '../../i18n.dart';
import '../../nomes.dart';
import '../../recompensas/telas.dart';
import 'brincadeiras.dart';
import 'cuidados.dart';
import 'desenho.dart';
import 'gestos.dart';
import 'palco.dart';
import 'regras.dart';
import 'treino.dart';

enum _Tela { amigos, casa, comer, banho, dormir, brincar, bola, esconde, bolhas, truques, treino, enfeites }

/// Meu Bichinho: cuidar, brincar e ensinar truques. Ele nunca adoece nem vai embora.
class MeuBichinho extends StatefulWidget {
  const MeuBichinho({super.key});
  @override
  State<MeuBichinho> createState() => MeuBichinhoState();
}

class MeuBichinhoState extends State<MeuBichinho> {
  final b = Bichinhos.ler();
  late _Tela _tela = b.atual == null ? _Tela.amigos : _Tela.casa;
  int _truque = 0, _ganhou = 0;

  @override
  void initState() {
    super.initState();
    if (b.atual != null) b.salvar(); // marca a visita de hoje
  }

  void _ir(_Tela t) => setState(() {
        _tela = t;
        if (t != _Tela.casa) _ganhou = 0;
      });

  void _voltar() => _ir(switch (_tela) {
        _Tela.bola || _Tela.esconde || _Tela.bolhas => _Tela.brincar,
        _Tela.treino => _Tela.truques,
        _ => _Tela.casa,
      });

  Future<void> _cuidou(Cuidado c) async {
    setState(() {
      _ganhou = b.cuidar(c);
      b.saudade = false;
      _tela = _Tela.casa;
    });
    Sfx.ok();
    await mostrarNovidades(context);
  }

  Future<void> _adotar(Especie e) async {
    if (!b.todos.containsKey(e)) {
      final n = await pedirNome(context, tr('bic_nome'), '', dica: tr('bic_${e.name}'), max: 12);
      if (n == null || !mounted) return;
      b.adotar(e, n.trim().isEmpty ? tr('bic_${e.name}') : n.trim());
      Sfx.coin();
    } else {
      b.adotar(e, '');
    }
    _ir(_Tela.casa);
  }

  Future<void> _trocarNome() async {
    final f = b.filhote!, n = await pedirNome(context, tr('bic_nome'), f.nome, max: 12);
    if (n == null || n.trim().isEmpty || !mounted) return;
    setState(() => f.nome = n.trim());
    b.salvar();
  }

  @override
  Widget build(BuildContext context) {
    final raiz = _tela == _Tela.casa || b.atual == null;
    return PopScope(
      canPop: raiz,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) _voltar();
      },
      child: TelaJogo(
        titulo: '🐾 ${tr('bicho')}',
        fala: tr('como_bicho'),
        onVoltar: raiz ? null : _voltar,
        child: switch (_tela) {
          _Tela.amigos => _amigos(),
          _Tela.casa => _Casa(b, _ganhou, _ir, _trocarNome, key: ValueKey(b.atual)),
          _Tela.comer => HoraDeComer(b, () => _cuidou(Cuidado.comer)),
          _Tela.banho => HoraDoBanho(b, () => _cuidou(Cuidado.banho)),
          _Tela.dormir => HoraDeDormir(b, () => _cuidou(Cuidado.dormir)),
          _Tela.brincar => Escolha<_Tela>(titulo: tr('bic_de_que', {'b': b.filhote!.nome}), onEscolha: _ir, opcoes: [
              Opcao(tr('bic_bola'), '🎾', _Tela.bola),
              Opcao(tr('bic_esconde'), '👀', _Tela.esconde),
              Opcao(tr('bic_bolhas'), '🫧', _Tela.bolhas, larga: true),
            ]),
          _Tela.bola => BuscarBola(b, () => _cuidou(Cuidado.brincar)),
          _Tela.esconde => EscondeEsconde(b, () => _cuidou(Cuidado.brincar)),
          _Tela.bolhas => BolhasDeSabao(b, () => _cuidou(Cuidado.brincar)),
          _Tela.truques => _truques(),
          _Tela.treino => Treino(b, _truque, () => _ir(_Tela.truques)),
          _Tela.enfeites => _Enfeites(b),
        },
      ),
    );
  }

  Widget _amigos() => SingleChildScrollView(
        child: Column(children: [
          Recado(tr(b.todos.isEmpty ? 'bic_escolha' : 'bic_amigos_dica')),
          for (var i = 0; i < 6; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(spacing: 12, children: [
                for (final e in Especie.values.sublist(i, i + 2))
                  Expanded(
                    child: BotaoFofo(
                      key: Key('bic_${e.name}'),
                      sombra: Cores.confete[e.index % Cores.confete.length],
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                      onTap: () => _adotar(e),
                      child: Center(
                        child: Column(children: [
                          FiguraFilhote(e, tamanho: 112),
                          Text(b.todos[e]?.nome ?? tr('bic_${e.name}'), overflow: TextOverflow.ellipsis, style: fonte(19)),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
        ]),
      );

  Widget _truques() {
    final f = b.filhote!;
    return Column(children: [
      Recado(tr('bic_truques_dica', {'n': f.sabidos.length})),
      Expanded(
        child: LayoutBuilder(
          builder: (_, box) => GridView.count(
            crossAxisCount: box.maxWidth > 560 ? 4 : 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: .86,
            children: [
              for (var i = 0; i < totalTruques; i++)
                Opacity(
                  opacity: i < f.liberados ? 1 : .5,
                  child: BotaoFofo(
                    key: Key('bic_truque_$i'),
                    cor: f.sabe(i) ? const Color(0xFFFFF3CF) : Colors.white,
                    padding: const EdgeInsets.all(8),
                    onTap: () {
                      if (i >= f.liberados) return avisar(context, tr('bic_preso', {'n': i}));
                      _truque = i;
                      _ir(_Tela.treino);
                    },
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(children: [
                        Expanded(child: CustomPaint(size: Size.infinite, painter: _Gesto(i))),
                        FittedBox(fit: BoxFit.scaleDown, child: Text(nomeTruque(i), style: fonte(16))),
                        Text(f.sabe(i) ? '✅' : (i < f.liberados ? '🐾 ${f.truques[i]}/$vezesParaAprender' : '🔒'), style: fonte(14, color: Cores.ink2)),
                      ]),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ]);
  }
}

class _Gesto extends CustomPainter {
  final int i;
  _Gesto(this.i);
  @override
  void paint(Canvas c, Size s) {
    final lado = s.shortestSide * .7, o = Offset((s.width - lado) / 2, (s.height - lado) / 2), d = desenhosTruque[i];
    final p = Path()..moveTo(o.dx + d.first.dx * lado, o.dy + d.first.dy * lado);
    for (final q in d.skip(1)) {
      p.lineTo(o.dx + q.dx * lado, o.dy + q.dy * lado);
    }
    c.drawPath(
        p,
        Paint()
          ..color = Cores.purple
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    c.drawCircle(o + d.first * lado, 6, Paint()..color = const Color(0xFF6BCB77));
  }

  @override
  bool shouldRepaint(_Gesto o) => o.i != i;
}

/// O filhote em casa: o que ele quer, os corações e os botões.
class _Casa extends StatefulWidget {
  final Bichinhos b;
  final int ganhou;
  final ValueChanged<_Tela> ir;
  final VoidCallback nome;
  const _Casa(this.b, this.ganhou, this.ir, this.nome, {super.key});
  @override
  State<_Casa> createState() => _CasaState();
}

class _CasaState extends PalcoState<_Casa> {
  final List<Offset> _traco = [];
  int? _fazendo;
  double _desde = -9, _carinho = -9;
  late double _feliz = widget.ganhou > 0 || widget.b.saudade ? 1.6 : 0;

  @override
  void initState() {
    super.initState();
    if (_feliz > 0) brilhar('❤️', n: widget.b.saudade ? 10 : 3 * widget.ganhou);
  }

  void _gesto() {
    final t = reconhecer(_traco, widget.b.filhote!.sabidos);
    _traco.clear();
    if (t == null || _fazendo != null) return;
    Sfx.jump();
    Conforto.acerto();
    _fazendo = t;
    _desde = tempo;
  }

  void _tocar() {
    Sfx.pop();
    _carinho = tempo;
    brilhar('💕', n: 2);
  }

  @override
  void passo(double dt) {
    _feliz -= dt;
    if (_fazendo != null && tempo - _desde > duracaoTruque) _fazendo = null;
  }

  String get _fala {
    final f = widget.b.filhote!, n = {'b': f.nome};
    if (_fazendo != null) return '${nomeTruque(_fazendo!)}!';
    if (widget.b.saudade) return tr('bic_saudade', n);
    if (widget.ganhou > 0 && tempo < 3.5) return tr('bic_obrigado', {'n': widget.ganhou});
    return tr('bic_quer_${widget.b.pedido.name}', n);
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.b.filhote!, t = _fazendo, p = (tempo - _desde) / duracaoTruque;
    final pose = t != null
        ? poseTruque(t, p.clamp(0, 1))
        : _feliz > 0
            ? poseFeliz(tempo)
            : tempo - _carinho < .8
                ? const Pose(cabeca: .15, olhos: 0, esquerdo: .5, direito: .5)
                : parado;
    final topo = Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Row(children: [
        Expanded(
          child: GestureDetector(
            onTap: widget.nome,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${f.nome} ✏️', overflow: TextOverflow.ellipsis, style: fonte(19)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('${'❤️' * f.coracoesCheios}${'🤍' * (coracoes - f.coracoesCheios)}  ${tr('bic_amizade', {'n': f.amizade + 1})}',
                    key: const Key('bic_coracoes'), style: fonte(15, w: FontWeight.w500, color: Cores.ink2)),
              ),
            ]),
          ),
        ),
        BotaoFofo(
          key: const Key('bic_amigos'),
          nome: tr('bic_amigos'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          onTap: () => widget.ir(_Tela.amigos),
          child: Text('🏠 ${widget.b.todos.length}/6', style: fonte(17)),
        ),
      ]),
    );
    final cena = GestureDetector(
      key: const Key('bic_casa'),
      behavior: HitTestBehavior.opaque,
      onTap: _tocar,
      onPanStart: (d) => _traco
        ..clear()
        ..add(d.localPosition),
      onPanUpdate: (d) => _traco.add(d.localPosition),
      onPanEnd: (_) => _gesto(),
      onPanCancel: _traco.clear,
      child: palco(widget.b, pose, frente: (c, s) {
        if (t != null) extrasDoTruque(c, s, t, p);
        if (_traco.length < 2) return;
        final l = Path()..moveTo(_traco.first.dx, _traco.first.dy);
        for (final o in _traco.skip(1)) {
          l.lineTo(o.dx, o.dy);
        }
        c.drawPath(
            l,
            Paint()
              ..color = Cores.pink.withValues(alpha: .7)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 9
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round);
      }),
    );
    Widget botao(_Tela para, String icone, String chave, Cuidado? c) => Expanded(
          child: BotaoFofo(
            key: Key(chave),
            cor: c == widget.b.pedido && c != null ? const Color(0xFFFFE59A) : Colors.white,
            sombra: c == widget.b.pedido && c != null ? Cores.gold : Cores.lilac,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
            onTap: () => widget.ir(para),
            child: Center(
              child: Column(children: [
                Text(icone, style: const TextStyle(fontSize: 27)),
                FittedBox(fit: BoxFit.scaleDown, child: Text(tr(chave), style: fonte(15))),
              ]),
            ),
          ),
        );
    final botoes = Column(mainAxisSize: MainAxisSize.min, spacing: 8, children: [
      Row(spacing: 8, children: [
        botao(_Tela.comer, '🍎', 'bic_comer', Cuidado.comer),
        botao(_Tela.banho, '🛁', 'bic_banho', Cuidado.banho),
        botao(_Tela.dormir, '🌙', 'bic_dormir', Cuidado.dormir),
      ]),
      Row(spacing: 8, children: [
        botao(_Tela.brincar, '🎾', 'bic_brincar', Cuidado.brincar),
        botao(_Tela.truques, '🎓', 'bic_truques', null),
        botao(_Tela.enfeites, '🎀', 'bic_enfeites', null),
      ]),
    ]);
    return LayoutBuilder(
      builder: (_, box) => box.maxWidth > box.maxHeight
          ? Row(spacing: 14, children: [
              Expanded(child: cena),
              Expanded(child: Center(child: SingleChildScrollView(child: Column(children: [topo, Recado(_fala), botoes])))),
            ])
          : Column(children: [topo, Recado(_fala), Expanded(child: cena), const SizedBox(height: 10), botoes]),
    );
  }
}

/// A lojinha: os enfeites custam estrelas e servem em todos os filhotes.
class _Enfeites extends StatefulWidget {
  final Bichinhos b;
  const _Enfeites(this.b);
  @override
  State<_Enfeites> createState() => _EnfeitesState();
}

class _EnfeitesState extends PalcoState<_Enfeites> {
  double _feliz = -9;

  Future<void> _tocar(Enfeite e) async {
    final b = widget.b;
    if (b.comprados.contains(e)) {
      Sfx.tap();
      return setState(() => b.vestir(e));
    }
    if (Store.estrelas.value < e.preco) return avisar(context, tr('quarto_faltam', {'n': e.preco - Store.estrelas.value}), noAlto: true);
    final sim = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        content: Column(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
          FiguraEnfeite(e, tamanho: 110),
          Text(tr('quarto_trocar', {'n': e.preco}), textAlign: TextAlign.center, style: fonte(18, w: FontWeight.w400, color: Cores.ink2)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('nao'), style: fonte(18, color: Cores.ink2))),
          TextButton(key: const Key('bic_comprar'), onPressed: () => Navigator.pop(ctx, true), child: Text(tr('quarto_quero'), style: fonte(18, color: Cores.pinkDark))),
        ],
      ),
    );
    if (sim != true || !mounted || !b.comprar(e)) return;
    Sfx.coin();
    brilhar('✨');
    _feliz = tempo;
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.b;
    final cena = palco(b, tempo - _feliz < 1.2 ? poseFeliz(tempo) : parado);
    final loja = LayoutBuilder(
      builder: (_, box) => GridView.count(
        crossAxisCount: (box.maxWidth / 96).floor().clamp(3, 6),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: .88,
        children: [
          for (final e in Enfeite.values)
            () {
              final tem = b.comprados.contains(e), usa = b.usando[e.onde] == e;
              return BotaoFofo(
                key: Key('enf_${e.name}'),
                nome: tr('bic_enf_${e.name}'),
                cor: usa ? const Color(0xFFEDE8FF) : Colors.white,
                sombra: usa ? Cores.purple : Cores.lilac,
                padding: const EdgeInsets.all(6),
                somAoTocar: false,
                onTap: () => _tocar(e),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Expanded(child: FittedBox(child: FiguraEnfeite(e))),
                    Text(tem ? (usa ? '✅' : '👆') : '⭐ ${e.preco}', style: fonte(16)),
                  ]),
                ),
              );
            }(),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (_, box) => box.maxWidth > box.maxHeight
          ? Row(spacing: 14, children: [Expanded(child: cena), Expanded(child: loja)])
          : Column(spacing: 12, children: [Expanded(flex: 5, child: cena), Expanded(flex: 6, child: loja)]),
    );
  }
}
