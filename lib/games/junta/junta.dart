import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../conforto.dart';
import '../../estatisticas.dart';
import '../../i18n.dart';
import '../../nomes.dart';
import '../../recompensas/recompensas.dart';
import 'bichos.dart';
import 'regras.dart';

/// Junta Bichinhos: dois iguais que se encostam viram um bicho maior.
class JuntaBichinhosJogo extends StatefulWidget {
  const JuntaBichinhosJogo({super.key});
  @override
  State<JuntaBichinhosJogo> createState() => JuntaBichinhosState();
}

/// Estrelinhas e pontos que aparecem onde dois bichos se juntaram.
class _Efeito {
  final Uniao u;
  double vida = 0;
  _Efeito(this.u);
}

class JuntaBichinhosState extends State<JuntaBichinhosJogo> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker = createTicker(_tick);
  Duration _antes = Duration.zero;
  JuntaBichinhos? jogo;
  final _efeitos = <_Efeito>[];
  double _x = 5;
  bool _fim = false;
  double? _pedido; // toque dado antes de o bicho seguinte estar pronto

  // disputa: quem está jogando, quem começou e os pontos de cada um
  int vez = 1, _comecou = 1;
  final _disputa = <int, int>{};
  bool passar = false;

  static String get _hoje {
    final d = Recompensas.agora();
    return '${d.year}-${d.month}-${d.day}';
  }

  /// (estrelas, melhor) do desafio de hoje; de ontem não valem.
  static (int, int) get doDia {
    final p = (Store.prefs.getString('junta_dia') ?? '').split(':');
    if (p.length != 3 || p[0] != _hoje) return (0, 0);
    return ((int.tryParse(p[1]) ?? 0).clamp(0, 3), int.tryParse(p[2]) ?? 0);
  }

  static int recorde(Modo m) => m == Modo.dia ? doDia.$2 : Store.prefs.getInt('junta_recorde_${m.name}') ?? 0;

  /// Quantos bichos ela já descobriu.
  static int get descobertos => Store.prefs.getInt('junta_maior') ?? 0;

  bool get _guarda => jogo != null && (jogo!.modo == Modo.calmo || jogo!.modo == Modo.normal);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_tecla);
  }

  @override
  void dispose() {
    _salvar();
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_tecla);
    _ticker.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _salvar();
  }

  void _salvar() {
    final j = jogo;
    if (j == null || !_guarda || _fim || j.soltos == 0) return;
    Store.prefs.setString('junta_jogo_${j.modo.name}', j.texto);
  }

  bool _tecla(KeyEvent e) {
    final j = jogo;
    if (j == null || passar || _fim || e is KeyUpEvent) return false;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowLeft) {
      _mirar(_x - .4);
    } else if (k == LogicalKeyboardKey.arrowRight) {
      _mirar(_x + .4);
    } else if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.space) {
      _soltar();
    } else {
      return false;
    }
    return true;
  }

  // ----- começar e terminar -----

  void _comecar(Modo m, {bool continuar = true}) {
    if (m == Modo.disputa) {
      _disputa.clear();
      vez = _comecou;
      return _abrir(JuntaBichinhos(m, rand(1, 1 << 30)));
    }
    final d = Recompensas.agora();
    final salvo = continuar && m != Modo.dia ? JuntaBichinhos.deTexto(Store.prefs.getString('junta_jogo_${m.name}')) : null;
    if (salvo != null) Estatisticas.usou('continuar');
    _abrir(salvo ?? JuntaBichinhos(m, m == Modo.dia ? d.year * 372 + d.month * 31 + d.day : rand(1, 1 << 30)));
  }

  void _abrir(JuntaBichinhos j) {
    setState(() {
      jogo = j;
      _fim = passar = false;
      _efeitos.clear();
      _pedido = null;
      _x = j.largura / 2;
    });
    _antes = Duration.zero;
    if (_ticker.isActive) _ticker.stop();
    _ticker.start();
  }

  void _voltar() {
    _salvar();
    _ticker.stop();
    setState(() {
      jogo = null;
      passar = false;
    });
  }

  void _tick(Duration t) {
    final dt = min(.05, (t - _antes).inMicroseconds / 1e6);
    _antes = t;
    final j = jogo;
    if (j == null || passar) return;
    setState(() {
      if (!_fim) j.andar(dt);
      for (final e in _efeitos) {
        e.vida += dt;
      }
      _efeitos.removeWhere((e) => e.vida > .9);
      if (j.unioes.isNotEmpty) _juntou(j);
    });
    if (_pedido != null && j.podeSoltar) {
      _x = _pedido!;
      _soltar();
    }
    if (j.acabou && !_fim) _terminar(j);
  }

  void _juntou(JuntaBichinhos j) {
    final l = [...j.unioes];
    j.unioes.clear();
    _efeitos.addAll(l.map(_Efeito.new));
    final grande = l.any((u) => u.tipo == null || u.tipo! >= 6);
    grande ? Sfx.ok() : (l.last.cadeia > 1 ? Sfx.coin() : Sfx.pop());
    Recompensas.registrar('junta_une', l.length);
    if (j.maior + 1 <= descobertos) return;
    Store.prefs.setInt('junta_maior', j.maior + 1);
    if (j.maior == baleia) avisar(context, tr('jun_presente'), noAlto: true);
  }

  Future<void> _terminar(JuntaBichinhos j) async {
    _fim = true;
    final m = j.modo, est = j.estrelas;
    if (m == Modo.disputa) return _terminarVez(j);
    final antes = recorde(m), novo = j.pontos > antes;
    // guarda já, mesmo que ela volte antes da janela
    if (m == Modo.dia) {
      final e = doDia.$1;
      Store.prefs.setString('junta_dia', '$_hoje:${max(e, est)}:${max(antes, j.pontos)}');
      if (est > e) Store.addEstrelas(est - e);
    } else {
      if (novo) Store.prefs.setInt('junta_recorde_${m.name}', j.pontos);
      Store.prefs.remove('junta_jogo_${m.name}');
      Store.addEstrelas(est);
    }
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted || jogo != j) return;
    final continuar = await mostrarResultado(
      context,
      titulo: tr(novo && antes > 0 ? 'novo_recorde' : 'jun_encheu'),
      msg: '${tr('blo_pontos', {'a': j.pontos, 'b': recorde(m)})}\n${tr('jun_maior', {'b': tr('jun_b${j.maior}')})}',
      estrelas: est,
      ganhar: 0,
      vitoria: est > 0 || novo,
    );
    if (!mounted || jogo != j) return;
    continuar ? _comecar(m, continuar: false) : _voltar();
  }

  Future<void> _terminarVez(JuntaBichinhos j) async {
    _disputa[vez] = j.pontos;
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted || jogo != j) return;
    if (_disputa.length == 1) {
      Sfx.coin();
      setState(() {
        vez = 1 - vez;
        passar = true;
      });
      return;
    }
    final a = _disputa[0]!, b = _disputa[1]!;
    final continuar = await mostrarResultado(
      context,
      titulo: a == b ? tr('empate') : tr('jun_ganhou', {'j': Jogadores.nome(a > b ? 0 : 1)}),
      msg: '${Jogadores.icones[0]} ${Jogadores.nome(0)}: $a\n${Jogadores.icones[1]} ${Jogadores.nome(1)}: $b',
      estrelas: 1,
    );
    if (!mounted || jogo != j) return;
    _comecou = 1 - _comecou;
    continuar ? _comecar(Modo.disputa) : _voltar();
  }

  // ----- jogar -----

  void _mirar(double x) => setState(() => _x = jogo!.prender(x, jogo!.atual));

  void _soltar() {
    final j = jogo;
    if (j == null || passar || _fim) return;
    if (!j.soltar(_x)) {
      if (j.faltam != 0) _pedido = _x;
      return;
    }
    _pedido = null;
    Sfx.tap();
    setState(() {});
  }

  void _trocar() {
    if (_fim || passar || !(jogo?.trocar() ?? false)) return;
    Sfx.pop();
    setState(() {});
  }

  void _sacudir() {
    if (_fim || passar || !(jogo?.sacudir() ?? false)) return;
    Sfx.jump();
    Conforto.acerto();
    setState(() {});
  }

  // ----- telas -----

  @override
  Widget build(BuildContext context) {
    final j = jogo;
    return PopScope(
      canPop: j == null,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) _voltar();
      },
      child: TelaJogo(
        titulo: '🐼 ${tr('junta')}',
        fala: tr('como_junta'),
        onVoltar: j == null ? null : _voltar,
        child: j == null ? _escolha() : (passar ? _passarVez() : _partida(j)),
      ),
    );
  }

  Widget _escolha() {
    String sub(Modo m, String chave) {
      final guardada = JuntaBichinhos.deTexto(Store.prefs.getString('junta_jogo_${m.name}'));
      return '${tr(chave)}\n${guardada == null ? tr('blo_recorde', {'n': recorde(m)}) : tr('jun_guardada', {'n': guardada.pontos})}';
    }

    return Escolha<Modo>(
      titulo: tr('blo_escolha'),
      topo: _colecao(),
      onEscolha: _comecar,
      opcoes: [
        Opcao(tr('doc_calmo'), '🐢', Modo.calmo, sub: sub(Modo.calmo, 'jun_calmo_sub')),
        Opcao(tr('doc_normal'), '🐇', Modo.normal, sub: sub(Modo.normal, 'jun_normal_sub')),
        Opcao(tr('blo_dia'), '📅', Modo.dia, sub: '${tr('jun_dia_sub')}\n${estrelinhas(doDia.$1)}', larga: true),
        Opcao(tr('jun_disputa'), '👑', Modo.disputa, sub: tr('jun_disputa_sub'), larga: true),
      ],
    );
  }

  Widget _colecao() => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .85), borderRadius: BorderRadius.circular(22)),
        child: Column(children: [
          Text(tr('jun_colecao', {'n': descobertos}), textAlign: TextAlign.center, style: fonte(16)),
          const SizedBox(height: 4),
          Wrap(alignment: WrapAlignment.center, spacing: 4, children: [
            for (var t = 0; t <= baleia; t++)
              Semantics(
                label: t < descobertos ? tr('jun_b$t') : '?',
                child: FiguraBicho(t, tamanho: 44, sombra: t >= descobertos),
              ),
          ]),
        ]),
      );

  Widget _passarVez() => Center(
        child: SingleChildScrollView(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 380),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
            child: Column(mainAxisSize: MainAxisSize.min, spacing: 14, children: [
              Text(Jogadores.icones[vez], style: const TextStyle(fontSize: 64)),
              Text(tr('jun_vez', {'j': Jogadores.nome(vez)}), textAlign: TextAlign.center, style: fonte(26, color: Jogadores.sombras[vez])),
              Text(tr('jun_meta', {'j': Jogadores.nome(1 - vez), 'n': _disputa[1 - vez] ?? 0}),
                  textAlign: TextAlign.center, style: fonte(18, w: FontWeight.w400, color: Cores.ink2)),
              BotaoFofo(
                key: const Key('jun_comecar'),
                cor: Jogadores.cores[vez],
                sombra: Jogadores.sombras[vez],
                onTap: () => _abrir(JuntaBichinhos(Modo.disputa, jogo!.semente)),
                child: Text(tr('jun_comecar'), style: fonte(20, color: Colors.white)),
              ),
            ]),
          ),
        ),
      );

  Widget _partida(JuntaBichinhos j) => LayoutBuilder(builder: (_, box) {
        final deitado = box.maxWidth > box.maxHeight;
        final disputa = j.modo == Modo.disputa;
        final placar = Row(spacing: 8, children: [
          Expanded(
            child: _caixa(FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(children: [
                Text(disputa ? '${Jogadores.icones[vez]} ${Jogadores.nome(vez)}' : '🏆 ${max(recorde(j.modo), j.pontos)}',
                    style: fonte(13, w: FontWeight.w500, color: Cores.ink2)),
                Text(tr('pontos_n', {'n': j.pontos}), key: const Key('jun_pontos'), style: fonte(20)),
              ]),
            )),
          ),
          if (disputa) _caixa(Text('×${j.faltam}', key: const Key('jun_faltam'), style: fonte(18))),
          _caixa(Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
            Text(tr('doc_vem'), style: fonte(13, w: FontWeight.w500, color: Cores.ink2)),
            if (j.faltam == null || j.faltam! > 1) FiguraBicho(j.proximo, tamanho: 38),
          ])),
        ]);
        final ajudas = Row(spacing: 10, children: [
          Expanded(child: _ajuda('jun_trocar', Icons.swap_horiz_rounded, j.trocas, _trocar, Cores.purple, Cores.purpleDark)),
          Expanded(child: _ajuda('jun_sacudir', Icons.vibration_rounded, j.sacudidas, _sacudir, Cores.pink, Cores.pinkDark)),
        ]);
        const cima = 2.7, borda = .25;
        final mesa = Center(
          child: AspectRatio(
            aspectRatio: (j.largura + borda * 2) / (j.altura + cima + borda),
            child: LayoutBuilder(builder: (_, b) {
              final e = b.maxWidth / (j.largura + borda * 2);
              void mirar(Offset o) => _mirar(o.dx / e - borda);
              return Semantics(
                button: true,
                label: '${tr('doc_soltar')}: ${tr('jun_b${j.atual}')}',
                onTap: _soltar,
                child: GestureDetector(
                  key: const Key('jun_mesa'),
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => mirar(d.localPosition),
                  onTapUp: (d) => _soltar(),
                  onPanStart: (d) => mirar(d.localPosition),
                  onPanUpdate: (d) => mirar(d.localPosition),
                  onPanEnd: (_) => _soltar(),
                  child: CustomPaint(painter: _CaixaPainter(j, j.prender(_x, j.atual), _efeitos, e, cima, borda, !_fim), size: Size.infinite),
                ),
              );
            }),
          ),
        );
        if (deitado) {
          return Row(spacing: 16, children: [
            Expanded(child: mesa),
            Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 14, children: [placar, ajudas])),
          ]);
        }
        return Column(children: [
          placar,
          const SizedBox(height: 8),
          Expanded(child: mesa),
          const SizedBox(height: 10),
          ajudas,
          const SizedBox(height: 6),
        ]);
      });

  Widget _caixa(Widget f) => Container(
        height: 54,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 4))],
        ),
        child: f,
      );

  Widget _ajuda(String nome, IconData icone, int n, VoidCallback acao, Color cor, Color sombra) => Opacity(
        opacity: n > 0 ? 1 : .45,
        child: BotaoFofo(
          key: Key(nome),
          cor: cor,
          sombra: sombra,
          somAoTocar: false,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          onTap: n > 0 ? acao : null,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
                Icon(icone, color: Colors.white, size: 26),
                Text('${tr(nome)} ×$n', style: fonte(17, color: Colors.white)),
              ]),
            ),
          ),
        ),
      );
}

