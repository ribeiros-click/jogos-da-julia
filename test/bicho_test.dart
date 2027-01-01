import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/familia/copia.dart';
import 'package:jogos_da_julia/games/bicho/bicho.dart';
import 'package:jogos_da_julia/games/bicho/brincadeiras.dart';
import 'package:jogos_da_julia/games/bicho/gestos.dart';
import 'package:jogos_da_julia/games/bicho/regras.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/quartinho/itens.dart' show Item, Quarto;
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'missoes_fixas.dart';

/// O desenho do truque como uma criança faria: torto, tremido, fora de tamanho.
List<Offset> rabisco(int i, Random r, {double treme = .05}) {
  final d = desenhosTruque[i], w = 130 + r.nextDouble() * 90, h = w * (.8 + r.nextDouble() * .4), g = (r.nextDouble() - .5) * .3;
  final l = <Offset>[];
  for (var k = 1; k < d.length; k++) {
    final passos = max(1, ((d[k] - d[k - 1]).distance * 20).round());
    for (var j = 0; j < passos; j++) {
      final p = Offset.lerp(d[k - 1], d[k], j / passos)! + Offset(r.nextDouble() - .5, r.nextDouble() - .5) * treme;
      final q = Offset(p.dx * w, p.dy * h);
      l.add(Offset(q.dx * cos(g) - q.dy * sin(g), q.dx * sin(g) + q.dy * cos(g)) + const Offset(40, 60));
    }
  }
  return l;
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt', 'missoes': missoesFixas(), 'figurinhas': todasFigurinhas, 'estrelas': 100, 'nivel_visto': 99, 'calmo': true});
    await Store.init();
    Recompensas.iniciar();
    I18n.atual.value = Idioma.pt;
  });
  tearDown(() => Recompensas.agora = DateTime.now);

  Bichinhos comPanda() => Bichinhos()..adotar(Especie.panda, 'Bambu');

  test('gestos: o desenho torto de uma criança vale em quase todas as vezes', () {
    final r = Random(5);
    for (var i = 0; i < totalTruques; i++) {
      final certos = [for (var k = 0; k < 60; k++) acertou(rabisco(i, r), i)].where((x) => x).length;
      expect(certos, greaterThan(53), reason: 'truque $i: $certos de 60');
    }
  });

  test('gestos: outro desenho não vale, nem um toque', () {
    final r = Random(9);
    for (var i = 0; i < totalTruques; i++) {
      for (var k = 0; k < totalTruques; k++) {
        if (i == k) continue;
        final passou = [for (var n = 0; n < 20; n++) acertou(rabisco(k, r), i)].where((x) => x).length;
        expect(passou, lessThan(4), reason: 'desenho $k no truque $i: $passou de 20');
      }
      expect(acertou([const Offset(5, 5), const Offset(9, 8)], i), isFalse);
      expect(acertou([const Offset(5, 5)], i), isFalse);
    }
    expect(reconhecer(rabisco(3, r), [0, 3, 7]), 3);
    expect(reconhecer(rabisco(3, r), []), isNull);
  });

  test('cuidar enche corações; o que ele pede vale dois e muda', () {
    final b = comPanda();
    expect(b.pedido, Cuidado.comer);
    expect(b.cuidar(Cuidado.comer), 2);
    expect(b.pedido, isNot(Cuidado.comer));
    final outro = Cuidado.values.firstWhere((c) => c != b.pedido);
    expect(b.cuidar(outro), 1);
    expect((b.filhote!.coracoesCheios, b.filhote!.amizade), (3, 0));
    b.cuidar(b.pedido);
    expect((b.filhote!.coracoesCheios, b.filhote!.amizade, b.filhote!.liberados), (0, 1, 3));
    expect(Store.prefs.getInt('cont_bicho_cuidado'), 3);
  });

  test('três acertos ensinam o truque e dão uma estrela, uma vez só', () {
    final b = comPanda(), antes = Store.estrelas.value;
    expect([b.ensinar(0), b.ensinar(0), b.ensinar(0), b.ensinar(0)], [false, false, true, false]);
    expect(Store.estrelas.value, antes + 1);
    expect(Recompensas.progresso('bicho'), 1);
  });

  test('guarda e lê tudo; dados estragados não quebram', () {
    final b = comPanda()..ensinar(2);
    b.comprar(Enfeite.coroa);
    b.adotar(Especie.coruja, 'Lua');
    final c = Bichinhos.ler();
    expect((c.atual, c.filhote!.nome, c.todos.length), (Especie.coruja, 'Lua', 2));
    expect(c.todos[Especie.panda]!.truques[2], 1);
    expect(c.usando[Onde.cabeca], Enfeite.coroa);
    expect(Store.estrelas.value, 50);
    for (final ruim in ['', '{}', '[]', '{"todos":{"panda":{}}}', '{"todos":{"dragao":{"n":"x","c":1,"t":[]}}}']) {
      Store.prefs.setString('bicho', ruim);
      expect(Bichinhos.ler().atual, isNull, reason: ruim);
    }
  });

  test('uma semana longe: nada se perde, ele só fica mais feliz', () {
    Recompensas.agora = () => DateTime(2027, 1, 1, 12);
    final b = comPanda()..cuidar(Cuidado.comer);
    Recompensas.agora = () => DateTime(2027, 1, 3, 12);
    expect(Bichinhos.ler().saudade, isFalse);
    Recompensas.agora = () => DateTime(2027, 3, 1, 12);
    final c = Bichinhos.ler();
    expect(c.saudade, isTrue);
    expect(c.filhote!.carinho, b.filhote!.carinho);
  });

  test('sem estrelas não compra; comprado serve em todos', () {
    Store.gastar(95);
    final b = comPanda();
    expect(b.comprar(Enfeite.coroa), isFalse);
    expect(b.comprados, isEmpty);
    Store.addEstrelas(50);
    expect(b.comprar(Enfeite.coroa), isTrue);
    b.vestir(Enfeite.coroa);
    expect(b.usando, isEmpty);
  });

  test('o filhote vai morar no Quartinho quando é adotado', () {
    expect(Quarto.ler().meus, isNot(contains(Item.filhote)));
    comPanda();
    expect(Quarto.ler().emUso(Item.filhote), isTrue);
    expect(Quarto.prender(Item.filhote.inicio, Item.filhote.tam, Item.filhote.lugar), Item.filhote.inicio);
  });

  test('a cópia de segurança leva o filhote', () {
    expect(Copia.aceita('bicho', jsonEncode({})), isTrue);
    expect(Copia.aceita('bicho', 3), isFalse);
  });

  Future<MeuBichinhoState> abrir(WidgetTester t, Size tela) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: MeuBichinho()));
    await t.pump(const Duration(seconds: 1));
    return t.state(find.byType(MeuBichinho));
  }

  Future<void> passar(WidgetTester t, double s) async {
    for (var i = 0; i < s * 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> tocar(WidgetTester t, String chave) async {
    await t.ensureVisible(find.byKey(Key(chave)));
    await t.pump();
    await t.tap(find.byKey(Key(chave)));
    await passar(t, .2);
  }

  testWidgets('adotar com nome e mostrar em casa', (t) async {
    final s = await abrir(t, const Size(375, 667));
    await tocar(t, 'bic_raposa');
    await passar(t, .5);
    await t.enterText(find.byType(TextField), 'Foguinho');
    await t.tap(find.text('Salvar'));
    await passar(t, .6);
    expect(s.b.filhote!.nome, 'Foguinho');
    expect(find.text('Foguinho quer comer!'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('comer, tomar banho e dormir até o fim', (t) async {
    comPanda();
    final s = await abrir(t, const Size(375, 667));
    await tocar(t, 'bic_comer');
    for (var i = 0; i < 3; i++) {
      await tocar(t, 'comida_🎋');
      await passar(t, 1.3);
    }
    await passar(t, 1);
    expect(s.b.filhote!.carinho, 2);

    await tocar(t, 'bic_banho');
    final r = t.getRect(find.byKey(const Key('bic_banho')));
    for (var vez = 0; vez < 2; vez++) {
      final g = await t.startGesture(r.topCenter + const Offset(0, 20));
      for (var y = 20.0; y < r.height - 10; y += 14) {
        for (var x = -110.0; x <= 110; x += 22) {
          await g.moveTo(r.topCenter + Offset(x, y));
        }
      }
      await g.up();
      await t.pump();
    }
    await passar(t, 2);
    expect(s.b.filhote!.carinho, greaterThanOrEqualTo(3));

    final antes = s.b.filhote!.carinho;
    await tocar(t, 'bic_dormir');
    await tocar(t, 'bic_luz');
    final g = await t.startGesture(t.getCenter(find.byKey(const Key('bic_ninar'))));
    await passar(t, 3);
    await g.up();
    await passar(t, 5);
    expect(s.b.filhote!.carinho, greaterThan(antes));
    expect(find.byKey(const Key('bic_casa')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('as três brincadeiras terminam', (t) async {
    comPanda();
    final s = await abrir(t, const Size(375, 667));
    Future<void> brincar(String qual) async {
      await tocar(t, 'bic_brincar');
      await t.tap(find.text(tr(qual)));
      await passar(t, .2);
    }

    await brincar('bic_bola');
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byKey(const Key('bic_bola')));
      await passar(t, 3);
    }
    await passar(t, 1);
    expect(s.b.filhote!.carinho, 1);

    await brincar('bic_esconde');
    for (var i = 0; i < 3; i++) {
      final e = t.state<EscondeEscondeState>(find.byType(EscondeEsconde));
      await tocar(t, 'bic_canto_${(e.onde + 1) % 6}'); // errado não atrapalha
      await tocar(t, 'bic_canto_${e.onde}');
      await passar(t, 1.5);
    }
    expect(s.b.filhote!.carinho, greaterThanOrEqualTo(2));
    final antes = s.b.filhote!.carinho;

    await brincar('bic_bolhas');
    for (var i = 0; i < 200 && s.b.filhote!.carinho == antes; i++) {
      await t.pump(const Duration(milliseconds: 100));
      final achou = find.byType(BolhasDeSabao);
      if (achou.evaluate().isEmpty) break;
      final b = t.state<BolhasDeSabaoState>(achou).bolhas, r = t.getRect(find.byKey(const Key('bic_bolhas')));
      final v = b.where((x) => x.$1.dy < .95).firstOrNull;
      if (v != null) await t.tapAt(r.topLeft + Offset(v.$1.dx * r.width, v.$1.dy * r.height));
    }
    await passar(t, 1.5);
    expect(s.b.filhote!.carinho, greaterThan(antes));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('ensinar com o dedo, fazer em casa; truque preso explica', (t) async {
    comPanda();
    final s = await abrir(t, const Size(375, 667));
    await tocar(t, 'bic_truques');
    await tocar(t, 'bic_truque_11');
    expect(s.b.filhote!.truques[11], 0);
    expect(find.textContaining('amizade 11'), findsOneWidget);
    await passar(t, 4); // o aviso some
    await tocar(t, 'bic_truque_0');
    Future<void> riscar(Key onde, Offset para) async {
      final g = await t.startGesture(t.getCenter(find.byKey(onde)) - para / 2);
      for (var i = 0; i < 10; i++) {
        await g.moveBy(para / 10);
      }
      await g.up();
      await passar(t, .3);
    }

    await riscar(const Key('bic_quadro'), const Offset(140, 0)); // errado
    expect(s.b.filhote!.truques[0], 0);
    for (var i = 0; i < 3; i++) {
      await riscar(const Key('bic_quadro'), const Offset(6, -140));
    }
    expect(s.b.filhote!.sabe(0), isTrue);
    await passar(t, 2);
    await tocar(t, 'bic_mais_truques');
    await t.tap(find.byIcon(Icons.arrow_back_rounded));
    await passar(t, .3);
    await riscar(const Key('bic_casa'), const Offset(0, -150));
    expect(find.text('Pular!'), findsOneWidget);
    await passar(t, 2.5);
    expect(find.text('Pular!'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('comprar e vestir um enfeite', (t) async {
    comPanda();
    final s = await abrir(t, const Size(375, 667));
    await tocar(t, 'bic_enfeites');
    await tocar(t, 'enf_lacoRosa');
    await passar(t, .5);
    await tocar(t, 'bic_comprar');
    await passar(t, .5);
    expect(s.b.usando[Onde.cabeca], Enfeite.lacoRosa);
    expect(Store.estrelas.value, 90);
    await tocar(t, 'enf_lacoRosa');
    expect(s.b.usando, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('cabe em todas as telas e idiomas', (t) async {
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      for (final tela in const [Size(320, 568), Size(393, 852), Size(1024, 1366), Size(852, 393)]) {
        Store.prefs.remove('bicho');
        await abrir(t, tela);
        expect(t.takeException(), isNull, reason: '${i.name} $tela escolha');
        comPanda();
        for (final onde in const ['', 'bic_comer', 'bic_banho', 'bic_dormir', 'bic_brincar', 'bic_truques', 'bic_enfeites', 'bic_amigos']) {
          await abrir(t, tela);
          if (onde != '') await tocar(t, onde);
          expect(t.takeException(), isNull, reason: '${i.name} $tela $onde');
          if (onde == 'bic_truques') {
            await tocar(t, 'bic_truque_1');
            expect(t.takeException(), isNull, reason: '${i.name} $tela treino');
          }
        }
        for (final b in const ['bic_bola', 'bic_esconde', 'bic_bolhas']) {
          await abrir(t, tela);
          await tocar(t, 'bic_brincar');
          await t.ensureVisible(find.text(tr(b)));
          await t.tap(find.text(tr(b)));
          await passar(t, .2);
          expect(t.takeException(), isNull, reason: '${i.name} $tela $b');
        }
      }
    }
    I18n.atual.value = Idioma.pt;
    await t.pumpWidget(const SizedBox());
  });
}
