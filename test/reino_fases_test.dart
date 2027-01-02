import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/games/reino/fases.dart';
import 'package:jogos_da_julia/games/reino/regras.dart';

import 'apoio/piloto_reino.dart';

/// Um jogador automático prova que cada fase pode ser vencida sem levar nenhum toque
/// e sem poder, e que dá para pegar as três lanternas e todos os gatinhos.
void main() {
  final so = int.tryParse(Platform.environment['FASE'] ?? '');
  for (var m = 0; m < 6; m++) {
    test('mundo ${m + 1}: tudo tem saída', () {
      final faltou = <String>[];
      for (var n = m * 9 + 1; n <= m * 9 + 9; n++) {
        if (so != null && so != n) continue;
        final f = faseDoReino(n), voa = f.jeito == Jeito.voo, sozinha = f.jeito.sozinha;
        double segue(Partida p) => (f.torre ? p.y - p.x / 50 : -p.x) + p.tempo * 20;
        final fimDela = f.pontoMastro;
        bool chegou(Partida p) => f.arena != null
            ? p.trancada
            : p.fim || p.faltam > 0 && p.noChao && p.x >= f.mastro;
        final p = procurar(Partida(f, calmo: false), chegou: chegou, falta: (p) => f.torre ? segue(p) + (p.y < fimDela.dy + 200 ? (p.x - fimDela.dx).abs() / 3 : 0) : segue(p), limite: 90000);
        if (p == null) {
          faltou.add('fase $n (${f.jeito.name}): não chega ao fim');
          continue;
        }
        if (f.arena != null) {
          final q = procurar(p, chegou: (p) => p.chefe!.vida == 0, falta: (p) => p.chefe!.vida * 100 + (p.chefe!.tonto ? (p.x - p.chefe!.x).abs() / 20 : 10) - p.tempo * 3, limite: 90000);
          if (q == null) faltou.add('chefe $n');
        }
        // chega perto de cada coisa e então tenta pegar
        void pegar(String nome, Offset a, bool Function(Partida) tem, [Offset Function(Partida)? onde]) {
          // se não der de perto, começa mais de longe
          for (final volta in [if (sozinha) 620.0 else 420.0, 900.0, 1400.0]) {
          final perto = (f.torre ? a.dy + volta * .55 > 300 : a.dx < volta + 180)
              ? Partida(f, calmo: false)
              : procurar(Partida(f, calmo: false), chegou: (p) => f.torre ? p.noChao && p.y < a.dy + volta * .55 : (p.noChao || voa) && p.x > a.dx - volta, falta: segue, limite: 90000);
          final q = perto == null
              ? null
              : procurar(perto, chegou: (p) => tem(p) && (p.noChao || voa), falta: (p) {
                  if (tem(p)) return -1000;
                  final o = onde?.call(p) ?? a;
                  return sqrt(pow(p.x - o.dx, 2) + pow(p.y - 29 - o.dy, 2)) + (p.tempo - perto.tempo) * 12;
                }, limite: 40000);
          if (q != null) return;
          }
          faltou.add('fase $n (${f.jeito.name}): $nome em $a');
        }

        const meio = Offset(0, 18);
        for (final (i, a) in f.lanternas.indexed) {
          pegar('lanterna $i', a, (p) => p.lanternas.contains(i));
        }
        pegar('gatinho', f.gatinho - meio, (p) => p.comGatinho);
        for (final (i, a) in f.alvos.indexed) {
          pegar('gatinho perdido $i', a - meio, (p) => p.resgatados.contains(i));
        }
        if (f.jeito == Jeito.festa) {
          for (final (i, b) in f.bichos.indexed) {
            if (b.tipo.pisa) pegar('bicho $i', b.em(0) - const Offset(0, 40), (p) => p.felizes.containsKey(i), (p) => b.em(p.tempo) - const Offset(0, 60));
          }
        }
      }
      expect(faltou, isEmpty, reason: faltou.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 6)));
  }
}
