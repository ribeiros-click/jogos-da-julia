import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../familia/diario.dart';
import '../recompensas/recompensas.dart';
import '../i18n.dart';
import 'horta.dart';
import 'tabuada_calma.dart';

class Tabuada extends StatefulWidget {
  const Tabuada({super.key});
  @override
  State<Tabuada> createState() => _TabuadaState();
}

class _Fruta {
  final int v;
  final String e;
  final double x;
  double y, speed;
  bool cortada = false;
  int erro = 0; // contador para animação de tremer
  _Fruta(this.v, this.e, this.x, this.y, this.speed);
}

class _TabuadaState extends State<Tabuada> with SingleTickerProviderStateMixin {
  static const meta = 10;
  int? tab; // null = escolhendo; 0 = misturada
  late final Ticker _ticker = createTicker(_tick);
  Duration _ultimo = Duration.zero;
  Size area = Size.zero;
  List<_Fruta> fs = [];
  int vidas = 3, acertos = 0, resp = 0, a = 0, b = 0;
  bool fim = false, esperando = false;
  bool _errou = false; // já errou esta conta
  final timers = <Timer>[];

  /// Sem pressa é o padrão; quem gosta de correr escolhe a rápida.
  static bool get rapida => Store.prefs.getBool('tabuada_rapida') ?? false;

  @override
  void dispose() {
    _ticker.dispose();
    _pararTimers();
    super.dispose();
  }

  void _pararTimers() {
    for (final t in timers) {
      t.cancel();
    }
    timers.clear();
  }

  void _sair() {
    _pararTimers();
    _ticker.stop();
    setState(() => tab = null);
  }

  void jogar(int t) {
    _pararTimers();
    if (!rapida) return setState(() => tab = t);
    setState(() {
      tab = t;
      vidas = 3;
      acertos = resp = 0;
      fim = false;
      fs = [];
    });
    _iniciar();
  }

  /// Num celular lento a tela pode ainda não ter tamanho: espera mais um pouco.
  void _iniciar() => timers.add(Timer(const Duration(milliseconds: 80), () {
        if (!mounted) return;
        if (area == Size.zero) return _iniciar();
        novaConta();
        if (!_ticker.isActive) _ticker.start();
      }));

  void novaConta() {
    if (area == Size.zero) return;
    a = tab == 0 ? rand(2, 10) : tab!;
    b = rand(1, 10);
    resp = a * b;
    final slot = area.width / 4;
    final vel = area.height / (7.5 - min(acertos, 8) * .45);
    fs = [
      for (final (i, v) in opcoesDaConta(a, b).indexed)
        _Fruta(v, pick(frutas), slot * i + slot / 2 - 42, area.height + 20 + rand(0, 160), vel * (.85 + rng.nextDouble() * .3)),
    ];
    esperando = _errou = false;
    setState(() {});
  }

  void _tick(Duration el) {
    final dt = ((el - _ultimo).inMicroseconds / 1e6).clamp(0.0, .05);
    _ultimo = el;
    if (fim || esperando || fs.isEmpty) return;
    for (final f in fs) {
      f.y -= f.speed * dt;
    }
    final certa = fs.firstWhere((f) => f.v == resp, orElse: () => fs.first);
    if (certa.v == resp && certa.y < -100) {
      if (!perderVida()) novaConta();
      return;
    }
    setState(() {});
  }

  bool perderVida() {
    if (!_errou) Diario.conta(a, b, false);
    _errou = true;
    vidas--;
    Sfx.bad();
    setState(() {});
    if (vidas <= 0) {
      fim = true;
      final bom = acertos >= 5;
      if (bom) Store.addEstrelas(1);
      timers.add(Timer(const Duration(milliseconds: 600), () => _fim(
            titulo: bom ? tr('muito_bem') : tr('sem_vidas'),
            msg: tr('tabuada_msg', {'n': acertos, 'a': a, 'b': b, 'r': resp}),
            estrelas: bom ? 1 : 0,
            vitoria: bom,
          )));
      return true;
    }
    return false;
  }

