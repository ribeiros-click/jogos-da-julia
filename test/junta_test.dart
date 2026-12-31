import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/familia/copia.dart';
import 'package:jogos_da_julia/games/junta/junta.dart';
import 'package:jogos_da_julia/games/junta/regras.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/quartinho/itens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'missoes_fixas.dart';

/// Deixa o tempo passar.
void esperar(JuntaBichinhos j, double s) {
  for (var i = 0; i < s * 60; i++) {
    j.andar(1 / 60);
  }
}

/// Joga como uma criança atenta: procura um igual por cima; senão, o canto
/// com mais espaço. [descuido] é a chance de soltar em qualquer lugar.
void jogar(JuntaBichinhos j, double descuido, Random r, {int maximo = 600}) {
  while (!j.acabou && j.soltos < maximo) {
    if (j.podeSoltar) {
      final t = j.atual;
      double topo(double x) => j.bichos.where((b) => (b.x - x).abs() < b.r + raios[t]).fold(j.altura, (m, b) => min(m, b.y - b.r));
      var melhor = 0.0, nota = -1e9;
      for (var x = raios[t]; x <= j.largura - raios[t]; x += .25) {
        final alvo = j.bichos.where((b) => (b.x - x).abs() < b.r + raios[t]).toList()..sort((a, b) => (a.y - a.r).compareTo(b.y - b.r));
        final n = topo(x) + (alvo.isNotEmpty && alvo.first.tipo == t ? 20 : 0) - x * .1;
        if (n > nota) (melhor, nota) = (x, n);
      }
      j.soltar(r.nextDouble() < descuido ? r.nextDouble() * j.largura : melhor);
    }
    esperar(j, .55);
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'missoes': missoesFixas(), 'calmo': true});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  test('dois iguais viram o próximo; duas baleias somem com festa', () {
    final j = JuntaBichinhos(Modo.normal, 1);
    j.bichos.addAll([Bicho(3, 3, 11), Bicho(3, 4.5, 11)]);
    esperar(j, 2);
    expect(j.bichos.single.tipo, 4);
    expect((j.pontos, j.maior, j.unioes.single.tipo), (pontosDe[4], 4, 4));
    final k = JuntaBichinhos(Modo.normal, 1);
    k.bichos.addAll([Bicho(baleia, 3, 9), Bicho(baleia, 7, 4)]);
    esperar(k, 3);
    expect(k.bichos, isEmpty);
    expect(k.pontos, pontosDasBaleias);
  });

  test('a caixa segura todo mundo, sem esmagar nem tremer', () {
    for (final modo in [Modo.normal, Modo.calmo]) {
      for (var s = 1; s <= 12; s++) {
        final j = JuntaBichinhos(modo, s * 101), r = Random(s);
        jogar(j, 1, r, maximo: 45);
        if (j.encheu) continue;
        esperar(j, 6);
        for (final a in j.bichos) {
          expect(a.x.isFinite && a.y.isFinite, isTrue);
          expect(a.x - a.r, greaterThan(-.08));
          expect(a.x + a.r, lessThan(j.largura + .08));
          expect(a.y + a.r, lessThan(j.altura + .08));
          for (final b in j.bichos) {
            if (!identical(a, b)) expect(a.r + b.r - sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2)), lessThan(.12), reason: '$modo $s');
          }
        }
      }
    }
  });

  test('bicho encostado não treme na tela', () {
    var parados = 0, tremem = 0, pior = 0.0;
    for (final modo in [Modo.normal, Modo.calmo]) {
      for (var s = 1; s <= 24; s++) {
        final j = JuntaBichinhos(modo, s * 101);
        jogar(j, 1, Random(s), maximo: 45);
        if (j.encheu) continue;
        esperar(j, 4);
        final de = {for (final b in j.bichos) b: (b.x, b.y)}, antes = {...de}, caminho = <Bicho, double>{};
        final unioes = j.unioes.length;
        var agito = 0.0;
        for (var q = 0; q < 60; q++) {
          j.andar(1 / 60);
          for (final b in j.bichos) {
            agito = max(agito, b.vx.abs() + b.vy.abs());
          }
          for (final b in j.bichos) {
            final o = antes[b];
            if (o == null) continue;
            caminho[b] = (caminho[b] ?? 0) + sqrt(pow(b.x - o.$1, 2) + pow(b.y - o.$2, 2));
            antes[b] = (b.x, b.y);
          }
        }
        if (agito > 2 || j.unioes.length != unioes) continue; // algo caiu ou se juntou: mexe mesmo
        // quem rola anda mesmo; quem treme faz caminho sem sair do lugar
        for (final b in j.bichos.where(de.containsKey)) {
          final o = de[b]!, foi = sqrt(pow(b.x - o.$1, 2) + pow(b.y - o.$2, 2));
          if (foi >= .1) continue;
          parados++;
          pior = max(pior, caminho[b]! - foi);
          if (caminho[b]! - foi > .05) tremem++;
        }
      }
    }
    expect(parados, greaterThan(400));
    expect(tremem / parados, lessThan(.01));
    expect(pior, lessThan(.25)); // uns 8 pontos de tela em um segundo
  });

  test('a mesma partida dá igual em 60 e em 120 quadros', () {
    final l = [
      for (final q in [60, 120])
        () {
          final j = JuntaBichinhos(Modo.dia, 77);
          for (var n = 0; n < 30; n++) {
            j.soltar(1.0 + n * 3 % 8);
            for (var i = 0; i < q; i++) {
              j.andar(1 / q);
            }
          }
          return j;
        }()
    ];
    expect(l[0].pontos, l[1].pontos);
    expect(l[0].bichos.length, l[1].bichos.length);
  });

  test('acaba quando enche, e as estrelas são possíveis', () {
    final est = <int>[];
    for (var s = 1; s <= 24; s++) {
      final j = JuntaBichinhos(Modo.normal, s * 101);
      jogar(j, .3, Random(s));
      expect(j.encheu, isTrue);
      expect(j.podeSoltar, isFalse);
      est.add(j.estrelas);
    }
    // ignore: avoid_print
    print('estrelas do robô: $est');
    expect(est.where((e) => e > 0).length, greaterThan(18));
    expect(est, contains(3));
    expect(est.where((e) => e == 3).length, lessThan(16));
  });

  test('disputa: a mesma fila para os dois e 40 bichos cada um', () {
    final a = JuntaBichinhos(Modo.disputa, 9), b = JuntaBichinhos(Modo.disputa, 9), fa = <int>[], fb = <int>[];
    for (final (j, f, x) in [(a, fa, 2.0), (b, fb, 7.0)]) {
      while (!j.acabou) {
        if (j.podeSoltar) {
          f.add(j.atual);
          j.soltar(x + (f.length * 3 % 5) - 2);
        }
        esperar(j, .1);
      }
    }
    final n = min(fa.length, fb.length);
    expect(n, greaterThan(15));
    expect(fa.take(n), fb.take(n));
    expect(max(fa.length, fb.length), lessThanOrEqualTo(40));
  });

  test('trocar, sacudir e guardar para depois', () {
    var j = JuntaBichinhos(Modo.normal, 1);
    for (var s = 2; j.atual == j.proximo; s++) {
      j = JuntaBichinhos(Modo.normal, s);
    }
    final (a, b) = (j.atual, j.proximo);
    expect(j.trocar(), isTrue);
    expect((j.atual, j.proximo, j.trocas), (b, a, 2));
    expect(j.sacudir(), isFalse); // caixa vazia não gasta
    jogar(j, 1, Random(3), maximo: 12);
    esperar(j, 2);
    expect(j.sacudir(), isTrue);
    esperar(j, 3);
    final k = JuntaBichinhos.deTexto(j.texto)!;
    expect((k.pontos, k.soltos, k.maior, k.sacudidas, k.trocas), (j.pontos, j.soltos, j.maior, 2, 2));
    expect((k.atual, k.proximo), (j.atual, j.proximo));
    expect(k.bichos.map((x) => x.tipo), j.bichos.map((x) => x.tipo));
    for (final ruim in ['', '{}', '{"m":"x"}', '{"m":"normal","s":1,"p":0,"n":0,"g":0,"q":1,"t":1,"f":[0,0],"b":[[99,1,1,0]]}']) {
      expect(JuntaBichinhos.deTexto(ruim), isNull, reason: ruim);
    }
  });

  Future<JuntaBichinhosState> abrir(WidgetTester t, Size tela, [String? modo]) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: JuntaBichinhosJogo()));
    await t.pump(const Duration(seconds: 1));
    if (modo != null) {
      await t.ensureVisible(find.text(tr(modo)));
      await t.tap(find.text(tr(modo)));
      await t.pump(const Duration(milliseconds: 100));
    }
    return t.state(find.byType(JuntaBichinhosJogo));
  }

  Future<void> passar(WidgetTester t, double s) async {
    for (var i = 0; i < s * 30; i++) {
      await t.pump(const Duration(milliseconds: 33));
    }
  }

  testWidgets('tocar solta onde o dedo está; sair guarda e voltar continua', (t) async {
    final s = await abrir(t, const Size(375, 667), 'doc_normal');
    final mesa = find.byKey(const Key('jun_mesa'));
    await t.tapAt(t.getCenter(mesa) + const Offset(-60, 0));
    await passar(t, 1);
    expect(s.jogo!.bichos.single.x, lessThan(4));
    final g = await t.startGesture(t.getCenter(mesa));
    await g.moveBy(const Offset(30, 0));
    await g.moveBy(const Offset(60, 0));
    expect(s.jogo!.soltos, 1); // só solta quando tira o dedo
    await g.up();
    await passar(t, 1);
    expect(s.jogo!.soltos, 2);
    expect(s.jogo!.bichos.last.x, greaterThan(6));
    await t.tap(find.byIcon(Icons.arrow_back_rounded));
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('Continuar:'), findsOneWidget);
    await t.tap(find.text(tr('doc_normal')));
    await t.pump();
    expect(s.jogo!.soltos, 2);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('toque rápido não se perde', (t) async {
    final s = await abrir(t, const Size(375, 667), 'doc_normal');
    final c = t.getCenter(find.byKey(const Key('jun_mesa')));
    await t.tapAt(c + const Offset(-90, 0));
    await t.pump(const Duration(milliseconds: 100));
    await t.tapAt(c + const Offset(90, 0));
    expect(s.jogo!.soltos, 1);
    await passar(t, 1);
    expect(s.jogo!.soltos, 2);
    expect(s.jogo!.bichos.last.x, greaterThan(6));
    await passar(t, 1);
    expect(s.jogo!.soltos, 2); // um toque, um bicho
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('partida inteira: recorde, estrelas, coleção e missão', (t) async {
    final s = await abrir(t, const Size(375, 667), 'doc_normal'), j = s.jogo!;
    jogar(j, .3, Random(1));
    await passar(t, 2);
    expect(find.text('A caixa encheu! 🐼'), findsOneWidget);
    expect(JuntaBichinhosState.recorde(Modo.normal), j.pontos);
    expect(JuntaBichinhosState.descobertos, j.maior + 1);
    expect(Store.estrelas.value, greaterThanOrEqualTo(j.estrelas));
    expect(Store.prefs.getInt('cont_junta_une'), greaterThan(20));
    expect(Store.prefs.getString('junta_jogo_normal'), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('disputa passa a vez e mostra quem ganhou', (t) async {
    final s = await abrir(t, const Size(375, 667), 'jun_disputa');
    final semente = s.jogo!.semente, primeiro = s.vez;
    jogar(s.jogo!, 1, Random(1));
    esperar(s.jogo!, 5);
    await passar(t, 2);
    expect(s.passar, isTrue);
    expect(s.vez, 1 - primeiro);
    await t.tap(find.byKey(const Key('jun_comecar')));
    await t.pump();
    expect((s.jogo!.semente, s.jogo!.soltos), (semente, 0));
    jogar(s.jogo!, 0, Random(2));
    esperar(s.jogo!, 5);
    await passar(t, 2);
    expect(find.textContaining(RegExp('ganhou|Empate')), findsWidgets);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  test('a baleia vira presente no Quartinho', () {
    expect(Quarto.ler().meus, isNot(contains(Item.baleia)));
    expect(Quarto.ler().podeComprar(Item.baleia, 99), Compra.semNivel);
    Store.prefs.setInt('junta_maior', 11);
    expect(Quarto.ler().meus, contains(Item.baleia));
    expect(Quarto.prender(Item.baleia.inicio, Item.baleia.tam, Item.baleia.lugar), Item.baleia.inicio);
  });

  test('a cópia de segurança leva o jogo', () {
    expect(Copia.aceita('junta_maior', 5), isTrue);
    expect(Copia.aceita('junta_recorde_calmo', 900), isTrue);
    expect(Copia.aceita('junta_jogo_normal', '{}'), isTrue);
    expect(Copia.aceita('junta_dia', '2027-1-1:2:900'), isTrue);
  });

  testWidgets('cabe em telas pequenas e grandes, em todos os idiomas', (t) async {
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      for (final tela in const [Size(320, 568), Size(393, 852), Size(1024, 1366), Size(852, 393)]) {
        for (final m in [null, 'doc_calmo', 'jun_disputa']) {
          final s = await abrir(t, tela, m);
          expect(t.takeException(), isNull, reason: '${i.name} $tela $m');
          if (m != 'jun_disputa' || tela.width > 400) continue;
          jogar(s.jogo!, 1, Random(1));
          esperar(s.jogo!, 5);
          await passar(t, 1.2);
          expect(s.passar, isTrue);
          expect(t.takeException(), isNull, reason: '${i.name} $tela passar');
        }
      }
    }
    I18n.atual.value = Idioma.pt;
    await t.pumpWidget(const SizedBox());
  });
}
