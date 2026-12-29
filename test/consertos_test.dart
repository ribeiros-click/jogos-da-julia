// Consertos da 1.10: a vitória é guardada na hora e a janela de resultado não
// aparece depois que a criança voltou.
import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/games/caca_palavras.dart';
import 'package:jogos_da_julia/games/corrida/corrida.dart';
import 'package:jogos_da_julia/games/corrida/fases.dart';
import 'package:jogos_da_julia/games/corrida/jogo_corrida.dart';
import 'package:jogos_da_julia/games/forca.dart';
import 'package:jogos_da_julia/games/jardim/jardim.dart';
import 'package:jogos_da_julia/games/jardim/jogo_flame.dart';
import 'package:jogos_da_julia/games/labirinto/labirinto.dart';
import 'package:jogos_da_julia/games/labirinto/regras.dart';
import 'package:jogos_da_julia/games/memoria.dart';
import 'package:jogos_da_julia/games/pintura.dart';
import 'package:jogos_da_julia/games/pula_estrela.dart';
import 'package:jogos_da_julia/games/tabuada.dart';
import 'package:jogos_da_julia/games/velha/velha.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> abrir(WidgetTester t, Widget tela) async {
  t.view.physicalSize = const Size(700, 1300);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    home: Builder(
      builder: (c) => TextButton(
        onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => tela)),
        child: const Text('abrir'),
      ),
    ),
  ));
  await t.tap(find.text('abrir'));
  await passar(t, 1200);
}