  void tocar(_Fruta f) {
    if (fim || esperando || f.cortada) return;
    if (f.v == resp) {
      Sfx.ok();
      Recompensas.registrar('tabuada_conta');
      if (!_errou) Diario.conta(a, b, true);
      setState(() {
        f.cortada = true;
        acertos++;
        esperando = true;
      });
      if (acertos >= meta) {
        fim = true;
        Store.addEstrelas(vidas); // guarda já, mesmo que ela volte antes da janela
        timers.add(Timer(const Duration(milliseconds: 600),
            () => _fim(titulo: tr('tabuada_ninja'), msg: tr('tabuada_ninja_msg', {'n': meta}), estrelas: vidas)));
      } else {
        timers.add(Timer(const Duration(milliseconds: 550), () {
          if (mounted) novaConta();
        }));
      }
    } else {
      setState(() => f.erro++);
      perderVida();
    }
  }

  Future<void> _fim({required String titulo, required String msg, required int estrelas, bool vitoria = true}) async {
    if (!mounted) return;
    final deNovo = await mostrarResultado(context, titulo: titulo, msg: msg, estrelas: estrelas, ganhar: 0, vitoria: vitoria);
    if (!mounted) return;
    if (deNovo) {
      jogar(tab!);
    } else {
      _sair();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: tab == null,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) _sair();
        },
        child: tab != null && !rapida ? TabuadaCalma(tab: tab!, onSair: _sair) : TelaJogo(
          titulo: '🍉 ${tr('tabuada')}',
          fala: tab == null ? tr('como_tabuada') : (resp == 0 ? null : '$a × $b'),
          child: tab == null
              ? Escolha<int>(
                  topo: Column(children: [
                    Seletor<bool>(
                      opcoes: [(false, '🐢 ${tr('tab_calma')}'), (true, '🐇 ${tr('tab_rapida')}')],
                      valor: rapida,
                      onMudar: (v) => setState(() => Store.prefs.setBool('tabuada_rapida', v)),
                    ),
                    BotaoFofo(
                      key: const Key('abrir_horta'),
                      sombra: const Color(0xFF6BCB77),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      onTap: _abrirHorta,
                      child: Row(children: [
                        const Text('🌻', style: TextStyle(fontSize: 30)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(tr('horta'), style: fonte(18)),
                            Text(tr('horta_n', {'n': Horta.floridas}), style: fonte(14, w: FontWeight.w400, color: Cores.ink2)),
                          ]),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: Cores.ink2),
                      ]),
                    ),
                    const SizedBox(height: 8),
                  ]),
                  titulo: tr('qual_tabuada'),
                  corIcone: const Color(0xFFE8590C),
                  opcoes: [
                    for (var n = 2; n <= 10; n++) Opcao(tr('tabuada_do', {'n': n}), '$n', n),
                    Opcao(tr('misturada'), '🎲', 0, sub: tr('todas_juntas')),
                  ],
                  onEscolha: jogar,
                )
              : _jogo(),
        ),
      );

  /// Tocar num canteiro da horta já abre a tabuada dele.
  Future<void> _abrirHorta() async {
    final t = await Navigator.of(context).push<int>(MaterialPageRoute(builder: (_) => const Horta()));
    if (!mounted) return;
    t == null ? setState(() {}) : jogar(t);
  }

  Widget _jogo() => Column(children: [
        Hud(children: [
          Text('❤️' * max(vidas, 0) + '🤍' * (3 - max(vidas, 0)), style: const TextStyle(fontSize: 20)),
          Text(tr('acertos_n', {'a': acertos, 'b': meta}), style: fonte(17, w: FontWeight.w500)),
        ]),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 6),
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [BoxShadow(color: Color(0xFFFFD0A8), offset: Offset(0, 5))],
          ),
          child: Text(resp == 0 ? '…' : '$a × $b = ?',
              textAlign: TextAlign.center, style: fonte(40, w: FontWeight.w700, color: const Color(0xFFE8590C))),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF7E6), Color(0xFFFFE3D1)]),
              ),
              child: LayoutBuilder(builder: (_, box) {
                area = box.biggest;
                return Stack(clipBehavior: Clip.hardEdge, children: [
                  for (final f in fs)
                    Positioned(
                      left: f.x,
                      top: f.y,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (_) => tocar(f),
                        child: FrutaNumero(f.e, f.v, cortada: f.cortada, erro: f.erro),
                      ),
                    ),
                ]);
              }),
            ),
          ),
        ),
      ]);
}
