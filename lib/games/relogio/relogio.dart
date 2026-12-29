import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../familia/diario.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import 'regras.dart';

/// Para onde a coruja vai: desenho e nome.
const _lugares = [
  ('🏫', 'escola'), ('🎂', 'rel_festa'), ('📚', 'rel_biblioteca'), ('🌳', 'rel_parque'), //
  ('👵', 'rel_vovo'), ('🎬', 'rel_cinema'), ('🏖️', 'rel_praia'), ('🎭', 'rel_teatro'),
];

const _corHora = Color(0xFFD23F7E), _corMinuto = Cores.purpleDark;

/// Relógio da Coruja: girar os ponteiros para ela chegar na hora certa.
class RelogioDaCoruja extends StatefulWidget {
  const RelogioDaCoruja({super.key});
  @override
  State<RelogioDaCoruja> createState() => RelogioDaCorujaState();
}

class RelogioDaCorujaState extends State<RelogioDaCoruja> {
  NivelRelogio? nivel;
  List<int> horas = [];
  List<(String, String)> _viagens = [];
  int viagem = 0, dePrimeira = 0;
  int agora = 0; // o que o relógio dela mostra
  bool errou = false, chegou = false;
  int? _mostrava; // a hora errada, para explicar
  Timer? _timer;

  bool _naHora = true; // qual ponteiro o dedo pegou
  double _solto = 0, _angulo = 0; // posição do ponteiro antes de encaixar

  static int melhor(NivelRelogio n) => Store.prefs.getInt('relogio_n_${n.name}') ?? 0;
  int get alvo => horas[viagem];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _comecar(NivelRelogio n) {
    nivel = n;
    horas = novasHoras(n, rng);
    _viagens = shuffled(_lugares).take(viagensPorPartida).toList();
    viagem = dePrimeira = 0;
    _preparar();
  }

  void _preparar() => setState(() {
        // começa numa hora cheia diferente da certa
        agora = (alvo ~/ 60 + rand(2, 10)) % 12 * 60;
        errou = chegou = false;
        _mostrava = null;
      });

  void _sair() {
    _timer?.cancel();
    setState(() => nivel = null);
  }

  void _mudar(int t) {
    if (t % volta == agora) return;
    setState(() => agora = t % volta);
  }

  void _passo(int minutos) {
    if (chegou) return;
    Sfx.tap();
    _mudar(agora + minutos);
  }

  static double _dif(double a, double b) => (a - b + 3 * pi) % (2 * pi) - pi;

  void _pegar(Offset v, double raio) {
    if (chegou) return;
    _angulo = atan2(v.dx, -v.dy);
    final dh = _dif(_angulo, agora / volta * 2 * pi), dm = _dif(_angulo, agora % 60 / 60 * 2 * pi);
    _naHora = nivel == NivelRelogio.cheias ||
        ((dh.abs() - dm.abs()).abs() < .2 ? v.distance < raio * .5 : dh.abs() < dm.abs());
    // o ponteiro vem até o dedo
    _solto = _naHora ? agora + dh / (2 * pi) * volta : agora + dm / (2 * pi) * 60;
    _encaixar();
  }

  void _girar(Offset v) {
    if (chegou) return;
    final a = atan2(v.dx, -v.dy);
    _solto += _dif(a, _angulo) / (2 * pi) * (_naHora ? volta : 60);
    _angulo = a;
    _encaixar();
  }

  void _encaixar() {
    final m = agora % 60, p = nivel!.passo;
    if (!_naHora) return _mudar((_solto / p).round() * p);
    // com a resposta em clarinho, encostar nela vale a hora dela (11:30 fica entre o 11 e o 12)
    final falta = (_solto - alvo + volta / 2) % volta - volta / 2;
    _mudar(errou && falta.abs() < 25 ? alvo ~/ 60 * 60 + m : ((_solto - m) / 60).round() * 60 + m);
  }

  void _conferir() {
    if (chegou) return;
    if (agora != alvo) {
      Sfx.bad();
      if (!errou) Diario.hora(nivel!.name, false);
      setState(() {
        errou = true;
        _mostrava = agora;
      });
      return;
    }
    Sfx.win();
    if (!errou) {
      dePrimeira++;
      Diario.hora(nivel!.name, true);
    }
    Recompensas.registrar('relogio_hora');
    final ultima = viagem + 1 == viagensPorPartida;
    if (ultima) {
      final est = estrelasRelogio(dePrimeira); // guarda já, mesmo que ela volte antes da janela
      Store.addEstrelas(est);
      if (est > melhor(nivel!)) Store.prefs.setInt('relogio_n_${nivel!.name}', est);
    }
    setState(() => chegou = true);
    _timer = Timer(const Duration(milliseconds: 1500), () {
      if (ultima) {
        _fim();
      } else {
        viagem++;
        _preparar();
      }
    });
  }

