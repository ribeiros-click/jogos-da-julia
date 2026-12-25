import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/games/piano/musicas.dart';
import 'package:jogos_da_julia/i18n.dart';

void main() {
  test('as músicas cabem nas 8 teclas e cada nota tem som e nome', () {
    for (final m in musicas.entries) {
      expect(m.value.every((n) => n >= 0 && n < totalTeclas), isTrue, reason: m.key);
      expect(chavesTraduzidas, contains('musica_${m.key}'));
    }
    for (var n = 0; n < totalTeclas; n++) {
      expect(File('assets/sounds/nota_$n.wav').existsSync(), isTrue);
    }
    for (final l in traducoesDe('notas')) {
      expect(l.split(' ').length, totalTeclas);
    }
  });

  test('melodias inventadas andam perto e não repetem a nota 3 vezes', () {
    for (var s = 0; s < 200; s++) {
      final r = Random(s), m = <int>[];
      while (m.length < metaNotas) {
        m.add(proximaNota(m, r));
      }
      for (var i = 1; i < m.length; i++) {
        expect((m[i] - m[i - 1]).abs(), lessThanOrEqualTo(2));
        if (i > 1) expect(m[i] == m[i - 1] && m[i] == m[i - 2], isFalse);
      }
      expect(m.every((n) => n >= 0 && n < totalTeclas), isTrue);
    }
  });

  test('estrelas seguem o escopo', () {
    expect([0, 4, 5, 7, 8, 11, 12].map(estrelasMelodia), [0, 0, 1, 1, 2, 2, 3]);
    expect([0, 2, 3, 8, 9].map(estrelasMusica), [3, 3, 2, 2, 1]);
  });
}
