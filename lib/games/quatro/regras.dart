import 'dart:math';

import '../velha/regras.dart' show Marca, NivelVelha;

const colunas = 7, linhas = 6;

/// Todas as sequências de 4 casas que valem vitória.
final _grupos = [
  for (var l = 0; l < linhas; l++)
    for (var c = 0; c < colunas; c++)
      for (final (dc, dl) in const [(1, 0), (0, 1), (1, 1), (-1, 1)])
        if (c + 3 * dc >= 0 && c + 3 * dc < colunas && l + 3 * dl < linhas)
          [for (var k = 0; k < 4; k++) (l + k * dl) * colunas + c + k * dc],
];

/// Tabuleiro 7x6. A casa é `linha * 7 + coluna`, com a linha 0 embaixo.
class TabuleiroQuatro {
  final List<Marca?> casas;
  TabuleiroQuatro([List<Marca?>? casas]) : casas = casas ?? List.filled(colunas * linhas, null);

  /// Casa onde a ficha para ao cair na coluna [c], ou null se está cheia.
  int? queda(int c) {
    for (var i = c; i < casas.length; i += colunas) {
      if (casas[i] == null) return i;
    }
    return null;
  }

  List<int> get livres => [for (var c = 0; c < colunas; c++) if (queda(c) != null) c];

  Marca? get vencedor {
    for (final g in _grupos) {
      final m = casas[g[0]];
      if (m != null && casas[g[1]] == m && casas[g[2]] == m && casas[g[3]] == m) return m;
    }
    return null;
  }

  /// As casas de quem ganhou (podem ser mais de 4), ou vazio.
  Set<int> get casasVencedoras => {
        for (final g in _grupos)
          if (casas[g[0]] != null && g.every((i) => casas[i] == casas[g[0]])) ...g,
      };

  bool get acabou => vencedor != null || livres.isEmpty;

  /// Faz a jogada, calcula [f] e desfaz.
  R _testando<R>(int c, Marca m, R Function() f) {
    final i = queda(c)!;
    casas[i] = m;
    final r = f();
    casas[i] = null;
    return r;
  }

  int? _fecha(Marca m) {
    for (final c in livres) {
      if (_testando(c, m, () => vencedor == m)) return c;
    }
    return null;
  }

  /// Coluna escolhida pelo computador. Fácil joga ao acaso; médio ganha ou
  /// defende quando dá; difícil pensa [visao] jogadas à frente, mas perde
  /// para quem arma algo mais longe.
  int jogadaComputador(Marca eu, NivelVelha nivel, Random rng, {int visao = 4}) {
    int acaso(List<int> op) => op[rng.nextInt(op.length)];
    switch (nivel) {
      case NivelVelha.facil:
        return acaso(livres);
      case NivelVelha.medio:
        return _fecha(eu) ?? _fecha(eu.outra) ?? acaso(livres);
      case NivelVelha.dificil:
        var melhor = -_infinito;
        var opcoes = <int>[];
        for (final c in livres) {
          final v = _testando(c, eu, () => -_valor(eu.outra, visao - 1, -_infinito, _infinito));
          if (v > melhor) {
            melhor = v;
            opcoes = [c];
          } else if (v == melhor) {
            opcoes.add(c);
          }
        }
        return acaso(opcoes);
    }
  }

  static const _infinito = 1 << 30, _vitoria = 100000;
  static const _doMeio = [3, 2, 4, 1, 5, 0, 6];

  /// Quanto a posição vale para [vez] (negamax com poda); ganhar antes vale mais.
  int _valor(Marca vez, int visao, int a, int b) {
    if (vencedor != null) return -(_vitoria + visao);
    if (livres.isEmpty) return 0;
    if (visao == 0) return _nota(vez);
    var melhor = -_infinito;
    for (final c in _doMeio) {
      if (queda(c) == null) continue;
      melhor = max(melhor, _testando(c, vez, () => -_valor(vez.outra, visao - 1, -b, -a)));
      a = max(a, melhor);
      if (a >= b) break;
    }
    return melhor;
  }

  /// Soma as sequências ainda possíveis de cada lado.
  int _nota(Marca eu) {
    const peso = [0, 1, 6, 30];
    var n = 0;
    for (final g in _grupos) {
      var meus = 0, dele = 0;
      for (final i in g) {
        final m = casas[i];
        if (m == eu) {
          meus++;
        } else if (m != null) {
          dele++;
        }
      }
      if (dele == 0) n += peso[meus];
      if (meus == 0) n -= peso[dele];
    }
    return n;
  }
}
