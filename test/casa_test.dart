import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Com a letra de verdade: a letra padrão dos testes é bem mais larga.
  setUpAll(() async {
    final f = FontLoader('Fredoka');
    for (final p in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      f.addFont(rootBundle.load('assets/fonts/Fredoka-$p.ttf'));
    }
    await f.load();
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt', 'inicio_lista': true});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  Future<void> abrirInicio(WidgetTester t, Size tela) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: Inicio()));
    for (var i = 0; i < 3; i++) {
      await t.pump(const Duration(seconds: 1));
    }
  }

  testWidgets('no celular comum os jogos novos de pensar aparecem logo e rolando se chega a todos', (t) async {
    await abrirInicio(t, const Size(393, 852));
    final barra = t.getTopLeft(find.byKey(const Key('aba_jogos'))).dy;
    for (final j in jogos.where((j) => j.novo && j.grupo == Grupo.pensar)) {
      expect(t.getBottomLeft(find.byKey(Key('jogo_${j.id}'))).dy, lessThanOrEqualTo(barra), reason: j.id);
    }
    for (final g in Grupo.values) {
      for (final j in jogos.where((j) => j.grupo == g)) {
        await t.scrollUntilVisible(find.byKey(Key('jogo_${j.id}')), 80, scrollable: find.byType(Scrollable).first);
        await t.pump(const Duration(seconds: 1)); // o cartão termina de crescer
        final nome = find.text(j.nome); // o nome não encolhe para caber
        expect(t.getRect(nome).height, closeTo(t.getSize(nome).height, .5), reason: j.id);
      }
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });
}
