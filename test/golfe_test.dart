import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/familia/copia.dart';
import 'package:jogos_da_julia/games/golfe/buracos.dart';
import 'package:jogos_da_julia/games/golfe/golfe.dart';
import 'package:jogos_da_julia/games/golfe/regras.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'missoes_fixas.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt', 'missoes': missoesFixas(), 'figurinhas': todasFigurinhas});
    await Store.init();
    Recompensas.iniciar();
    I18n.atual.value = Idioma.pt;
  });

  test('são 36 desenhos certos: retangulares, com uma saída e um copo', () {
    expect(buracos.length, 36);
    for (final (i, (_, mapa)) in buracos.indexed) {
      final tudo = mapa.join();
      expect(mapa.map((l) => l.length).toSet().length, 1, reason: '${i + 1}');
      expect('S'.allMatches(tudo).length, 1, reason: '${i + 1}');
      expect('H'.allMatches(tudo).length, 1, reason: '${i + 1}');
      expect(RegExp(r'^[1234SHMoawg.#<>v^]+$').hasMatch(tudo), isTrue, reason: '${i + 1}');
    }
  });

  test('cada lugar traz a sua novidade', () {
    String lugar(int l) => [for (var n = l * 9; n < l * 9 + 9; n++) ...buracos[n].$2].join();
    expect(lugar(0), allOf(contains('M'), isNot(contains('w')), isNot(contains('g')), isNot(contains('o'))));
    expect(lugar(1), allOf(contains('w'), isNot(contains('g')), isNot(contains('o'))));
    expect(lugar(2), allOf(contains('g'), contains('v'), isNot(contains('o'))));
    expect(lugar(3), contains('o'));
  });

  test('todo buraco pode ser terminado dentro da meta', () {
    for (var n = 1; n <= 36; n++) {
      final c = Campo.numero(n), t = jogarSozinho(c, limite: c.meta);
      expect(t, isNotNull, reason: 'buraco $n');
      expect(t, lessThanOrEqualTo(c.meta), reason: 'buraco $n');
    }
  });

  test('a bolinha sempre para e nunca sai do campo', () {
    final r = Random(7);
    for (var n = 1; n <= 36; n++) {
      final b = Bolinha(Campo.numero(n));
      for (var k = 0; k < 12 && !b.dentro; k++) {
        b.bater(r.nextDouble() * 2 * pi, .3 + r.nextDouble() * .7);
        expect(b.ateParar(40), isTrue, reason: 'buraco $n não parou');
        expect(b.campo.chao(b.pos), isNot('#'), reason: 'buraco $n ${b.pos.x} ${b.pos.y}');
        expect(b.campo.chao(b.pos), isNot('w'), reason: 'buraco $n');
      }
    }
  });

  test('água devolve a bolinha para onde ela estava, e a tacada conta', () {
    final c = Campo(1, ['.....', '..H..', '.www.', '.www.', '.....', '..S..'], 2), b = Bolinha(c)..bater(-pi / 2, .6);
    var caiu = false;
    for (var i = 0; i < 600 && !b.parada; i++) {
      caiu = b.andar() == Lance.agua || caiu;
    }
    expect(caiu, isTrue);
    expect((b.pos.x, b.pos.y, b.tacadas), (c.saida.x, c.saida.y, 1));
  });

  test('gelo desliza mais que grama, e areia segura', () {
    double longe(String chao) {
      final b = Bolinha(Campo(1, ['S${chao * 18}H'], 2))..bater(0, .35);
      b.ateParar();
      return b.pos.x;
    }

    expect(longe('a'), lessThan(longe('.')));
    expect(longe('.'), lessThan(longe('g')));
  });

  test('estrelas: na meta três, um pouco acima duas, depois uma', () {
    expect([1, 2, 3, 4, 5, 20].map((n) => estrelasGolfe(n, 2)), [3, 3, 2, 2, 1, 1]);
  });

  Future<MiniGolfeState> abrir(WidgetTester t, Size tela) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: MiniGolfe()));
    await t.pump(const Duration(seconds: 1));
    return t.state(find.byType(MiniGolfe));
  }

  Future<void> passar(WidgetTester t, double s) async {
    for (var i = 0; i < s * 25; i++) {
      await t.pump(const Duration(milliseconds: 40));
    }
  }

  Future<void> escolher(WidgetTester t, String chave) async {
    await t.ensureVisible(find.text(tr(chave)));
    await t.tap(find.text(tr(chave)));
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('puxar e soltar bate para o lado contrário; toque leve não gasta tacada', (t) async {
    final s = await abrir(t, const Size(375, 667));
    await escolher(t, 'gol_sozinho');
    s.comecar(1);
    await t.pump();
    final meio = t.getCenter(find.byKey(const Key('gol_campo')));
    await t.tapAt(meio);
    await passar(t, .2);
    expect(s.bolas.single.tacadas, 0);
    final antes = s.bolas.single.pos.y, g = await t.startGesture(meio);
    await g.moveBy(const Offset(0, 30));
    await g.moveBy(const Offset(0, 40));
    await t.pump();
    expect(s.mira!.$1, closeTo(-pi / 2, .01));
    expect(s.bolas.single.tacadas, 0);
    await g.up();
    await passar(t, .6);
    expect(s.bolas.single.tacadas, 1);
    expect(s.bolas.single.pos.y, lessThan(antes));
    expect(find.text('Tacadas: 1'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('terminar guarda estrelas, conta a missão e abre o próximo', (t) async {
    final s = await abrir(t, const Size(375, 667));
    await escolher(t, 'gol_sozinho');
    s.comecar(1);
    await t.pump();
    s.bolas.single.pos = s.campo!.copo + const P(0, .8);
    s.bater(-pi / 2, .25);
    await passar(t, 2);
    expect(find.text('De primeira! 🤩'), findsOneWidget);
    expect(Store.prefs.getInt('golfe_1'), 3);
    expect(Store.prefs.getInt('cont_golfe_buraco'), 1);
    expect(Store.estrelas.value, 3);
    expect(Recompensas.progresso('golfe'), 1);
    await t.tap(find.text('Próximo buraco'));
    await passar(t, 1);
    expect(s.campo!.numero, 2);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('dois jogadores: cada um com a sua bola, cartão e quem ganhou', (t) async {
    final s = await abrir(t, const Size(375, 667));
    await escolher(t, 'gol_dupla');
    await escolher(t, 'gol_campo1');
    expect((s.bolas.length, s.vez), (2, 1)); // a filha começa
    s.bater(-pi / 2, .1);
    await passar(t, 2);
    expect(s.vez, 0);
    for (var n = 1; n <= 9; n++) {
      expect(s.campo!.numero, n);
      while (!s.bolas.every((b) => b.dentro)) {
        s.bolas[s.vez].pos = s.campo!.copo;
        s.bater(0, .05);
        await passar(t, .5);
      }
      await passar(t, 1);
      if (n == 9) break;
      expect(find.byKey(const Key('gol_total_0')), findsOneWidget);
      await t.tap(find.byKey(const Key('gol_proximo')));
      await passar(t, .3);
    }
    await passar(t, 1);
    expect((s.total(0), s.total(1)), (9, 10));
    expect(find.text('Papai Zé ganhou! 🎉'), findsOneWidget);
    expect(Store.prefs.getInt('golfe_1'), isNull); // disputa não mexe no mapa
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  test('a cópia de segurança leva os buracos', () {
    expect(Copia.aceita('golfe_36', 3), isTrue);
    expect(Copia.aceita('golfe_x', 3), isFalse);
  });

  testWidgets('cabe em todas as telas e idiomas', (t) async {
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      for (final tela in const [Size(320, 568), Size(393, 852), Size(1024, 1366), Size(852, 393)]) {
        final s = await abrir(t, tela);
        for (final n in const [5, 15, 27, 36]) {
          s.comecar(n);
          await t.pump(const Duration(milliseconds: 50));
          expect(t.takeException(), isNull, reason: '${i.name} $tela $n');
        }
        await abrir(t, tela);
        await escolher(t, 'gol_dupla');
        await escolher(t, 'gol_campo4');
        final d = t.state<MiniGolfeState>(find.byType(MiniGolfe));
        for (final b in d.bolas) {
          b.pos = d.campo!.copo;
        }
        d.bater(0, .05);
        await passar(t, .4);
        d.bater(0, .05);
        await passar(t, 1.2);
        expect(find.byKey(const Key('gol_total_1')), findsOneWidget);
        expect(t.takeException(), isNull, reason: '${i.name} $tela cartão');
      }
    }
    I18n.atual.value = Idioma.pt;
    await t.pumpWidget(const SizedBox());
  });
}
