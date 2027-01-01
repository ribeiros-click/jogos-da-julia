import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../conforto.dart';
import '../../i18n.dart';
import '../../nomes.dart';
import '../../recompensas/recompensas.dart';
import '../mapa_fases.dart';
import 'desenho.dart';
import 'regras.dart';

const trechosGolfe = [
  TrechoMapa('🌷', 'gol_campo1', 1, 9, Color(0xFFE6F7E4), Color(0xFF3E9E4F)),
  TrechoMapa('🏖️', 'gol_campo2', 10, 18, Color(0xFFFFF4D6), Color(0xFFB07A10)),
  TrechoMapa('⛄', 'gol_campo3', 19, 27, Color(0xFFE3F3FC), Color(0xFF3F8FCC)),
  TrechoMapa('🍭', 'gol_campo4', 28, 36, Color(0xFFFDEAF3), Color(0xFFCB5590)),
];

enum _Tela { escolha, mapa, campos, jogo, cartao }

/// Mini Golfe: puxar para trás, mirar e soltar.
class MiniGolfe extends StatefulWidget {
  const MiniGolfe({super.key});
  @override
  State<MiniGolfe> createState() => MiniGolfeState();
}

class MiniGolfeState extends State<MiniGolfe> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _antes = Duration.zero;
  double _sobra = 0;
  _Tela _tela = _Tela.escolha;

  Campo? campo;
  List<Bolinha> bolas = [];
  int vez = 0;
  bool _fim = false, _bateu = false;
  String? _aviso;

  /// Para onde a tacada vai: ângulo e força de 0 a 1.
  (double, double)? mira;
  Offset? _toque;

  /// Tacadas de cada um nos buracos já jogados, quando são dois.
  List<List<int>> cartao = [[], []];
  bool _dupla = false;

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // ----- começar e terminar -----

  void comecar(int n) {
    final c = Campo.numero(n);
    setState(() {
      campo = c;
      bolas = [for (var i = 0; i < (_dupla ? 2 : 1); i++) Bolinha(c)];
      vez = _dupla ? (c.numero % 2 == 1 ? 1 : 0) : 0; // cada um começa um buraco
      _tela = _Tela.jogo;
      _fim = _bateu = false;
      _aviso = null;
      mira = null;
      _toque = null;
    });
    _ligar();
  }

  void _ligar() {
    _antes = Duration.zero;
    _sobra = 0;
    if (_ticker.isActive) _ticker.stop();
    _ticker.start();
  }

  void _comecarDupla(int lugar) {
    _dupla = true;
    cartao = [[], []];
    comecar(lugar * 9 + 1);
  }

  void _voltar() {
    _ticker.stop();
    setState(() {
      _tela = switch (_tela) {
        _Tela.jogo when !_dupla => _Tela.mapa,
        _Tela.jogo || _Tela.cartao => _Tela.campos,
        _ => _Tela.escolha,
      };
      campo = null;
      _fim = true;
    });
  }

  Future<void> _acabou() async {
    final c = campo!;
    _fim = true;
    // guarda já, mesmo que ela volte antes da janela
    if (!_dupla) MapaFases.guardar('golfe', c.numero, estrelasGolfe(bolas.first.tacadas, c.meta));
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted || campo != c) return;
    Recompensas.registrar('golfe_buraco');
    if (_dupla) {
      _ticker.stop();
      for (var i = 0; i < 2; i++) {
        cartao[i].add(bolas[i].tacadas);
      }
      if (cartao[0].length < 9) {
        Sfx.ok();
        return setState(() => _tela = _Tela.cartao);
      }
      return _fimDaVolta(c);
    }
    final n = bolas.first.tacadas, est = estrelasGolfe(n, c.meta), ultimo = c.numero == trechosGolfe.last.ate;
    final deNovo = await mostrarResultado(
      context,
      titulo: tr(n == 1 ? 'gol_de_primeira' : 'gol_entrou'),
      msg: tr('gol_resultado', {'n': n, 'm': c.meta}),
      estrelas: est,
      ganhar: 0,
      textoDeNovo: tr(ultimo ? 'jogar_de_novo' : 'gol_proximo'),
    );
    if (!mounted || campo != c) return;
    deNovo ? comecar(ultimo ? c.numero : c.numero + 1) : _voltar();
  }

  int total(int i) => cartao[i].fold(0, (a, b) => a + b);

  Future<void> _fimDaVolta(Campo c) async {
    setState(() => _tela = _Tela.cartao);
    final a = total(0), b = total(1);
    final deNovo = await mostrarResultado(
      context,
      titulo: a == b ? tr('quatro_empate') : tr('jun_ganhou', {'j': Jogadores.nome(a < b ? 0 : 1)}),
      msg: '${Jogadores.icones[0]} ${Jogadores.nome(0)}: $a\n${Jogadores.icones[1]} ${Jogadores.nome(1)}: $b\n${tr('gol_menos')}',
      estrelas: 1,
    );
    if (!mounted || campo != c) return;
    deNovo ? _comecarDupla(c.lugar) : _voltar();
  }

  // ----- a bolinha -----

  Bolinha get _bola => bolas[vez];
  bool get _podeBater => !_fim && _bola.parada && !_bola.dentro;

  void _tick(Duration agora) {
    final dt = _antes == Duration.zero ? 0.0 : min(.05, (agora - _antes).inMicroseconds / 1e6);
    _antes = agora;
    _sobra += dt;
    while (_sobra >= Bolinha.passo) {
      _sobra -= Bolinha.passo;
      avancar();
    }
    setState(() {});
  }

  /// Um passo do jogo.
  @visibleForTesting
  void avancar() {
    for (var i = 0; i < bolas.length; i++) {
      final b = bolas[i];
      switch (b.andar()) {
        case Lance.parede when b.vel.tam > 1:
          Sfx.pop();
        case Lance.gelatina:
          Sfx.jump();
        case Lance.agua:
          Sfx.bad();
          _aviso = tr('gol_agua');
        case Lance.copo:
          Sfx.coin();
          Conforto.acerto();
        default:
      }
      // o moinho pode empurrar quem está parado: isso não gasta a vez, a não ser que caia no copo
      if (i == vez && b.parada && (_bateu || b.dentro) && !_fim) _parou();
    }
  }

  void _parou() {
    _bateu = false;
    if (bolas.every((b) => b.dentro)) {
      _acabou();
    } else if (_dupla && !bolas[1 - vez].dentro) {
      vez = 1 - vez;
    }
  }

  void bater(double angulo, double forca) {
    if (!_podeBater) return;
    Sfx.tap();
    _aviso = null;
    _bola.bater(angulo, forca);
    _bateu = true;
  }

  void _puxar(Offset aqui) {
    if (_toque == null || !_podeBater) return;
    final d = _toque! - aqui;
    mira = d.distance < 14 ? null : (d.direction, ((d.distance - 8) / 130).clamp(.06, 1.0));
  }

  void _soltar() {
    final m = mira;
    mira = null;
    _toque = null;
    if (m != null) bater(m.$1, m.$2);
  }

  // ----- telas -----

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _tela == _Tela.escolha,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) _voltar();
        },
        child: TelaJogo(
          titulo: '⛳ ${tr('golfe')}',
          fala: tr('como_golfe'),
          onVoltar: _tela == _Tela.escolha ? null : _voltar,
          child: switch (_tela) {
            _Tela.escolha => Escolha<bool>(
                titulo: tr('blo_escolha'),
                onEscolha: (d) => setState(() {
                  _dupla = d;
                  _tela = d ? _Tela.campos : _Tela.mapa;
                }),
                opcoes: [
                  Opcao(tr('gol_sozinho'), '⛳', false, sub: tr('gol_sozinho_sub'), larga: true),
                  Opcao(tr('gol_dupla'), '🧔👧', true, sub: tr('gol_dupla_sub'), larga: true),
                ],
              ),
            _Tela.mapa => MapaFases(prefixo: 'golfe', trechos: trechosGolfe, onEscolha: comecar),
            _Tela.campos => Escolha<int>(
                titulo: tr('gol_qual'),
                onEscolha: _comecarDupla,
                opcoes: [for (final (i, t) in trechosGolfe.indexed) Opcao(tr(t.nome), t.icone, i, sub: tr('gol_nove'))],
              ),
            _Tela.cartao => _cartao(),
            _Tela.jogo => _jogo(campo!),
          },
        ),
      );

  Widget _jogo(Campo c) {
    final bola = _bola, t = trechosGolfe[c.lugar];
    return Column(children: [
      Hud(children: [
        Text('${t.icone} ${tr('gol_buraco', {'n': (c.numero - 1) % 9 + 1})}', style: fonte(17)),
        Text(tr('gol_meta', {'n': c.meta}), style: fonte(17, w: FontWeight.w500, color: Cores.ink2)),
        Text(tr('gol_tacadas', {'n': bola.tacadas}), key: const Key('gol_tacadas'), style: fonte(17, color: Cores.pinkDark)),
      ]),
      Expanded(
        child: Semantics(
          label: '${tr('gol_buraco', {'n': c.numero})}. ${tr('gol_puxe')}',
          child: GestureDetector(
            key: const Key('gol_campo'),
            behavior: HitTestBehavior.opaque,
            onPanStart: (d) => _toque = d.localPosition,
            onPanUpdate: (d) => _puxar(d.localPosition),
            onPanEnd: (_) => _soltar(),
            onPanCancel: () => mira = _toque = null,
            child: RepaintBoundary(child: CustomPaint(painter: CampoPainter(c, bolas, vez, _podeBater ? mira : null, _podeBater), size: Size.infinite)),
          ),
        ),
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 30,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: _aviso == null && _dupla
              ? Text('${Jogadores.icones[vez]} ${tr('jun_vez', {'j': Jogadores.nome(vez)})}',
                  key: const Key('gol_vez'), style: fonte(19, color: Jogadores.sombras[vez]))
              : Text(_aviso ?? tr('gol_puxe'), style: fonte(18, w: FontWeight.w500, color: Cores.ink2)),
        ),
      ),
    ]);
  }

  Widget _cartao() {
    final c = campo!, feitos = cartao[0].length;
    Widget casa(String s, {Color? fundo, Color cor = Cores.ink, double f = 16}) => Expanded(
          child: Container(
            height: 32,
            margin: const EdgeInsets.all(1.5),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(10)),
            child: FittedBox(child: Text(s, style: fonte(f, color: cor))),
          ),
        );
    return Center(
      child: SingleChildScrollView(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${trechosGolfe[c.lugar].icone} ${tr(trechosGolfe[c.lugar].nome)}', textAlign: TextAlign.center, style: fonte(23)),
            const SizedBox(height: 10),
            Row(children: [for (var b = 1; b <= 9; b++) casa('$b', cor: Cores.ink2, f: 14)]),
            for (final i in const [1, 0]) ...[
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: Text('${Jogadores.icones[i]} ${Jogadores.nome(i)}', overflow: TextOverflow.ellipsis, style: fonte(18, color: Jogadores.sombras[i]))),
                Text('${total(i)}', key: Key('gol_total_$i'), style: fonte(22, color: Jogadores.sombras[i])),
              ]),
              Row(children: [
                for (var b = 0; b < 9; b++)
                  b < feitos
                      ? casa('${cartao[i][b]}', fundo: cartao[i][b] <= cartao[1 - i][b] ? const Color(0xFFFFE59A) : const Color(0xFFF1EBFF))
                      : casa('·', fundo: const Color(0xFFF7F3FA), cor: Cores.ink2),
              ]),
            ],
            const SizedBox(height: 10),
            Text(tr('gol_menos'), textAlign: TextAlign.center, style: fonte(15, w: FontWeight.w400, color: Cores.ink2)),
            const SizedBox(height: 14),
            if (feitos < 9)
              BotaoFofo(
                key: const Key('gol_proximo'),
                cor: Cores.pink,
                sombra: Cores.pinkDark,
                onTap: () => comecar(c.numero + 1),
                child: Center(child: Text(tr('gol_proximo'), style: fonte(20, color: Colors.white))),
              ),
          ]),
        ),
      ),
    );
  }
}