Future<void> passar(WidgetTester t, int ms) async {
  for (var i = 0; i < ms; i += 100) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Estrelas do jogo, sem os prêmios das missões do dia (que mudam com a data).
int doJogo() {
  final m = Recompensas.missoes(), prontas = m.where((x) => x.pronta).length;
  return Store.estrelas.value - prontas * Recompensas.premioMissao - (prontas == m.length ? Recompensas.premioDia : 0);
}

final voltar = find.byIcon(Icons.arrow_back_rounded);
final janela = find.text('Jogar de novo');

/// Volta logo depois de terminar: as estrelas ficam e nenhuma janela aparece.
Future<void> sairNaHora(WidgetTester t, Matcher estrelas) async {
  expect(doJogo(), estrelas);
  final total = Store.estrelas.value;
  await t.tap(voltar);
  await passar(t, 2500);
  expect(janela, findsNothing);
  expect(find.text('Voltar'), findsNothing);
  expect(Store.estrelas.value, total);
  expect(t.takeException(), isNull);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt'});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  test('memória: quem lembra de tudo sempre consegue 3 estrelas', () {
    final rng = Random(3);
    for (final pares in [6, 8, 10]) {
      var tres = 0;
      for (var n = 0; n < 500; n++) {
        final cartas = [for (var i = 0; i < pares; i++) ...[i, i]]..shuffle(rng);
        final vistas = <int>{}; // bichos já vistos uma vez
        var jogadas = 0, k = 0, pendentes = 0;
        while (k < cartas.length) {
          jogadas++;
          final a = cartas[k++];
          if (!vistas.add(a)) continue; // já viu o par: fecha
          final b = cartas[k++];
          if (a != b && !vistas.add(b)) pendentes++; // o par de b já é conhecido
        }
        if (estrelasMemoria(jogadas + pendentes, pares) == 3) tres++;
      }
      expect(tres / 500, greaterThan(.97), reason: '$pares pares');
    }
    expect([estrelasMemoria(20, 10), estrelasMemoria(21, 10), estrelasMemoria(31, 10)], [3, 2, 1]);
  });

  test('caça-palavras: as estrelas vêm dos erros, nunca do tempo', () {
    expect([0, 6, 7, 12, 13].map(estrelasCaca), [3, 3, 2, 2, 1]);
  });

  testWidgets('memória: voltar logo depois do último par', (t) async {
    await abrir(t, const Memoria());
    await t.tap(find.text('Fácil'));
    await passar(t, 800);
    Future<String> virar(int i) async {
      final c = find.byKey(Key('carta_$i'));
      await t.tap(c);
      await passar(t, 500);
      return t.widget<Text>(find.descendant(of: c, matching: find.byType(Text))).data!;
    }

    final vistas = <String, int>{};
    final fila = [for (var i = 0; i < 12; i++) i];
    var feitos = 0;
    while (feitos < 6) {
      final a = fila.removeAt(0), ea = await virar(a);
      int? par = vistas.remove(ea);
      if (par == null) {
        final b = fila.removeAt(0);
        final eb = await virar(b);
        if (eb == ea) {
          feitos++;
          continue;
        }
        await passar(t, 1000);
        vistas[ea] = a;
        final pb = vistas.remove(eb);
        if (pb == null) {
          vistas[eb] = b;
          continue;
        }
        await virar(b);
        par = pb;
      }
      await virar(par);
      feitos++;
    }
    await sairNaHora(t, equals(3));
  });

  testWidgets('tabuada: voltar logo depois da última conta', (t) async {
    await Store.prefs.setBool('tabuada_rapida', true);
    await abrir(t, const Tabuada());
    await t.tap(find.text('Tabuada do 2'));
    await passar(t, 300);
    for (var n = 0; n < 10; n++) {
      final conta = t.widget<Text>(find.textContaining('= ?')).data!;
      final m = RegExp(r'(\d+) × (\d+)').firstMatch(conta)!;
      final certa = find.text('${int.parse(m[1]!) * int.parse(m[2]!)}');
      for (var k = 0; k < 60 && t.getCenter(certa).dy > 1240; k++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      await t.tapAt(t.getCenter(certa));
      await t.pump();
      if (n < 9) await passar(t, 700);
    }
    await sairNaHora(t, equals(3));
  });

  testWidgets('forca: voltar logo depois da última letra', (t) async {
    await abrir(t, const Forca());
    await t.tap(find.text('Frutas'));
    await passar(t, 300);
    final letras = {
      for (final e in find.descendant(of: find.byKey(const Key('palavra')), matching: find.byType(Text)).evaluate())
        semAcento((e.widget as Text).data!),
    }.where((l) => RegExp(r'^[A-Z]$').hasMatch(l));
    for (final l in letras.toList()) {
      await t.tap(find.widgetWithText(BotaoFofo, l));
      await t.pump(const Duration(milliseconds: 50));
    }
    await sairNaHora(t, equals(3));
  });

  testWidgets('caça-palavras: voltar logo depois da última palavra', (t) async {
    await abrir(t, const CacaPalavras());
    await t.tap(find.text('Frutas'));
    await passar(t, 300);
    final celulas = find.descendant(of: find.byType(Wrap).first, matching: find.byType(Text));
    final g = [for (final e in celulas.evaluate()) (e.widget as Text).data!];
    expect(g.length, 81);
    final palavras = [
      for (final e in find.descendant(of: find.byType(Wrap).last, matching: find.byType(Text)).evaluate()) semAcento((e.widget as Text).data!),
    ];
    expect(palavras, isNotEmpty);
    for (final p in palavras) {
      busca:
      for (var i = 0; i < 81; i++) {
        for (final (dr, dc) in const [(0, 1), (1, 0), (1, 1)]) {
          final r = i ~/ 9 + dr * (p.length - 1), c = i % 9 + dc * (p.length - 1);
          if (r > 8 || c > 8) continue;
          if ([for (var k = 0; k < p.length; k++) g[i + k * (dr * 9 + dc)]].join() != p) continue;
          await t.tapAt(t.getCenter(celulas.at(i)));
          await t.pump();
          await t.tapAt(t.getCenter(celulas.at(r * 9 + c)));
          await t.pump();
          break busca;
        }
      }
    }
    await sairNaHora(t, equals(3));
  });

  testWidgets('labirinto: voltar ao chegar guarda a fase', (t) async {
    await abrir(t, const LabirintoDoGatinho());
    await t.tap(find.byKey(const Key('lab_fase_1')));
    await t.pump();
    final f = fasesLabirinto[0];
    final r = t.getRect(find.byKey(const Key('labirinto')));
    final lado = r.width / f.colunas;
    for (final c in f.solucao(f.inicio, 0)) {
      await t.tapAt(r.topLeft + Offset((c % f.colunas + .5) * lado, (c ~/ f.colunas + .5) * lado));
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(LabirintoDoGatinho.estrelas(1), 3);
    await sairNaHora(t, equals(3));
  });

  testWidgets('velha: voltar logo depois de vencer', (t) async {
    await abrir(t, const JogoDaVelha());
    await t.tap(find.text('Dois jogadores'));
    await passar(t, 300);
    for (final i in [0, 3, 1, 4, 2]) {
      await t.tap(find.byKey(Key('casa_$i')));
      await t.pump(const Duration(milliseconds: 50));
    }
    await sairNaHora(t, equals(1));
  });

  testWidgets('jardim: a fase vencida fica guardada mesmo com as peças caindo', (t) async {
    await abrir(t, const JardimEncantado());
    await t.tap(find.text('1'));
    await passar(t, 600);
    final g = t.widget<GameWidget<JardimGame>>(find.byType(GameWidget<JardimGame>)).game!;
    await t.tap(voltar);
    await passar(t, 300);
    g.onFim(true, 2);
    await passar(t, 1500);
    expect(estrelasDaFase(1), 2);
    expect(faseLiberada(2), isTrue);
    expect(doJogo(), 2);
    expect(find.text('Voltar'), findsNothing);

    // Outra fase aberta: a estrela vai para a fase certa.
    await t.tap(find.text('2'));
    await passar(t, 600);
    g.onFim(true, 3);
    await passar(t, 600);
    expect([estrelasDaFase(1), estrelasDaFase(2)], [3, 0]);
    expect(doJogo(), 3); // só a diferença
    expect(t.takeException(), isNull);
  });

  testWidgets('corrida: sair depois da chegada guarda a fase uma vez só', (t) async {
    await abrir(t, const CorridaDasFrutas());
    await t.tap(find.text('1'));
    await passar(t, 600);
    final g = t.widget<GameWidget<CorridaGame>>(find.byType(GameWidget<CorridaGame>)).game!;
    expect(g.totalSemAviso, isNull); // no meio da corrida não vale
    g
      ..cesta = 500
      ..estado = Estado.entregando;
    await t.tap(voltar);
    await passar(t, 600);
    expect(SaveCorrida.estrelas(1), 3);
    expect(doJogo(), 3);
    expect(SaveCorrida.moedas, 515);
    expect(fasesCorrida.first.estrelas(500), 3);
  });

  testWidgets('pula estrela: sair no meio guarda o recorde', (t) async {
    await abrir(t, const PulaEstrela());
    await t.tap(find.text('Começar'));
    for (var i = 0; i < 25; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    await t.tap(voltar);
    await passar(t, 1000);
    expect(Store.prefs.getInt('pula_recorde'), greaterThan(5));
    expect(t.takeException(), isNull);
  });

  testWidgets('pula estrela: soltar um dedo devolve o comando ao outro', (t) async {
    await abrir(t, const PulaEstrela());
    final d = t.state(find.byType(PulaEstrela)) as dynamic;
    await t.tap(find.text('Começar'));
    await t.pump(const Duration(milliseconds: 16));
    final a = await t.startGesture(const Offset(120, 700), pointer: 11);
    expect(d.dir, -1);
    final b = await t.startGesture(const Offset(580, 700), pointer: 12);
    expect(d.dir, 1);
    await b.up();
    expect(d.dir, -1);
    await a.up();
    expect(d.dir, 0);
  });

  testWidgets('pintura: branco escolhido conta, parte esquecida não', (t) async {
    await abrir(t, const Pintura());
    await t.tap(find.text('🌸'));
    await passar(t, 300);
    final d = t.state(find.byType(Pintura)) as dynamic;
    d.cor = const Color(0xFFFFFFFF);
    d.tocar(const Offset(10, 10));
    expect((d.cores as List<int>).where((c) => c != 0xFFFFFFFF).length, 1);
    expect(Store.prefs.getStringList('pint_flor')!.where((c) => c == '${0xFFFFFFFE}').length, 1);
  });
}
