import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/games/distancia.dart';
import 'package:jogos_da_julia/games/velha/velha.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'servidor_falso.dart';

void main() {
  late ServidorFalso s;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt'});
    await Store.init();
    I18n.atual.value = Idioma.pt;
    s = ServidorFalso();
    pedirAoServidor = s.pedir;
  });

  Future<void> passar(WidgetTester t, [int seg = 2]) async {
    for (var i = 0; i < seg * 2; i++) {
      await t.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> abrir(WidgetTester t, [Size tela = const Size(375, 667)]) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: JogoDaVelha()));
    await passar(t);
    await t.ensureVisible(find.text(tr('outro_jogador')));
    await t.tap(find.text(tr('outro_jogador')));
    await passar(t, 1);
  }

  Future<void> fechar(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  }

  test('os dois lados recebem as jogadas na ordem, sem repetir quando a resposta se perde', () async {
    final a = PartidaDistante('velha'), b = PartidaDistante('velha');
    final va = <(int, int)>[], vb = <(int, int)>[];
    TestWidgetsFlutterBinding.ensureInitialized();
    a.aoLance = (q, l) => va.add((q, l));
    b.aoLance = (q, l) => vb.add((q, l));
    expect(await a.criar(), isNull);
    expect(a.dois, isFalse);
    expect(await b.entrar(a.codigo), isNull);
    s.perderResposta = true;
    a.mandar(4);
    await Future<void>.delayed(Duration.zero);
    expect(a.semInternet, isTrue);
    await a.olhar();
    await b.olhar();
    b.mandar(0);
    await Future<void>.delayed(Duration.zero);
    await a.olhar();
    expect(va, [(0, 4), (1, 0)]);
    expect(vb, va);
    // os dois pedem outra partida ao mesmo tempo: entram os dois pedidos
    a.mandar(-1);
    b.mandar(-1);
    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(Duration.zero);
      await a.olhar();
      await b.olhar();
    }
    expect(va.skip(2).toSet(), {(0, -1), (1, -1)});
    expect(vb, va);
    a.dispose();
    await b.olhar();
    expect(b.saiu, isTrue);
    b.dispose();
  });

  testWidgets('cria, mostra o código, joga até ganhar e joga outra', (t) async {
    await abrir(t);
    await t.tap(find.byKey(const Key('dist_criar')));
    await passar(t, 1);
    for (final (i, l) in 'AF22'.split('').indexed) {
      expect(find.descendant(of: find.byKey(Key('codigo_$i')), matching: find.text(l)), findsOneWidget);
    }
    final outro = PartidaDistante('velha');
    expect(await outro.entrar('AF22'), isNull);
    await passar(t);
    expect(find.byKey(const Key('casa_0')), findsOneWidget);

    Future<void> eu(int c) async {
      await t.tap(find.byKey(Key('casa_$c')));
      await passar(t, 1);
    }

    Future<void> ele(int c) async {
      outro.mandar(c);
      await passar(t);
    }

    final antes = Store.estrelas.value;
    await eu(0);
    await eu(8); // não é a minha vez: não vale
    expect(s.partidas['AF22']!['lances'], [[0, 0]]);
    await ele(0); // casa ocupada: ignorada
    await ele(3);
    await eu(1);
    await ele(4);
    await eu(2);
    await passar(t);
    expect(find.text(tr('velha_ganhou')), findsOneWidget);
    expect(Store.estrelas.value, antes + 2);
    await t.tap(find.text(tr('jogar_de_novo')));
    await passar(t);
    expect(find.textContaining(tr('dist_esperando')), findsOneWidget);
    await ele(-1);
    // agora quem começa é o outro
    await eu(8);
    await ele(5);
    await eu(8);
    expect((s.partidas['AF22']!['lances'] as List).skip(7 + 1), [[1, 5], [0, 8]]);
    outro.dispose();
    await passar(t, 5);
    expect(find.textContaining(tr('dist_saiu')), findsOneWidget);
    await t.tap(find.byKey(const Key('dist_fim')));
    await passar(t, 1);
    expect(find.text(tr('outro_jogador')), findsOneWidget);
    await fechar(t);
  });

  testWidgets('entra digitando o código; código errado e sem internet explicam', (t) async {
    final outro = PartidaDistante('velha');
    await outro.criar();
    await abrir(t);
    await t.tap(find.byKey(const Key('dist_tenho')));
    await passar(t, 1);
    Future<void> digitar(String c) async {
      for (final l in c.split('')) {
        await t.tap(find.byKey(Key('tecla_$l')));
        await t.pump();
      }
      await passar(t, 1);
    }

    await digitar('XX99');
    expect(find.text(tr('dist_erro_codigo')), findsOneWidget);
    s.fora = true;
    await digitar('AF22');
    expect(find.text(tr('dist_erro_semInternet')), findsOneWidget);
    s.fora = false;
    await digitar('AF22');
    expect(find.byKey(const Key('casa_0')), findsOneWidget);
    outro.mandar(4);
    await passar(t);
    await t.tap(find.byKey(const Key('casa_0')));
    await passar(t);
    expect(s.partidas['AF22']!['lances'], [[0, 4], [1, 0]]);
    outro.dispose();
    await fechar(t);
  });

  testWidgets('sair da tela avisa o outro e as telas cabem nos 5 idiomas', (t) async {
    for (final tela in const [Size(320, 568), Size(1024, 1366)]) {
      for (final i in Idioma.values) {
        I18n.atual.value = i;
        await abrir(t, tela);
        await t.tap(find.byKey(const Key('dist_tenho')));
        await passar(t, 1);
        await t.ensureVisible(find.byKey(const Key('dist_voltar')));
        await t.tap(find.byKey(const Key('dist_voltar')));
        await passar(t, 1);
        await t.tap(find.byKey(const Key('dist_criar')));
        await passar(t, 1);
        final codigo = s.partidas.keys.last;
        final outro = PartidaDistante('velha');
        await outro.entrar(codigo);
        s.partidas[codigo]!['sumiu'] = 40;
        await passar(t);
        await t.tap(find.byKey(const Key('casa_0')));
        await passar(t);
        expect(find.byKey(const Key('dist_aviso')), findsOneWidget);
        expect(t.takeException(), isNull, reason: '${i.name} $tela');
        await fechar(t);
        expect(s.partidas[codigo]!['saiu'], isTrue);
        outro.dispose();
        s.partidas.clear();
      }
    }
  });
}
