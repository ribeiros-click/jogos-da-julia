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
    SharedPreferences.setMockInitialValues({'idioma': 'pt'});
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

  testWidgets('no celular comum os 14 jogos cabem sem rolar', (t) async {
    await abrirInicio(t, const Size(393, 852));
    final barra = t.getTopLeft(find.byKey(const Key('aba_jogos'))).dy;
    for (final j in jogos) {
      expect(t.getBottomLeft(find.byKey(Key('jogo_${j.id}'))).dy, lessThan(barra), reason: j.id);
      final nome = find.text(j.nome); // o nome não encolhe para caber
      expect(t.getRect(nome).height, closeTo(t.getSize(nome).height, .5), reason: j.id);
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });
}
