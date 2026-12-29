import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../familia/diario.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import 'regras.dart';

const _bichos = ['🐻', '🐰', '🐼', '🐸', '🦊', '🐨', '🐷', '🐱'];

const _coresIngrediente = {
  Ingrediente.queijo: Color(0xFFFFC928),
  Ingrediente.tomate: Color(0xFFE2503C),
  Ingrediente.azeitona: Color(0xFF6E8B3D),
  Ingrediente.cogumelo: Color(0xFFA98467),
};

/// Pizzaria da Julia: montar pizzas por frações e dar o troco.
class PizzariaDaJulia extends StatefulWidget {
  const PizzariaDaJulia({super.key});
  @override
  State<PizzariaDaJulia> createState() => PizzariaDaJuliaState();
}

enum _Etapa { pizza, igual, troco, tchau }

class PizzariaDaJuliaState extends State<PizzariaDaJulia> {
  NivelPizza? nivel;
  late Pedido pedido;
  List<String> _fila = [];
  int cliente = 0, dePrimeira = 0;
  var _etapa = _Etapa.pizza;
  List<Ingrediente?> pizza = [];
  Ingrediente _mao = Ingrediente.queijo;
  bool _errouPizza = false, _errouTroco = false, _faltou = false;
  List<int> bandeja = [];
  Timer? _timer;
  Set<String> _erradas = {}, _antes = {}; // frações erradas neste cliente e no anterior
  (Ingrediente, Fracao)? _igual; // fração mostrada ao lado da mais simples

  static int melhor(NivelPizza n) => Store.prefs.getInt('pizza_n_${n.name}') ?? 0;
  static List<String> get _rever => Store.prefs.getStringList('pizza_rever') ?? [];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int get _soma => bandeja.fold(0, (a, b) => a + b);

  void _comecar(NivelPizza n) {
    nivel = n;
    _fila = shuffled(_bichos).take(clientesPorPartida).toList();
    cliente = dePrimeira = 0;
    _chamar();
  }

  /// Uma fração que ela errou volta, mas não logo no cliente seguinte.
  Pedido _proximoPedido() {
    for (final f in shuffled(_rever.where((f) => !_antes.contains(f)))) {
      final p = novoPedido(nivel!, rng, com: f);
      if (p.tem(f)) return p;
    }
    return novoPedido(nivel!, rng);
  }

  void _chamar() => setState(() {
        _antes = _erradas;
        _erradas = {};
        pedido = _proximoPedido();
        pizza = List.filled(pedido.fatias, null);
        _etapa = _Etapa.pizza;
        _errouPizza = _errouTroco = _faltou = false;
        bandeja = [];
      });

  void _sair() {
    _timer?.cancel();
    setState(() => nivel = null);
  }

  void _fatia(int i) {
    if (_etapa != _Etapa.pizza) return;
    Sfx.pop();
    setState(() {
      pizza[i] = pizza[i] == _mao ? null : _mao;
      _faltou = false;
    });
  }

  void _servir() {
    if (_etapa != _Etapa.pizza) return;
    if (pizza.contains(null)) {
      Sfx.bad();
      setState(() => _faltou = true); // esquecer uma fatia não conta como erro
      return;
    }
    if (!pedido.confere(pizza)) {
      Sfx.bad();
      setState(() {
        _errouPizza = true;
        for (final (g, f) in pedido.itens) {
          if (pizza.where((x) => x == g).length != pedido.fatiasDe(g)) _erradas.add(f.chave);
        }
      });
      return;
    }
    // 2/4 e 1/2 lado a lado: na primeira vez que aparece e quando ela erra.
    final vistas = Store.prefs.getStringList('pizza_iguais') ?? [];
    final mostrar = pedido.itens.where((i) => i.$2.temIgual && (_erradas.contains(i.$2.chave) || !vistas.contains(i.$2.chave))).firstOrNull;
    if (mostrar == null) return _seguir();
    Sfx.ok();
    Store.prefs.setStringList('pizza_iguais', {...vistas, mostrar.$2.chave}.toList());
    setState(() {
      _igual = mostrar;
      _etapa = _Etapa.igual;
    });
  }

