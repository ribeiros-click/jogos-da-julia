import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/games/doces/doces.dart';
import 'package:jogos_da_julia/games/doces/regras.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'missoes_fixas.dart';

/// Joga sozinho: escolhe o encaixe com menos buracos e menos altura.
void encaixar(ChuvaDeDoces j) {
  var melhor = 1e9, mx = j.x, mg = 0;
  for (var g = 0; g < 4; g++) {
    for (var x = 0; x < colunas; x++) {
      if (!j.cabe(x, 0, g)) continue;
      var y = 0;
      while (j.cabe(x, y + 1, g)) {
        y++;
      }
      final t = [...j.grade];
      for (final (a, b) in j.atual.casas(g)) {
        t[(y + b) * colunas + x + a] = 1;
      }
      var nota = 0.0;
      for (var l = 0; l < linhas; l++) {
        if (!t.sublist(l * colunas, (l + 1) * colunas).contains(0)) nota -= 14;
      }
      for (var c = 0; c < colunas; c++) {
        var cheio = false;
        for (var l = 0; l < linhas; l++) {
          if (t[l * colunas + c] > 0) {
            if (!cheio) nota += pow(linhas - l, 1.6);
            cheio = true;
          } else if (cheio) {
            nota += 9;
          }
        }
      }
      if (nota < melhor) (melhor, mx, mg) = (nota, x, g);
    }
  }
  j
    ..x = mx
    ..giros = mg;
  j.soltar();
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt', 'missoes': missoesFixas()});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  test('as 30 fases dão para vencer com 3 estrelas', () {
    final notas = <int>[];
    for (var n = 1; n <= fasesDoces; n++) {
      final j = ChuvaDeDoces(n);
      while (!j.acabou) {
        encaixar(j);
      }
      expect(j.venceu, isTrue, reason: 'fase $n');
      notas.add(j.estrelas);
      expect(j.para3, lessThan(j.para2));
    }
    expect(notas, everyElement(3), reason: '$notas');
  });

  test('linha cheia some, o de cima desce e girar na parede cabe', () {
    final j = ChuvaDeDoces(0, 5);
    j.grade.setAll((linhas - 1) * colunas, [1, 1, 1, 1, 1, 1, 1, 0]);
    j.grade[(linhas - 2) * colunas] = 2;
    j.atual = const Doce(0, 3);
    j.x = 7;
    expect(j.soltar(), [linhas - 1]);
    expect(j.feitas, 1);
    expect(j.grade[(linhas - 1) * colunas], 2);
    expect(j.grade.where((c) => c > 0).length, 1);
    j
      ..atual = const Doce(2, 1)
      ..giros = 1
      ..x = 7
      ..y = 3;
    expect(j.girar(), isTrue);
    expect(j.atual.casas(j.giros).every((c) => j.x + c.$1 < colunas), isTrue);
  });

  Future<ChuvaDeDocesState> abrir(WidgetTester t, Size tela, {bool livre = false}) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: ChuvaDeDocesJogo()));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text(tr(livre ? 'blo_livre' : 'doc_fases')));
    await t.pump(const Duration(milliseconds: 500));
    if (!livre) {
      await t.tap(find.byKey(const Key('doces_fase_1')));
      await t.pump(const Duration(milliseconds: 100));
    }
    return t.state(find.byType(ChuvaDeDocesJogo));
  }

  testWidgets('cai sozinho, botões movem, giram e soltam', (t) async {
    final s = await abrir(t, const Size(375, 667)), j = s.jogo!;
    final y = j.y;
    for (var i = 0; i < 130; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(j.y, greaterThan(y));
    j.atual = const Doce(2, 1);
    final x = j.x;
    await t.tap(find.byKey(const Key('doc_esq')));
    expect(j.x, x - 1);
    final g = await t.startGesture(t.getCenter(find.byKey(const Key('doc_dir'))));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 400));
    await g.up();
    expect(j.x, colunas - 3); // segurar leva até a parede
    await t.tap(find.byKey(const Key('doc_girar')));
    expect(j.giros, 1);
    await t.tap(find.byKey(const Key('doc_soltar')));
    expect(j.usados, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('vencer guarda estrelas e encher o topo deixa tentar de novo', (t) async {
    final s = await abrir(t, const Size(393, 852));
    while (!s.jogo!.acabou) {
      final j = s.jogo!;
      if (j.feitas == j.meta - 1) {
        // a última linha vem pelo botão, como ela faria
        j.grade.fillRange(0, colunas * (linhas - 1), 0);
        j.grade.setAll((linhas - 1) * colunas, [0, 1, 1, 1, 1, 1, 1, 1]);
        j.atual = const Doce(0, 1);
        j.x = 0;
        await t.tap(find.byKey(const Key('doc_soltar')));
      } else {
        encaixar(j);
      }
    }
    expect(Store.prefs.getInt('doces_1'), greaterThan(0));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Que festa de doces! 🍬'), findsOneWidget);
    Recompensas.pegarNovidades();
    await t.tap(find.text('Próxima fase'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    final j = s.jogo!;
    expect(j.fase, 2);
    j.grade.fillRange(colunas * 2, colunas * linhas, 0);
    for (var l = 1; l < linhas; l++) {
      j.grade[l * colunas + 3] = 1;
    }
    j.y = 0;
    await t.tap(find.byKey(const Key('doc_soltar')));
    expect(j.travou, isTrue);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Encheu até o topo! 🍭'), findsOneWidget);
    expect(Store.prefs.getInt('doces_2'), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('cabe em telas pequenas e grandes, em todos os idiomas', (t) async {
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      for (final tela in const [Size(320, 568), Size(393, 852), Size(1024, 1366), Size(852, 393)]) {
        await t.pumpWidget(const SizedBox());
        await abrir(t, tela, livre: true);
        expect(t.takeException(), isNull, reason: '${i.name} $tela');
      }
    }
    I18n.atual.value = Idioma.pt;
    await t.pumpWidget(const SizedBox());
  });
}
