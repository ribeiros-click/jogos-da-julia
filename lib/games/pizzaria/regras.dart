import 'dart:math';

enum NivelPizza { aprendiz, cozinheira, chef }

enum Ingrediente { queijo, tomate, azeitona, cogumelo }

const clientesPorPartida = 6;

class Fracao {
  final int n, d;
  const Fracao(this.n, this.d);

  /// Quantas fatias são, numa pizza de [total] fatias.
  int fatias(int total) => n * total ~/ d;

  Fracao get reduzida {
    final m = n.gcd(d);
    return Fracao(n ~/ m, d ~/ m);
  }

  /// Dá para escrever de um jeito mais simples: 2/4 é o mesmo que 1/2.
  bool get temIgual => n.gcd(d) > 1;

  String get chave => 'fr_${n}_$d';
}

class Pedido {
  final int fatias; // em quantas partes a pizza é cortada
  final List<(Ingrediente, Fracao)> itens;
  final int preco, pago; // 0 quando não há troco
  const Pedido(this.fatias, this.itens, {this.preco = 0, this.pago = 0});

  int get troco => pago - preco;
  bool get temTroco => pago > 0;
  bool tem(String fracao) => itens.any((i) => i.$2.chave == fracao);

  bool confere(List<Ingrediente?> pizza) =>
      !pizza.contains(null) &&
      Ingrediente.values.every((g) => pizza.where((x) => x == g).length == fatiasDe(g));

  int fatiasDe(Ingrediente g) => itens.where((i) => i.$1 == g).fold(0, (t, i) => t + i.$2.fatias(fatias));

  /// Uma pizza certa, na ordem do pedido (para mostrar quando ela erra).
  List<Ingrediente> get modelo => [for (final (g, f) in itens) ...List.filled(f.fatias(fatias), g)];
}

const _divisoes = {
  NivelPizza.aprendiz: [[2, 2], [2, 1, 1], [3, 1]],
  NivelPizza.cozinheira: [[4, 3, 1], [5, 2, 1], [6, 1, 1], [5, 3], [7, 1], [3, 3, 2], [4, 2, 2]],
  NivelPizza.chef: [[4, 2, 2], [6, 2], [4, 3, 1], [4, 4], [3, 3, 2], [6, 1, 1], [5, 2, 1]],
};

/// Moedas para montar o troco.
List<int> moedasDe(NivelPizza n) => n == NivelPizza.chef ? const [1, 2, 5, 10, 20] : const [1, 2, 5];

int _entre(Random r, int a, int b) => a + r.nextInt(b - a + 1);

/// Um pedido do nível. Com [com], procura um que tenha essa fração ('fr_3_8');
/// se o nível não usa essa fração, vem um pedido qualquer.
Pedido novoPedido(NivelPizza nivel, Random r, {String? com}) {
  var p = _sortear(nivel, r);
  for (var k = 0; com != null && !p.tem(com) && k < 200; k++) {
    p = _sortear(nivel, r);
  }
  return p;
}

Pedido _sortear(NivelPizza nivel, Random r) {
  final total = nivel == NivelPizza.aprendiz ? 4 : 8;
  final divisoes = _divisoes[nivel]!;
  final partes = [...divisoes[r.nextInt(divisoes.length)]]..shuffle(r);
  final ingredientes = [...Ingrediente.values]..shuffle(r);
  var fracoes = [for (final p in partes) Fracao(p, total).reduzida];
  if (nivel == NivelPizza.chef) {
    // Pelo menos uma vem escrita de outro jeito: dois quartos em vez de metade.
    final trocaveis = [for (var i = 0; i < partes.length; i++) if (partes[i].isEven) i];
    final certa = trocaveis[r.nextInt(trocaveis.length)];
    fracoes = [
      for (final (i, p) in partes.indexed)
        if (p.isOdd || (i != certa && r.nextBool()))
          fracoes[i]
        else if (p == 4 && r.nextBool())
          const Fracao(2, 4)
        else
          Fracao(p, 8),
    ];
  }
  final itens = [for (final (i, f) in fracoes.indexed) (ingredientes[i], f)];
  final (preco, pago) = switch (nivel) {
    NivelPizza.aprendiz => (0, 0),
    NivelPizza.cozinheira => r.nextInt(3) == 0 ? (_entre(r, 2, 4), 5) : (_entre(r, 3, 9), 10),
    NivelPizza.chef => r.nextBool() ? (_entre(r, 6, 19), 20) : (_entre(r, 11, 48), 50),
  };
  return Pedido(total, itens, preco: preco, pago: pago);
}

int estrelasDaPartida(int dePrimeira) => dePrimeira >= clientesPorPartida ? 3 : (dePrimeira >= 4 ? 2 : 1);