  /// Depois da pizza certa: o troco ou o próximo cliente.
  void _seguir() {
    if (pedido.temTroco) {
      Sfx.ok();
      setState(() => _etapa = _Etapa.troco);
    } else {
      _atendeu();
    }
  }

  void _darTroco() {
    if (_etapa != _Etapa.troco) return;
    if (_soma == pedido.troco) return _atendeu();
    Sfx.bad();
    setState(() => _errouTroco = true);
  }

  void _moeda(int m) {
    if (_etapa != _Etapa.troco || bandeja.length >= 12) return;
    Sfx.coin();
    setState(() => bandeja.add(m));
  }

  void _atendeu() {
    Sfx.win();
    if (!_errouPizza && !_errouTroco) dePrimeira++;
    Recompensas.registrar('pizza_cliente');
    Store.prefs.setStringList('pizza_rever', {
      ..._rever.where((f) => _erradas.contains(f) || !pedido.tem(f)),
      ..._erradas,
    }.toList());
    Diario.pedido(pedido, pizza: !_errouPizza, troco: !_errouTroco);
    // No último cliente, guarda já: sair antes da janela não perde as estrelas.
    if (cliente + 1 == clientesPorPartida) {
      final est = estrelasDaPartida(dePrimeira);
      Store.addEstrelas(est);
      if (est > melhor(nivel!)) Store.prefs.setInt('pizza_n_${nivel!.name}', est);
    }
    setState(() => _etapa = _Etapa.tchau);
    _timer = Timer(const Duration(milliseconds: 1300), () {
      if (cliente + 1 < clientesPorPartida) {
        cliente++;
        _chamar();
      } else {
        _fim();
      }
    });
  }

