import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../conforto.dart';
import '../../estatisticas.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import '../mapa_fases.dart';
import 'regras.dart';

const _cores = [
  Color(0xFFEFEAFB), Color(0xFFF06FA8), Color(0xFF8577EC), Color(0xFFF5BE3B), Color(0xFF5CB877), Color(0xFF55A0E8), Color(0xFFF08A4B), //
];

const _trechos = [
  TrechoMapa('💎', 'blo_trecho1', 1, 10, Color(0xFFF1EDFF), Color(0xFF7C6CE0)),
  TrechoMapa('⛏️', 'blo_trecho2', 11, 20, Color(0xFFE3F3FC), Color(0xFF3F8FCC)),
  TrechoMapa('🏰', 'blo_trecho3', 21, 30, Color(0xFFFDEAF3), Color(0xFFCB5590)),
  TrechoMapa('👑', 'blo_trecho4', 31, 40, Color(0xFFFFF4D6), Color(0xFFB07A10)),
];

/// Blocos Mágicos: encaixar as peças e completar linhas, sem relógio.
class BlocosMagicos extends StatefulWidget {
  const BlocosMagicos({super.key});
  @override
  State<BlocosMagicos> createState() => BlocosMagicosState();
}

class BlocosMagicosState extends State<BlocosMagicos> {
  Partida? jogo;
  bool _mapa = false, _parado = false;

  final _area = GlobalKey(), _tab = GlobalKey();
  int? _pega; // qual peça está no dedo
  Offset _dedo = Offset.zero;
  (int, int)? _alvo; // onde ela cairia
  Map<int, int> _sumindo = {}; // casa e cor, para a animação

  static String get _hoje {
    final d = Recompensas.agora();
    return '${d.year}-${d.month}-${d.day}';
  }

  /// Estrelas do desafio de hoje; de ontem não valem.
  static int get estrelasDoDia {
    final p = (Store.prefs.getString('blocos_dia') ?? '').split(':');
    return p.length == 2 && p[0] == _hoje ? (int.tryParse(p[1]) ?? 0).clamp(0, 3) : 0;
  }

  static int get recorde => Store.prefs.getInt('blocos_recorde') ?? 0;

  void _comecar(Partida p) => setState(() {
        jogo = p;
        _parado = false;
        _pega = _alvo = null;
        _sumindo = {};
      });

  void _livre() {
    final salva = Partida.deTexto(Store.prefs.getString('blocos_livre'));
    if (salva != null) Estatisticas.usou('continuar');
    _comecar(salva ?? Partida(Modo.livre, rand(1, 1 << 30)));
  }

  void _voltar() => setState(() {
        if (jogo == null) {
          _mapa = false;
        } else {
          _mapa = jogo!.modo == Modo.fase;
          jogo = null;
        }
      });

  // ----- arrastar -----

  Offset _em(GlobalKey k, Offset global) => (k.currentContext!.findRenderObject()! as RenderBox).globalToLocal(global);

  /// A peça fica acima do dedo, para ele não tapar.
  Offset _canto(Peca p, double casa) => _dedo - Offset(p.largura * casa / 2, p.altura * casa + 46);

  void _mover(Offset global) {
    final j = jogo, i = _pega;
    if (j == null || i == null) return;
    final p = j.mao[i];
    if (p == null) return;
    final casa = (_tab.currentContext!.findRenderObject()! as RenderBox).size.width / lado;
    _dedo = _em(_area, global);
    final areaNoGlobal = (_area.currentContext!.findRenderObject()! as RenderBox).localToGlobal(_canto(p, casa));
    final c = _em(_tab, areaNoGlobal) / casa;
    (int, int)? melhor;
    var dist = 1.0;
    for (var y = c.dy.floor(); y <= c.dy.floor() + 1; y++) {
      for (var x = c.dx.floor(); x <= c.dx.floor() + 1; x++) {
        final d = (Offset(x.toDouble(), y.toDouble()) - c).distance;
        if (d < dist && j.cabe(p, x, y)) {
          dist = d;
          melhor = (x, y);
        }
      }
    }
    setState(() => _alvo = melhor);
  }

  void _pegar(int i, Offset global) {
    if (_parado || _pega != null || jogo?.mao[i] == null) return;
    _pega = i;
    _mover(global);
  }