  Future<void> _fim() async {
    final n = nivel!;
    final deNovo = await mostrarResultado(
      context,
      titulo: tr('rel_fim'),
      msg: tr('pizza_primeira', {'a': dePrimeira, 'b': viagensPorPartida}),
      estrelas: estrelasRelogio(dePrimeira),
      ganhar: 0,
    );
    if (!mounted) return;
    deNovo ? _comecar(n) : _sair();
  }

  String get _fala => chegou
      ? tr('rel_chegou')
      : _mostrava != null
          ? tr('rel_ajuda', {'a': porExtenso(_mostrava!), 'b': porExtenso(alvo)})
          : '${tr(_viagens[viagem].$2)}: ${porExtenso(alvo)}';

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: nivel == null,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) _sair();
        },
        child: TelaJogo(
          titulo: '🦉 ${tr('relogio')}',
          fala: nivel == null ? tr('como_relogio') : _fala,
          onVoltar: nivel == null ? null : _sair,
          child: nivel == null
              ? Escolha<NivelRelogio>(
                  titulo: tr('rel_escolha'),
                  onEscolha: _comecar,
                  opcoes: [
                    for (final (n, icone) in const [(NivelRelogio.cheias, '🕒'), (NivelRelogio.meias, '🕞'), (NivelRelogio.cinco, '⏰')])
                      Opcao(tr('rel_${n.name}'), icone, n, sub: '${tr('rel_${n.name}_sub')}\n${estrelinhas(melhor(n))}', larga: true),
                  ],
                )
              : _jogo(),
        ),
      );

  Widget _jogo() => LayoutBuilder(builder: (_, box) => _partida(box.maxHeight < 500));

  /// Em tela [baixa] o que fica em volta encolhe, para o relógio não encolher.
  Widget _partida(bool baixa) => Column(children: [
        _caminho(baixa ? 50 : 62),
        const SizedBox(height: 6),
        _pedido(baixa ? 62 : 78),
        const SizedBox(height: 6),
        Expanded(child: _relogio()),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _ajuste('hora', tr('rel_hora'), _corHora, 60)),
          if (nivel != NivelRelogio.cheias) ...[
            const SizedBox(width: 10),
            Expanded(child: _ajuste('minuto', tr('rel_minutos'), _corMinuto, nivel!.passo)),
          ],
        ]),
        const SizedBox(height: 10),
        BotaoFofo(
          key: const Key('pronto'),
          cor: Cores.pink,
          sombra: Cores.pinkDark,
          padding: const EdgeInsets.symmetric(vertical: 12),
          somAoTocar: false,
          onTap: _conferir,
          child: Center(child: Text(tr('rel_pronto'), style: fonte(20, color: Colors.white))),
        ),
      ]);

  /// Os lugares do passeio, com a coruja voando de um para o outro.
  Widget _caminho(double altura) => Container(
        height: altura,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(color: const Color(0xFF3B3470), borderRadius: BorderRadius.circular(20)),
        child: Stack(children: [
          Align(
            alignment: Alignment.bottomCenter,
            child: Row(children: [
              for (final (i, l) in _viagens.indexed)
                Expanded(
                  child: Opacity(
                    opacity: i <= viagem ? 1 : .55,
                    child: Text(l.$1, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, height: 1.3)),
                  ),
                ),
            ]),
          ),
          AnimatedAlign(
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeInOut,
            // antes de chegar, a coruja fica no meio do caminho
            alignment: Alignment(((viagem + (chegou ? .5 : 0)) / viagensPorPartida * 2 - 1).clamp(-1, 1), -1),
            child: FractionallySizedBox(
              widthFactor: 1 / viagensPorPartida,
              child: Text('🦉', textAlign: chegou ? TextAlign.center : TextAlign.left, style: const TextStyle(fontSize: 24, height: 1.2)),
            ),
          ),
        ]),
      );

  Widget _pedido(double altura) {
    final (icone, lugar) = _viagens[viagem];
    return Container(
      width: double.infinity,
      height: altura,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: chegou ? const Color(0xFFDDF7E6) : (_mostrava != null ? const Color(0xFFFFF1C9) : Colors.white),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(children: [
        Text(icone, style: const TextStyle(fontSize: 34)),
        const SizedBox(width: 10),
        Expanded(
          child: _mostrava != null && !chegou
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: LayoutBuilder(
                    builder: (_, b) => FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: max(b.maxWidth, 230),
                        child: Text(tr('rel_ajuda', {'a': digital(_mostrava!), 'b': digital(alvo)}), key: const Key('ajuda'), style: fonte(16, w: FontWeight.w500)),
                      ),
                    ),
                  ),
                )
              : Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FittedBox(fit: BoxFit.scaleDown, child: Text(chegou ? tr('rel_chegou') : tr(lugar), style: fonte(18))),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(porExtenso(alvo), style: fonte(16, w: FontWeight.w400, color: Cores.ink2))),
                ]),
        ),
        const SizedBox(width: 8),
        Text(digital(alvo), key: const Key('alvo'), style: fonte(32, w: FontWeight.w700, color: _corMinuto)),
      ]),
    );
  }

  Widget _relogio() => LayoutBuilder(builder: (_, box) {
        final lado = min(min(box.maxWidth, box.maxHeight), 460.0), centro = Offset(lado / 2, lado / 2);
        return Center(
          child: Semantics(
            label: digital(agora),
            child: GestureDetector(
              key: const Key('relogio'),
              onPanDown: (d) => _pegar(d.localPosition - centro, lado / 2),
              onPanUpdate: (d) => _girar(d.localPosition - centro),
              child: CustomPaint(
                size: Size.square(lado),
                painter: _RelogioPainter(agora, errou && !chegou ? alvo : null, nivel == NivelRelogio.cinco),
              ),
            ),
          ),
        );
      });

  Widget _ajuste(String id, String nome, Color cor, int minutos) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          _mais('${id}_menos', '−', '$nome −', cor, -minutos),
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Text(nome, style: fonte(17, color: cor)))),
          _mais('${id}_mais', '+', '$nome +', cor, minutos),
        ]),
      );

  Widget _mais(String id, String sinal, String nome, Color cor, int minutos) => Semantics(
        button: true,
        label: nome,
        excludeSemantics: true,
        child: GestureDetector(
          key: Key(id),
          behavior: HitTestBehavior.opaque,
          onTap: () => _passo(minutos),
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(14)),
            child: Text(sinal, style: fonte(26, color: Colors.white).copyWith(height: 1)),
          ),
        ),
      );
}

