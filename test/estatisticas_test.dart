import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/configuracoes.dart';
import 'package:jogos_da_julia/estatisticas.dart';
import 'package:jogos_da_julia/familia/copia.dart';
import 'package:jogos_da_julia/familia/perfis.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final avisos = <Map<String, Object>>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt'});
    await Store.init();
    I18n.atual.value = Idioma.pt;
    avisos.clear();
    Estatisticas.espiao = avisos.add;
  });
  tearDown(() => Estatisticas.espiao = null);

  Future<void> resultado(WidgetTester t, {required bool vitoria, required int estrelas}) async {
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) => TextButton(onPressed: () => mostrarResultado(c, titulo: 'Fim', vitoria: vitoria, estrelas: estrelas), child: const Text('ir')))));
    await t.tap(find.text('ir'));
    await t.pump(const Duration(seconds: 1));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  }

  test('só o aparelho de teste manda a marca de teste', () {
    Estatisticas.jogoAberto('memoria');
    expect(avisos.single.keys, unorderedEquals(['e', 'j', 'l', 'v', 'p']));
    Estatisticas.deTeste = true;
    Estatisticas.appAberto();
    expect(avisos.last['e'], 'app');
    expect(avisos.last['t'], 1);
  });

  test('desligado não manda nada', () {
    Estatisticas.ativo = false;
    Estatisticas.appAberto();
    Estatisticas.jogoAberto('vila');
    Estatisticas.faseConcluida();
    expect(avisos, isEmpty);
  });

  test('a marca vale para o aparelho todo e não vai na cópia de segurança', () {
    Estatisticas.deTeste = true;
    final outra = Perfis.criar('Bia', Perfis.atual.rosto);
    Store.trocar(outra.id);
    expect(Estatisticas.deTeste, isTrue);
    expect(Copia.gerar(), isNot(contains('aparelho_teste')));
  });

  testWidgets('conta a fase vencida no jogo aberto, e só ela', (t) async {
    Estatisticas.jogoAberto('blocos');
    avisos.clear();
    await resultado(t, vitoria: true, estrelas: 2);
    expect(avisos.map((a) => (a['e'], a['j'])), [('fase', 'blocos')]);
    await resultado(t, vitoria: false, estrelas: 0);
    await resultado(t, vitoria: true, estrelas: 0);
    expect(avisos.length, 1);
  });

  testWidgets('a chave aparece nas configurações e some com as estatísticas', (t) async {
    t.view.physicalSize = const Size(375, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: Configuracoes()));
    await t.pump(const Duration(seconds: 1));
    Finder chave(String k) => find.descendant(of: find.ancestor(of: find.text(tr(k)), matching: find.byType(Row)).first, matching: find.byType(Switch));
    await t.tap(chave('estat_teste'));
    await t.pump();
    expect(Estatisticas.deTeste, isTrue);
    await t.tap(chave('estat'));
    await t.pump();
    expect(find.text(tr('estat_teste')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });
}