class _CaixaPainter extends CustomPainter {
  final JuntaBichinhos j;
  final double x, e, cima, borda;
  final List<_Efeito> efeitos;
  final bool jogando;
  _CaixaPainter(this.j, this.x, this.efeitos, this.e, this.cima, this.borda, this.jogando);

  void _bicho(Canvas c, int t, double x, double y, double r, [double ang = 0]) {
    c.save();
    c.translate(x, y);
    c.rotate(ang);
    c.scale(r);
    desenharBicho(c, t);
    c.restore();
  }

  @override
  void paint(Canvas c, Size s) {
    c.scale(e);
    c.translate(borda, cima);
    final l = j.largura, a = j.altura;
    // caixa de vidro: fundo claro, moldura lilás aberta em cima
    c.drawRRect(RRect.fromLTRBAndCorners(0, 0, l, a, bottomLeft: const Radius.circular(.5), bottomRight: const Radius.circular(.5)),
        Paint()..color = const Color(0xFFFFFAF2));
    final moldura = Path()
      ..moveTo(-borda / 2, -.3)
      ..lineTo(-borda / 2, a - .3)
      ..quadraticBezierTo(-borda / 2, a + borda / 2, .3, a + borda / 2)
      ..lineTo(l - .3, a + borda / 2)
      ..quadraticBezierTo(l + borda / 2, a + borda / 2, l + borda / 2, a - .3)
      ..lineTo(l + borda / 2, -.3);
    // linha do limite: fica vermelha quando alguém está acima dela
    final p = j.perigo, linha = Paint()
      ..color = Color.lerp(const Color(0xFFD9C3EA), Cores.red, min(1, p * 3))!
      ..strokeWidth = .09 + .07 * p
      ..strokeCap = StrokeCap.round;
    for (var i = .2; i < l; i += .6) {
      c.drawLine(Offset(i, 0), Offset(min(l, i + .3), 0), linha);
    }

    if (jogando && j.podeSoltar) {
      final t = j.atual, guia = Paint()
        ..color = coresBicho[t == 3 ? 4 : t].withValues(alpha: .6)
        ..strokeWidth = .08
        ..strokeCap = StrokeCap.round;
      // até onde ele cai
      var fim = a;
      for (final b in j.bichos) {
        final dx = (b.x - x).abs(), soma = b.r + raios[t];
        if (dx < soma) fim = min(fim, b.y - sqrt(soma * soma - dx * dx) + raios[t]);
      }
      for (var y = .1; y < fim - .2; y += .45) {
        c.drawLine(Offset(x, y), Offset(x, y + .2), guia);
      }
      _bicho(c, t, x, -raios[t] - .3, raios[t]);
    }
    // orelhas e jubas não atravessam a caixa
    c.save();
    c.clipRect(Rect.fromLTRB(0, -cima, l, a));
    for (final b in j.bichos) {
      _bicho(c, b.tipo, b.x, b.y, b.r, b.ang);
    }
    c.restore();
    c.drawPath(
        moldura,
        Paint()
          ..color = const Color(0xFFC9A5E6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = borda
          ..strokeCap = StrokeCap.round);
    for (final f in efeitos) {
      _brilho(c, f);
    }
  }

  void _brilho(Canvas c, _Efeito f) {
    final t = f.vida / .9, u = f.u, r = u.tipo == null ? 4.0 : raios[u.tipo!];
    if (!Conforto.calmo) {
      final q = Paint()..color = Cores.gold.withValues(alpha: (1 - t) * .9);
      for (var i = 0; i < 8; i++) {
        c.drawCircle(Offset(u.x, u.y) + Offset.fromDirection(i * pi / 4 + .3, r * (.8 + t * .9)), .16 * (1 - t) + .03, q);
      }
    }
    final texto = u.cadeia > 1 ? '+${u.pontos}  ×${u.cadeia}' : '+${u.pontos}';
    TextStyle estilo(Paint? contorno) => TextStyle(
          fontFamily: 'Fredoka',
          fontWeight: FontWeight.w700,
          fontSize: 16,
          color: contorno == null ? Cores.pinkDark : null,
          foreground: contorno,
        );
    c.save();
    final y = max(.4, u.y - r * .3 - t * 1.2);
    c.translate(u.x.clamp(1.2, j.largura - 1.2), y);
    c.scale((u.cadeia > 1 ? 1.0 : .8) / 16);
    for (final contorno in [
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
      null,
    ]) {
      final tp = TextPainter(text: TextSpan(text: texto, style: estilo(contorno)), textDirection: TextDirection.ltr)..layout();
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
      tp.dispose();
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_CaixaPainter o) => true;
}
