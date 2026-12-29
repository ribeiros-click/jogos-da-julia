import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/games/pizzaria/pizzaria.dart';
import 'package:jogos_da_julia/games/pizzaria/regras.dart';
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

  test('todo pedido fecha a pizza e segue o nível', () {
    final r = Random(1);
    for (final nivel in NivelPizza.values) {
      for (var k = 0; k < 2000; k++) {
        final p = novoPedido(nivel, r);
        expect(p.itens.length, inInclusiveRange(2, 3));
        expect(p.itens.map((i) => i.$1).toSet().length, p.itens.length);
        for (final (_, f) in p.itens) {
          expect(f.n * p.fatias % f.d, 0); // sempre dá fatias inteiras
          expect(chavesTraduzidas, contains(f.chave));
        }
        expect(p.modelo.length, p.fatias);
        expect(p.confere(p.modelo), isTrue);
        expect(p.confere([...p.modelo.reversed]), isTrue); // a posição não importa
        expect(p.confere([null, ...p.modelo.skip(1)]), isFalse);
        final outra = Ingrediente.values.firstWhere((g) => g != p.modelo.first);
        expect(p.confere([outra, ...p.modelo.skip(1)]), isFalse);
        final diferentes = p.itens.where((i) => i.$2.n != i.$2.reduzida.n).length;
        switch (nivel) {
          case NivelPizza.aprendiz:
            expect([p.fatias, p.temTroco, diferentes], [4, false, 0]);
          case NivelPizza.cozinheira:
            expect([p.fatias, diferentes], [8, 0]);
            expect(p.troco, inInclusiveRange(1, 10));
          case NivelPizza.chef:
            expect(p.fatias, 8);
            expect(diferentes, greaterThan(0));
            expect(p.troco, inInclusiveRange(1, 50));
        }
        // O troco cabe na bandeja de 12 moedas.
        var falta = p.troco, moedas = 0;
        for (final m in moedasDe(nivel).reversed) {
          moedas += falta ~/ m;
          falta %= m;
        }
        expect([falta, moedas <= 12], [0, true]);
      }
    }
  });

  test('a fração errada pode ser pedida de novo', () {
    final r = Random(2);
    for (var k = 0; k < 200; k++) {
      expect(novoPedido(NivelPizza.cozinheira, r, com: 'fr_3_8').tem('fr_3_8'), isTrue);
      expect(novoPedido(NivelPizza.chef, r, com: 'fr_2_4').tem('fr_2_4'), isTrue);
      expect(novoPedido(NivelPizza.aprendiz, r, com: 'fr_7_8').fatias, 4); // não existe no nível
    }
  });

  test('estrelas da partida', () => expect([0, 3, 4, 5, 6].map(estrelasDaPartida), [1, 1, 2, 2, 3]));

  Future<PizzariaDaJuliaState> abrir(WidgetTester t, String nivel, [Size tela = const Size(375, 667)]) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: PizzariaDaJulia()));
    await t.pump(const Duration(seconds: 1));
    await t.ensureVisible(find.text(tr(nivel)));
    await t.tap(find.text(tr(nivel)));
    await t.pump();
    return t.state(find.byType(PizzariaDaJulia));
  }

  Future<void> fatia(WidgetTester t, int i, int total, Ingrediente g) async {
    await t.tap(find.byKey(Key('ing_${g.name}')));
    await t.pump();
    final r = t.getRect(find.byKey(const Key('pizza_toque')));
    final a = (i + .5) * 2 * pi / total - pi / 2;
    await t.tapAt(r.center + Offset(cos(a), sin(a)) * r.width * .25);
    await t.pump();
  }

  Future<void> montar(WidgetTester t, Pedido p) async {
    for (final (i, g) in p.modelo.indexed) {
      await fatia(t, i, p.fatias, g);
    }
    await t.tap(find.byKey(const Key('servir')));
    await t.pump();
  }

  testWidgets('aprendiz: seis pizzas certas valem 3 estrelas', (t) async {
    final s = await abrir(t, 'pizza_aprendiz');
    for (var n = 0; n < clientesPorPartida; n++) {
      expect(find.text('Cliente ${n + 1} de 6'), findsOneWidget);
      await montar(t, s.pedido);
      await t.tap(find.byKey(const Key('servir'))); // toque repetido não conta de novo
      await t.pump(const Duration(milliseconds: 1400));
    }
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('De primeira: 6 de 6'), findsOneWidget);
    expect(Recompensas.progresso('pizza'), 6);
    expect(PizzariaDaJuliaState.melhor(NivelPizza.aprendiz), 3);
    expect(Store.prefs.getStringList('pizza_rever'), isEmpty);
    expect(Store.estrelas.value, greaterThanOrEqualTo(3));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('errar mostra o pedido, deixa arrumar e só perde o "de primeira"', (t) async {
    final s = await abrir(t, 'pizza_cozinheira');
    final p = s.pedido;
    await t.tap(find.byKey(const Key('servir'))); // vazia: avisa, não é erro
    await t.pump();
    expect(find.text('Ainda tem fatia vazia 🍕'), findsOneWidget);

    final errada = Ingrediente.values.firstWhere((g) => g != p.modelo[0]);
    for (final (i, g) in p.modelo.indexed) {
      await fatia(t, i, 8, i == 0 ? errada : g);
    }
    await t.tap(find.byKey(const Key('servir')));
    await t.pump();
    expect(find.text('Quase! O aro mostra o meu pedido:'), findsOneWidget);
    await fatia(t, 0, 8, p.modelo[0]);
    await t.tap(find.byKey(const Key('servir')));
    await t.pump();

    // Troco: erra, tira a moeda e acerta.
    expect(find.textContaining('A pizza custa ${p.preco} moedas'), findsOneWidget);
    await t.tap(find.byKey(const Key('servir')));
    await t.pump();
    expect(find.textContaining('O troco é ${p.troco}.'), findsOneWidget);
    await t.tap(find.byKey(const Key('moeda_5')));
    await t.pump();
    expect(find.text('Troco: 5'), findsOneWidget);
    await t.tap(find.byKey(const Key('tirar_0')));
    await t.pump();
    var falta = p.troco;
    for (final m in [5, 2, 1]) {
      for (; falta >= m; falta -= m) {
        await t.tap(find.byKey(Key('moeda_$m')));
        await t.pump();
      }
    }
    await t.tap(find.byKey(const Key('servir')));
    await t.pump();
    expect(find.text('Que delícia! Obrigado! 😋'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 1400));
    expect(find.text('Cliente 2 de 6'), findsOneWidget);
    expect(find.text('👍 0'), findsOneWidget);
    final rever = Store.prefs.getStringList('pizza_rever')!;
    expect(rever, isNotEmpty);
    expect(rever.every(p.tem), isTrue);

    await montar(t, s.pedido); // sair no meio não quebra
    await t.binding.handlePopRoute();
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Quem vai cozinhar hoje?'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('erro e troco cabem em tela pequena nos 5 idiomas', (t) async {
    for (final tela in const [Size(320, 568), Size(1024, 1366)]) {
      for (final i in Idioma.values) {
        I18n.atual.value = i;
        final s = await abrir(t, 'pizza_chef', tela);
        final p = s.pedido;
        expect(t.getSize(find.byKey(const Key('pizza_toque'))).width, greaterThan(140), reason: '$tela');
        final errada = Ingrediente.values.firstWhere((g) => g != p.modelo[0]);
        for (final (k, g) in p.modelo.indexed) {
          await fatia(t, k, 8, k == 0 ? errada : g);
        }
        await t.tap(find.byKey(const Key('servir')));
        await t.pump();
        await fatia(t, 0, 8, p.modelo[0]);
        await t.tap(find.byKey(const Key('servir')));
        await t.pump();
        // chef: na primeira vez, 2/4 e 1/2 aparecem lado a lado
        if (i == Idioma.pt && tela.width == 320) expect(find.byKey(const Key('igual')), findsOneWidget);
        if (find.byKey(const Key('igual')).evaluate().isNotEmpty) {
          expect(t.takeException(), isNull, reason: 'comparação ${i.name} $tela');
          await t.tap(find.byKey(const Key('servir')));
          await t.pump();
        }
        for (var k = 0; k < 13; k++) {
          await t.tap(find.byKey(const Key('moeda_20')));
          await t.pump();
        }
        expect(s.bandeja.length, 12);
        await t.tap(find.byKey(const Key('servir')));
        await t.pump();
        expect(t.takeException(), isNull, reason: '${i.name} $tela');
      }
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });
}
