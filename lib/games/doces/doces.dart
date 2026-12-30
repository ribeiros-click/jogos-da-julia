import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../conforto.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import '../mapa_fases.dart';
import 'regras.dart';

const _trechos = [
  TrechoMapa('🍬', 'doc_trecho1', 1, 10, Color(0xFFFFEAF4), Color(0xFFC9508A)),
  TrechoMapa('🍭', 'doc_trecho2', 11, 20, Color(0xFFFFF4DA), Color(0xFFB07A12)),
  TrechoMapa('⛈️', 'doc_trecho3', 21, 30, Color(0xFFE9E5FB), Color(0xFF6658C8)),
];

/// Chuva de Doces: encaixar os doces que caem para completar linhas.
class ChuvaDeDocesJogo extends StatefulWidget {
  const ChuvaDeDocesJogo({super.key});
  @override
  State<ChuvaDeDocesJogo> createState() => ChuvaDeDocesState();
}

class ChuvaDeDocesState extends State<ChuvaDeDocesJogo> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker = createTicker(_tick);
  Duration _antes = Duration.zero;
  double _falta = 0, _brilho = 0; // tempo até descer; clarão das linhas
  List<int> _sumiram = const [];
  bool _mapa = false, pausa = false;
  ChuvaDeDoces? jogo;
  Timer? _repetir;
  double _arrasto = 0;

  bool get calmo => Store.prefs.getBool('doces_calmo') ?? true;
  int get recorde => Store.prefs.getInt('doces_recorde') ?? 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_tecla);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_tecla);
    _repetir?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && jogo != null && !jogo!.acabou) setState(() => pausa = true);
  }

  bool _tecla(KeyEvent e) {
    if (jogo == null || e is KeyUpEvent) return false;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowLeft) {
      _mover(-1);
    } else if (k == LogicalKeyboardKey.arrowRight) {
      _mover(1);
    } else if (k == LogicalKeyboardKey.arrowUp) {
      _girar();
    } else if (k == LogicalKeyboardKey.arrowDown) {
      _soltar();
    } else {
      return false;
    }
    return true;
  }

  void _trocarRitmo() => setState(() => Store.prefs.setBool('doces_calmo', !calmo));

  double get _passo => jogo!.ritmo * (calmo ? 1.8 : 1);

  void _comecar(int fase) {
    setState(() {
      jogo = ChuvaDeDoces(fase, fase == 0 ? rng.nextInt(1 << 30) : null);
      _sumiram = const [];
      _brilho = 0;
      pausa = false;
      _falta = _passo;
    });
    _antes = Duration.zero;
    if (_ticker.isActive) _ticker.stop();
    _ticker.start();
  }

  void _voltar() {
    _repetir?.cancel();
    final j = jogo;
    if (j != null && j.fase == 0 && !j.acabou) _guardarRecorde(j);
    _ticker.stop();
    setState(() {
      if (jogo != null) {
        _mapa = jogo!.fase > 0;
        jogo = null;
      } else {
        _mapa = false;
      }
    });
  }

  bool _guardarRecorde(ChuvaDeDoces j) {
    if (j.feitas <= recorde) return false;
    Store.prefs.setInt('doces_recorde', j.feitas);
    return true;
  }

  void _tick(Duration t) {
    final dt = min(.05, (t - _antes).inMicroseconds / 1e6);
    _antes = t;
    final j = jogo;
    if (j == null || j.acabou || pausa) return;
    if (_brilho > 0) {
      setState(() => _brilho = max(0, _brilho - dt * 3));
    }
    _falta -= dt;
    if (_falta > 0) return;
    setState(() {
      _falta = _passo;
      final l = j.descer();
      if (l != null) _pousou(j, l);
    });
  }

  bool get _pode => jogo != null && !jogo!.acabou && !pausa;

  void _mover(int d) {
    if (_pode && jogo!.mover(d)) setState(() {});
  }

  void _girar() {
    if (_pode && jogo!.girar()) {
      Sfx.pop();
      setState(() {});
    }
  }

  void _soltar() {
    if (!_pode) return;
    setState(() {
      final j = jogo!;
      _falta = _passo;
      _pousou(j, j.soltar());
    });
  }

  void _pousou(ChuvaDeDoces j, List<int> l) {
    if (l.isEmpty) {
      Sfx.tap();
    } else {
      Sfx.coin();
      _sumiram = l;
      _brilho = Conforto.calmo ? 0 : 1;
      Recompensas.registrar('doces_linha', l.length);
    }
    if (j.acabou) _fim(j);
  }

  Future<void> _fim(ChuvaDeDoces j) async {
    _repetir?.cancel();
    _ticker.stop();
    final n = j.fase, est = j.estrelas;
    if (n > 0 && est > 0) MapaFases.guardar('doces', n, est);
    final novo = n == 0 && _guardarRecorde(j);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted || jogo != j) return;
    final temProxima = j.venceu && n < fasesDoces;
    final continuar = await mostrarResultado(
      context,
      titulo: tr(novo ? 'novo_recorde' : (j.venceu ? 'doc_venceu' : 'doc_encheu')),
      msg: n == 0
          ? tr('doc_fim', {'a': j.feitas, 'b': recorde})
          : !j.venceu
              ? tr('doc_tente')
              : est == 3
                  ? tr('doc_usou', {'n': j.usados})
                  : tr('doc_menos', {'n': est == 2 ? j.para3 : j.para2, 'e': est + 1}),
      estrelas: est,
      ganhar: 0,
      vitoria: j.venceu || novo,
      textoDeNovo: temProxima ? tr('proxima_fase') : null,
    );
    if (!mounted || jogo != j) return;
    continuar ? _comecar(temProxima ? n + 1 : n) : _voltar();
  }

  @override
  Widget build(BuildContext context) {
    final j = jogo, inicio = j == null && !_mapa;
    return PopScope(
      canPop: inicio,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) _voltar();
      },
      child: TelaJogo(
        titulo: j != null && j.fase > 0 ? tr('doc_fase_n', {'n': j.fase}) : '🍬 ${tr('doces')}',
        fala: tr('como_doces'),
        onVoltar: inicio ? null : _voltar,
        child: j != null
            ? _partida(j)
            : _mapa
                ? MapaFases(prefixo: 'doces', trechos: _trechos, onEscolha: _comecar)
                : Escolha<bool>(
                    titulo: tr('blo_escolha'),
                    opcoes: [
                      Opcao(tr('doc_fases'), '🍬', true, sub: tr('estrelas_corrida', {'a': MapaFases.total('doces', fasesDoces), 'b': fasesDoces * 3})),
                      Opcao(tr('blo_livre'), '🌈', false, sub: '${tr('doc_livre_sub')}\n${tr('blo_recorde', {'n': recorde})}'),
                    ],
                    onEscolha: (fases) => fases ? setState(() => _mapa = true) : _comecar(0),
                  ),
      ),
    );
  }

  Widget _partida(ChuvaDeDoces j) => LayoutBuilder(builder: (_, box) {
        final deitado = box.maxWidth > box.maxHeight;
        final placar = Row(spacing: 8, children: [
          Expanded(
            child: _caixa(FittedBox(
              child: Text('🍬 ${j.fase == 0 ? tr('doc_linhas_n', {'n': j.feitas}) : tr('doc_linhas', {'a': min(j.feitas, j.meta), 'b': j.meta})}',
                  key: const Key('doc_linhas'), style: fonte(17)),
            )),
          ),
          _caixa(Row(mainAxisSize: MainAxisSize.min, children: [
            Text(tr('doc_vem'), style: fonte(13, w: FontWeight.w500, color: Cores.ink2)),
            const SizedBox(width: 8),
            SizedBox(width: 50, height: 36, child: CustomPaint(painter: _ProximoPainter(j.proximo))),
          ])),
          Semantics(
            button: true,
            label: tr(calmo ? 'doc_calmo' : 'doc_normal'),
            excludeSemantics: true,
            onTap: _trocarRitmo,
            child: GestureDetector(
              key: const Key('doc_ritmo'),
              onTap: _trocarRitmo,
              child: _caixa(Column(mainAxisSize: MainAxisSize.min, children: [
                Text(calmo ? '🐢' : '🐇', style: const TextStyle(fontSize: 17, height: 1.1)),
                Text(tr(calmo ? 'doc_calmo' : 'doc_normal'), style: fonte(11, w: FontWeight.w500)),
              ])),
            ),
          ),
        ]);
        final mesa = Center(
          child: AspectRatio(
            aspectRatio: colunas / linhas,
            child: LayoutBuilder(builder: (_, b) {
              final casa = b.maxWidth / colunas;
              return GestureDetector(
                key: const Key('doc_mesa'),
                behavior: HitTestBehavior.opaque,
                onTap: () => pausa ? setState(() => pausa = false) : _girar(),
                onHorizontalDragStart: (_) => _arrasto = 0,
                onHorizontalDragUpdate: (d) {
                  _arrasto += d.delta.dx;
                  while (_arrasto.abs() >= casa * .8) {
                    _mover(_arrasto.sign.toInt());
                    _arrasto -= _arrasto.sign * casa * .8;
                  }
                },
                onVerticalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0) > 250) _soltar();
                },
                child: Stack(fit: StackFit.expand, children: [
                  CustomPaint(painter: _MesaPainter(j, _sumiram, _brilho)),
                  if (pausa)
                    Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .85), borderRadius: BorderRadius.circular(20)),
                      child: Text(tr('doc_pausa'), textAlign: TextAlign.center, style: fonte(20)),
                    ),
                ]),
              );
            }),
          ),
        );
        final botoes = [
          _botao('doc_esq', Icons.arrow_back_rounded, () => _mover(-1), repete: true),
          _botao('doc_girar', Icons.refresh_rounded, _girar, cor: Cores.pink, sombra: Cores.pinkDark),
          _botao('doc_dir', Icons.arrow_forward_rounded, () => _mover(1), repete: true),
          _botao('doc_soltar', Icons.vertical_align_bottom_rounded, _soltar),
        ];
        if (deitado) {
          return Row(spacing: 16, children: [
            Expanded(child: mesa),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 14, children: [
                placar,
                Row(spacing: 8, children: [for (final b in botoes) Expanded(child: b)]),
              ]),
            ),
          ]);
        }
        return Column(children: [
          placar,
          const SizedBox(height: 10),
          Expanded(child: mesa),
          const SizedBox(height: 12),
          Row(spacing: 10, children: [for (final b in botoes) Expanded(child: b)]),
          const SizedBox(height: 8),
        ]);
      });

  Widget _caixa(Widget f) => Container(
        height: 50,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 4))],
        ),
        child: f,
      );

  Widget _botao(String nome, IconData icone, VoidCallback acao, {bool repete = false, Color cor = Cores.purple, Color sombra = Cores.purpleDark}) => Semantics(
        button: true,
        label: tr(nome),
        onTap: acao,
        child: Listener(
          key: Key(nome),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) {
            acao();
            _repetir?.cancel();
            // segurar continua andando
            if (repete) {
              _repetir = Timer(const Duration(milliseconds: 260), () => _repetir = Timer.periodic(const Duration(milliseconds: 90), (_) => acao()));
            }
          },
          onPointerUp: (_) => _repetir?.cancel(),
          onPointerCancel: (_) => _repetir?.cancel(),
          child: Container(
            height: 62,
            decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: sombra, offset: const Offset(0, 5))]),
            child: Icon(icone, size: 38, color: Colors.white),
          ),
        ),
      );
}

