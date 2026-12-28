import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../recompensas/recompensas.dart';
import '../i18n.dart';

/// Uma parte do desenho que pode ser pintada
class _Area {
  final Path path;
  _Area(this.path);
}

class _Desenho {
  final String nome, icone;
  final List<_Area> areas;
  final void Function(Canvas c)? detalhes; // traços que não pintam (olhos, antenas...)
  _Desenho(this.nome, this.icone, this.areas, [this.detalhes]);
}

Path _ret(double x, double y, double w, double h, [double r = 0]) =>
    Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)));
Path _circ(double x, double y, double r) => Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
Path _elip(double x, double y, double rx, double ry, [double graus = 0, Offset? em]) {
  final p = Path()..addOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2));
  if (graus == 0) return p;
  final o = em ?? Offset(x, y);
  final m = Matrix4.identity()
    ..translateByDouble(o.dx, o.dy, 0, 1)
    ..rotateZ(graus * pi / 180)
    ..translateByDouble(-o.dx, -o.dy, 0, 1);
  return p.transform(m.storage);
}

Path _poli(List<double> pts) {
  final p = Path()..moveTo(pts[0], pts[1]);
  for (var i = 2; i < pts.length; i += 2) {
    p.lineTo(pts[i], pts[i + 1]);
  }
  return p..close();
}

final _tinta = Paint()..color = Cores.ink;
final _traco = Paint()
  ..color = Cores.ink
  ..style = PaintingStyle.stroke
  ..strokeWidth = 3
  ..strokeCap = StrokeCap.round;

final desenhos = <String, _Desenho>{
  'flor': _Desenho('desenho_flor', '🌸', [
    _Area(_ret(2, 2, 296, 296, 20)),
    _Area(_ret(2, 230, 296, 68)),
    _Area(_circ(250, 52, 28)),
    _Area(_elip(60, 80, 34, 16)),
    _Area(_ret(144, 140, 12, 100)),
    _Area(Path()..moveTo(150, 210)..cubicTo(120, 188, 98, 198, 92, 214)..cubicTo(115, 226, 136, 222, 150, 210)..close()),
    _Area(Path()..moveTo(150, 188)..cubicTo(180, 166, 202, 176, 208, 192)..cubicTo(186, 204, 164, 200, 150, 188)..close()),
    for (var a = 0; a < 360; a += 60) _Area(_elip(150, 82, 22, 34, a.toDouble(), const Offset(150, 118))),
    _Area(_circ(150, 118, 24)),
  ]),
  'casa': _Desenho('desenho_casa', '🏡', [
    _Area(_ret(2, 2, 296, 296, 20)),
    _Area(_ret(2, 240, 296, 58)),
    _Area(_circ(55, 55, 26)),
    _Area(_elip(230, 60, 42, 18)),
    _Area(_ret(185, 88, 24, 50)),
    _Area(_poli([55, 150, 150, 78, 245, 150])),
    _Area(_ret(72, 150, 156, 92)),
    _Area(_ret(133, 186, 34, 56, 4)),
    _Area(_ret(88, 166, 32, 30)),
    _Area(_ret(180, 166, 32, 30)),
    _Area(_circ(32, 246, 18)),
    _Area(_circ(268, 246, 18)),
  ], (c) => c.drawCircle(const Offset(160, 216), 3, _tinta)),
  'peixe': _Desenho('desenho_peixe', '🐠', [
    _Area(_ret(2, 2, 296, 296, 20)),
    _Area(_ret(2, 252, 296, 46)),
    _Area(Path()..moveTo(40, 252)..cubicTo(28, 222, 55, 200, 40, 168)..cubicTo(62, 194, 52, 226, 60, 252)..close()),
    _Area(Path()..moveTo(250, 252)..cubicTo(238, 226, 262, 206, 252, 180)..cubicTo(272, 204, 264, 230, 270, 252)..close()),
    _Area(_poli([212, 150, 266, 108, 266, 192])),
    _Area(Path()..moveTo(118, 110)..cubicTo(138, 72, 178, 78, 188, 112)..close()),
    _Area(_elip(150, 150, 76, 48)),
    _Area(Path()..moveTo(156, 104)..cubicTo(172, 130, 172, 170, 156, 196)..cubicTo(144, 170, 144, 130, 156, 104)..close()),
    _Area(_circ(104, 140, 13)),
    _Area(_circ(66, 90, 10)),
    _Area(_circ(52, 60, 7)),
    _Area(_circ(70, 36, 5)),
  ], (c) {
    c.drawCircle(const Offset(101, 140), 5, _tinta);
    c.drawPath(Path()..moveTo(90, 166)..quadraticBezierTo(100, 174, 112, 166), _traco);
  }),
  'borboleta': _Desenho('desenho_borboleta', '🦋', [
    _Area(_ret(2, 2, 296, 296, 20)),
    _Area(_elip(105, 110, 58, 46, -20)),
    _Area(_elip(195, 110, 58, 46, 20)),
    _Area(_elip(115, 190, 42, 36, 25)),
    _Area(_elip(185, 190, 42, 36, -25)),
    _Area(_circ(98, 105, 16)),
    _Area(_circ(202, 105, 16)),
    _Area(_circ(118, 192, 11)),
    _Area(_circ(182, 192, 11)),
    _Area(_elip(150, 155, 12, 66)),
    _Area(_circ(150, 82, 16)),
    _Area(_circ(40, 262, 20)),
    _Area(_circ(260, 262, 20)),
  ], (c) {
    c.drawPath(Path()..moveTo(144, 68)..quadraticBezierTo(134, 40, 116, 34), _traco);
    c.drawPath(Path()..moveTo(156, 68)..quadraticBezierTo(166, 40, 184, 34), _traco);
    c.drawCircle(const Offset(145, 80), 2.5, _tinta);
    c.drawCircle(const Offset(155, 80), 2.5, _tinta);
  }),
};