  void _largar() {
    final j = jogo, i = _pega, a = _alvo;
    if (i == null) return;
    setState(() => _pega = _alvo = null);
    if (j == null) return;
    if (a == null) return Sfx.pop();
    final p = j.mao[i]!;
    final antes = [...j.cores];
    for (var y = 0; y < p.altura; y++) {
      for (var x = 0; x < p.largura; x++) {
        if (p.tem(x, y)) antes[(a.$2 + y) * lado + a.$1 + x] = p.cor;
      }
    }
    final some = j.completa(p, a.$1, a.$2);
    final n = j.colocar(i, a.$1, a.$2);
    if (n == null) return;
    n > 0 ? Sfx.ok() : Sfx.tap();
    Recompensas.registrar('blocos_linha', n);
    setState(() => _sumindo = {for (final c in some) c: antes[c]});
    if (j.modo == Modo.livre) {
      if (j.pontos > recorde) Store.prefs.setInt('blocos_recorde', j.pontos);
      j.travou ? Store.prefs.remove('blocos_livre') : Store.prefs.setString('blocos_livre', j.texto);
    }
    if (j.venceu || j.travou) _fim(j);
  }

  Future<void> _fim(Partida j) async {
    setState(() => _parado = true);
    final est = j.estrelas;
    // guarda já, mesmo que ela volte antes da janela
    if (j.venceu) Recompensas.registrar('blocos_fase');
    switch (j.modo) {
      case Modo.fase:
        MapaFases.guardar('blocos', j.numero, est);
      case Modo.dia:
        final antes = estrelasDoDia;
        if (est > antes) {
          Store.prefs.setString('blocos_dia', '$_hoje:$est');
          Store.addEstrelas(est - antes);
        }
      case Modo.livre:
        Store.addEstrelas(est);
    }
    await Future<void>.delayed(Duration(milliseconds: j.venceu ? 600 : 1300));
    if (!mounted || jogo != j) return;
    final temProxima = j.modo == Modo.fase && j.venceu && j.numero < fasesBlocos.length;
    final continuar = await mostrarResultado(
      context,
      titulo: tr(j.modo == Modo.livre ? 'blo_fim_livre' : (j.venceu ? 'blo_venceu' : 'blo_travou')),
      msg: switch (j.modo) {
        Modo.livre => tr('blo_pontos', {'a': j.pontos, 'b': recorde}),
        _ when !j.venceu => tr('blo_tente'),
        _ when est < 3 => tr('blo_menos', {'n': est == 2 ? j.para3 : j.para2, 'e': est + 1}),
        _ => tr('blo_usou', {'n': j.jogadas}),
      },
      estrelas: est,
      ganhar: 0,
      vitoria: j.venceu || j.modo == Modo.livre,
      textoDeNovo: temProxima ? tr('proxima_fase') : null,
    );
    if (!mounted || jogo != j) return;
    if (!continuar) return _voltar();
    _comecar(switch (j.modo) {
      Modo.livre => Partida(Modo.livre, rand(1, 1 << 30)),
      Modo.fase => partidaDaFase(temProxima ? j.numero + 1 : j.numero),
      Modo.dia => partidaDoDia(Recompensas.agora()),
    });
  }

  // ----- telas -----

