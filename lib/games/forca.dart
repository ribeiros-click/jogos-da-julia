import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../familia/diario.dart';
import '../recompensas/recompensas.dart';
import '../i18n.dart';
import '../palavras.dart';

class Forca extends StatefulWidget {
  const Forca({super.key});
  @override
  State<Forca> createState() => _ForcaState();
}

class _ForcaState extends State<Forca> {
  static const maxErros = 6;

  String? escolha; // tema escolhido ou '*'
  late String tema, original, palavra, simples; // original pode ter '|caracteres'
  final tentadas = <String>{};
  int erros = 0;
  bool fim = false, perdeu = false;
  Timer? _t;

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _sair() {
    _t?.cancel();
    setState(() => escolha = null);
  }

  void jogar(String e) {
    _t?.cancel();
    final temas = temasForca;
    final t = e == '*' ? pick(temas.keys.toList()) : e;
    final o = pick(temas[t]!);
    final p = palavraBase(o);
    setState(() {
      escolha = e;
      tema = t;
      original = o;
      palavra = p;
      simples = semAcento(p);
      tentadas.clear();
      erros = 0;
      fim = perdeu = false;
    });
  }

  void chutar(String l) {
    if (fim || tentadas.contains(l)) return;
    setState(() => tentadas.add(l));
    if (simples.contains(l)) {
      Sfx.ok();
      if (simples.split('').every((c) => c == ' ' || tentadas.contains(c))) {
        fim = true;
        Recompensas.registrar('forca_palavra');
        Diario.palavra(palavra);
        final est = erros <= 1 ? 3 : erros <= 3 ? 2 : 1;
        Store.addEstrelas(est); // guarda já, mesmo que ela volte antes da janela
        _t = Timer(const Duration(milliseconds: 700), () => _resultado(tr('acertou'), tr('palavra_era', {'p': palavraMostrada(original)}), est, true));
      }
    } else {
      Sfx.bad();
      setState(() => erros++);
      if (erros >= maxErros) {
        setState(() => fim = perdeu = true);
        _t = Timer(const Duration(milliseconds: 1500), () => _resultado(tr('quase_flor'), tr('palavra_era_outra', {'p': palavraMostrada(original)}), 0, false));
      }
    }
  }

  Future<void> _resultado(String titulo, String msg, int est, bool vit) async {
    if (!mounted) return;
    final deNovo = await mostrarResultado(context, titulo: titulo, msg: msg, estrelas: est, ganhar: 0, vitoria: vit);
    if (!mounted) return;
    deNovo ? jogar(escolha!) : _sair();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: escolha == null,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) _sair();
        },
        child: TelaJogo(
          titulo: '🌷 ${tr('forca')}',
          fala: escolha == null ? tr('como_forca') : tr('dica_t', {'t': tr(tema)}),
          child: escolha == null
              ? Escolha<String>(
                  titulo: tr('escolha_tema'),
                  opcoes: [
                    for (final t in temasForca.keys) Opcao(tr(t), iconesTemas[t]!, t),
                    Opcao(tr('surpresa'), '🎁', '*', sub: tr('qualquer_tema'), larga: true),
                  ],
                  onEscolha: jogar,
                )
              : _jogo(),
        ),
      );

  Widget _jogo() => Column(children: [
        Hud(children: [
          Text(tr('chances_n', {'n': maxErros - erros}), style: fonte(17, w: FontWeight.w500)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            decoration: BoxDecoration(color: const Color(0xFFFFF0F7), borderRadius: BorderRadius.circular(99)),
            child: Text(tr('dica_t', {'t': '${iconesTemas[tema]} ${tr(tema)}${palavraExtra(original) == null ? '' : ' · ${palavraExtra(original)}'}'}), style: fonte(15, w: FontWeight.w500, color: Cores.ink2)),
          ),
        ]),
        Expanded(
          child: Center(
            child: AspectRatio(aspectRatio: 200 / 250, child: _Flor(caidas: erros, triste: perdeu)),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
          for (var i = 0; i < palavra.length; i++)
            if (palavra[i] == ' ')
              const SizedBox(width: 14)
            else
              Builder(builder: (_) {
                final mostra = tentadas.contains(simples[i]);
                final revela = mostra || perdeu;
                return Container(
                  width: 32,
                  height: 44,
                  alignment: Alignment.bottomCenter,
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Cores.purple, width: 4))),
                  child: AnimatedScale(
                    scale: revela ? 1 : 0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutBack,
                    child: Text(palavra[i], style: fonte(28, w: FontWeight.w700, color: mostra ? Cores.ink : Cores.red)),
                  ),
                );
              }),
        ]),
        const SizedBox(height: 14),
        LayoutBuilder(builder: (_, box) {
          const cols = 7, gap = 6.0;
          final w = (box.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(spacing: gap, runSpacing: gap + 2, children: [
            for (final l in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split(''))
              SizedBox(
                width: w,
                child: _Tecla(
                  letra: l,
                  estado: !tentadas.contains(l) ? 0 : (simples.contains(l) ? 1 : 2),
                  onTap: () => chutar(l),
                ),
              ),
          ]);
        }),
      ]);
}

