import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/games/reino/fases.dart';
import 'package:jogos_da_julia/games/reino/regras.dart';

import 'apoio/piloto_reino.dart';

/// Um jogador automático prova que cada fase pode ser vencida sem levar nenhum toque
/// e sem poder, e que dá para pegar as três lanternas e o gatinho.
void main() {
  for (var m = 0; m < 6; m++) {
    test('mundo ${m + 1}: tudo tem saída', () {
      for (var n = m * 9 + 1; n <= m * 9 + 9; n++) {
        final f = faseDoReino(n);
        final p = procurar(Partida(f, calmo: false), chegou: (p) => f.arena == null ? p.fim : p.trancada, falta: (p) => -p.x + p.tempo * 20, limite: 90000);
        expect(p, isNotNull, reason: 'fase $n');
        if (f.arena != null) {
          final q = procurar(p!, chegou: (p) => p.chefe!.vida == 0, falta: (p) => p.chefe!.vida * 100 + (p.chefe!.tonto ? (p.x - p.chefe!.x).abs() / 20 : 10) - p.tempo * 3, limite: 90000);
          expect(q, isNotNull, reason: 'chefe $n');
        }
        for (final (i, a) in [...f.lanternas, f.gatinho - const Offset(0, 18)].indexed) {
          bool tem(Partida p) => i == 3 ? p.comGatinho : p.lanternas.contains(i);
          final perto = a.dx < 600 ? Partida(f, calmo: false) : procurar(Partida(f, calmo: false), chegou: (p) => p.noChao && p.x > a.dx - 420, falta: (p) => -p.x + p.tempo * 20, limite: 90000);
          expect(perto, isNotNull, reason: 'fase $n, perto de $i');
          final q = procurar(perto!, chegou: (p) => tem(p) && p.noChao, falta: (p) => tem(p) ? -1000 : sqrt(pow(p.x - a.dx, 2) + pow(p.y - 29 - a.dy, 2)) + (p.tempo - perto.tempo) * 12, limite: 40000);
          expect(q, isNotNull, reason: 'fase $n: ${i == 3 ? 'gatinho' : 'lanterna $i'}');
        }
      }
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}
