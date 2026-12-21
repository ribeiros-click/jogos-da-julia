import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/games/jardim/fases.dart';
import 'package:jogos_da_julia/games/jardim/tabuleiro.dart';

/// Tabuleiro 8x8 com fundo sem trincas (tipos 0..4); o tipo 5 fica para o teste.
Tabuleiro montar(List<String> desenho, {List<String>? mapa, int seed = 1}) {
  final f = Fase(0, mapa ?? List.filled(8, '........'), tipos: 6, jogadas: 10);
  final t = Tabuleiro(f, rng: Random(seed));
  var id = 1000;
  for (var r = 0; r < 8; r++) {
    for (var c = 0; c < 8; c++) {
      final i = t.idx(r, c);
      if (!t.jogavel[i]) {
        t.pecas[i] = null;
        continue;
      }
      final ch = desenho[r][c];
      t.pecas[i] = Peca(id++, ch == 'X' ? 5 : (2 * r + c) % 5);
    }
  }
  return t;
}

void conferirInvariantes(Tabuleiro t) {
  for (var i = 0; i < t.pecas.length; i++) {
    if (t.jogavel[i]) {
      expect(t.pecas[i], isNotNull, reason: 'casa $i vazia');
    } else {
      expect(t.pecas[i], isNull, reason: 'buraco $i com peça');
    }
  }
  final ids = t.pecas.whereType<Peca>().map((p) => p.id).toList();
  expect(ids.toSet().length, ids.length, reason: 'peça repetida');
}

void main() {
  test('tabuleiro inicial não tem trincas e tem jogada', () {
    for (final f in fases) {
      final t = Tabuleiro(f, rng: Random(f.numero));
      conferirInvariantes(t);
      expect(t.dica(), isNotNull, reason: 'fase ${f.numero}');
      // nenhuma trinca pronta
      for (var r = 0; r < t.linhas; r++) {
        for (var c = 0; c + 2 < t.colunas; c++) {
          final a = t.pecas[t.idx(r, c)], b = t.pecas[t.idx(r, c + 1)], d = t.pecas[t.idx(r, c + 2)];
          if (a != null && b != null && d != null) expect(a.tipo == b.tipo && b.tipo == d.tipo, isFalse);
        }
      }
    }
  });

  test('troca sem trinca é recusada e não mexe no tabuleiro', () {
    final t = montar(List.filled(8, '........'));
    final antes = t.pecas.map((p) => p!.id).toList();
    expect(t.jogar(0, 1), isNull);
    expect(t.pecas.map((p) => p!.id).toList(), antes);
  });

  test('trinca de 3 remove 3 peças e completa o tabuleiro', () {
    // X X . X  -> troca (0,2)<->(0,3) faz XXX
    final t = montar(['XX.X....', '........', '........', '........', '........', '........', '........', '........']);
    final j = t.jogar(t.idx(0, 2), t.idx(0, 3))!;
    final p = j.passos.first;
    expect(p.removidas.length, 3);
    expect(p.removidas.values.every((x) => x.tipo == 5), isTrue);
    expect(p.criadas, isEmpty);
    conferirInvariantes(t);
  });

  test('trinca de 4 vira foguete', () {
    // X . X X  + um X embaixo da casa vazia -> XXXX
    final t = montar(['X.XX....', '.X......', '........', '........', '........', '........', '........', '........']);
    final j = t.jogar(t.idx(1, 1), t.idx(0, 1))!;
    final p = j.passos.first;
    expect(p.criadas.length, 1);
    expect(p.criadas.values.first.esp, Especial.linhaH);
    expect(p.removidas.length, 3); // a quarta virou o foguete
    conferirInvariantes(t);
  });

  test('cinco em linha vira arco-íris', () {
    final t = montar(['XX.XX...', '........', '........', '........', '........', '........', '........', '........']);
    t.pecas[t.idx(1, 2)] = Peca(9999, 5);
    t.pecas[t.idx(0, 5)] = Peca(9998, 1); // garante que não vira 6
    // agora com 5: XX?XX + X em (0,2)
    t.pecas[t.idx(0, 4)] = Peca(9997, 5);
    t.pecas[t.idx(0, 3)] = Peca(9996, 5);
    final j = t.jogar(t.idx(1, 2), t.idx(0, 2))!;
    expect(j.passos.first.criadas.values.first.esp, Especial.arcoIris);
    conferirInvariantes(t);
  });

  test('L vira bomba', () {
    // X X . / . . X / . . X  -> trocar (0,2) com (1,2)? usamos coluna 2: (1,2),(2,2) X e linha 0: (0,0),(0,1)
    final t = montar(['XX......', '..X.....', '..X.....', '........', '........', '........', '........', '........']);
    t.pecas[t.idx(0, 3)] = Peca(9999, 5);
    final j = t.jogar(t.idx(0, 3), t.idx(0, 2))!;
    expect(j.passos.first.criadas.values.first.esp, Especial.bomba);
    conferirInvariantes(t);
  });

  test('foguete disparado limpa a linha inteira', () {
    final t = montar(['XX.X....', '........', '........', '........', '........', '........', '........', '........']);
    t.pecas[t.idx(0, 0)]!.esp = Especial.linhaV; // foguete vertical na coluna 0
    final j = t.jogar(t.idx(0, 2), t.idx(0, 3))!;
    final p = j.passos.first;
    // coluna 0 inteira (8) + as outras 2 da trinca
    expect(p.removidas.length, 10);
    expect(p.disparos.any((d) => d.esp == Especial.linhaV), isTrue);
    conferirInvariantes(t);
  });

  test('gelo perde uma camada quando a peça de cima some', () {
    final mapa = ['22......', '........', '........', '........', '........', '........', '........', '........'];
    final t = montar(['XX.X....', '........', '........', '........', '........', '........', '........', '........'], mapa: mapa);
    final antes = t.geloRestante;
    final j = t.jogar(t.idx(0, 2), t.idx(0, 3))!;
    expect(j.passos.first.gelo.length, 2);
    expect(t.geloRestante, lessThan(antes));
  });

  test('buracos nunca recebem peça e jogadas aleatórias mantêm o tabuleiro sadio', () {
    for (final f in fases) {
      final t = Tabuleiro(f, rng: Random(f.numero * 7));
      for (var n = 0; n < 60; n++) {
        final d = t.dica();
        expect(d, isNotNull, reason: 'fase ${f.numero} sem jogada');
        final j = t.jogar(d!.$1, d.$2);
        expect(j, isNotNull, reason: 'dica inválida na fase ${f.numero}');
        conferirInvariantes(t);
      }
    }
  });
}