const _cores = [
  (Color(0xFFFF8FC0), Color(0xFFD9508F)),
  (Color(0xFF6CB8F2), Color(0xFF3A7FC0)),
  (Color(0xFF74CF8B), Color(0xFF3D9558)),
  (Color(0xFFFFD15C), Color(0xFFD59A17)),
  (Color(0xFFA89BF7), Color(0xFF6D5DD0)),
];

void _doce(Canvas c, Offset o, double s, int cor) {
  final (clara, escura) = _cores[cor - 1];
  c.save();
  c.translate(o.dx + s / 2, o.dy + s / 2);
  c.scale(s / 36);
  final a = Paint()..color = clara, e = Paint()..color = escura;
  final luz = Paint()
    ..color = Colors.white.withValues(alpha: .9)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.2
    ..strokeCap = StrokeCap.round;
  switch (cor) {
    case 1:
      c.drawCircle(const Offset(0, 1.5), 15.5, e);
      c.drawCircle(Offset.zero, 15.5, a);
      c.drawCircle(Offset.zero, 6, Paint()..color = const Color(0xFFFFF6E8));
      for (var i = 0; i < 4; i++) {
        c.drawLine(Offset.fromDirection(i * pi / 2 + .7, 9), Offset.fromDirection(i * pi / 2 + .9, 12), luz..strokeWidth = 2.6);
      }
    case 2:
      for (final x in const [-1.0, 1.0]) {
        c.drawPath(Path()..moveTo(x * 10, 0)..lineTo(x * 17, -8)..lineTo(x * 15.5, 0)..lineTo(x * 17, 8)..close(), e);
      }
      c.drawCircle(const Offset(0, 1.5), 12.5, e);
      c.drawCircle(Offset.zero, 12.5, a);
      c.drawPath(Path()..moveTo(-6, 7)..quadraticBezierTo(-7, -4, 3, -9), luz);
    case 3:
      c.drawRRect(RRect.fromLTRBR(-15.5, -15.5, 15.5, 15.5, const Radius.circular(10)), e);
      c.drawRRect(RRect.fromLTRBR(-15.5, -15.5, 15.5, 11.5, const Radius.circular(10)), a);
      c.drawLine(const Offset(-8, -8), const Offset(1, -8), luz);
    case 4:
      final p = Path();
      for (var i = 0; i < 10; i++) {
        final q = Offset.fromDirection(-pi / 2 + i * pi / 5, i.isEven ? 15 : 8.5);
        i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
      }
      p.close();
      Paint borda(Color x) => Paint()
        ..color = x
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round;
      c.drawPath(p.shift(const Offset(0, 1.5)), borda(escura));
      c.drawPath(p, borda(clara));
      c.drawPath(p, a);
      c.drawLine(const Offset(-4, -5), const Offset(-1, -8), luz);
    default:
      final p = Path()..moveTo(0, 15)..cubicTo(-23, 1, -14, -17, 0, -7)..cubicTo(14, -17, 23, 1, 0, 15)..close();
      c.drawPath(p.shift(const Offset(0, 1.5)), e);
      c.drawPath(p, a);
      c.drawPath(Path()..moveTo(-9, -3)..quadraticBezierTo(-8, -8, -4, -8), luz);
  }
  c.restore();
}

