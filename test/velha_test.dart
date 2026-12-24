import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/games/velha/regras.dart';

TabuleiroVelha montar(String s) =>
    TabuleiroVelha([for (final c in s.split('')) c == 'X' ? Marca.x : c == 'O' ? Marca.o : null]);

void main() {
  test('reconhece as 8 linhas, empate e jogo aberto', () {
    for (final s in ['XXX......', '...XXX...', '......XXX', 'X..X..X..', '.X..X..X.', '..X..X..X', 'X...X...X', '..X.X.X..']) {
      expect(montar(s).vencedor, Marca.x, reason: s);
      expect(montar(s).acabou, isTrue);
    }
    final velha = montar('XOXXOOOXX');
    expect(velha.vencedor, isNull);
    expect(velha.acabou, isTrue);
    expect(montar('XO.......').acabou, isFalse);
  });

  test('médio e difícil ganham quando podem e defendem quando precisam', () {
    for (final n in [NivelVelha.medio, NivelVelha.dificil]) {
      for (var s = 0; s < 20; s++) {
        expect(montar('OO.XX....').jogadaComputador(Marca.o, n, Random(s)), 2, reason: '$n ganha');
        expect(montar('XX..O....').jogadaComputador(Marca.o, n, Random(s)), 2, reason: '$n defende');
      }
    }
  });

  test('todo nível joga só em casa livre e não mexe no tabuleiro', () {
    for (final n in NivelVelha.values) {
      final t = montar('XOX.O.X..');
      final antes = [...t.casas];
      for (var s = 0; s < 30; s++) {
        expect(t.livres, contains(t.jogadaComputador(Marca.o, n, Random(s))));
        expect(t.casas, antes);
      }
    }
  });

  test('difícil nunca perde, contra todas as jogadas possíveis', () {
    final rng = Random(7);
    void explorar(TabuleiroVelha t, Marca vez) {
      if (t.acabou) {
        expect(t.vencedor, isNot(Marca.x), reason: '${t.casas}');
        return;
      }
      if (vez == Marca.o) {
        explorar(TabuleiroVelha([...t.casas])..casas[t.jogadaComputador(Marca.o, NivelVelha.dificil, rng)] = Marca.o, Marca.x);
      } else {
        for (final i in t.livres) {
          explorar(TabuleiroVelha([...t.casas])..casas[i] = Marca.x, Marca.o);
        }
      }
    }

    explorar(TabuleiroVelha(), Marca.x);
    explorar(TabuleiroVelha(), Marca.o);
  });
}
