import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../familia/diario.dart';
import '../i18n.dart';

/// Um canteiro para cada tabuada: a planta cresce quando ela acerta a conta.
class Horta extends StatelessWidget {
  const Horta({super.key});

  static String planta(Dominio d) => switch (d) {
        Dominio.nada => '',
        Dominio.treinar => '💧',
        Dominio.quase => '🌱',
        Dominio.sabe => '🌻',
      };

  static int get floridas => Diario.tabuada(Store.prefs).values.where((d) => d == Dominio.sabe).length;

  @override
  Widget build(BuildContext context) {
    final t = Diario.tabuada(Store.prefs);
    return TelaJogo(
      titulo: '🌻 ${tr('horta')}',
      fala: tr('horta_como'),
      child: ListView(padding: const EdgeInsets.only(bottom: 16), children: [
        Text(tr('horta_como'), textAlign: TextAlign.center, style: fonte(16, w: FontWeight.w400, color: Cores.ink2)),
        const SizedBox(height: 8),
        Wrap(alignment: WrapAlignment.center, spacing: 14, children: [
          for (final d in const [Dominio.treinar, Dominio.quase, Dominio.sabe])
            Text('${planta(d)} ${tr('horta_${d.name}')}', style: fonte(15, w: FontWeight.w500)),
        ]),
        const SizedBox(height: 10),
        for (var a = 2; a <= 10; a++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: BotaoFofo(
              key: Key('canteiro_$a'),
              padding: const EdgeInsets.all(10),
              sombra: const Color(0xFF6BCB77),
              onTap: () => Navigator.of(context).pop(a),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Flexible(child: Text(tr('tabuada_do', {'n': a}), style: fonte(18))),
                  Text('🌻 ${[for (var b = 1; b <= 10; b++) t[(a, b)]].where((d) => d == Dominio.sabe).length}/10', style: fonte(16)),
                ]),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(color: const Color(0xFF8A5A3B), borderRadius: BorderRadius.circular(16)),
                  child: Column(children: [
                    for (final l in const [1, 6])
                      Row(children: [
                        for (var b = l; b < l + 5; b++)
                          Expanded(
                            child: Semantics(
                              label: '$a × $b: ${tr('dom_${t[(a, b)]!.name}')}',
                              excludeSemantics: true,
                              child: Container(
                                height: 58,
                                margin: const EdgeInsets.all(2),
                                decoration: BoxDecoration(color: const Color(0xFF6E4429), borderRadius: BorderRadius.circular(12)),
                                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  SizedBox(
                                    height: 34,
                                    child: Text(planta(t[(a, b)]!), style: const TextStyle(fontSize: 25)),
                                  ),
                                  Text('×$b', style: fonte(14, color: Colors.white).copyWith(height: 1.1)),
                                ]),
                              ),
                            ),
                          ),
                      ]),
                  ]),
                ),
              ]),
            ),
          ),
      ]),
    );
  }
}
