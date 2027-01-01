// Calibra as metas do Mini Golfe: dart run tool/medir_golfe.dart
// "robô" é o mínimo com mira grossa; "pessoa" escolhe a tacada que deixa mais
// perto do copo e erra um pouco a direção e a força.
// ignore_for_file: avoid_print
import 'dart:isolate';
import 'dart:math';

import 'package:jogos_da_julia/games/golfe/buracos.dart';
import 'package:jogos_da_julia/games/golfe/regras.dart';

/// Distância andando pelos quadradinhos até o copo, sem passar pela água.
Map<int, int> caminho(Campo c) {
  final d = <int, int>{}, fila = [(c.copo.x.floor(), c.copo.y.floor())];
  d[fila.first.$2 * 20 + fila.first.$1] = 0;
  for (var i = 0; i < fila.length; i++) {
    final (x, y) = fila[i];
    for (final (a, b) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final k = (y + b) * 20 + x + a;
      if ('#w'.contains(c.em(x + a, y + b)) || d.containsKey(k)) continue;
      d[k] = d[y * 20 + x]! + 1;
      fila.add((x + a, y + b));
    }
  }
  return d;
}

double pessoa(Campo c, int partidas) {
  final r = Random(c.numero), d = caminho(c);
  double falta(Bolinha b) {
    if (b.dentro) return -3;
    final n = d[b.pos.y.floor() * 20 + b.pos.x.floor()] ?? 30;
    return n + (n < 3 ? (b.pos - c.copo).tam * .5 : 0) + (b.pos - c.copo).tam * .05;
  }

  var soma = 0;
  for (var k = 0; k < partidas; k++) {
    var p = c.saida, t = r.nextDouble() * 6, n = 0;
    while (n < 12) {
      n++;
      final reto = atan2(c.copo.y - p.y, c.copo.x - p.x);
      var melhor = 1e9, ang = 0.0, forca = 0.0;
      for (var a = 0; a < 25; a++) {
        for (final f in const [1.0, .8, .62, .45, .3]) {
          final x = a == 24 ? reto : a * pi / 12;
          var q = 0.0;
          for (final e in const [-.07, .07]) {
            q += falta(Bolinha(c, onde: p, tempo: t)..bater(x + e, f)..ateParar(15));
          }
          if (q < melhor) (melhor, ang, forca) = (q, x, f);
        }
      }
      final b = Bolinha(c, onde: p, tempo: t)
        ..bater(ang + (r.nextDouble() + r.nextDouble() - 1) * .16, forca * (1 + (r.nextDouble() - .5) * .25))
        ..ateParar(20);
      if (b.dentro) break;
      p = b.pos;
      t = b.tempo + r.nextDouble() * 3;
    }
    soma += n;
  }
  return soma / partidas;
}

Future<void> main() async {
  final r = await Future.wait([
    for (var k = 0; k < 6; k++)
      Isolate.run(() => [
            for (var n = k + 1; n <= buracos.length; n += 6) (n, jogarSozinho(Campo.numero(n), limite: 4), pessoa(Campo.numero(n), 24)),
          ]),
  ]);
  final l = [for (final x in r) ...x]..sort((a, b) => a.$1.compareTo(b.$1));
  for (final (n, t, m) in l) {
    print('$n robô $t pessoa ${m.toStringAsFixed(1)} meta ${buracos[n - 1].$1}');
  }
}
