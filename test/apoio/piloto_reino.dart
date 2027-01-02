import 'package:collection/collection.dart'; // ignore: depend_on_referenced_packages
import 'package:jogos_da_julia/games/reino/regras.dart';

class _No {
  final Partida p;
  final double nota;
  _No(this.p, this.nota);
}

/// Procura um jeito de jogar até [chegou]. Devolve a partida no fim, ou null.
/// Sempre segue pelo estado com a menor [falta].
Partida? procurar(Partida de, {required bool Function(Partida) chegou, required double Function(Partida) falta, int limite = 30000, int bloco = 10}) {
  final c = Controles(), vistos = <int>{};
  final fila = HeapPriorityQueue<_No>((a, b) => a.nota.compareTo(b.nota))..add(_No(de, falta(de)));
  for (var n = 0; n < limite && fila.isNotEmpty; n++) {
    final no = fila.removeFirst();
    for (final anda in const [1, 0, -1]) {
      for (final pula in const [false, true]) {
        final p = Partida.de(no.p);
        c
          ..direita = anda > 0
          ..esquerda = anda < 0
          ..pulo = pula;
        for (var i = 0; i < bloco && !p.fim; i++) {
          p.passo(c, 1 / 120);
        }
        // sem levar toque, sem cair e sem precisar de poder
        if (p.avisos.any((a) => a == Aviso.tocou || a == Aviso.bolha)) continue;
        p.avisos.clear();
        if (chegou(p)) return p;
        final ch = p.chefe;
        final chave = Object.hash(p.x ~/ 12, p.y ~/ 12, p.vy ~/ 110, p.vx ~/ 110, p.noChao, pula, (p.tempo * 4).floor() % 24, p.felizes.length, p.bola ~/ 30,
            ch == null ? 0 : Object.hash(ch.vida, ch.gesto, ch.x ~/ 20));
        if (vistos.add(chave)) fila.add(_No(p, falta(p)));
      }
    }
  }
  return null;
}