  Future<void> _fim() async {
    final n = nivel!;
    final deNovo = await mostrarResultado(
      context,
      titulo: tr('pizza_fim'),
      msg: tr('pizza_primeira', {'a': dePrimeira, 'b': clientesPorPartida}),
      estrelas: estrelasDaPartida(dePrimeira),
      ganhar: 0,
    );
    if (!mounted) return;
    deNovo ? _comecar(n) : _sair();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: nivel == null,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) _sair();
        },
        child: TelaJogo(
          titulo: '🍕 ${tr('pizza')}',
          fala: nivel == null ? tr('como_pizza') : _fala,
          onVoltar: nivel == null ? null : _sair,
          child: nivel == null
              ? Escolha<NivelPizza>(
                  titulo: tr('pizza_escolha'),
                  onEscolha: _comecar,
                  opcoes: [
                    Opcao(tr('pizza_aprendiz'), '🍕', NivelPizza.aprendiz, sub: '${tr('pizza_aprendiz_sub')}\n${estrelinhas(melhor(NivelPizza.aprendiz))}', larga: true),
                    Opcao(tr('pizza_cozinheira'), '👩‍🍳', NivelPizza.cozinheira, sub: '${tr('pizza_cozinheira_sub')}\n${estrelinhas(melhor(NivelPizza.cozinheira))}', larga: true),
                    Opcao(tr('pizza_chef'), '⭐', NivelPizza.chef, sub: '${tr('pizza_chef_sub')}\n${estrelinhas(melhor(NivelPizza.chef))}', larga: true),
                  ],
                )
              : _atendimento(),
        ),
      );

  Widget _atendimento() => Column(children: [
        Hud(children: [
          Flexible(
            child: FittedBox(
              child: Text(tr('pizza_cliente_n', {'a': cliente + 1, 'b': clientesPorPartida}), style: fonte(17)),
            ),
          ),
          const SizedBox(width: 8),
          Text('👍 $dePrimeira', style: fonte(17)),
        ]),
        _balao(),
        const SizedBox(height: 8),
        Expanded(
          child: switch (_etapa) {
            _Etapa.troco => _caixa(),
            _Etapa.igual => _comparacao(),
            _ => _forno(),
          },
        ),
        const SizedBox(height: 8),
        if (_etapa == _Etapa.troco) _moedas() else if (_etapa != _Etapa.igual) _ingredientes(),
        const SizedBox(height: 10),
        BotaoFofo(
          key: const Key('servir'),
          cor: Cores.pink,
          sombra: Cores.pinkDark,
          padding: const EdgeInsets.symmetric(vertical: 12),
          onTap: switch (_etapa) {
            _Etapa.troco => _darTroco,
            _Etapa.igual => _seguir,
            _ => _servir,
          },
          child: Center(
            child: Text(
                tr(switch (_etapa) {
                  _Etapa.troco => 'pizza_dar_troco',
                  _Etapa.igual => 'entendi',
                  _ => 'pizza_servir',
                }),
                style: fonte(20, color: Colors.white)),
          ),
        ),
      ]);

  String get _textoIgual => tr('pizza_igual', {'a': tr(_igual!.$2.chave), 'b': tr(_igual!.$2.reduzida.chave)});

  /// O que o cliente está dizendo, para ler em voz alta.
  String get _fala => switch (_etapa) {
        _Etapa.tchau => tr('pizza_obrigado'),
        _Etapa.igual => _textoIgual,
        _Etapa.troco => tr(_errouTroco ? 'pizza_ajuda_troco' : 'pizza_conta', {'a': pedido.preco, 'b': pedido.pago, 'n': pedido.troco}),
        _Etapa.pizza when _faltou => tr('pizza_falta'),
        _Etapa.pizza => '${tr(_errouPizza ? 'pizza_ajuda' : 'pizza_quero')} '
            '${[for (final (g, f) in pedido.itens) tr('voz_fatia', {'f': tr(f.chave), 'i': tr('ing_${g.name}')})].join(', ')}',
      };

  Widget _balao() {
    final Widget fala = switch (_etapa) {
      _Etapa.tchau => Text(tr('pizza_obrigado'), style: fonte(20)),
      _Etapa.igual => Text(_textoIgual, key: const Key('igual'), style: fonte(18)),
      _Etapa.troco => Text(
          _errouTroco
              ? tr('pizza_ajuda_troco', {'a': pedido.preco, 'b': pedido.pago, 'n': pedido.troco})
              : tr('pizza_conta', {'a': pedido.preco, 'b': pedido.pago}),
          key: const Key('conta'),
          style: fonte(17),
        ),
      _Etapa.pizza => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(tr(_faltou ? 'pizza_falta' : (_errouPizza ? 'pizza_ajuda' : 'pizza_quero')),
                style: fonte(15, w: FontWeight.w500, color: Cores.ink2)),
          ),
          for (final (g, f) in pedido.itens)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(children: [
                _FracaoTexto(f),
                const SizedBox(width: 8),
                SizedBox.square(dimension: 24, child: CustomPaint(painter: _IngredientePainter(g))),
                const SizedBox(width: 6),
                Text('${tr(f.chave)} · ${tr('ing_${g.name}')}', style: fonte(17)),
              ]),
            ),
        ]),
    };
    return SizedBox(
      height: 134,
      child: Row(children: [
        Text(_fila[cliente], style: const TextStyle(fontSize: 50)),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: (_errouPizza || _faltou) && _etapa == _Etapa.pizza || _errouTroco && _etapa == _Etapa.troco
                  ? const Color(0xFFFFF1C9)
                  : Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Align(alignment: Alignment.centerLeft, heightFactor: 1, child: fala),
          ),
        ),
      ]),
    );
  }

  Widget _forno() => LayoutBuilder(builder: (_, box) {
        final lado = min(min(box.maxWidth, box.maxHeight), 420.0);
        return Center(
          child: GestureDetector(
            key: const Key('pizza_toque'),
            onTapUp: (d) {
              final v = d.localPosition - Offset(lado / 2, lado / 2);
              if (v.distance > lado / 2) return;
              final a = (atan2(v.dy, v.dx) + pi / 2) % (2 * pi);
              _fatia((a / (2 * pi) * pizza.length).floor() % pizza.length);
            },
            child: AnimatedScale(
              scale: _etapa == _Etapa.tchau ? .9 : 1,
              duration: const Duration(milliseconds: 300),
              child: SizedBox.square(
                dimension: lado,
                child: CustomPaint(painter: _PizzaPainter([...pizza], _errouPizza ? pedido.modelo : null)),
              ),
            ),
          ),
        );
      });

  /// A mesma parte cortada de dois jeitos.
  Widget _comparacao() {
    final (g, f) = _igual!;
    Widget lado(Fracao x) => Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Flexible(
              child: AspectRatio(
                aspectRatio: 1,
                child: CustomPaint(painter: _PizzaPainter([for (var i = 0; i < x.d; i++) i < x.n ? g : null], null)),
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(children: [_FracaoTexto(x), const SizedBox(width: 8), Text(tr(x.chave), style: fonte(18))]),
            ),
          ]),
        );
    return Row(children: [
      lado(f),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text('=', style: fonte(40, w: FontWeight.w700))),
      lado(f.reduzida),
    ]);
  }

  Widget _ingredientes() => Row(children: [
        for (final g in Ingrediente.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: _mao == g,
              child: GestureDetector(
                key: Key('ing_${g.name}'),
                onTap: () {
                  Sfx.tap();
                  setState(() => _mao = g);
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
                  decoration: BoxDecoration(
                    color: _mao == g ? const Color(0xFFEDE8FF) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _mao == g ? Cores.purple : Colors.transparent, width: 3),
                  ),
                  child: Column(children: [
                    SizedBox.square(dimension: 32, child: CustomPaint(painter: _IngredientePainter(g))),
                    FittedBox(child: Text(tr('ing_${g.name}'), style: fonte(15))),
                  ]),
                ),
              ),
            ),
          ),
      ]);

  Widget _caixa() => Center(
        child: SingleChildScrollView(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFE9D3B4),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFC79A63), width: 4),
            ),
            child: Column(children: [
              Text(tr('pizza_troco_soma', {'n': _soma}), key: const Key('soma'), style: fonte(24, w: FontWeight.w700)),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 50),
                child: bandeja.isEmpty
                    ? Center(child: Text(tr('pizza_toque_moedas'), textAlign: TextAlign.center, style: fonte(16, w: FontWeight.w500)))
                    : Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
                        for (final (i, m) in bandeja.indexed)
                          _Moeda(m, 44, key: Key('tirar_$i'), onTap: () {
                            if (_etapa != _Etapa.troco) return;
                            Sfx.tap();
                            setState(() => bandeja.removeAt(i));
                          }),
                      ]),
              ),
              if (bandeja.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(tr('pizza_tirar'), textAlign: TextAlign.center, style: fonte(14, w: FontWeight.w400)),
              ],
            ]),
          ),
        ),
      );

  Widget _moedas() => Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        for (final m in moedasDe(nivel!)) _Moeda(m, 56, key: Key('moeda_$m'), onTap: () => _moeda(m)),
      ]);
}

