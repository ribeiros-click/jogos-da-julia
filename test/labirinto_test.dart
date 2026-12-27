import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/games/labirinto/labirinto.dart';
import 'package:jogos_da_julia/games/labirinto/regras.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt'});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  test('as 24 fases são bem formadas e têm solução com 3 estrelas', () {
    expect(fasesLabirinto.length, 24);
    for (final f in fasesLabirinto) {
      final onde = 'fase ${f.numero}';
      expect(f.casas.length, f.colunas * f.linhas, reason: onde);
      expect('C'.allMatches(f.casas).length, 1, reason: onde);
      expect('M'.allMatches(f.casas).length, 1, reason: onde);
      expect(f.peixes, isNotEmpty, reason: onde);
      for (var i = 0; i < f.casas.length; i++) {
        final x = i % f.colunas, y = i ~/ f.colunas;
        if (x == 0 || y == 0 || x == f.colunas - 1 || y == f.linhas - 1) expect(f.casas[i], '#', reason: onde);
      }
      for (var i = 0; i < 4; i++) {
        expect(f.casas.contains(abridores[i]), f.casas.contains(fechados[i]), reason: onde);
      }
      final j = Labirinto(f);
      for (final c in j.dica()) {
        expect(f.livre(c, j.itens), isTrue, reason: onde);
        j.andar(c);
      }
      expect(j.estrelas, 3, reason: onde);
    }
  });

  test('cada mundo tem o que promete, e sem a chave não dá para pegar tudo', () {
    for (final f in fasesLabirinto) {
      final temChave = f.casas.contains('k'), temBotao = f.casas.contains('o');
      expect([temChave || temBotao, temBotao], [f.mundo > 0, f.mundo == 2], reason: 'fase ${f.numero}');
      for (var i = 0; i < 4; i++) {
        if (!f.casas.contains(abridores[i])) continue;
        final sem = f.casas.replaceAll(abridores[i], '.');
        final presa = FaseLabirinto(f.numero, [for (var y = 0; y < f.linhas; y++) sem.substring(y * f.colunas, (y + 1) * f.colunas)]);
        expect(presa.solucao(presa.inicio, 0), isEmpty, reason: 'fase ${f.numero}, item ${abridores[i]}');
      }
    }
  });

  test('de qualquer casa alcançada ainda dá para terminar', () {
    for (final f in fasesLabirinto) {
      final vistos = {(f.inicio, 0)}, fila = [Labirinto(f)];
      while (fila.isNotEmpty) {
        final j = fila.removeLast();
        if (j.chegou) continue;
        expect(j.dica(), isNotEmpty, reason: 'fase ${f.numero}');
        for (final d in [1, -1, f.colunas, -f.colunas]) {
          if (!f.livre(j.casa + d, j.itens)) continue;
          final n = Labirinto(f)
            ..casa = j.casa
            ..itens = j.itens
            ..andar(j.casa + d);
          if (vistos.add((n.casa, n.itens))) fila.add(n);
        }
      }
    }
  });

  test('estrelas: sem peixe 1, com muitos passos 2', () {
    final f = fasesLabirinto[0];
    final semPeixe = Labirinto(f)..casa = f.mamae;
    expect(semPeixe.estrelas, 1);
    final lento = Labirinto(f)
      ..casa = f.mamae
      ..itens = f.todosPeixes
      ..passos = f.limite + 1;
    expect(lento.estrelas, 2);
    lento.passos--;
    expect(lento.estrelas, 3);
    expect(Labirinto(f).estrelas, 0);
  });

  test('parede e porta fechada barram o dedo', () {
    final f = fasesLabirinto[8], j = Labirinto(f);
    expect(j.caminhoAte(0), isEmpty);
    expect(j.caminhoAte(f.casas.indexOf('K')), isEmpty);
    expect(j.aberta(f.casas.indexOf('K')), isFalse);
    j.andar(f.casas.indexOf('k'));
    expect(j.aberta(f.casas.indexOf('K')), isTrue);
  });

  Future<void> abrir(WidgetTester t, Size tela) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: LabirintoDoGatinho()));
    await t.pump(const Duration(seconds: 1));
  }

  Offset centro(WidgetTester t, FaseLabirinto f, int c) {
    final r = t.getRect(find.byKey(const Key('labirinto'))), lado = r.width / f.colunas;
    return r.topLeft + Offset((c % f.colunas + .5) * lado, (c ~/ f.colunas + .5) * lado);
  }

  testWidgets('arrasta o gatinho, usa a dica, ganha 3 estrelas e libera a fase 2', (t) async {
    await abrir(t, const Size(375, 667));
    await t.tap(find.byKey(const Key('lab_fase_2')));
    await t.pump();
    expect(find.byKey(const Key('labirinto')), findsNothing); // ainda trancada
    await t.tap(find.byKey(const Key('lab_fase_1')));
    await t.pump();
    final f = fasesLabirinto[0];
    await t.tap(find.byKey(const Key('lab_dica')));
    await t.pump();
    expect(find.text('👣 0/${f.limite}'), findsOneWidget); // a dica não gasta passos

    final dedo = await t.startGesture(centro(t, f, f.inicio));
    for (final c in f.solucao(f.inicio, 0)) {
      await dedo.moveTo(centro(t, f, c));
      await t.pump(const Duration(milliseconds: 30));
    }
    await dedo.up();
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 700));
    }
    expect(find.text('Achou a mamãe! 🐾'), findsOneWidget);
    expect(find.text('Todos os peixes em ${f.otimo} passos!'), findsOneWidget);
    expect(Store.prefs.getInt('lab_1'), 3);
    expect(Recompensas.progresso('lab'), 1);
    expect(Store.estrelas.value, greaterThanOrEqualTo(3));
    await t.tap(find.text('Próxima fase'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    if (find.byKey(const Key('oba')).evaluate().isNotEmpty) {
      await t.tap(find.byKey(const Key('oba')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
    }
    expect(find.text('🐱 Fase 2'), findsOneWidget);
    await t.binding.handlePopRoute(); // volta para o mapa, não para o início
    await t.pump();
    expect(find.byKey(const Key('lab_fase_1')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('sair logo depois de chegar não quebra', (t) async {
    await abrir(t, const Size(375, 667));
    await t.tap(find.byKey(const Key('lab_fase_1')));
    await t.pump();
    final f = fasesLabirinto[0];
    for (final c in f.solucao(f.inicio, 0)) {
      await t.tapAt(centro(t, f, c));
      await t.pump(const Duration(milliseconds: 20));
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
    expect(t.takeException(), isNull);
  });

  testWidgets('todas as fases cabem nos 5 idiomas, também em tela pequena', (t) async {
    for (var n = 1; n <= 24; n++) {
      await Store.prefs.setInt('lab_$n', 2);
    }
    for (final tela in const [Size(320, 568), Size(1024, 1366)]) {
      for (final i in Idioma.values) {
        I18n.atual.value = i;
        for (final n in i == Idioma.pt ? [for (var k = 1; k <= 24; k++) k] : [1, 5, 9, 24]) {
          await abrir(t, tela);
          final no = find.byKey(Key('lab_fase_$n'));
          await t.scrollUntilVisible(no, 120, scrollable: find.byType(Scrollable).first);
          await t.ensureVisible(no);
          await t.pump();
          await t.tap(no);
          await t.pump();
          await t.tap(find.byKey(const Key('lab_dica')));
          await t.pump(const Duration(milliseconds: 300));
          expect(t.takeException(), isNull, reason: '${i.name} $tela fase $n');
          final r = t.getRect(find.byKey(const Key('labirinto')));
          expect(r.width / fasesLabirinto[n - 1].colunas, greaterThan(20), reason: '$tela fase $n');
        }
      }
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });
}
