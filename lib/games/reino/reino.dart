import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import '../../voz.dart';
import 'cena.dart';
import 'fases.dart';
import 'mapa.dart';
import 'personagens.dart';
import 'regras.dart';

/// Reino das Lanternas: seis mundos, 54 fases e um chefe no fim de cada mundo.
class ReinoDasLanternas extends StatefulWidget {
  const ReinoDasLanternas({super.key});
  @override
  State<ReinoDasLanternas> createState() => ReinoDasLanternasState();
}

class ReinoDasLanternasState extends State<ReinoDasLanternas> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _dt = 1 / 120;
  late final Ticker _ticker = createTicker(_tick);
  Duration _antes = Duration.zero;
  double _sobra = 0;

  final controles = Controles();
  final _quadro = ValueNotifier(0);
  final _hud = ValueNotifier(0);
  late Partida partida = Partida(faseDoReino(1));
  late final cena = Cena(partida);

  /// Sem fase escolhida, a tela mostra o mapa.
  bool noMapa = true, pausado = true;
  int _novas = 0;
  String? _recado;
  int _vezRecado = 0;
  Timer? _some, _fim;

  /// Onde está cada dedo, e as teclas apertadas.
  final _dedos = <int, Offset>{};
  final _teclas = <LogicalKeyboardKey>{};
  Size _tela = Size.zero;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    HardwareKeyboard.instance.addHandler(_tecla);
    WidgetsBinding.instance.addObserver(this);
    Voz.lerSozinha(tr('como_reino'));
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    HardwareKeyboard.instance.removeHandler(_tecla);
    WidgetsBinding.instance.removeObserver(this);
    Voz.parar();
    _some?.cancel();
    _fim?.cancel();
    _ticker.dispose();
    _quadro.dispose();
    _hud.dispose();
    cena.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !pausado && !partida.fim) _pausar();
  }

  void comecar(int n) {
    _fim?.cancel();
    Voz.parar();
    setState(() {
      partida = Partida(faseDoReino(n), calmo: SaveReino.calmo);
      cena.trocar(partida);
      _soltarTudo();
      _sobra = 0;
      noMapa = pausado = false;
    });
    if (!_ticker.isActive) {
      _antes = Duration.zero;
      _ticker.start();
    }
    final j = partida.fase.jeito;
    _avisar('${j.icone} ${tr('reino_j_${j.name}')}: ${n == 1 ? tr('reino_dica_andar') : tr('reino_d_${j.name}')}', n == 1 ? 6 : 4);
  }

  void irAoMapa() {
    _fim?.cancel();
    _ticker.stop();
    _some?.cancel();
    setState(() {
      noMapa = pausado = true;
      _recado = null;
      _soltarTudo();
    });
  }

  void _pausar() => setState(() {
        pausado = true;
        _soltarTudo();
      });

  void _soltarTudo() {
    _dedos.clear();
    _teclas.clear();
    controles.soltar();
  }

  /// Uma frase curta no alto da tela, que some sozinha.
  void _avisar(String s, int segundos) {
    _some?.cancel();
    setState(() {
      _recado = s;
      _vezRecado++;
    });
    _some = Timer(Duration(seconds: segundos), () {
      if (mounted) setState(() => _recado = null);
    });
  }

  void _tick(Duration agora) {
    final passou = min(.05, (agora - _antes).inMicroseconds / 1e6);
    _antes = agora;
    if (!pausado) {
      _sobra += passou;
      while (_sobra >= _dt) {
        cena
          ..antesX = partida.x
          ..antesY = partida.y;
        partida.passo(controles, _dt);
        _sobra -= _dt;
      }
      cena.meio = _sobra / _dt;
      _avisos();
    }
    cena.passo(passou, pausado);
    _quadro.value++;
  }

  void _avisos() {
    if (partida.avisos.isEmpty) return;
    final trancou = partida.trancada;
    for (final a in [...partida.avisos]) {
      cena.aviso(a);
      switch (a) {
        case Aviso.pulou || Aviso.mola || Aviso.asas:
          Sfx.jump();
        case Aviso.vagalume:
          Sfx.coin();
        case Aviso.lanterna || Aviso.gatinho || Aviso.resgatou || Aviso.bandeira || Aviso.poder || Aviso.chefeTocado:
          Sfx.ok();
        case Aviso.feliz || Aviso.bolha || Aviso.caixa:
          Sfx.pop();
        case Aviso.tocou:
          Sfx.bad();
        case Aviso.chefeFeliz:
          Sfx.win();
        case Aviso.chegou:
          Sfx.win();
          _novas = SaveReino.guardar(partida);
          Recompensas.registrar('reino_fase');
          Store.addEstrelas(_novas);
          _fim = Timer(const Duration(milliseconds: 1300), () {
            if (mounted && partida.fim && !noMapa) _pausar();
          });
        case Aviso.falta:
          _avisar(tr(partida.fase.jeito == Jeito.festa ? 'reino_falta_bichos' : 'reino_falta_gatos', {'n': partida.faltam}), 3);
        case Aviso.pousou || Aviso.tremeu || Aviso.semPoder || Aviso.chefeChao:
      }
      if (a == Aviso.poder) _avisar(tr('reino_p_${partida.estrela > 7.9 ? Poder.estrela.name : partida.poder?.name ?? 'bolha'}'), 4);
    }
    if (trancou && !_disseChefe) _avisar(tr('reino_dica_chefe'), 5);
    _disseChefe = trancou;
    partida.avisos.clear();
    _hud.value++;
  }

  bool _disseChefe = false;

  // ----- dedos e teclado -----

  bool _tecla(KeyEvent e) {
    final k = e.logicalKey;
    if (!_esquerda.contains(k) && !_direita.contains(k) && !_pulo.contains(k)) {
      if (k == LogicalKeyboardKey.escape && e is KeyDownEvent && !pausado) {
        _pausar();
        return true;
      }
      return false;
    }
    if (pausado) return false; // no painel, o teclado escolhe os botões
    e is KeyUpEvent ? _teclas.remove(k) : _teclas.add(k);
    _ler();
    return true;
  }

  static final _esquerda = {LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.keyA};
  static final _direita = {LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.keyD};
  static final _pulo = {LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.keyW, LogicalKeyboardKey.space};

  void _dedo(PointerEvent e) {
    if (pausado) return;
    e is PointerUpEvent || e is PointerCancelEvent ? _dedos.remove(e.pointer) : _dedos[e.pointer] = e.localPosition;
    _ler();
  }

  /// A metade direita da tela pula. Na esquerda, o dedo pode escorregar de uma seta para a outra.
  void _ler() {
    final meio = _margem + _botao + 12, so = partida.fase.jeito.sozinha; // sozinha, a tela toda pula
    controles
      ..esquerda = _teclas.any(_esquerda.contains) || _dedos.values.any((d) => d.dx < meio)
      ..direita = _teclas.any(_direita.contains) || _dedos.values.any((d) => d.dx >= meio && d.dx < _tela.width / 2)
      ..pulo = _teclas.any(_pulo.contains) || _dedos.values.any((d) => so || d.dx >= _tela.width / 2);
  }

  double _margem = 24;
  static const _botao = 72.0;

  // ----- tela -----

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: noMapa,
        onPopInvokedWithResult: (saiu, _) {
          if (!saiu) irAoMapa();
        },
        child: Scaffold(
          backgroundColor: const Color(0xFF9FDCFF),
          body: LayoutBuilder(builder: (context, box) {
            // num celular que não girou sozinho, o jogo já aparece deitado
            final deitar = box.maxWidth < box.maxHeight && box.biggest.shortestSide < 600;
            _tela = deitar ? box.biggest.flipped : box.biggest;
            final m = MediaQuery.paddingOf(context);
            _margem = max(24, deitar ? max(m.top, m.bottom) : max(m.left, m.right));
            return RotatedBox(
              quarterTurns: deitar ? 1 : 0,
              child: SizedBox.fromSize(
                size: _tela,
                child: noMapa ? MapaReino(margem: _margem, onEscolha: comecar, onSair: () => Navigator.of(context).maybePop()) : _jogo(),
              ),
            );
          }),
        ),
      );

  Widget _jogo() => Stack(children: [
        Positioned.fill(
          child: Listener(
            key: const Key('reino_tela'),
            behavior: HitTestBehavior.opaque,
            onPointerDown: _dedo,
            onPointerMove: _dedo,
            onPointerUp: _dedo,
            onPointerCancel: _dedo,
            child: RepaintBoundary(child: CustomPaint(painter: PintorReino(cena, _quadro))),
          ),
        ),
        if (!pausado) ...[
          Positioned.fill(
            child: IgnorePointer(
              child: ListenableBuilder(
                listenable: _quadro,
                builder: (_, _) => partida.parada
                    ? Align(
                        alignment: const Alignment(.15, .2),
                        child: Transform.scale(
                          scale: 1 + .05 * sin(cena.t * 5),
                          child: selo(Text('👆 ${tr('reino_toque')}', style: fonte(22, color: Cores.pinkDark))),
                        ),
                      )
                    : const SizedBox(),
              ),
            ),
          ),
          if (!partida.fase.jeito.sozinha) ...[
            Positioned(left: _margem, bottom: 20, child: _bolota(Icons.arrow_back_rounded, _botao, () => controles.esquerda)),
            Positioned(left: _margem + _botao + 24, bottom: 20, child: _bolota(Icons.arrow_forward_rounded, _botao, () => controles.direita)),
          ],
          Positioned(right: _margem, bottom: 18, child: _bolota(Icons.arrow_upward_rounded, 92, () => controles.pulo, cor: Cores.pinkDark)),
          Positioned(left: _margem, top: 14, right: _margem, child: _placar()),
          Positioned(
            left: _margem + 60,
            right: _margem + 60,
            top: 66,
            child: IgnorePointer(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _recado == null
                    ? const SizedBox()
                    : Center(
                        key: ValueKey(_vezRecado),
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 520),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                          decoration: BoxDecoration(color: Cores.ink.withValues(alpha: .72), borderRadius: BorderRadius.circular(22)),
                          child: Text(_recado!, textAlign: TextAlign.center, style: fonte(17, color: Colors.white)),
                        ),
                      ),
              ),
            ),
          ),
        ] else
          Positioned.fill(child: _painel()),
      ]);

  Widget _bolota(IconData i, double d, bool Function() apertado, {Color cor = Cores.ink}) => IgnorePointer(
        child: ExcludeSemantics(
          child: ListenableBuilder(
            listenable: _quadro,
            builder: (_, _) => Transform.scale(
              scale: apertado() ? .92 : 1,
              child: Container(
                width: d,
                height: d,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: apertado() ? .9 : .5),
                  border: Border.all(color: Colors.white.withValues(alpha: .9), width: 3),
                ),
                child: Icon(i, size: d * .56, color: cor),
              ),
            ),
          ),
        ),
      );

  Widget _placar() => ListenableBuilder(
        listenable: _hud,
        builder: (_, _) => Row(spacing: 8, children: [
          if (!partida.calmo)
            selo(Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < 3; i++) Icon(Icons.favorite_rounded, size: 23, color: i < partida.coracoes ? Cores.pink : Cores.lilac),
            ])),
          selo(Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
            CustomPaint(size: const Size(26, 26), painter: Figura((p) => vagalume(p, 13, 14, 0))),
            Text('${partida.vagalumes}', style: fonte(20)),
          ])),
          selo(_achados()),
          if (partida.fase.jeito == Jeito.resgate || partida.fase.jeito == Jeito.festa)
            selo(Text('${partida.fase.jeito.icone} ${partida.faltam == 0 ? '✔' : partida.faltam}', key: const Key('reino_faltam'), style: fonte(20, color: Cores.pinkDark))),
          if (partida.poder case final Poder q) selo(CustomPaint(size: const Size(30, 30), painter: Figura((p) => figuraPoder(p, q, 15, 15, .9, 0)))),
          if (partida.chefe case final ch? when partida.trancada)
            selo(Row(mainAxisSize: MainAxisSize.min, spacing: 3, children: [
              for (var i = 0; i < ch.vida; i++) const Icon(Icons.cloud_rounded, size: 21, color: Cores.purpleDark),
            ])),
          const Spacer(),
          BotaoFofo(
            key: const Key('reino_pausa'),
            nome: tr('reino_pausa'),
            raio: 99,
            padding: const EdgeInsets.all(8),
            onTap: _pausar,
            child: const Icon(Icons.pause_rounded, color: Cores.ink, size: 28),
          ),
        ]),
      );

  /// As três lanternas e o gatinho, apagados até ela encontrar.
  Widget _achados({double s = 1}) => Row(mainAxisSize: MainAxisSize.min, spacing: 4 * s, children: [
        for (var i = 0; i < 3; i++)
          CustomPaint(size: Size(22 * s, 30 * s), painter: Figura((p) => lanterna(p, 11 * s, 16 * s, .5 * s, acesa: partida.lanternas.contains(i)))),
        Opacity(
          opacity: partida.comGatinho ? 1 : .28,
          child: CustomPaint(size: Size(28 * s, 30 * s), painter: Figura((p) => gatinho(p, 13 * s, 29 * s, .42 * s, 0))),
        ),
      ]);

  /// Pausa e chegada.
  Widget _painel() {
    final fim = partida.fim, n = partida.fase.numero, est = 1 + (partida.lanternas.length == 3 ? 1 : 0) + (partida.comGatinho ? 1 : 0);
    Widget botao(String chave, String nome, VoidCallback f, {bool forte = false}) => BotaoFofo(
          key: Key(chave),
          cor: forte ? Cores.pinkDark : Colors.white,
          sombra: forte ? const Color(0xFFA82C66) : Cores.lilac,
          onTap: f,
          child: Text(nome, style: fonte(19, color: forte ? Colors.white : Cores.ink)),
        );
    return ColoredBox(
      color: Cores.ink.withValues(alpha: .35),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            constraints: const BoxConstraints(minWidth: 440, maxWidth: 620),
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.fromLTRB(26, 18, 26, 20),
            decoration: BoxDecoration(color: const Color(0xFFFFF5FA), borderRadius: BorderRadius.circular(30)),
            child: Column(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
              Text(tr(!fim ? 'reino_fase_n' : n == totalReino ? 'reino_final' : partida.chefe != null ? 'reino_chefe_feliz' : 'reino_chegou', {'n': n}) + (fim ? '' : ' · ${partida.fase.jeito.icone} ${tr('reino_j_${partida.fase.jeito.name}')}'), textAlign: TextAlign.center, style: fonte(26, color: Cores.pinkDark)),
              if (fim)
                CustomPaint(
                  size: const Size(210, 62),
                  painter: Figura((p) {
                    for (var k = 0; k < 3; k++) {
                      estrela(p, 35 + k * 70, k == 1 ? 28 : 34, k == 1 ? 28 : 23, k < est ? 0xFFC01F : 0xE0D5EA);
                    }
                  }),
                ),
              _achados(s: 1.35),
              Text(tr(fim ? 'reino_faltou' : n == 1 ? 'como_reino' : 'reino_d_${partida.fase.jeito.name}'), textAlign: TextAlign.center, style: fonte(16, w: FontWeight.w400)),
              FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
                botao('reino_ir_mapa', tr('reino_mapa'), irAoMapa),
                botao('reino_de_novo', tr('jogar_de_novo'), () => comecar(n)),
                if (!fim)
                  botao('reino_continuar', tr('reino_continuar'), () => setState(() => pausado = false), forte: true)
                else if (n < totalReino)
                  botao('reino_proxima', tr('proxima_fase'), () => comecar(n + 1), forte: true),
              ])),
            ]),
          ),
        ),
      ),
    );
  }
}