class _FracaoTexto extends StatelessWidget {
  final Fracao f;
  const _FracaoTexto(this.f);
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 20,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${f.n}', style: fonte(14, w: FontWeight.w700).copyWith(height: 1.05)),
          Container(height: 2, color: Cores.ink),
          Text('${f.d}', style: fonte(14, w: FontWeight.w700).copyWith(height: 1.05)),
        ]),
      );
}

class _Moeda extends StatelessWidget {
  final int valor;
  final double tamanho;
  final VoidCallback onTap;
  const _Moeda(this.valor, this.tamanho, {super.key, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: tamanho,
            height: tamanho,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: valor >= 10 ? const Color(0xFFFFD75E) : (valor == 1 ? const Color(0xFFE8B98A) : const Color(0xFFDDE2EE)),
              border: Border.all(color: const Color(0xFF9A6A2A), width: 3),
              boxShadow: const [BoxShadow(color: Color(0x554A2C5A), offset: Offset(0, 3))],
            ),
            child: Text('$valor', style: fonte(tamanho * .42, w: FontWeight.w700)),
          ),
        ),
      );
}

void _pintarIngrediente(Canvas c, Ingrediente g, Offset o, double r) {
  Paint p(int cor) => Paint()..color = Color(cor);
  switch (g) {
    case Ingrediente.queijo:
      final quad = RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: r * 2, height: r * 1.7), Radius.circular(r * .4));
      c.drawRRect(quad, p(0xFFE09A00));
      c.drawRRect(quad.deflate(r * .14), p(0xFFFFE27A));
      c.drawCircle(o + Offset(-r * .35, -r * .2), r * .22, p(0xFFE8B021));
      c.drawCircle(o + Offset(r * .35, r * .25), r * .28, p(0xFFE8B021));
    case Ingrediente.tomate:
      c.drawCircle(o, r, p(0xFFC22F22));
      c.drawCircle(o, r * .78, p(0xFFFF7D66));
      for (var k = 0; k < 3; k++) {
        final a = k * 2 * pi / 3 - pi / 2;
        c.drawCircle(o + Offset(cos(a), sin(a)) * r * .4, r * .2, p(0xFFFFE0A0));
      }
    case Ingrediente.azeitona:
      c.drawCircle(o, r, p(0xFF4F6B22));
      c.drawCircle(o, r * .8, p(0xFF8FB04A));
      c.drawCircle(o, r * .36, p(0xFF3B2A20));
    case Ingrediente.cogumelo:
      c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(o.dx - r * .32, o.dy - r * .1, r * .64, r * 1.05), Radius.circular(r * .25)),
          p(0xFFD9BFA3));
      c.drawArc(Rect.fromCenter(center: o + Offset(0, r * .15), width: r * 2, height: r * 2.1), pi, pi, true, p(0xFF8A5E42));
      c.drawCircle(o + Offset(-r * .35, -r * .3), r * .17, p(0xFFF1DFCB));
      c.drawCircle(o + Offset(r * .25, -r * .45), r * .2, p(0xFFF1DFCB));
  }
}

