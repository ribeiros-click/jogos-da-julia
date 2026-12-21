import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'i18n.dart';

const versaoApp = '1.3.0';

/// Tela "Sobre" com as fotos da família
class Sobre extends StatelessWidget {
  const Sobre({super.key});

  @override
  Widget build(BuildContext context) => TelaJogo(
        titulo: tr('sobre'),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const SizedBox(height: 6),
            Entrada(child: _Polaroid(n: 1, legenda: tr('legenda1'), giro: -.04)),
            const SizedBox(height: 22),
            Entrada(atraso: 150, child: _Polaroid(n: 2, legenda: tr('legenda2'), giro: .035)),
            const SizedBox(height: 26),
            Entrada(
              atraso: 300,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 6))],
                ),
                child: Column(children: [
                  Text('Jogos da Julia', style: fonte(28, w: FontWeight.w700, color: Cores.pinkDark)),
                  const SizedBox(height: 6),
                  Text(tr('sobre_amor'),
                      textAlign: TextAlign.center, style: fonte(19, w: FontWeight.w500, color: Cores.ink)),
                  const SizedBox(height: 14),
                  Text(tr('sobre_priv'),
                      textAlign: TextAlign.center, style: fonte(15, w: FontWeight.w400, color: Cores.ink2)),
                  const SizedBox(height: 14),
                  Text(tr('versao', {'v': versaoApp}), style: fonte(14, w: FontWeight.w400, color: Cores.ink2)),
                  Text('juju.ribeiros.click', style: fonte(14, w: FontWeight.w400, color: Cores.ink2)),
                ]),
              ),
            ),
          ],
        ),
      );
}

/// Mostra a foto em desenho; um toque revela a foto original (e outro volta)
class _Polaroid extends StatefulWidget {
  final int n;
  final String legenda;
  final double giro;
  const _Polaroid({required this.n, required this.legenda, required this.giro});

  @override
  State<_Polaroid> createState() => _PolaroidState();
}

class _PolaroidState extends State<_Polaroid> {
  bool original = false;

  @override
  Widget build(BuildContext context) => Center(
        child: GestureDetector(
          onTap: () {
            Sfx.pop();
            setState(() => original = !original);
          },
          child: Transform.rotate(
            angle: widget.giro,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 340),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [BoxShadow(color: Cores.ink.withValues(alpha: .18), blurRadius: 14, offset: const Offset(0, 6))],
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Stack(fit: StackFit.expand, children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 450),
                        child: Image.asset(
                          'assets/fotos/${original ? 'foto' : 'desenho'}${widget.n}.jpg',
                          key: ValueKey(original),
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .85),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(original ? '🎨' : '📷', style: const TextStyle(fontSize: 18)),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 8),
                Text(widget.legenda, style: fonte(20, w: FontWeight.w500, color: Cores.ink)),
              ]),
            ),
          ),
        ),
      );
}