class _RelogioPainter extends CustomPainter {
  final int t;
  final int? certo; // ponteiros clarinhos na hora certa, depois de um erro
  final bool minutos;
  _RelogioPainter(this.t, this.certo, this.minutos);

  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero), r = s.width / 2;
    Offset em(double volta, double d) => o + Offset(sin(volta * 2 * pi), -cos(volta * 2 * pi)) * d;
    c.drawCircle(o + Offset(0, r * .03), r * .97, Paint()..color = const Color(0x334A2C5A));
    c.drawCircle(o, r * .97, Paint()..color = const Color(0xFFB79CF2));
    c.drawCircle(o, r * .88, Paint()..color = Colors.white);

    void texto(String x, Offset p, double tam, Color cor) {
      final tp = TextPainter(text: TextSpan(text: x, style: fonte(tam, color: cor)), textDirection: TextDirection.ltr)..layout();
      tp.paint(c, p - Offset(tp.width / 2, tp.height / 2));
    }

    for (var m = 0; m < 60; m++) {
      final cheia = m % 5 == 0;
      c.drawCircle(em(m / 60, r * .84), r * (cheia ? .018 : .008), Paint()..color = Cores.ink2);
    }
    for (var h = 1; h <= 12; h++) {
      texto('$h', em(h / 12, r * .7), r * .17, Cores.ink);
      // os minutos ficam no aro, só no nível de 5 em 5
      if (minutos) texto('${h * 5 % 60}'.padLeft(2, '0'), em(h / 12, r * .925), r * .085, Cores.ink);
    }

    void ponteiros(int x, double alfa) {
      void linha(double giro, double tam, double larg, Color cor) => c.drawLine(
          em(giro + .5, r * .08),
          em(giro, r * tam),
          Paint()
            ..color = cor.withValues(alpha: alfa)
            ..strokeWidth = r * larg
            ..strokeCap = StrokeCap.round);
      linha(x / volta, .4, .085, _corHora);
      linha(x % 60 / 60, .6, .055, _corMinuto);
    }

    if (certo case final x?) ponteiros(x, .28);
    ponteiros(t, 1);
    c.drawCircle(o, r * .065, Paint()..color = Cores.gold);
  }

  @override
  bool shouldRepaint(_RelogioPainter a) => a.t != t || a.certo != certo || a.minutos != minutos;
}