class _IngredientePainter extends CustomPainter {
  final Ingrediente g;
  _IngredientePainter(this.g);
  @override
  void paint(Canvas c, Size s) => _pintarIngrediente(c, g, s.center(Offset.zero), s.width * .44);
  @override
  bool shouldRepaint(_IngredientePainter o) => o.g != g;
}

class _PizzaPainter extends CustomPainter {
  final List<Ingrediente?> fatias;
  final List<Ingrediente>? modelo; // aro em volta com o que foi pedido
  _PizzaPainter(this.fatias, this.modelo);

  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero), raio = s.width / 2, volta = 2 * pi / fatias.length;
    Offset em(double a, double r) => o + Offset(cos(a), sin(a)) * r;
    final borda = raio * .87, massa = raio * .78;
    c.drawCircle(o + Offset(0, raio * .04), borda, Paint()..color = const Color(0x334A2C5A));
    c.drawCircle(o, borda, Paint()..color = const Color(0xFFD9964A));
    c.drawCircle(o, massa, Paint()..color = const Color(0xFFF9E3B4));

    final area = Rect.fromCircle(center: o, radius: massa);
    for (final (i, g) in fatias.indexed) {
      if (g == null) continue;
      final a = i * volta - pi / 2;
      c.drawArc(area, a, volta, true, Paint()..color = Color.lerp(_coresIngrediente[g], const Color(0xFFFFF0C8), .5)!);
      // Os pedacinhos seguem oitavos, também quando a fatia é um quarto.
      final partes = 8 ~/ fatias.length, passo = volta / partes;
      for (var k = 0; k < partes; k++) {
        for (final (r, d) in const [(.42, 0.0), (.72, -.2), (.76, .2)]) {
          _pintarIngrediente(c, g, em(a + (k + .5) * passo + d, massa * r), raio * .068);
        }
      }
    }
    final corte = Paint()
      ..color = const Color(0xFFB9793A)
      ..strokeWidth = raio * .018
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < fatias.length; i++) {
      c.drawLine(o, em(i * volta - pi / 2, massa), corte);
    }

    final m = modelo;
    if (m == null) return;
    final aro = Rect.fromCircle(center: o, radius: raio * .94);
    for (final (i, g) in m.indexed) {
      final a = i * volta - pi / 2;
      c.drawArc(aro, a + .03, volta - .06, false, Paint()
        ..color = _coresIngrediente[g]!
        ..style = PaintingStyle.stroke
        ..strokeWidth = raio * .11);
      _pintarIngrediente(c, g, em(a + volta / 2, raio * .94), raio * .05);
    }
  }

  @override
  bool shouldRepaint(_PizzaPainter o) => true;
}
