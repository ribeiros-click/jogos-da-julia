import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/adulto.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/sobre.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final abertos = <Uri>[];
  var funciona = true;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt'});
    await Store.init();
    I18n.atual.value = Idioma.pt;
    abertos.clear();
    funciona = true;
    abrirNoNavegador = (u) async {
      abertos.add(u);
      return funciona;
    };
  });

  Future<void> abrirContinha(WidgetTester t, [Size tamanho = const Size(375, 667)]) async {
    t.view.physicalSize = tamanho;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: Sobre()));
    await t.pump(const Duration(seconds: 1));
    final link = find.byKey(const Key('privacidade'));
    await t.scrollUntilVisible(link, 200, scrollable: find.byType(Scrollable).first);
    await t.pump(const Duration(seconds: 1));
    await t.ensureVisible(link);
    await t.pump();
    await t.tap(link);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
  }

  String conta(WidgetTester t) => t.widget<Text>(find.byKey(const Key('continha'))).data!;
  int resultado(WidgetTester t) {
    final n = RegExp(r'\d+').allMatches(conta(t)).map((m) => int.parse(m[0]!)).toList();
    return n[0] * n[1];
  }

  Future<void> responder(WidgetTester t, String r) async {
    await t.enterText(find.byKey(const Key('resposta_adulto')), r);
    await t.tap(find.byKey(const Key('confirmar_adulto')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> encerrar(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  }

  testWidgets('conta certa abre a política de privacidade', (t) async {
    await abrirContinha(t);
    expect(abertos, isEmpty);
    await responder(t, '${resultado(t)}');
    expect(abertos.map((u) => '$u'), ['https://juju.ribeiros.click/privacidade.html']);
    expect(find.byKey(const Key('continha')), findsNothing);
    await encerrar(t);
  });

  testWidgets('conta errada, vazia ou Voltar não abre o site', (t) async {
    await abrirContinha(t);
    await responder(t, '${resultado(t) + 1}');
    expect(find.text(tr('conta_errada')), findsOneWidget);
    await responder(t, '');
    expect(find.byKey(const Key('continha')), findsOneWidget);
    await t.tap(find.widgetWithText(TextButton, tr('voltar')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('continha')), findsNothing);
    expect(abertos, isEmpty);
    await encerrar(t);
  });

  testWidgets('avisa quando o navegador não abre', (t) async {
    funciona = false;
    await abrirContinha(t);
    await responder(t, '${resultado(t)}');
    expect(find.text(tr('sem_navegador')), findsOneWidget);
    await encerrar(t);
  });

  testWidgets('cabe em tela pequena em todos os idiomas', (t) async {
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      await abrirContinha(t, const Size(320, 568));
      expect(t.takeException(), isNull, reason: i.name);
      await encerrar(t);
    }
  });
}
