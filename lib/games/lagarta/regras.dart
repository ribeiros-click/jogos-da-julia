import '../blocos/regras.dart' show Sorteio;

const largura = 9, altura = 11, fasesLagarta = 30;
const passos = [(0, -1), (1, 0), (0, 1), (-1, 0)]; // cima, direita, baixo, esquerda

enum Passo { andou, comeu, esbarrou, enrolou, parada }

class JogoLagarta {
  final int fase; // 0 é o modo livre
  final Sorteio _s;
  final pedras = <int>{};
  final frutas = <int, int>{}; // casa -> desenho
  List<int> corpo = [5 * largura + 4, 6 * largura + 4, 7 * largura + 4]; // cabeça primeiro
  int direcao = 0, comidas = 0, esbarroes = 0;
  bool parada = true;
  final _viradas = <int>[];

  JogoLagarta(this.fase, [int? semente]) : _s = Sorteio(semente ?? fase * 9973 + 77) {
    final quantas = fase == 0 ? 4 : const [0, 2, 3, 4, 5, 6, 7, 8, 9, 10][(fase - 1) % 10] + (fase - 1) ~/ 10 * 2;
    for (var t = 0; pedras.length < quantas && t < 3000; t++) {
      final c = _s.ate(largura * altura);
      if (pedras.contains(c) || (c % largura - 4).abs() < 2 && c ~/ largura > 2 && c ~/ largura < 9) continue;
      pedras.add(c);
      if (!_aberto) pedras.remove(c);
    }
    for (var i = 0; i < (fase == 0 ? 3 : 2); i++) {
      _novaFruta();
    }
  }

  int get meta => fase == 0 ? 0 : 5 + (fase - 1) ~/ 3;
  bool get venceu => fase > 0 && comidas >= meta;
  bool get acabou => venceu || fase == 0 && esbarroes >= 3;
  int get estrelas => !venceu ? 0 : (esbarroes == 0 ? 3 : (esbarroes <= 2 ? 2 : 1));

  /// Segundos por casa.
  double get ritmo {
    final r = fase == 0 ? .4 - comidas * .006 : .44 - .18 * (fase - 1) / (fasesLagarta - 1);
    return r < .22 ? .22 : r;
  }

  int? vizinha(int c, int d) {
    final x = c % largura + passos[d].$1, y = c ~/ largura + passos[d].$2;
    return x < 0 || y < 0 || x >= largura || y >= altura ? null : y * largura + x;
  }

  Iterable<int> _livresEm(int c) => [for (var d = 0; d < 4; d++) ?vizinha(c, d)].where((v) => !pedras.contains(v));

  /// Todo canto se liga e nenhum é beco: quem entra consegue sair.
  bool get _aberto {
    final livres = [for (var c = 0; c < largura * altura; c++) if (!pedras.contains(c)) c];
    if (livres.any((c) => _livresEm(c).length < 2)) return false;
    final vistos = {livres.first}, fila = [livres.first];
    while (fila.isNotEmpty) {
      for (final v in _livresEm(fila.removeLast())) {
        if (vistos.add(v)) fila.add(v);
      }
    }
    return vistos.length == livres.length;
  }

  void _novaFruta() {
    final livres = [for (var c = 0; c < largura * altura; c++) if (!pedras.contains(c) && !corpo.contains(c) && !frutas.containsKey(c)) c];
    if (livres.isNotEmpty) frutas[livres[_s.ate(livres.length)]] = _s.ate(5);
  }

  bool _entra(int? c) => c != null && !pedras.contains(c) && !corpo.sublist(0, corpo.length - 1).contains(c);

  /// Pede uma virada. Voltar direto para trás não vale.
  bool virar(int d) {
    if (acabou) return false;
    final antes = _viradas.isEmpty ? direcao : _viradas.last;
    if (parada) {
      if (!_entra(vizinha(corpo.first, d)) || vizinha(corpo.first, d) == corpo[1]) return false;
      _viradas.clear();
      direcao = d;
      parada = false;
      return true;
    }
    if (d == antes || d == (antes + 2) % 4 || _viradas.length >= 2) return false;
    _viradas.add(d);
    return true;
  }

  Passo andar() {
    if (parada || acabou) return Passo.parada;
    if (_viradas.isNotEmpty) direcao = _viradas.removeAt(0);
    final onde = vizinha(corpo.first, direcao);
    if (!_entra(onde)) {
      esbarroes++;
      parada = true;
      _viradas.clear();
      if ([0, 1, 2, 3].any((d) => _entra(vizinha(corpo.first, d)))) return Passo.esbarrou;
      corpo = corpo.sublist(0, 3); // sem saída: encolhe e pode seguir
      return Passo.enrolou;
    }
    final comeu = frutas.remove(onde) != null;
    corpo = [onde!, ...comeu ? corpo : corpo.sublist(0, corpo.length - 1)];
    if (!comeu) return Passo.andou;
    comidas++;
    if (!venceu) _novaFruta();
    return Passo.comeu;
  }
}
