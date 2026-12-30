import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/familia/copia.dart';
import 'package:jogos_da_julia/games/blocos/blocos.dart';
import 'package:jogos_da_julia/games/blocos/regras.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'missoes_fixas.dart';

/// Tabuleiro com as linhas de baixo desenhadas em texto.
List<int> tabuleiro(List<String> l) =>
    [...List.filled((lado - l.length) * lado, 0), for (final x in l) for (final c in x.split('')) c == '#' ? 1 : 0];

Peca peca(List<int> linhas) => pecas.firstWhere((p) => '${p.linhas}' == '$linhas');

void main() {
  setUp(() async {
    Recompensas.agora = () => DateTime(2026, 12, 30, 10);
    SharedPreferences.setMockInitialValues({'idioma': 'pt', 'missoes': missoesFixas()});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });
  tearDown(() => Recompensas.agora = DateTime.now);

  test('linha e coluna completas somem juntas e valem mais', () {
    final p = Partida(Modo.livre, 1, cores: [for (var k = 0; k < 64; k++) (k ~/ 8 == 7 || k % 8 == 0) && k != 56 ? 1 : 0], gemas: {57});
    p.mao = [peca([1]), peca([1]), null];
    expect(p.completa(p.mao[0]!, 0, 7).length, 15);
    expect(p.colocar(0, 0, 7), 2);
    expect(p.cores.every((c) => c == 0), isTrue);
    expect(p.gemas, isEmpty);
    expect(p.pontos, 41);
    p.desfazer();
    expect([p.pontos, p.jogadas, p.gemas.length, p.cores.where((c) => c > 0).length], [0, 0, 1, 14]);
    expect(p.podeDesfazer, isFalse);
  });

  test('não coloca fora nem por cima, e as peças novas são iguais depois de desfazer', () {
    final p = Partida(Modo.livre, 42);
    expect(p.colocar(0, 8, 0), isNull);
    expect(p.colocar(0, -1, 0), isNull);
    while (p.mao.where((x) => x != null).length > 1) {
      final i = p.mao.indexWhere((x) => x != null);
      jogar(p, i);
    }
    final i = p.mao.indexWhere((x) => x != null), q = p.mao[i]!;
    final onde = lugar(p, q)!;
    p.colocar(i, onde.$1, onde.$2);
    final novas = [for (final x in p.mao) x!.id];
    p.desfazer();
    p.colocar(i, onde.$1, onde.$2);
    expect([for (final x in p.mao) x!.id], novas);
  });

  test('sempre sorteia ao menos uma peça que cabe', () {
    for (var s = 0; s < 300; s++) {
      final p = Partida(Modo.livre, s);
      for (var n = 0; n < 200 && !p.travou; n++) {
        if (p.mao.every((x) => x != null)) expect(p.mao.any((x) => p.cabeEmAlgum(x!)), isTrue, reason: 'semente $s');
        jogar(p, p.mao.indexWhere((x) => x != null && p.cabeEmAlgum(x)));
      }
    }
  });

  test('as 40 fases têm solução, com 3 estrelas ao alcance', () {
    expect(fasesBlocos.length, 40);
    for (var n = 1; n <= 40; n++) {
      final p = partidaDaFase(n);
      expect(resolver(p), p.meta, reason: 'fase $n');
      expect(p.gemas, isNotEmpty);
      expect(p.para3, greaterThan(p.meta));
      expect(p.para2, greaterThan(p.para3));
      expect(p.travou || p.venceu, isFalse);
    }
  });

  test('o desafio é igual no mesmo dia, outro no seguinte e sempre tem solução', () {
    final a = partidaDoDia(DateTime(2027, 2, 3, 8)), b = partidaDoDia(DateTime(2027, 2, 3, 22)), c = partidaDoDia(DateTime(2027, 2, 4));
    expect(a.cores, b.cores);
    expect(a.mao, b.mao);
    expect(a.cores, isNot(c.cores));
    for (var d = 0; d < 120; d++) {
      final p = partidaDoDia(DateTime(2027, 1, 1 + d));
      expect(resolver(p), p.meta);
    }
  });

  test('a partida livre volta igual, e dados estragados não travam', () {
    final p = Partida(Modo.livre, 7);
    jogar(p, 0);
    final q = Partida.deTexto(p.texto)!;
    expect([q.cores, q.mao, q.pontos, q.jogadas], [p.cores, p.mao, p.pontos, p.jogadas]);
    for (final x in [null, '', '{}', '[]', '{"s":1,"c":[1],"m":[0,0,0],"p":0,"j":0,"n":1}', p.texto.replaceFirst('"m":[', '"m":[99,')]) {
      expect(Partida.deTexto(x), isNull);
    }
    expect(Copia.aceita('blocos_livre', p.texto) && Copia.aceita('blocos_3', 2) && Copia.aceita('blocos_dia', '2026-12-30:3'), isTrue);
    expect(Copia.aceita('blocos_3', 'x'), isFalse);
  });

  Future<BlocosMagicosState> abrir(WidgetTester t, Size tela, String modo) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: BlocosMagicos()));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text(modo));
    await t.pump(const Duration(seconds: 1));
    return t.state(find.byType(BlocosMagicos));
  }

  Future<void> arrastar(WidgetTester t, BlocosMagicosState s, int i, int x, int y) async {
    final p = s.jogo!.mao[i]!;
    final tab = t.getRect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter.runtimeType.toString() == '_TabuleiroPainter'));
    final casa = tab.width / lado;
    final alvo = tab.topLeft + Offset((x + p.largura / 2) * casa, (y + p.altura) * casa + 46);
    final g = await t.startGesture(t.getCenter(find.byKey(Key('blo_peca_$i'))));
    await t.pump();
    await g.moveTo(alvo + const Offset(0, 25));
    await g.moveTo(alvo);
    await t.pump();
    await g.up();
    await t.pump(const Duration(milliseconds: 500));
  }

  testWidgets('arrastar coloca a peça onde aparece, soltar fora devolve', (t) async {
    final s = await abrir(t, const Size(393, 852), 'Livre'), j = s.jogo!, p = j.mao[0]!;
    await arrastar(t, s, 0, 2, 3);
    expect(j.jogadas, 1);
    for (var y = 0; y < p.altura; y++) {
      for (var x = 0; x < p.largura; x++) {
        expect(j.cores[(3 + y) * 8 + 2 + x] > 0, p.tem(x, y));
      }
    }
    await t.drag(find.byKey(const Key('blo_peca_1')), const Offset(0, 40));
    await t.pump();
    expect([j.jogadas, j.mao[1] != null], [1, true]);
    await t.tap(find.byKey(const Key('blo_desfazer')));
    await t.pump();
    expect([j.jogadas, j.mao[0]], [0, p]);
  });

  testWidgets('vencer uma fase guarda estrelas e abre a próxima', (t) async {
    final s = await abrir(t, const Size(375, 667), 'Fases com cristais');
    await t.tap(find.byKey(const Key('blocos_fase_2')));
    await t.pump(const Duration(milliseconds: 100));
    expect(s.jogo, isNull); // ainda fechada
    await t.tap(find.byKey(const Key('blocos_fase_1')));
    await t.pump(const Duration(milliseconds: 100));
    final j = s.jogo!;
    j.cores = tabuleiro(['.#######']);
    j.gemas = {60};
    j.mao = [peca([1]), null, null];
    await arrastar(t, s, 0, 0, 7);
    expect(j.venceu, isTrue);
    expect(Store.prefs.getInt('blocos_1'), 3);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Todos os cristais! 💎'), findsOneWidget);
    await t.tap(find.text('Próxima fase'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(s.jogo!.numero, 2);
  });

  testWidgets('sem lugar, avisa e deixa tentar a mesma fase, sem tirar nada', (t) async {
    final s = await abrir(t, const Size(375, 667), 'Desafio do dia');
    final j = s.jogo!;
    j.cores = [for (var k = 0; k < 64; k++) (k % 8 + k ~/ 8).isEven ? 1 : 0];
    j.gemas = {0};
    j.mao = [peca([1]), peca([3]), null];
    await arrastar(t, s, 0, 1, 0);
    expect(j.travou, isTrue);
    expect(find.text('As peças que restam não cabem mais.'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Foi quase! 💎'), findsOneWidget);
    expect(Store.estrelas.value, 0);
    await t.tap(find.text('Jogar de novo'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(s.jogo!.jogadas, 0);
  });

  testWidgets('cabe em telas pequenas e grandes, em todos os idiomas', (t) async {
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      for (final tela in const [Size(320, 568), Size(393, 852), Size(1024, 1366), Size(852, 393)]) {
        await t.pumpWidget(const SizedBox());
        await abrir(t, tela, tr('blo_dia'));
        expect(t.takeException(), isNull, reason: '${i.name} $tela');
      }
    }
    I18n.atual.value = Idioma.pt;
  });
}

(int, int)? lugar(Partida p, Peca q) {
  for (var y = 0; y < lado; y++) {
    for (var x = 0; x < lado; x++) {
      if (p.cabe(q, x, y)) return (x, y);
    }
  }
  return null;
}

void jogar(Partida p, int i) {
  final (x, y) = lugar(p, p.mao[i]!)!;
  p.colocar(i, x, y);
}
