import 'dart:math';

import 'fases.dart';

const fasesPorMundoLab = 8;
final fasesLabirinto = [for (var i = 0; i < mapasLabirinto.length; i++) FaseLabirinto(i + 1, mapasLabirinto[i])];

const abridores = 'kjop', fechados = 'KJOP';

/// O desenho de uma fase, que não muda durante o jogo.
class FaseLabirinto {
  final int numero, colunas, linhas;
  final String casas;
  FaseLabirinto(this.numero, List<String> mapa)
      : colunas = mapa.first.length,
        linhas = mapa.length,
        casas = mapa.join();

  int get mundo => (numero - 1) ~/ fasesPorMundoLab;
  late final int inicio = casas.indexOf('C'), mamae = casas.indexOf('M');
  late final List<int> peixes = [for (var i = 0; i < casas.length; i++) if (casas[i] == 'F') i];
  late final int todosPeixes = ((1 << peixes.length) - 1) << 4;

  /// Bits 0 a 3: chaves e botões; do 4 em diante: peixes.
  int _ganho(int casa) {
    final a = abridores.indexOf(casas[casa]);
    if (a >= 0) return 1 << a;
    final p = peixes.indexOf(casa);
    return p >= 0 ? 16 << p : 0;
  }

  bool livre(int casa, int itens) {
    if (casas[casa] == '#') return false;
    final f = fechados.indexOf(casas[casa]);
    return f < 0 || itens & (1 << f) != 0;
  }

  /// Vizinhas de [casa]. A borda é sempre parede, então não passa do mapa.
  List<int> _vizinhas(int casa) => [casa - colunas, casa + 1, casa + colunas, casa - 1];

  /// Menor caminho pegando os peixes que faltam e chegando à mamãe.
  List<int> solucao(int casa, int itens) => _buscar(
        casa,
        itens,
        fim: (c, i) => c == mamae && i & todosPeixes == todosPeixes,
        passa: (c) => c != mamae,
      );

  /// Caminho até [destino] com o que já está aberto, se for curto.
  List<int> atalho(int casa, int itens, int destino, int maximo) =>
      _buscar(casa, itens, fim: (c, _) => c == destino, passa: (c) => c != mamae, maximo: maximo);

  List<int> _buscar(int casa, int itens,
      {required bool Function(int, int) fim, required bool Function(int) passa, int maximo = 9999}) {
    final n = casas.length, comeco = itens * n + casa;
    final veio = {comeco: -1};
    var nivel = [comeco];
    for (var d = 0; d <= maximo && nivel.isNotEmpty; d++) {
      final proximo = <int>[];
      for (final e in nivel) {
        final c = e % n, i = e ~/ n;
        if (fim(c, i)) {
          final r = <int>[];
          for (var x = e; x != comeco; x = veio[x]!) {
            r.add(x % n);
          }
          return r.reversed.toList();
        }
        if (!passa(c)) continue;
        for (final v in _vizinhas(c)) {
          if (!livre(v, i)) continue;
          final novo = (i | _ganho(v)) * n + v;
          if (veio.containsKey(novo)) continue;
          veio[novo] = e;
          proximo.add(novo);
        }
      }
      nivel = proximo;
    }
    return [];
  }

  late final int otimo = solucao(inicio, 0).length;

  /// Até quantos passos valem a terceira estrela.
  late final int limite = otimo + max(4, otimo ~/ 5);
}

/// Uma partida.
class Labirinto {
  final FaseLabirinto fase;
  late int casa = fase.inicio;
  int itens = 0, passos = 0;
  Labirinto(this.fase);

  bool get chegou => casa == fase.mamae;
  bool pegou(int c) => itens & fase._ganho(c) != 0;
  bool aberta(int c) => fase.livre(c, itens);
  int get peixes => fase.peixes.where(pegou).length;

  /// Anda para a casa vizinha [c]; devolve true se pegou algo novo.
  bool andar(int c) {
    casa = c;
    passos++;
    final antes = itens;
    itens |= fase._ganho(c);
    return itens != antes;
  }

  /// Contorna no máximo uma quina; em linha reta vai até onde o dedo estiver.
  List<int> caminhoAte(int destino) {
    final n = fase.colunas;
    final distancia = (casa % n - destino % n).abs() + (casa ~/ n - destino ~/ n).abs();
    return fase.atalho(casa, itens, destino, max(4, distancia));
  }

  List<int> dica() => fase.solucao(casa, itens);

  int get estrelas => !chegou
      ? 0
      : peixes < fase.peixes.length
          ? 1
          : passos <= fase.limite
              ? 3
              : 2;
}
