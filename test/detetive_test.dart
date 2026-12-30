import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/games/detetive/detetive.dart';
import 'package:jogos_da_julia/games/detetive/regras.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'missoes_fixas.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt', 'missoes': missoesFixas()});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  test('os 30 casos têm uma só resposta, sem pista sobrando', () {
    final culpados = <int>{};
    for (var n = 1; n <= casosDetetive; n++) {
      final c = casoDetetive(n);
      expect(c.suspeitos.length, [4, 6, 8][c.nivel]);
      expect(c.restam(c.pistas), [c.culpado], reason: 'caso $n');
      for (final p in c.pistas) {
        expect(c.restam(c.pistas.where((x) => x != p)).length, greaterThan(1), reason: 'caso $n');
      }
      for (var i = 0; i < c.suspeitos.length; i++) {
        expect(c.pistaContra(i) < 0, i == c.culpado);
      }
      if (c.nivel == 0) expect(c.pistas.every((p) => p.tipo == TipoPista.usa || p.tipo == TipoPista.cor), isTrue);
      culpados.add(c.suspeitos[c.culpado].bicho);
      expect(casoDetetive(n).pistas.map((p) => p.texto), c.pistas.map((p) => p.texto));
    }
    expect(culpados.length, 8); // todo mundo apronta alguma
    expect(objetos.toSet().length, 30);
  });

  Future<DetetiveCorujaState> abrir(WidgetTester t, Size tela, int n) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (var k = 1; k < n; k++) {
      Store.prefs.setInt('detetive_$k', 1);
    }
    await t.pumpWidget(const MaterialApp(home: DetetiveCoruja()));
    await t.pump(const Duration(seconds: 1));
    await t.ensureVisible(find.byKey(Key('detetive_fase_$n')));
    await t.pump();
    await t.tap(find.byKey(Key('detetive_fase_$n')));
    await t.pump(const Duration(seconds: 1));
    return t.state(find.byType(DetetiveCoruja));
  }

  Future<void> tocar(WidgetTester t, String k) async {
    await t.ensureVisible(find.byKey(Key(k)));
    await t.tap(find.byKey(Key(k)));
    await t.pump(const Duration(milliseconds: 100));
  }

  testWidgets('apontar errado mostra a pista e tira uma estrela, sem contar quem foi', (t) async {
    final s = await abrir(t, const Size(375, 667), 11), c = s.caso!;
    await tocar(t, 'det_sei');
    expect(find.text('Risque até sobrar só um.'), findsOneWidget);
    expect(s.erros, 0);
    final outro = c.culpado == 0 ? 1 : 0;
    for (var i = 0; i < 6; i++) {
      if (i != outro) await tocar(t, 'det_$i');
    }
    await tocar(t, 'det_sei');
    expect(s.erros, 1);
    expect(find.text('Não combina com a pista marcada. Olhe de novo!'), findsOneWidget);
    await tocar(t, 'det_$outro');
    await tocar(t, 'det_${c.culpado}');
    await tocar(t, 'det_sei');
    expect(Store.prefs.getInt('detetive_11'), 2);
    await t.pump(const Duration(seconds: 2));
    Recompensas.pegarNovidades();
    await t.tap(find.text('Próxima fase'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(s.caso!.numero, 12);
    expect(s.riscados, isEmpty);
    expect(Recompensas.progresso('detetive'), 11);
  });

  testWidgets('cabe em telas pequenas e grandes, em todos os idiomas', (t) async {
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      for (final tela in const [Size(320, 568), Size(393, 852), Size(1024, 1366), Size(852, 393)]) {
        for (final n in [1, 11, 30]) {
          await t.pumpWidget(const SizedBox());
          await abrir(t, tela, n);
          expect(t.takeException(), isNull, reason: '${i.name} $tela $n');
        }
      }
    }
    I18n.atual.value = Idioma.pt;
  });
}
