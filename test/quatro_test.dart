import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/games/quatro/regras.dart';
import 'package:jogos_da_julia/games/velha/regras.dart' show Marca, NivelVelha;

/// Monta o tabuleiro coluna por coluna, de baixo para cima.
TabuleiroQuatro montar(String s) {
  final t = TabuleiroQuatro();
  for (final (c, col) in s.split(' ').indexed) {
    for (final ch in col.replaceAll('-', '').split('')) {
      t.casas[t.queda(c)!] = ch == 'X' ? Marca.x : Marca.o;
    }
  }
  return t;
}

/// Joga uma partida; [visao] 0 quer dizer usar o nível.
Marca? jogar(Random rng, (NivelVelha, int) x, (NivelVelha, int) o, Marca comeca) {
  final t = TabuleiroQuatro();
  var vez = comeca;
  while (!t.acabou) {
    final (nivel, visao) = vez == Marca.x ? x : o;
    final antes = [...t.casas];
    final c = t.jogadaComputador(vez, nivel, rng, visao: visao);
    expect(t.casas, antes, reason: 'pensar não muda o tabuleiro');
    t.casas[t.queda(c)!] = vez;
    vez = vez.outra;
  }
  return t.vencedor;
}

void main() {
  test('vence deitado, em pé e nas duas diagonais', () {
    expect(montar('X X X X - - -').casasVencedoras, {0, 1, 2, 3});
    expect(montar('- - - - - - OXXXX').vencedor, Marca.x);
    expect(montar('X OX OOX OOOX - - -').vencedor, Marca.x);
    expect(montar('- - - XXXO XXO XO O').vencedor, Marca.o);
    expect(montar('X X X O X X X').vencedor, isNull);
    expect(montar('XXX OOO - - - - -').vencedor, isNull);
    expect(montar('- - - - - X XXX').vencedor, isNull); // não dá a volta na borda
  });

  test('coluna cheia não aceita ficha e tabuleiro cheio empata', () {
    final t = montar('XOXOXO - - - - - -');
    expect(t.queda(0), isNull);
    expect(t.livres, [1, 2, 3, 4, 5, 6]);
    final cheio = montar('XXOOXX OOXXOO XXOOXX OOXXOO XXOOXX OOXXOO XXOOXX');
    expect(cheio.vencedor, isNull);
    expect(cheio.acabou, isTrue);
  });

  test('médio e difícil ganham na hora e defendem', () {
    for (final n in [NivelVelha.medio, NivelVelha.dificil]) {
      for (var s = 0; s < 10; s++) {
        expect(montar('XXX OOO - - - - -').jogadaComputador(Marca.o, n, Random(s)), 1, reason: n.name);
        expect(montar('XXX O O - - - -').jogadaComputador(Marca.o, n, Random(s)), 0, reason: n.name);
      }
    }
  });

  test('difícil ganha quase sempre do médio, mas perde para quem pensa mais', () {
    final rng = Random(7);
    var doMedio = 0, doMelhor = 0;
    for (var i = 0; i < 20; i++) {
      final comeca = i.isEven ? Marca.x : Marca.o;
      if (jogar(rng, (NivelVelha.medio, 4), (NivelVelha.dificil, 4), comeca) == Marca.o) doMedio++;
      if (jogar(rng, (NivelVelha.dificil, 7), (NivelVelha.dificil, 4), comeca) == Marca.x) doMelhor++;
    }
    printOnFailure('$doMedio $doMelhor');
    expect(doMedio, greaterThanOrEqualTo(16));
    expect(doMelhor, greaterThanOrEqualTo(3));
  });

  test('difícil responde sem travar a tela', () {
    var pior = 0;
    for (final s in ['- - - - - - -', '- - X O X - -', 'XO OX XOX OXO X O -']) {
      final r = Stopwatch()..start();
      montar(s).jogadaComputador(Marca.o, NivelVelha.dificil, Random(1));
      pior = max(pior, r.elapsedMilliseconds);
    }
    expect(pior, lessThan(250));
  });
}