class Pintura extends StatefulWidget {
  const Pintura({super.key});
  @override
  State<Pintura> createState() => _PinturaState();
}

class _PinturaState extends State<Pintura> {
  static const paleta = [
    Color(0xFFFF7EB6), Color(0xFFFD79A8), Color(0xFFFF6B6B), Color(0xFFFF9F43),
    Color(0xFFFFC93C), Color(0xFFFFEAA7), Color(0xFF2ECC71), Color(0xFF55EFC4),
    Color(0xFF48DBFB), Color(0xFF0984E3), Color(0xFF8B7CF6), Color(0xFFA29BFE),
    Color(0xFFE056FD), Color(0xFF8D6E63), Color(0xFFFFFFFF), Color(0xFF2D3436),
  ];
  static const branco = 0xFFFFFFFF; // parte ainda sem pintar
  static const brancoPintado = 0xFFFFFFFE; // igual aos olhos, mas ela escolheu o branco
  String? id;
  Color cor = paleta[0];
  List<int> cores = [];

  void abrir(String i) {
    final n = desenhos[i]!.areas.length;
    final salvo = Store.prefs.getStringList('pint_$i');
    setState(() {
      id = i;
      cores = (salvo != null && salvo.length == n) ? salvo.map(int.parse).toList() : List.filled(n, branco);
    });
  }

  void _salvar() => Store.prefs.setStringList('pint_$id', cores.map((c) => '$c').toList());

  void tocar(Offset p) {
    final d = desenhos[id]!;
    for (var i = d.areas.length - 1; i >= 0; i--) {
      if (d.areas[i].path.contains(p)) {
        Sfx.pop();
        final c = cor.toARGB32();
        setState(() => cores[i] = c == branco ? brancoPintado : c);
        _salvar();
        return;
      }
    }
  }

