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

  test('difícil dá trabalho, mas quem joga muito bem consegue vencer', () {
    final rng = Random(7), perfeito = Random(8);
    // Melhor jogada possível para o X, sem distração.
    int valor(TabuleiroVelha t, Marca vez) {
      if (t.vencedor != null) return -(t.livres.length + 1);
      if (t.livres.isEmpty) return 0;
      return t.livres.map((i) => -valor(TabuleiroVelha([...t.casas])..casas[i] = vez, vez.outra)).reduce(max);
    }

    var ganhou = 0, perdeu = 0;
    const partidas = 300;
    for (var n = 0; n < partidas; n++) {
      final t = TabuleiroVelha();
      t.casas[const [0, 2, 6, 8][perfeito.nextInt(4)]] = Marca.x; // canto
      var vez = Marca.o;
      while (!t.acabou) {
        if (vez == Marca.o) {
          t.casas[t.jogadaComputador(Marca.o, NivelVelha.dificil, rng)] = Marca.o;
        } else {
          final notas = {for (final i in t.livres) i: -valor(TabuleiroVelha([...t.casas])..casas[i] = Marca.x, Marca.o)};
          final melhor = notas.values.reduce(max);
          final op = [for (final e in notas.entries) if (e.value == melhor) e.key];
          t.casas[op[perfeito.nextInt(op.length)]] = Marca.x;
        }
        vez = vez.outra;
      }
      if (t.vencedor == Marca.x) ganhou++;
      if (t.vencedor == Marca.o) perdeu++;
    }
    expect(perdeu, 0);
    expect(ganhou / partidas, inInclusiveRange(.15, .6));
  });
}
