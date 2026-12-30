import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/familia/copia.dart';
import 'package:jogos_da_julia/games/acampamento/acampamento.dart';
import 'package:jogos_da_julia/games/acampamento/regras.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'missoes_fixas.dart';

/// Junta [quanto] do recurso, indo sempre ao lugar aberto que rende mais.
void juntar(Acampamento a, int recurso, int quanto) {
  while (a.tem[recurso] < quanto && a.acoes > 0) {
    if (a.onde >= 0 && lugares[a.onde].recurso == recurso && a.resta(a.onde) > 0) {
      a.colher();
      continue;
    }
    final l = [for (final l in a.lugaresDaqui) if (a.aberto(l) && lugares[l].recurso == recurso && a.resta(l) > 0) l]
      ..sort((x, y) => lugares[y].quanto - lugares[x].quanto);
    if (l.isEmpty || !a.ir(l.first)) return;
  }
}

Fim dormir(Acampamento a) {
  a.anoitecer();
  var f = Fim.segue;
  while (f == Fim.segue) {
    while (a.fogo < min(fogoMaximo - 1, a.queda + 3) && a.porLenha()) {}
    a.fazerSopa();
    f = a.esperar();
  }
  return f;
}

/// Dia bem planejado: o que a noite pede e, no tempo que sobra, uma receita.
void dia(Acampamento a) {
  juntar(a, 0, a.lenhaIdeal);
  juntar(a, 1, a.custoSopa);
  for (final r in a.receitasDaqui) {
    if (a.montadas.contains(r)) continue;
    for (var i = 0; i < 4; i++) {
      if (receitas[r].custo[i] > 0) juntar(a, i, receitas[r].custo[i] + (i == 0 ? a.lenhaIdeal : 0));
    }
    if (a.podeMontar(r) && a.tem[0] - receitas[r].custo[0] >= a.lenhaIdeal) a.montar(r);
    break;
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt', 'missoes': missoesFixas()});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  test('com um bom plano, as três jornadas dão 30 estrelas, 10 bichos e as 4 receitas', () {
    for (var j = 0; j < jornadas; j++) {
      final a = Acampamento(j);
      while (!a.acabou) {
        dia(a);
        expect(dormir(a), Fim.amanheceu, reason: 'jornada $j noite ${a.noite}');
      }
      expect(a.estrelas, everyElement(3), reason: 'jornada $j ${a.estrelas}');
      expect(a.amigos.toSet().length, 10);
      expect(a.montadas.length, 4, reason: 'jornada $j');
    }
  });

  test('ninguém fica preso: de mochila vazia e sem receita, toda noite ainda dá 3 estrelas', () {
    for (var j = 0; j < jornadas; j++) {
      for (var n = 1; n <= noites; n++) {
        final a = Acampamento(j)
          ..noite = n
          ..tem = [0, 0, 0, 0]
          ..amigos.addAll([for (var k = 0; k < n - 1; k++) j * 10 + k]);
        juntar(a, 0, a.lenhaIdeal);
        juntar(a, 1, a.custoSopa);
        expect(dormir(a), Fim.amanheceu);
        expect(a.estrelas.last, 3, reason: 'jornada $j noite $n');
      }
    }
  });

  test('sem plano a fogueira apaga e o dia recomeça igual', () {
    final a = Acampamento(0);
    a.ir(2);
    a.colher();
    a.montar(0);
    a.anoitecer();
    expect(a.esperar(), Fim.segue);
    expect(a.esperar(), Fim.apagou);
    expect([a.noite, a.acoes, a.tem, a.montadas, a.anoiteceu], [1, 12, [2, 2, 0, 0], <int>{}, false]);
  });

  test('receitas abrem lugares, e capa e manta protegem a noite', () {
    expect([for (final l in lugares) if (l.receita >= 0) l.receita], [for (var i = 0; i < receitas.length; i++) i]);
    expect(visitas.toSet().length, 30);
    final a = Acampamento(0);
    expect(a.ir(3), isFalse);
    a.ir(2);
    a.colher();
    expect(a.montar(0), isTrue);
    expect(a.ir(3), isTrue);
    for (final (j, r) in [(1, capaDeChuva), (2, manta)]) {
      final b = Acampamento(j)..noite = j == 1 ? 7 : 8;
      expect(b.queda, 4);
      b.montadas.add(r);
      expect(b.queda, 2);
    }
  });

  test('guarda no meio do dia e da noite, e dados estragados recomeçam', () {
    final a = Acampamento(0);
    dia(a);
    dormir(a);
    a.ir(0);
    a.colher();
    var b = Acampamento.deTexto(0, a.texto);
    expect([b.noite, b.tem, b.onde, b.acoes, b.colhidos, b.amigos], [a.noite, a.tem, a.onde, a.acoes, a.colhidos, a.amigos]);
    a.anoitecer();
    a.porLenha();
    a.esperar();
    b = Acampamento.deTexto(0, a.texto);
    expect([b.fogo, b.hora, b.anoiteceu], [a.fogo, a.hora, true]);
    b.fogo = 1;
    expect(b.esperar(), Fim.apagou);
    expect(b.noite, 2);
    expect(Copia.aceita('acamp_0', a.texto), isTrue);
    final m = jsonDecode(a.texto) as Map<String, dynamic>;
    for (final x in [null, '', '{}', jsonEncode({...m, 'o': 20}), jsonEncode({...m, 'f': [99, 0, 0]}), jsonEncode({...m, 'ac': -3})]) {
      expect(Acampamento.deTexto(0, x).noite, 1);
    }
    expect(Acampamento.deTexto(1, a.texto).noite, 1); // de outra jornada
  });

  Future<AcampamentoDaLunaState> abrir(WidgetTester t, Size tela, [int j = 0]) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: AcampamentoDaLuna()));
    await t.pump(const Duration(seconds: 1));
    await t.ensureVisible(find.byKey(Key('aca_jornada_$j')));
    await t.tap(find.byKey(Key('aca_jornada_$j')));
    await t.pump(const Duration(milliseconds: 300));
    return t.state(find.byType(AcampamentoDaLuna));
  }

  testWidgets('um dia e uma noite inteiros pelos botões', (t) async {
    final s = await abrir(t, const Size(375, 667)), j = s.jogo!;
    Future<void> toque(String k) async {
      await t.ensureVisible(find.byKey(Key(k)));
      await t.tap(find.byKey(Key(k)));
      await t.pump(const Duration(milliseconds: 100));
    }

    await toque('aca_l3');
    expect(find.text('Monte primeiro: Cesta'), findsOneWidget);
    await toque('aca_l0');
    await toque('aca_l0');
    await toque('aca_l0');
    expect(j.tem, [6, 2, 0, 0]);
    await toque('aca_r0');
    expect(find.text('Falta material para montar.'), findsOneWidget);
    expect(j.acoes, 9);
    await toque('aca_anoitecer');
    await toque('aca_sopa');
    expect(find.text('Espere a visita chegar.'), findsOneWidget);
    await toque('aca_lenha');
    await toque('aca_esperar');
    expect(find.text('O esquilo chegou para se aquecer!'), findsOneWidget);
    await toque('aca_sopa');
    await toque('aca_lenha');
    await toque('aca_esperar');
    await toque('aca_lenha');
    await toque('aca_esperar');
    await toque('aca_lenha');
    await toque('aca_esperar');
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Amanheceu! ☀️'), findsOneWidget);
    expect([j.noite, j.amigos, j.estrelas], [2, [0], [3]]);
    expect(Recompensas.progresso('acampamento'), 1);
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Próximo dia'));
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('O esquilo trouxe um presente'), findsOneWidget);
    // sem lenha, a fogueira apaga e o dia volta
    j.tem[0] = 0;
    await toque('aca_anoitecer');
    await toque('aca_esperar');
    await toque('aca_esperar');
    await t.pump(const Duration(seconds: 2));
    await t.tap(find.text('Tentar de novo'));
    await t.pump(const Duration(seconds: 1));
    expect([j.noite, j.anoiteceu, j.acoes], [2, false, 12]);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('terminar a jornada guarda as estrelas e abre a próxima', (t) async {
    final a = Acampamento(0);
    while (a.noite < 10) {
      dia(a);
      dormir(a);
    }
    a.tem[0] = 9;
    Store.prefs.setString('acamp_0', a.texto);
    expect(AcampamentoDaLunaState.liberada(1), isFalse);
    final s = await abrir(t, const Size(393, 852)), j = s.jogo!;
    j.tem[0] = 9;
    await t.ensureVisible(find.byKey(const Key('aca_anoitecer')));
    await t.tap(find.byKey(const Key('aca_anoitecer')));
    await t.pump();
    for (var h = 0; h < 4; h++) {
      await t.tap(find.byKey(const Key('aca_lenha')));
      await t.pump();
      await t.tap(find.byKey(const Key('aca_esperar')));
      await t.pump();
    }
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Jornada completa! 🏕️'), findsOneWidget);
    expect(AcampamentoDaLunaState.melhor(0), greaterThan(20));
    expect(AcampamentoDaLunaState.liberada(1), isTrue);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('cabe em telas pequenas e grandes, em todos os idiomas, dia e noite', (t) async {
    for (var j = 0; j < 3; j++) {
      Store.prefs.setInt('acampamento_$j', 20);
    }
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      for (final tela in const [Size(320, 568), Size(393, 852), Size(1024, 1366), Size(852, 393)]) {
        for (var j = 0; j < 3; j++) {
          await t.pumpWidget(const SizedBox());
          Store.prefs.remove('acamp_$j');
          await abrir(t, tela, j);
          expect(t.takeException(), isNull, reason: 'dia ${i.name} $tela $j');
          await t.ensureVisible(find.byKey(const Key('aca_anoitecer')));
          await t.tap(find.byKey(const Key('aca_anoitecer')));
          await t.pump(const Duration(milliseconds: 100));
          expect(t.takeException(), isNull, reason: 'noite ${i.name} $tela $j');
        }
      }
    }
    I18n.atual.value = Idioma.pt;
    await t.pumpWidget(const SizedBox());
  });
}
