import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import '../mapa_fases.dart';
import 'regras.dart';

const _trechos = [
  TrechoMapa('🔎', 'det_trecho1', 1, 10, Color(0xFFFFF6DC), Color(0xFFB07A12)),
  TrechoMapa('🦉', 'det_trecho2', 11, 20, Color(0xFFEFE8FF), Color(0xFF6658C8)),
  TrechoMapa('🎩', 'det_trecho3', 21, 30, Color(0xFFFDEAF3), Color(0xFFC04A85)),
];

const _coresCachecol = [Color(0xFFE0483E), Color(0xFF2F7FC4), Color(0xFF2F9E5B)];

/// Detetive Coruja: ler as pistas, riscar quem não combina e achar quem foi.
class DetetiveCoruja extends StatefulWidget {
  const DetetiveCoruja({super.key});
  @override
  State<DetetiveCoruja> createState() => DetetiveCorujaState();
}

class DetetiveCorujaState extends State<DetetiveCoruja> {
  Caso? caso;
  final riscados = <int>{};
  final _lidas = <int>{}; // pistas que ela marcou como usadas
  int erros = 0;
  int _contra = -1; // pista que não combina com quem ela apontou
  String? _aviso;
  bool _fechado = false;

  void _comecar(int n) => setState(() {
        caso = casoDetetive(n);
        erros = 0;
        _fechado = false;
        _limpar();
      });

  void _limpar() {
    riscados.clear();
    _lidas.clear();
    _contra = -1;
    _aviso = null;
  }

  void _sair() => setState(() => caso = null);

  void _tocar(int i) {
    if (_fechado) return;
    Sfx.tap();
    setState(() {
      riscados.contains(i) ? riscados.remove(i) : riscados.add(i);
      _contra = -1;
      _aviso = null;
    });
  }

  Future<void> _apontar() async {
    final c = caso!;
    final sobra = [for (var i = 0; i < c.suspeitos.length; i++) if (!riscados.contains(i)) i];
    if (sobra.length != 1) {
      Sfx.pop();
      setState(() => _aviso = 'det_falta');
      return;
    }
    if (sobra.single != c.culpado) {
      Sfx.bad();
      setState(() {
        erros++;
        _contra = c.pistaContra(sobra.single);
        _aviso = 'det_errou';
      });
      return;
    }
    setState(() => _fechado = true);
    final est = erros == 0 ? 3 : (erros == 1 ? 2 : 1), n = c.numero;
    MapaFases.guardar('detetive', n, est);
    Recompensas.registrar('detetive_caso');
    final temProximo = n < casosDetetive;
    final continuar = await mostrarResultado(
      context,
      titulo: tr('det_resolvido'),
      msg: '${objetos[n - 1]} ${tr('det_fim_$n', {'s': tr('det_quem_${c.suspeitos[c.culpado].bicho}')})}',
      estrelas: est,
      ganhar: 0,
      textoDeNovo: temProximo ? tr('proxima_fase') : null,
    );
    if (!mounted || caso != c) return;
    continuar ? _comecar(temProximo ? n + 1 : n) : _sair();
  }

