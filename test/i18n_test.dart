import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/palavras.dart';

void main() {
  final marcador = RegExp(r'\{(\w+)\}');

  test('todo texto existe nos 5 idiomas, com os mesmos marcadores', () {
    for (final chave in chavesTraduzidas) {
      final l = traducoesDe(chave);
      expect(l.length, Idioma.values.length, reason: chave);
      final base = marcador.allMatches(l[0]).map((m) => m[1]).toSet();
      for (final s in l) {
        expect(s.trim(), isNotEmpty, reason: chave);
        expect(marcador.allMatches(s).map((m) => m[1]).toSet(), base, reason: '$chave: $s');
      }
    }
  });

  test('tr troca os marcadores e muda com o idioma', () {
    I18n.atual.value = Idioma.it;
    expect(tr('tabuada_do', {'n': 7}), 'Tabellina del 7');
    I18n.atual.value = Idioma.zh;
    expect(tr('pontos_n', {'n': 30}), '30分');
    I18n.atual.value = Idioma.pt;
  });

  test('palavras de todos os idiomas servem para os jogos', () {
    final soLetras = RegExp(r'^[A-Z]+$');
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      expect(temasCaca.keys.toSet(), {'animais', 'frutas', 'cores', 'escola', 'casa'}, reason: i.name);
      expect(temasForca.keys.toSet(), {'animais', 'frutas', 'escola', 'casa'}, reason: i.name);
      for (final lista in temasCaca.values) {
        expect(lista.length, greaterThanOrEqualTo(20));
        expect(lista.map(palavraSimples).toSet().length, lista.length);
        for (final p in lista) {
          final w = palavraSimples(p);
          expect(soLetras.hasMatch(w), isTrue, reason: '${i.name}: $p');
          expect(w.length, lessThanOrEqualTo(9), reason: '${i.name}: $p');
          if (i == Idioma.zh) expect(palavraExtra(p), isNotNull, reason: p);
        }
      }
      for (final lista in temasForca.values) {
        expect(lista.length, greaterThanOrEqualTo(15));
        for (final p in lista.keys) {
          expect(lista[p], isNotEmpty);
          expect(soLetras.hasMatch(semAcento(palavraBase(p))), isTrue, reason: '${i.name}: $p');
          if (i == Idioma.zh) expect(palavraExtra(p), isNotNull, reason: p);
        }
      }
    }
    I18n.atual.value = Idioma.pt;
  });
}
