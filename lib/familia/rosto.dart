import 'package:material_ui/material_ui.dart';

import '../games/atelie/boneca.dart';
import '../games/atelie/pecas.dart';

/// O rosto redondo de uma personagem.
class Rosto extends StatelessWidget {
  final Personagem quem;
  final double tamanho;
  const Rosto(this.quem, {super.key, this.tamanho = 72});
  @override
  Widget build(BuildContext context) => ClipOval(
        child: SizedBox.square(dimension: tamanho, child: CustomPaint(painter: RostoPainter(quem))),
      );
}

class RostoPainter extends CustomPainter {
  final Personagem q;
  const RostoPainter(this.q);
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFFFE4F1));
    c.scale(s.width / 104);
    c.translate(52, 28);
    pintarBoneca(c, Look(q, const {}));
  }

  @override
  bool shouldRepaint(RostoPainter o) => o.q != q;
}
