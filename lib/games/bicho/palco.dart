import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../conforto.dart';
import '../../i18n.dart';
import 'desenho.dart';
import 'regras.dart';

/// Onde o filhote fica num espaço deste tamanho: o pé e o tamanho da cabeça.
(Offset, double) lugarDoFilhote(Size s) => (Offset(s.width / 2, s.height * .88), min(s.height * .88 / 4.4, s.width / 4));

/// O centro do rosto dele.
Offset rostoDoFilhote(Size s) {
  final (pe, e) = lugarDoFilhote(s);
  return pe - Offset(0, e * 1.95);
}

/// Base de toda tela com o filhote: conta o tempo e desenha o quarto.
abstract class PalcoState<T extends StatefulWidget> extends State<T> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((agora) {
    final dt = min(.05, (agora - _antes).inMicroseconds / 1e6);
    _antes = agora;
    if (!mounted) return;
    setState(() {
      tempo += dt;
      passo(dt);
    });
  });
  Duration _antes = Duration.zero;
  double tempo = 0;
  final _sorte = Random();

  /// Coraçõezinhos e estrelas que sobem: ícone, lugar e idade.
  final List<(String, Offset, double)> _brilhos = [];

  void passo(double dt) {}

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  Pose get parado => poseParado(tempo, calmo: Conforto.calmo);

  void brilhar(String icone, {int n = 6}) {
    for (var i = 0; i < (Conforto.calmo ? 1 : n); i++) {
      _brilhos.add((icone, Offset(_sorte.nextDouble() * 1.6 - .8, -1.6 - _sorte.nextDouble()), tempo + i * .08));
    }
  }

  /// O quarto, o filhote e, por cima, o que [frente] desenhar.
  Widget palco(Bichinhos b, Pose pose, {void Function(Canvas c, Size s)? frente, void Function(Canvas c, Size s)? atras, double noite = 0, bool quintal = false}) {
    _brilhos.removeWhere((x) => tempo - x.$3 > 1.4);
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: CustomPaint(size: Size.infinite, painter: _Palco(b, pose, [..._brilhos], tempo, frente, atras, noite, quintal)),
      ),
    );
  }
}

class _Palco extends CustomPainter {
  final Bichinhos b;
  final Pose pose;
  final List<(String, Offset, double)> brilhos;
  final double tempo, noite;
  final void Function(Canvas c, Size s)? frente, atras;
  final bool quintal;
  _Palco(this.b, this.pose, this.brilhos, this.tempo, this.frente, this.atras, this.noite, this.quintal);

  @override
  void paint(Canvas c, Size s) {
    final chao = s.height * .72;
    Paint p(Color x) => Paint()..color = x;
    if (quintal) {
      c.drawRect(Offset.zero & s, p(const Color(0xFFCDEBFB)));
      for (final (x, y, r) in const [(.18, .14, .05), (.24, .12, .07), (.31, .15, .05), (.72, .22, .05), (.79, .2, .065), (.86, .23, .045)]) {
        c.drawCircle(Offset(s.width * x, s.height * y), s.shortestSide * r, p(Colors.white));
      }
      c.drawOval(Rect.fromLTRB(-s.width * .3, chao - s.height * .12, s.width * .7, s.height * 1.2), p(const Color(0xFFA5DB95)));
      c.drawRect(Rect.fromLTRB(0, chao, s.width, s.height), p(const Color(0xFF8ACB7C)));
    } else {
      c.drawRect(Offset.zero & s, p(const Color(0xFFFFE9F2)));
      for (var x = s.width * .06; x < s.width; x += s.width * .16) {
        c.drawRect(Rect.fromLTWH(x, 0, s.width * .05, chao), p(const Color(0xFFFFF3F8)));
      }
      c.drawRect(Rect.fromLTRB(0, chao, s.width, s.height), p(const Color(0xFFEFC892)));
      c.drawRect(Rect.fromLTWH(0, chao - 5, s.width, 10), p(Colors.white));
      final w = min(s.width * .2, s.height * .2), j = Rect.fromLTWH(s.width * .05, s.height * .1, w, w * 1.1);
      c.drawRRect(RRect.fromRectAndRadius(j.inflate(5), const Radius.circular(12)), p(const Color(0xFFD9A066)));
      c.drawRRect(RRect.fromRectAndRadius(j, const Radius.circular(8)), p(Color.lerp(const Color(0xFFBDE7FF), const Color(0xFF2A2C5E), noite)!));
      c.drawCircle(j.center, w * .2, p(Color.lerp(const Color(0xFFFFD84F), const Color(0xFFFDF6D0), noite)!));
      c.drawLine(j.topCenter, j.bottomCenter, p(const Color(0xFFD9A066))..strokeWidth = 4);
    }
    final (pe, e) = lugarDoFilhote(s);
    if (!quintal) {
      c.drawOval(Rect.fromCenter(center: pe + Offset(0, e * .06), width: e * 3.2, height: e * .6), p(const Color(0xFFD9C8FF)));
    }
    atras?.call(c, s);
    c.save();
    c.translate(pe.dx, pe.dy);
    c.scale(e);
    c.drawOval(Rect.fromCenter(center: Offset(pose.x, 0), width: 1.5 - pose.alto * .5, height: .22), p(const Color(0x264A2C5A)));
    desenharFilhote(c, b.filhote!.especie, pose: pose, usando: b.usando.values);
    c.restore();
    if (noite > 0) c.drawRect(Offset.zero & s, p(const Color(0xFF1E1B4B).withValues(alpha: .55 * noite)));
    frente?.call(c, s);
    for (final (icone, o, desde) in brilhos) {
      final t = (tempo - desde) / 1.4;
      if (t < 0) continue;
      emoji(c, icone, pe + Offset(o.dx, o.dy - t * 1.1) * e, e * .42, opaco: 1 - t * t);
    }
  }

  @override
  bool shouldRepaint(_Palco o) => true;
}

/// A frase curta que diz o que fazer.
class Recado extends StatelessWidget {
  final String texto;
  const Recado(this.texto, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 50),
        alignment: Alignment.center,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Text(texto, textAlign: TextAlign.center, style: fonte(18, w: FontWeight.w500)),
      );
}

String nomeTruque(int i) => tr('bic_t$i');