  @override
  Widget build(BuildContext context) {
    final j = jogo, inicio = j == null && !_mapa;
    return PopScope(
      canPop: inicio,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) _voltar();
      },
      child: TelaJogo(
        titulo: j?.modo == Modo.fase ? tr('blo_fase_n', {'n': j!.numero}) : '💎 ${tr('blocos')}',
        fala: tr(j == null || j.modo == Modo.livre ? 'como_blocos' : 'blo_ajuda'),
        onVoltar: inicio ? null : _voltar,
        child: j != null
            ? _partida(j)
            : _mapa
                ? MapaFases(prefixo: 'blocos', trechos: _trechos, onEscolha: (n) => _comecar(partidaDaFase(n)))
                : _escolha(),
      ),
    );
  }

  Widget _escolha() => Escolha<Modo>(
        titulo: tr('blo_escolha'),
        onEscolha: (m) => switch (m) {
          Modo.livre => _livre(),
          Modo.fase => setState(() => _mapa = true),
          Modo.dia => _comecar(partidaDoDia(Recompensas.agora())),
        },
        opcoes: [
          Opcao(tr('blo_fases'), '💎', Modo.fase,
              sub: tr('estrelas_corrida', {'a': MapaFases.total('blocos', fasesBlocos.length), 'b': fasesBlocos.length * 3}), larga: true),
          Opcao(tr('blo_dia'), '📅', Modo.dia, sub: '${tr('blo_dia_sub')}\n${estrelinhas(estrelasDoDia)}', larga: true),
          Opcao(tr('blo_livre'), '🧩', Modo.livre, sub: tr('blo_recorde', {'n': recorde}), larga: true),
        ],
      );

  Widget _partida(Partida j) => LayoutBuilder(
        key: _area,
        builder: (_, box) {
          final bandeja = (box.maxHeight * .2).clamp(76.0, 130.0);
          final tab = max(120.0, min(min(box.maxWidth, 520.0), box.maxHeight - bandeja - 178));
          final casa = tab / lado, i = _pega, p = i == null ? null : j.mao[i];
          final marcadas = p != null && _alvo != null ? j.completa(p, _alvo!.$1, _alvo!.$2) : const <int>{};
          return Stack(clipBehavior: Clip.none, children: [
            Column(children: [
              Hud(children: [
                if (j.modo == Modo.livre) ...[
                  Text(tr('pontos_n', {'n': j.pontos}), key: const Key('blo_pontos'), style: fonte(18)),
                  Text('🏆 $recorde', style: fonte(18)),
                ] else ...[
                  Text('💎 ${j.totalGemas - j.gemas.length}/${j.totalGemas}', key: const Key('blo_gemas'), style: fonte(18)),
                  Text(tr('blo_pecas', {'a': j.jogadas, 'b': j.para3}), style: fonte(18)),
                ],
              ]),
              Expanded(
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('${j.semente}_${j.jogadas}'),
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: Conforto.calmo ? 0 : 380),
                    builder: (_, t, _) => CustomPaint(
                      key: _tab,
                      size: Size.square(tab),
                      painter: _TabuleiroPainter(j, _sumindo, t, p, _alvo, marcadas),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 34,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tr(j.travou
                          ? 'blo_nao_cabe'
                          : marcadas.isNotEmpty
                              ? 'blo_solte'
                              : (j.modo == Modo.livre ? 'blo_arraste' : 'blo_ajuda')),
                      style: fonte(16, w: FontWeight.w500, color: marcadas.isNotEmpty ? const Color(0xFFB03A74) : Cores.ink2),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: bandeja,
                child: Row(spacing: 10, children: [for (var k = 0; k < 3; k++) Expanded(child: _naBandeja(j, k, casa))]),
              ),
              const SizedBox(height: 10),
              BotaoFofo(
                key: const Key('blo_desfazer'),
                padding: const EdgeInsets.symmetric(vertical: 9),
                onTap: !j.podeDesfazer || _parado
                    ? null
                    : () => setState(() {
                          j.desfazer();
                          _sumindo = {};
                          if (j.modo == Modo.livre) Store.prefs.setString('blocos_livre', j.texto);
                        }),
                child: Center(
                  child: Opacity(opacity: j.podeDesfazer && !_parado ? 1 : .45, child: Text('↩️ ${tr('moda_desfazer')}', style: fonte(18))),
                ),
              ),
            ]),
            if (p != null)
              Positioned(
                left: _canto(p, casa).dx,
                top: _canto(p, casa).dy,
                child: IgnorePointer(child: CustomPaint(size: Size(p.largura * casa, p.altura * casa), painter: _PecaPainter(p, casa))),
              ),
          ]);
        },
      );

  Widget _naBandeja(Partida j, int k, double casa) {
    final p = j.mao[k];
    return GestureDetector(
      key: Key('blo_peca_$k'),
      behavior: HitTestBehavior.opaque,
      onPanDown: (d) => _pegar(k, d.globalPosition),
      onPanUpdate: (d) => _pega == k ? _mover(d.globalPosition) : null,
      onPanEnd: (_) => _pega == k ? _largar() : null,
      onPanCancel: () => _pega == k ? setState(() => _pega = _alvo = null) : null,
      child: Semantics(
        label: p == null ? null : tr('blo_peca_n', {'n': k + 1}),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .85),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 4))],
          ),
          child: p == null || _pega == k
              ? const SizedBox.expand()
              : LayoutBuilder(builder: (_, b) {
                  final l = min(casa * .72, min((b.maxWidth - 14) / max(3, p.largura), (b.maxHeight - 14) / max(3, p.altura)));
                  return Center(
                    child: Opacity(
                      opacity: j.cabeEmAlgum(p) ? 1 : .35,
                      child: CustomPaint(size: Size(p.largura * l, p.altura * l), painter: _PecaPainter(p, l)),
                    ),
                  );
                }),
        ),
      ),
    );
  }
}

