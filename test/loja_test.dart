import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/adulto.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/configuracoes.dart';
import 'package:jogos_da_julia/familia/pais.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/loja.dart';
import 'package:jogos_da_julia/main.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:jogos_da_julia/sobre.dart' show versaoApp;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'missoes_fixas.dart';

void main() {
  var dia = DateTime(2027, 1, 1);
  final pedidos = <Uri>[], abertos = <Uri>[];
  var resposta = '';

  setUp(() async {
    dia = DateTime(2027, 1, 1);
    Recompensas.agora = () => dia;
    pedidos.clear();
    abertos.clear();
    Loja.ler = (u) async {
      pedidos.add(u);
      if (resposta.isEmpty) throw Exception('sem internet');
      return resposta;
    };
    abrirNoNavegador = (u) async {
      abertos.add(u);
      return true;
    };
    SharedPreferences.setMockInitialValues({'missoes': missoesFixas(), 'calmo': true});
    await Store.init();
    I18n.atual.value = Idioma.pt;
    Store.prefs.setInt('loja_inicio', DateTime.utc(2026, 12, 1).millisecondsSinceEpoch ~/ 86400000);
  });
  tearDown(() => Recompensas.agora = DateTime.now);

  Future<void> continha(WidgetTester t) async {
    await t.pumpAndSettle();
    final conta = RegExp(r'(\d+) × (\d+)');
    final texto = t.widgetList<Text>(find.byType(Text)).map((x) => x.data ?? '').firstWhere(conta.hasMatch);
    final m = conta.firstMatch(texto)!;
    await t.enterText(find.byType(TextField), '${int.parse(m[1]!) * int.parse(m[2]!)}');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
  }

  Future<void> inicio(WidgetTester t, [Size s = const Size(375, 667)]) async {
    t.view.physicalSize = s;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const JogosDaJulia());
    await t.pump(const Duration(seconds: 3));
  }

  test('compara versões pelos números', () {
    expect(maisNova('3.10.0', '3.9.2'), isTrue);
    expect(maisNova('3.0.0', '3.0.0'), isFalse);
    expect(maisNova('2.9.9', '3.0'), isFalse);
    expect(maisNova('4', '3.9.9'), isTrue);
  });

  test('pergunta uma vez por semana; sem internet, tenta de novo', () async {
    Loja.zerar(Origem.apple);
    resposta = '';
    await Loja.conferir();
    await Loja.conferir();
    expect(pedidos.length, 2);
    resposta = '{"results":[{"version":"9.0.0"}]}';
    await Loja.conferir();
    expect(Loja.versaoNova, '9.0.0');
    dia = DateTime(2027, 1, 7);
    await Loja.conferir();
    expect(pedidos.length, 3);
    dia = DateTime(2027, 1, 8);
    await Loja.conferir();
    expect(pedidos.length, 4);
    expect(pedidos.every((u) => u.host == 'itunes.apple.com'), isTrue);
  });

  test('no Android vale o arquivo do site; resposta estranha é ignorada', () async {
    Loja.zerar(Origem.play);
    for (final ruim in ['{}', '[]', '{"play":"<b>9"}', '<html>', '{"play":"$versaoApp"}']) {
      Store.prefs.remove('loja_conferiu');
      resposta = ruim;
      await Loja.conferir();
      expect(Loja.versaoNova, isNull, reason: ruim);
    }
    Store.prefs.remove('loja_conferiu');
    resposta = '{"play":"9.1.0","site":"9.2.0","play_publico":false}';
    await Loja.conferir();
    expect(Loja.versaoNova, '9.1.0');
    expect(Loja.podeAvaliar, isFalse); // ainda em teste fechado
  });

  testWidgets('versão nova: "Agora não" some até a outra semana; "Atualizar" pede um adulto', (t) async {
    Loja.zerar(Origem.apple);
    resposta = '{"results":[{"version":"9.0.0"}]}';
    await Loja.conferir();
    await inicio(t);
    expect(find.text('✨ Chegou a versão 9.0.0!'), findsOneWidget);
    await t.tap(find.byKey(const Key('recado_depois')));
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('recado_loja')), findsNothing);
    dia = DateTime(2027, 1, 9);
    await Loja.conferir();
    await inicio(t);
    await t.tap(find.byKey(const Key('recado_sim')));
    await continha(t);
    expect(abertos.single.toString(), 'https://apps.apple.com/app/id6850027335');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('convite para avaliar: uma vez por mês, até ir à loja', (t) async {
    Loja.zerar(Origem.play);
    Store.prefs.setBool('loja_play_aberta', true);
    await inicio(t);
    expect(find.byKey(const Key('recado_loja')), findsOneWidget);
    await t.tap(find.byKey(const Key('recado_depois')));
    await t.pump(const Duration(seconds: 1));
    dia = DateTime(2027, 1, 30);
    expect(Loja.convite, isFalse);
    dia = DateTime(2027, 1, 31);
    await inicio(t);
    await t.tap(find.byKey(const Key('recado_sim')));
    await continha(t);
    expect(abertos.single.host, 'play.google.com');
    dia = DateTime(2027, 6, 1);
    expect(Loja.convite, isFalse);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('no iPhone a janela da Apple só vem ao sair do Espaço dos pais, uma vez por mês', (t) async {
    Loja.zerar(Origem.apple);
    var janelas = 0;
    const canal = MethodChannel('jogosdajulia/loja');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(canal, (c) async {
      if (c.method == 'avaliar') janelas++;
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(canal, null));
    await inicio(t);
    expect(find.byKey(const Key('recado_loja')), findsNothing);
    Future<void> visita() async {
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(MaterialApp(home: Builder(builder: (c) => TextButton(onPressed: () => abrirEspacoDosPais(c), child: const Text('ir')))));
      await t.tap(find.text('ir'));
      await continha(t);
      expect(find.byType(EspacoDosPais), findsOneWidget);
      Navigator.of(t.element(find.byType(EspacoDosPais))).pop();
      await t.pumpAndSettle();
    }

    await visita();
    expect(janelas, 1);
    await visita();
    expect(janelas, 1);
    dia = DateTime(2027, 2, 2);
    await visita();
    expect(janelas, 2);
  });

  test('quem acabou de instalar não é convidado', () {
    Loja.zerar(Origem.play);
    Store.prefs.setBool('loja_play_aberta', true);
    Store.prefs.setInt('loja_inicio', DateTime.utc(2026, 12, 28).millisecondsSinceEpoch ~/ 86400000);
    expect(Loja.convite, isFalse);
  });

  testWidgets('nas configurações dá para avaliar quando quiser, com adulto', (t) async {
    Loja.zerar(Origem.apple);
    t.view.physicalSize = const Size(375, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: Configuracoes()));
    await t.tap(find.byKey(const Key('avaliar')));
    await continha(t);
    expect(abertos.single.query, 'action=write-review');
    expect(Store.prefs.getBool('avaliou'), isTrue);
  });

  testWidgets('o recado cabe em todas as telas e idiomas', (t) async {
    Loja.zerar(Origem.apple);
    Store.prefs.setString('loja_versao', '10.10.10');
    for (final i in Idioma.values) {
      Store.setIdioma(i);
      for (final s in const [Size(320, 568), Size(1024, 1366)]) {
        await inicio(t, s);
        expect(find.byKey(const Key('recado_loja')), findsOneWidget);
        expect(t.takeException(), isNull, reason: '${i.name} $s');
      }
    }
    await t.pumpWidget(const SizedBox());
  });
}