  Future<void> terminei() async {
    final brancas = cores.where((c) => c == branco).length;
    if (brancas > 2) {
      Sfx.bad();
      avisar(context, tr('faltam_partes', {'n': brancas}));
      return;
    }
    final primeira = !(Store.prefs.getBool('pint_done_$id') ?? false);
    Store.prefs.setBool('pint_done_$id', true);
    Recompensas.registrar('pintura_desenho');
    final continuar = await mostrarResultado(context,
        titulo: tr('que_lindo'),
        msg: primeira ? tr('ganhou_3') : tr('obra_linda'),
        estrelas: primeira ? 3 : 0,
        textoDeNovo: tr('continuar_pintando'));
    if (!mounted) return;
    if (!continuar) setState(() => id = null);
  }

  Future<void> apagar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(tr('apagar_tudo'), style: fonte(22)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('nao'), style: fonte(18, color: Cores.ink2))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('apagar'), style: fonte(18, color: Cores.pinkDark))),
        ],
      ),
    );
    if (ok == true) {
      setState(() => cores = List.filled(cores.length, branco));
      _salvar();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: id == null,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) setState(() => id = null);
        },
        child: TelaJogo(
          titulo: '🎨 ${tr('pintura')}',
          fala: tr('como_pintura'),
          child: id == null
              ? Escolha<String>(
                  titulo: tr('o_que_pintar'),
                  opcoes: [
                    for (final e in desenhos.entries)
                      Opcao(tr(e.value.nome), e.value.icone, e.key,
                          sub: (Store.prefs.getBool('pint_done_${e.key}') ?? false) ? '⭐ ${tr('ja_pintou')}' : null),
                  ],
                  onEscolha: abrir,
                )
              : _tela(),
        ),
      );

  Widget _tela() => Column(children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(builder: (_, box) {
                final s = box.maxWidth / 300;
                return GestureDetector(
                  onTapUp: (e) => tocar(e.localPosition / s),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [BoxShadow(color: Color(0xFFECDCF3), offset: Offset(0, 6))],
                    ),
                    child: CustomPaint(painter: _DesenhoPainter(desenhos[id]!, cores)),
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(builder: (_, box) {
          const gap = 8.0;
          final w = (box.maxWidth - gap * 7) / 8;
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (final c in paleta)
              GestureDetector(
                onTap: () {
                  Sfx.tap();
                  setState(() => cor = c);
                },
                child: AnimatedScale(
                  scale: c == cor ? 1.18 : 1,
                  duration: const Duration(milliseconds: 150),
                  child: Container(
                    width: w,
                    height: w,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(color: c == cor ? Cores.ink : Colors.white, width: 3),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .15), offset: const Offset(0, 3))],
                    ),
                  ),
                ),
              ),
          ]);
        }),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: BotaoFofo(
              padding: const EdgeInsets.symmetric(vertical: 12),
              onTap: apagar,
              child: Center(child: Text('🧽 ${tr('apagar')}', style: fonte(17))),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: BotaoFofo(
              cor: Cores.pink,
              sombra: Cores.pinkDark,
              padding: const EdgeInsets.symmetric(vertical: 12),
              onTap: terminei,
              child: Center(child: Text(tr('terminei'), style: fonte(17, color: Colors.white))),
            ),
          ),
        ]),
      ]);
}

class _DesenhoPainter extends CustomPainter {
  final _Desenho d;
  final List<int> cores;
  _DesenhoPainter(this.d, this.cores);
  @override
  void paint(Canvas c, Size size) {
    c.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24)));
    c.scale(size.width / 300);
    final contorno = Paint()
      ..color = Cores.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < d.areas.length; i++) {
      c.drawPath(d.areas[i].path, Paint()..color = Color(cores[i]));
      c.drawPath(d.areas[i].path, contorno);
    }
    d.detalhes?.call(c);
  }

  @override
  bool shouldRepaint(_DesenhoPainter o) => true;
}