void _bloco(Canvas c, Offset o, double l, Color cor, {double t = 1}) {
  if (t <= 0) return;
  final r = Rect.fromCenter(center: o + Offset(l / 2, l / 2), width: (l - 2) * t, height: (l - 2) * t), raio = Radius.circular(l * .2 * t);
  c.drawRRect(RRect.fromRectAndRadius(r, raio), Paint()..color = Color.lerp(cor, Colors.black, .2)!.withValues(alpha: cor.a));
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(r.left, r.top, r.right, r.bottom - l * .1 * t), raio), Paint()..color = cor);
  c.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTWH(r.left + l * .16 * t, r.top + l * .1 * t, r.width - l * .32 * t, l * .1 * t), Radius.circular(l * .05)),
    Paint()..color = Colors.white.withValues(alpha: .5 * cor.a),
  );
}

class _PecaPainter extends CustomPainter {
  final Peca p;
  final double l;
  _PecaPainter(this.p, this.l);
  @override
  void paint(Canvas c, Size s) {
    for (var y = 0; y < p.altura; y++) {
      for (var x = 0; x < p.largura; x++) {
        if (p.tem(x, y)) _bloco(c, Offset(x * l, y * l), l, _cores[p.cor]);
      }
    }
  }

  @override
  bool shouldRepaint(_PecaPainter o) => o.p != p || o.l != l;
}

class _TabuleiroPainter extends CustomPainter {
  final Partida j;
  final Map<int, int> sumindo;
  final double t;
  final Peca? peca;
  final (int, int)? alvo;
  final Set<int> marcadas;
  _TabuleiroPainter(this.j, this.sumindo, this.t, this.peca, this.alvo, this.marcadas);

  @override
  void paint(Canvas c, Size s) {
    final l = s.width / lado;
    c.drawRRect(RRect.fromRectAndRadius((Offset.zero & s).inflate(5), const Radius.circular(18)), Paint()..color = Colors.white);
    Offset o(int casa) => Offset(casa % lado * l, casa ~/ lado * l);
    for (var k = 0; k < lado * lado; k++) {
      c.drawRRect(RRect.fromRectAndRadius((o(k) & Size.square(l)).deflate(1.5), Radius.circular(l * .2)), Paint()..color = _cores[0]);
      if (j.cores[k] > 0) _bloco(c, o(k), l, _cores[j.cores[k]]);
      if (j.gemas.contains(k)) _gema(c, o(k) + Offset(l / 2, l * .47), l * .3);
    }
    if (t < 1) {
      for (final e in sumindo.entries) {
        _bloco(c, o(e.key), l, _cores[e.value], t: 1 - Curves.easeInBack.transform(t).clamp(0, 1));
      }
    }
    if (peca case final p? when alvo != null) {
      for (var y = 0; y < p.altura; y++) {
        for (var x = 0; x < p.largura; x++) {
          if (p.tem(x, y)) _bloco(c, Offset((alvo!.$1 + x) * l, (alvo!.$2 + y) * l), l, _cores[p.cor].withValues(alpha: .5));
        }
      }
      final borda = Paint()
        ..color = const Color(0xFFD79A00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      for (final k in marcadas) {
        c.drawRRect(RRect.fromRectAndRadius((o(k) & Size.square(l)).deflate(1), Radius.circular(l * .2)), borda);
      }
    }
  }

  static void _gema(Canvas c, Offset o, double r) {
    final fora = Path()
      ..addPolygon([o + Offset(-r, -r * .3), o + Offset(-r * .5, -r * .85), o + Offset(r * .5, -r * .85), o + Offset(r, -r * .3), o + Offset(0, r)], true);
    c.drawPath(fora, Paint()..color = const Color(0xFFBDF3FF));
    c.drawPath(Path()..addPolygon([o + Offset(-r * .45, -r * .3), o + Offset(r * .45, -r * .3), o + Offset(0, r)], true), Paint()..color = const Color(0xFF6FD8F2));
    c.drawPath(
        fora,
        Paint()
          ..color = const Color(0xFF1F5F86)
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = max(1.5, r * .16));
  }

  @override
  bool shouldRepaint(_TabuleiroPainter o) => true;
}