class _ProximoPainter extends CustomPainter {
  final Doce d;
  _ProximoPainter(this.d);
  @override
  void paint(Canvas c, Size s) {
    final l = d.casas(0), w = l.map((e) => e.$1).reduce(max) + 1, h = l.map((e) => e.$2).reduce(max) + 1;
    final casa = min(18.0, min(s.width / w, s.height / h)), o = Offset((s.width - w * casa) / 2, (s.height - h * casa) / 2);
    for (final (x, y) in l) {
      _doce(c, o + Offset(x * casa, y * casa), casa, d.cor);
    }
  }

  @override
  bool shouldRepaint(_ProximoPainter o) => o.d != d;
}

class _MesaPainter extends CustomPainter {
  final ChuvaDeDoces j;
  final List<int> sumiram;
  final double brilho;
  _MesaPainter(this.j, this.sumiram, this.brilho);

  @override
  void paint(Canvas c, Size s) {
    final casa = s.width / colunas;
    c.drawRRect(RRect.fromRectAndRadius((Offset.zero & s).inflate(6), const Radius.circular(20)), Paint()..color = const Color(0xFFC9A5E6));
    c.drawRRect(RRect.fromRectAndRadius((Offset.zero & s).inflate(1), const Radius.circular(15)), Paint()..color = const Color(0xFFFFFAF2));
    for (var y = 0; y < linhas; y++) {
      for (var x = 0; x < colunas; x++) {
        final cor = j.grade[y * colunas + x], o = Offset(x * casa, y * casa);
        cor == 0 ? c.drawCircle(o + Offset(casa / 2, casa / 2), casa * .08, Paint()..color = const Color(0xFFECDCC8)) : _doce(c, o, casa, cor);
      }
    }
    if (!j.acabou) {
      final chao = j.chao;
      // onde vai pousar: casas pontilhadas
      final traco = Paint()
        ..color = _cores[j.atual.cor - 1].$2
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(2, casa * .07);
      for (final (a, b) in j.atual.casas(j.giros)) {
        if (chao > j.y) {
          final r = RRect.fromRectAndRadius(Rect.fromLTWH((j.x + a) * casa, (chao + b) * casa, casa, casa).deflate(casa * .07), Radius.circular(casa * .3));
          for (final m in (Path()..addRRect(r)).computeMetrics()) {
            final n = 12, passo = m.length / n;
            for (var i = 0; i < n; i++) {
              c.drawPath(m.extractPath(i * passo, (i + .55) * passo), traco);
            }
          }
        }
      }
      for (final (a, b) in j.atual.casas(j.giros)) {
        _doce(c, Offset((j.x + a) * casa, (j.y + b) * casa), casa, j.atual.cor);
      }
    }
    for (final l in brilho > 0 ? sumiram : const <int>[]) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, l * casa, s.width, casa), Radius.circular(casa * .3)), Paint()..color = Cores.gold.withValues(alpha: brilho * .8));
    }
  }

  @override
  bool shouldRepaint(_MesaPainter o) => true;
}
