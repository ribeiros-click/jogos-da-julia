import 'dart:math';

/// Quem ocupa cada casa do jogo da velha.
enum Marca {
  x,
  o;

  Marca get outra => this == x ? o : x;
}

enum NivelVelha { facil, medio, dificil }

const _linhas = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8], // deitadas
  [0, 3, 6], [1, 4, 7], [2, 5, 8], // em pé
  [0, 4, 8], [2, 4, 6], // diagonais
];

/// No difícil, com que frequência o computador se distrai. Sem isso ele nunca
/// perderia; assim, quem joga muito bem vence perto de metade das vezes em que começa.
const distracaoDificil = .4;

/// Tabuleiro 3x3, com as casas numeradas de 0 a 8.
class TabuleiroVelha {
  final List<Marca?> casas;
  TabuleiroVelha([List<Marca?>? casas]) : casas = casas ?? List.filled(9, null);

  List<int> get livres => [for (var i = 0; i < 9; i++) if (casas[i] == null) i];

  /// As 3 casas de quem ganhou, ou null.
  List<int>? get linhaVencedora {
    for (final l in _linhas) {
      final m = casas[l[0]];
      if (m != null && casas[l[1]] == m && casas[l[2]] == m) return l;
    }
    return null;
  }

  Marca? get vencedor {
    final l = linhaVencedora;
    return l == null ? null : casas[l[0]];
  }

  bool get acabou => linhaVencedora != null || livres.isEmpty;

  /// Casa que fecha uma linha para [m], ou null.
  int? _fecha(Marca m) {
    for (final i in livres) {
      casas[i] = m;
      final ganhou = vencedor == m;
      casas[i] = null;
      if (ganhou) return i;
    }
    return null;
  }

  /// Jogada do computador. Fácil joga ao acaso; médio ganha ou defende
  /// quando dá; difícil joga perfeito, mas às vezes se distrai e joga como o médio.
  int jogadaComputador(Marca eu, NivelVelha nivel, Random rng) {
    final l = livres;
    int acaso(List<int> op) => op[rng.nextInt(op.length)];
    switch (nivel) {
      case NivelVelha.facil:
        return acaso(l);
      case NivelVelha.medio:
        return _fecha(eu) ?? _fecha(eu.outra) ?? acaso(l);
      case NivelVelha.dificil:
        if (rng.nextDouble() < distracaoDificil) return jogadaComputador(eu, NivelVelha.medio, rng);
        if (l.length == 9) return acaso(const [0, 2, 4, 6, 8]);
        var melhor = -100;
        var opcoes = <int>[];
        for (final i in l) {
          casas[i] = eu;
          final v = -_valor(eu.outra);
          casas[i] = null;
          if (v > melhor) {
            melhor = v;
            opcoes = [i];
          } else if (v == melhor) {
            opcoes.add(i);
          }
        }
        return acaso(opcoes);
    }
  }

  /// Quanto a posição vale para [vez] (minimax); ganhar antes vale mais.
  int _valor(Marca vez) {
    if (vencedor != null) return -(livres.length + 1);
    final l = livres;
    if (l.isEmpty) return 0;
    var melhor = -100;
    for (final i in l) {
      casas[i] = vez;
      melhor = max(melhor, -_valor(vez.outra));
      casas[i] = null;
    }
    return melhor;
  }
}
