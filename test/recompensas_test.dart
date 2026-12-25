import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/main.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> comecar([Map<String, Object> dados = const {}]) async {
  SharedPreferences.setMockInitialValues({'idioma': 'pt', ...dados});
  await Store.init();
}

void completar(Missao m) => Recompensas.registrar(m.def.evento, m.def.meta);

void main() {
  setUp(() {
    Recompensas.agora = () => DateTime(2026, 12, 25, 10);
    return comecar();
  });
  tearDown(() => Recompensas.agora = DateTime.now);

  test('níveis seguem a tabela do escopo', () {
    expect([0, 14, 15, 40, 75, 119, 120, 174, 175, 315, 495].map(nivelDe), [1, 1, 2, 3, 4, 4, 5, 5, 6, 8, 10]);
    expect([2, 3, 4, 5, 6, 8, 10].map(estrelasDoNivel), [15, 40, 75, 120, 175, 315, 495]);
  });

  test('cada jogo do início tem figurinhas e missão', () {
    final ids = jogos.map((j) => j.id).toSet();
    expect(metasFigurinha.keys.toSet(), ids);
    expect(defsMissao.map((m) => m.jogo).toSet(), ids);
    expect(todasFigurinhas.length, 39);
    expect(especiais['todos']!.$2, jogos.length);
  });

  test('quem já jogava abre com nível e figurinhas do que conquistou', () async {
    await comecar({
      'estrelas': 130,
      'pula_recorde': 210,
      'pint_done_flor': true,
      for (var n = 1; n <= 10; n++) 'jardim_$n': 2,
    });
    final n = Recompensas.pegarNovidades()!;
    expect(n.nivel, 5);
    expect(n.figurinhas, containsAll(['jardim_0', 'jardim_1', 'pula_0', 'pula_1', 'pintura_0', 'esp_nivel3', 'esp_nivel5']));
    expect(n.figurinhas, isNot(contains('jardim_2')));
    expect(Recompensas.pegarNovidades(), isNull);
  });

  test('três missões de jogos diferentes, iguais o dia todo', () async {
    final m = Recompensas.missoes();
    expect(m.map((x) => x.def.jogo).toSet().length, 3);
    expect(Recompensas.missoes().map((x) => x.def.id), m.map((x) => x.def.id));
  });

  test('missão do dia usa o jogo mais jogado', () async {
    await comecar({for (final j in metasFigurinha.keys) 'aberto_$j': 3, 'aberto_velha': 50});
    expect(Recompensas.missoes().first.def.jogo, 'velha');
  });

  test('missão paga 2 uma vez só e as três dão mais 4', () {
    final m = Recompensas.missoes();
    completar(m[0]);
    expect(Store.estrelas.value, 2);
    completar(m[0]);
    expect(Store.estrelas.value, 2);
    completar(m[1]);
    completar(m[2]);
    expect(Store.estrelas.value, 10);
    expect(Store.vida, 10);
    expect(Recompensas.missoes().every((x) => x.pronta), isTrue);
    final n = Recompensas.pegarNovidades()!;
    expect(n.missoes.length, 3);
    expect(n.bonus, isTrue);
    expect(n.figurinhas, contains('esp_dia'));
  });

  test('à meia-noite as missões são outras e o avanço conta no dia novo', () {
    completar(Recompensas.missoes().first);
    Recompensas.agora = () => DateTime(2026, 12, 26, 0, 1);
    expect(Recompensas.missoes().every((x) => x.feito == 0), isTrue);
    completar(Recompensas.missoes().first);
    expect(Store.estrelas.value, 4);
  });

  test('dados de missão estragados não travam', () async {
    for (final ruim in ['x', '[]', '{"dia":"2026-12-25"}', '{"dia":"2026-12-25","itens":[{"id":"nada","n":1}],"bonus":false}']) {
      await comecar({'missoes': ruim});
      expect(Recompensas.missoes().length, 3, reason: ruim);
    }
  });

  test('figurinha chega na meta e não some', () async {
    Recompensas.registrar('tabuada_conta', 9);
    expect(Recompensas.tem('tabuada_0'), isFalse);
    Recompensas.registrar('tabuada_conta');
    expect(Recompensas.tem('tabuada_0'), isTrue);
    await Store.prefs.remove('cont_tabuada_conta');
    expect(Recompensas.tem('tabuada_0'), isTrue);
  });
}