class _Tecla extends StatelessWidget {
  final String letra;
  final int estado; // 0 livre, 1 certa, 2 errada
  final VoidCallback onTap;
  const _Tecla({required this.letra, required this.estado, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final (cor, sombra, texto) = switch (estado) {
      1 => (Cores.green, const Color(0xFF1E9E55), Colors.white),
      2 => (const Color(0xFFFFD6D6), const Color(0xFFF5A5A5), const Color(0xFFC0392B)),
      _ => (Colors.white, Cores.lilac, Cores.ink),
    };
    return Opacity(
      opacity: estado == 2 ? .7 : 1,
      child: BotaoFofo(
        cor: cor,
        sombra: sombra,
        raio: 12,
        somAoTocar: false,
        padding: const EdgeInsets.symmetric(vertical: 8),
        onTap: estado == 0 ? onTap : null,
        child: Center(child: Text(letra, style: fonte(21, color: texto))),
      ),
    );
  }
}

/// Flor com 6 pétalas: cada erro derruba uma pétala
class _Flor extends StatelessWidget {
  final int caidas;
  final bool triste;
  const _Flor({required this.caidas, required this.triste});
  static const coresPetalas = [Cores.pink, Color(0xFFFF9F43), Cores.gold, Cores.purple, Color(0xFF48DBFB), Cores.green];

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, box) {
        final s = box.maxWidth / 200;
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(child: CustomPaint(painter: _CaulePainter())),
          for (var i = 0; i < 6; i++)
            TweenAnimationBuilder<double>(
              tween: Tween(end: i < caidas ? 1 : 0),
              duration: const Duration(milliseconds: 1300),
              curve: Curves.easeIn,
              builder: (_, q, _) {
                final ang = i * pi / 3;
                final cx = 100 + sin(ang) * 38, cy = 80 - cos(ang) * 38;
                return Positioned(
                  left: (cx - 20 + q * 30) * s,
                  top: (cy - 30 + q * 170) * s,
                  child: Opacity(
                    opacity: 1 - q,
                    child: Transform.rotate(
                      angle: ang + q * 2.8,
                      child: CustomPaint(size: Size(40 * s, 60 * s), painter: _PetalaPainter(coresPetalas[i])),
                    ),
                  ),
                );
              },
            ),
          Positioned.fill(child: CustomPaint(painter: _CaraPainter(triste))),
        ]);
      });
}

final _contorno = Paint()
  ..color = Cores.ink
  ..style = PaintingStyle.stroke
  ..strokeWidth = 3
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

void _preenche(Canvas c, Path p, Color cor) {
  c.drawPath(p, Paint()..color = cor);
  c.drawPath(p, _contorno);
}

class _PetalaPainter extends CustomPainter {
  final Color cor;
  _PetalaPainter(this.cor);
  @override
  void paint(Canvas c, Size s) => _preenche(c, Path()..addOval(Offset.zero & s), cor);
  @override
  bool shouldRepaint(_PetalaPainter o) => o.cor != cor;
}

class _CaulePainter extends CustomPainter {
  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    c.drawPath(
        Path()
          ..moveTo(100, 110)
          ..cubicTo(95, 150, 105, 180, 100, 205),
        Paint()
          ..color = Cores.green
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round);
    const folha = Color(0xFF55EFC4);
    _preenche(c, Path()..moveTo(100, 165)..cubicTo(75, 145, 55, 155, 52, 170)..cubicTo(70, 180, 90, 178, 100, 165)..close(), folha);
    _preenche(c, Path()..moveTo(101, 150)..cubicTo(125, 130, 145, 140, 148, 155)..cubicTo(130, 165, 110, 163, 101, 150)..close(), folha);
    _preenche(c, Path()..moveTo(62, 200)..lineTo(138, 200)..lineTo(128, 245)..lineTo(72, 245)..close(), const Color(0xFFE17055));
    _preenche(c, Path()..addRRect(RRect.fromLTRBR(56, 196, 144, 210, const Radius.circular(6))), const Color(0xFFFAB1A0));
  }

  @override
  bool shouldRepaint(_CaulePainter o) => false;
}

class _CaraPainter extends CustomPainter {
  final bool triste;
  _CaraPainter(this.triste);
  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    _preenche(c, Path()..addOval(Rect.fromCircle(center: const Offset(100, 80), radius: 26)), const Color(0xFFFFEAA7));
    final tinta = Paint()..color = Cores.ink;
    c.drawCircle(const Offset(91, 75), 3.5, tinta);
    c.drawCircle(const Offset(109, 75), 3.5, tinta);
    final bochecha = Paint()..color = Cores.pink.withValues(alpha: .5);
    c.drawCircle(const Offset(84, 85), 4, bochecha);
    c.drawCircle(const Offset(116, 85), 4, bochecha);
    c.drawPath(
        triste
            ? (Path()
              ..moveTo(90, 93)
              ..quadraticBezierTo(100, 83, 110, 93))
            : (Path()
              ..moveTo(90, 87)
              ..quadraticBezierTo(100, 97, 110, 87)),
        _contorno);
  }

  @override
  bool shouldRepaint(_CaraPainter o) => o.triste != triste;
}
