import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/familia/copia.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/loja.dart';
import 'package:jogos_da_julia/main.dart';
import 'package:jogos_da_julia/mapa.dart' show MapaDaJulia;
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'missoes_fixas.dart';

void main() {
  setUpAll(() async {
    final f = FontLoader('Fredoka');
    for (final p in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      f.addFont(rootBundle.load('assets/fonts/Fredoka-$p.ttf'));
    }
    await f.load();
  });
  setUp(() async {
    Recompensas.agora = () => DateTime(2027, 1, 5, 10);
    SharedPreferences.setMockInitialValues({'idioma': 'pt', 'missoes': missoesFixas()});
    await Store.init();
    I18n.atual.value = Idioma.pt;
    Loja.zerar(Origem.nenhuma);
  });
  tearDown(() => Recompensas.agora = DateTime.now);

  Future<void> abrir(WidgetTester t, Size tela) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: Inicio()));
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> esperar(WidgetTester t) async {
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Finder area(Grupo g) => find.byKey(Key('area_${g.name}'));

  testWidgets('cada construção leva a todos os jogos do seu grupo', (t) async {
    await abrir(t, const Size(393, 852));
    final vistos = <String>{};
    for (final g in Grupo.values) {
      await t.tap(area(g));
      await esperar(t);
      for (final j in jogos.where((j) => j.grupo == g)) {
        await t.scrollUntilVisible(find.byKey(Key('jogo_${j.id}')), 80, scrollable: find.byType(Scrollable).last);
        vistos.add(j.id);
      }
      await t.tap(find.byIcon(Icons.arrow_back_rounded));
      await esperar(t);
      expect(area(g), findsOneWidget);
    }
    expect(vistos.length, jogos.length);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('dois toques seguidos abrem uma área só', (t) async {
    await abrir(t, const Size(393, 852));
    await t.tap(area(Grupo.criar));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(area(Grupo.pensar));
    await esperar(t);
    expect(find.byKey(const Key('jogo_vila')), findsOneWidget);
    expect(find.byKey(const Key('jogo_memoria')), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('dá para ver em lista, o app lembra, e voltar ao mapa', (t) async {
    await abrir(t, const Size(393, 852));
    await t.tap(find.byKey(const Key('ver_lista')));
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('jogo_memoria')), findsOneWidget);
    await abrir(t, const Size(393, 852));
    expect(area(Grupo.pensar), findsNothing);
    await t.tap(find.byKey(const Key('ver_mapa')));
    await t.pump(const Duration(seconds: 1));
    expect(area(Grupo.pensar), findsOneWidget);
    expect(Copia.aceita('inicio_lista', true), isTrue);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('o selo de novidade some depois que ela abre os novos', (t) async {
    await abrir(t, const Size(393, 852));
    expect(find.byKey(const Key('novo_criar')), findsOneWidget);
    expect(find.byKey(const Key('novo_aprender')), findsNothing);
    Store.prefs.setInt('aberto_bicho', 1);
    await abrir(t, const Size(393, 852));
    expect(find.byKey(const Key('novo_criar')), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('mapa e áreas cabem em todas as telas, idiomas e horas do dia', (t) async {
    for (final tela in const [Size(320, 568), Size(375, 667), Size(440, 956), Size(1024, 1366), Size(1200, 700), Size(1366, 640), Size(1920, 940)]) {
      for (final i in Idioma.values) {
        I18n.atual.value = i;
        Recompensas.agora = () => DateTime(2027, 1, 5, const [10, 18, 22, 3, 12][i.index]);
        // com o recado de versão nova, que é quando sobra menos espaço
        Loja.zerar(i.index.isEven ? Origem.nenhuma : Origem.apple);
        Store.prefs.setString('loja_versao', '99.0.0');
        await abrir(t, tela);
        expect(t.takeException(), isNull, reason: '${i.name} $tela');
        final barra = t.getTopLeft(find.byKey(const Key('aba_jogos'))).dy;
        final nada = [for (final g in Grupo.values) t.getRect(area(g))];
        for (final (n, r) in nada.indexed) {
          expect(r.left >= 0 && r.right <= tela.width && r.bottom <= barra, isTrue, reason: '${i.name} $tela $r');
          for (final o in nada.skip(n + 1)) {
            expect(r.overlaps(o), isFalse, reason: '${i.name} $tela');
          }
        }
        expect(nada.last.bottom, lessThanOrEqualTo(t.getRect(find.byKey(const Key('ver_lista'))).top + 1), reason: '${i.name} $tela');
        await t.tap(area(Grupo.aventura));
        await esperar(t);
        expect(find.byKey(const Key('jogo_acampamento')), findsOneWidget);
        expect(t.takeException(), isNull, reason: '${i.name} $tela área');
      }
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('no monitor, o mapa enche a tela e os jogos não esticam', (t) async {
    await abrir(t, const Size(1920, 940));
    expect(t.getSize(find.byType(MapaDaJulia)).width, closeTo(1920, .1));
    await t.tap(area(Grupo.criar));
    await esperar(t);
    final a = t.getRect(find.byKey(const Key('jogo_vila'))), b = t.getRect(find.byKey(const Key('jogo_pintura')));
    expect(a.top, b.top);
    expect(a.left, greaterThan(200));
    await t.pumpWidget(const SizedBox());
  });
}