  @override
  Widget build(BuildContext context) {
    final c = caso;
    return PopScope(
      canPop: c == null,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) _sair();
      },
      child: TelaJogo(
        titulo: c == null ? '🦉 ${tr('detetive')}' : '🦉 ${tr('det_caso_n', {'n': c.numero})}',
        fala: c == null ? tr('como_detetive') : '${tr('det_some_${c.numero}')} ${[for (final p in c.pistas) p.texto].join(' ')}',
        onVoltar: c == null ? null : _sair,
        child: c == null ? MapaFases(prefixo: 'detetive', trechos: _trechos, onEscolha: _comecar) : _tela(c),
      ),
    );
  }

  Widget _tela(Caso c) => LayoutBuilder(builder: (_, box) {
        final deitado = box.maxWidth > box.maxHeight && box.maxHeight < 600;
        final colunas = c.suspeitos.length == 4 ? 2 : (c.suspeitos.length == 6 ? 3 : 4);
        final cartoes = _suspeitos(c, colunas);
        final lado = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _pistas(c),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: Center(
              child: Text(_aviso == null && c.mestre ? [for (var h = 0; h < 3; h++) '${horas[h]} ${tr('det_hora_$h')}'].join('  ·  ') : tr(_aviso ?? 'det_leia'),
                  key: const Key('det_aviso'),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: fonte(15, w: FontWeight.w500, color: _aviso == null ? Cores.ink2 : const Color(0xFFB03A74)).copyWith(height: 1.2)),
            ),
          ),
          const SizedBox(height: 8),
          BotaoFofo(
            key: const Key('det_sei'),
            cor: const Color(0xFFD9478A),
            sombra: const Color(0xFFA82C66),
            onTap: _fechado ? null : _apontar,
            child: Center(child: FittedBox(child: Text(tr('det_sei'), style: fonte(19, color: Colors.white)))),
          ),
          const SizedBox(height: 8),
        ]);
        final topo = Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .85), borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            Text(objetos[c.numero - 1], style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 10),
            Expanded(child: Text(tr('det_some_${c.numero}'), style: fonte(18))),
          ]),
        );
        if (deitado) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 14, children: [
            Expanded(child: SingleChildScrollView(child: Column(children: [topo, const SizedBox(height: 8), cartoes]))),
            Expanded(child: SingleChildScrollView(child: lado)),
          ]);
        }
        return SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(children: [topo, const SizedBox(height: 10), cartoes, const SizedBox(height: 14), lado]),
            ),
          ),
        );
      });

  Widget _suspeitos(Caso c, int colunas) => Column(spacing: 10, children: [
        for (var i = 0; i < c.suspeitos.length; i += colunas)
          Row(spacing: colunas == 4 ? 7 : 10, children: [
            for (var k = i; k < i + colunas; k++) Expanded(child: _cartao(c, k, colunas)),
          ]),
      ]);

  Widget _cartao(Caso c, int i, int colunas) {
    final s = c.suspeitos[i], fora = riscados.contains(i);
    return Semantics(
      button: true,
      label: [
        tr('det_bicho_${s.bicho}'),
        for (var k = 0; k < 2; k++) if (s.usa(k)) tr('det_usa_$k'),
        if (s.cachecol > 0) tr('det_cor_${s.cachecol}'),
        if (c.mestre) '${tr('det_lugar_${s.lugar}')}, ${tr('det_hora_${s.hora}')}',
        if (fora) tr('det_riscado'),
      ].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('det_$i'),
        onTap: () => _tocar(i),
        child: Container(
          decoration: BoxDecoration(
            color: fora ? const Color(0xFFF3EEFB) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: fora ? const Color(0xFFE6DCF2) : Cores.lilac, offset: const Offset(0, 5))],
          ),
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
          child: Column(children: [
            AspectRatio(
              aspectRatio: colunas == 2 ? 1.45 : 1,
              child: Stack(fit: StackFit.expand, children: [
                Opacity(opacity: fora ? .35 : 1, child: CustomPaint(painter: _SuspeitoPainter(s))),
                if (fora) const CustomPaint(painter: _RiscoPainter()),
              ]),
            ),
            FittedBox(child: Text(tr('det_bicho_${s.bicho}'), style: fonte(15, color: fora ? const Color(0xFF9A8AAA) : Cores.ink))),
            if (c.mestre)
              Opacity(
                opacity: fora ? .4 : 1,
                child: FittedBox(child: Text('${lugares[s.lugar]} ${horas[s.hora]}', style: const TextStyle(fontSize: 20))),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _pistas(Caso c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBE9),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Color(0xFFEAD9A0), offset: Offset(0, 5))],
        ),
        child: Column(children: [
          for (final (i, p) in c.pistas.indexed)
            InkWell(
              key: Key('det_pista_$i'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _lidas.contains(i) ? _lidas.remove(i) : _lidas.add(i)),
              child: Container(
                constraints: const BoxConstraints(minHeight: 42),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(color: _contra == i ? const Color(0xFFFFD9E6) : null, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  Icon(_contra == i ? Icons.priority_high_rounded : (_lidas.contains(i) ? Icons.check_circle_rounded : Icons.circle_outlined),
                      size: 27, color: _contra == i ? const Color(0xFFB03A74) : (_lidas.contains(i) ? const Color(0xFF2F9E5B) : const Color(0xFFB9A26A))),
                  const SizedBox(width: 10),
                  Expanded(child: Text(p.texto, style: fonte(17, w: FontWeight.w500).copyWith(height: 1.15))),
                ]),
              ),
            ),
        ]),
      );
}

class _RiscoPainter extends CustomPainter {
  const _RiscoPainter();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = const Color(0xFFD9478A)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final m = s.center(Offset.zero), d = s.shortestSide * .26;
    c.drawLine(m + Offset(-d, -d), m + Offset(d, d), p);
    c.drawLine(m + Offset(d, -d), m + Offset(-d, d), p);
  }

  @override
  bool shouldRepaint(_RiscoPainter o) => false;
}

class _SuspeitoPainter extends CustomPainter {
  final Suspeito s;
  _SuspeitoPainter(this.s);

  @override
  void paint(Canvas c, Size t) {
    final u = min(t.width, t.height) / 100;
    c.translate(t.width / 2, t.height / 2 + 6 * u);
    c.scale(u);
    final e = TextPainter(text: TextSpan(text: bichos[s.bicho], style: const TextStyle(fontSize: 56)), textDirection: TextDirection.ltr)..layout();
    e.paint(c, Offset(-e.width / 2, -e.height / 2));
    if (s.cachecol > 0) {
      final cor = _coresCachecol[s.cachecol - 1];
      final p = Paint()
        ..color = cor
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 11;
      c.drawPath(Path()..moveTo(-24, 27)..quadraticBezierTo(0, 38, 24, 27), p);
      c.drawLine(const Offset(14, 30), const Offset(17, 43), p..color = Color.lerp(cor, Colors.black, .15)!);
    }
    if (s.oculos) {
      for (final x in const [-12.0, 12.0]) {
        c.drawCircle(Offset(x, 1), 10, Paint()..color = Colors.white.withValues(alpha: .5));
        c.drawCircle(Offset(x, 1), 10, Paint()
          ..color = const Color(0xFF33203F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4);
      }
    }
    if (s.chapeu) {
      final p = Paint()..color = const Color(0xFF5A4BC4);
      c.drawRRect(RRect.fromLTRBR(-29, -33, 29, -26, const Radius.circular(4)), p);
      c.drawRRect(RRect.fromLTRBR(-17, -53, 17, -29, const Radius.circular(5)), p);
      c.drawRect(const Rect.fromLTRB(-17, -38, 17, -33), Paint()..color = Cores.gold);
    }
  }

  @override
  bool shouldRepaint(_SuspeitoPainter o) => o.s != s;
}
