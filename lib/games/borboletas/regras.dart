import 'fases.dart';

/// Direções: 0 cima, 1 direita, 2 baixo, 3 esquerda.
const _dx = [0, 1, 0, -1], _dy = [-1, 0, 1, 0];
const _acordadas = '^>v<', _dormindo = 'nesw', _flores = '1234';

class Borboleta {
  final int id, casa, direcao;
  final bool dorme;
  const Borboleta(this.id, this.casa, this.direcao, this.dorme);
}

/// O vento de uma fileira: empurra todas uma casa para o lado, uma vez só.
class Vento {
  final int linha;
  final bool direita;
  const Vento(this.linha, this.direita);
}

/// Um jardim em texto. As borboletas são `^>v<` (acordadas) e `nesw` (dormindo),
/// `1234` são flores que viram para cima, direita, baixo e esquerda, e `#` é pedra.
/// Depois da barra vêm os ventos, como `2>`.
class FaseBorboletas {
  final int numero, lado;
  final String casas;
  final List<Vento> ventos;
  FaseBorboletas(this.numero, String desenho)
      : lado = desenho.split('|').first.split(' ').first.length,
        casas = desenho.split('|').first.replaceAll(' ', ''),
        ventos = [
          if (desenho.contains('|'))
            for (final v in desenho.split('|').last.split(' ')) Vento(int.parse(v[0]), v[1] == '>'),
        ];
  int flor(int casa) => _flores.indexOf(casas[casa]);
  bool pedra(int casa) => casas[casa] == '#';
}

const fasesPorJardim = 15;
final fasesBorboletas = [for (final (i, d) in desenhosBorboletas.indexed) FaseBorboletas(i + 1, d)];

/// O caminho de uma borboleta: as casas por onde passa, para onde sai e quem está na frente.
class Voo {
  final List<int> casas;
  final int saida; // direção no fim
  final int? bateu;
  final bool livre;
  const Voo(this.casas, this.saida, this.bateu, this.livre);
}

class Jardim {
  final FaseBorboletas fase;
  Map<int, Borboleta> em; // por casa
  Set<int> ventosUsados;
  int esbarroes = 0;
  final _historia = <(Map<int, Borboleta>, Set<int>)>[];

  Jardim(this.fase)
      : em = {
          for (var c = 0; c < fase.casas.length; c++)
            if (_acordadas.contains(fase.casas[c]))
              c: Borboleta(c, c, _acordadas.indexOf(fase.casas[c]), false)
            else if (_dormindo.contains(fase.casas[c]))
              c: Borboleta(c, c, _dormindo.indexOf(fase.casas[c]), true),
        },
        ventosUsados = {};
  Jardim._(this.fase, this.em, this.ventosUsados);

  bool get acabou => em.isEmpty;
  int get estrelas => esbarroes == 0 ? 3 : (esbarroes <= 2 ? 2 : 1);

  int? _vizinha(int casa, int d) {
    final x = casa % fase.lado + _dx[d], y = casa ~/ fase.lado + _dy[d];
    return x < 0 || y < 0 || x >= fase.lado || y >= fase.lado ? null : y * fase.lado + x;
  }

  Voo voo(Borboleta b) {
    var d = b.direcao;
    int? c = b.casa;
    final casas = <int>[];
    while (casas.length <= fase.casas.length * 2) {
      c = _vizinha(c!, d);
      if (c == null) return Voo(casas, d, null, true);
      if (fase.pedra(c) || c != b.casa && em.containsKey(c)) return Voo(casas, d, c, false);
      casas.add(c);
      final f = fase.flor(c);
      if (f >= 0) d = f;
    }
    return Voo(casas, d, null, false); // daria voltas para sempre
  }

  bool podeSair(Borboleta b) => !b.dorme && voo(b).livre;

  void _guardar() => _historia.add(({...em}, {...ventosUsados}));

  /// Solta a borboleta. Se não dá, conta um esbarrão (a que dorme só continua dormindo).
  bool soltar(Borboleta b) {
    if (!podeSair(b)) {
      if (!b.dorme) esbarroes++;
      return false;
    }
    _guardar();
    _tirar(b);
    return true;
  }

  void _tirar(Borboleta b) {
    em.remove(b.casa);
    for (var d = 0; d < 4; d++) {
      final v = em[_vizinha(b.casa, d)];
      if (v != null && v.dorme) em[v.casa] = Borboleta(v.id, v.casa, v.direcao, false);
    }
  }

  bool podeSoprar(int i) {
    final v = fase.ventos[i];
    if (ventosUsados.contains(i)) return false;
    final fila = [for (var x = 0; x < fase.lado; x++) em[v.linha * fase.lado + x]];
    return fila.any((b) => b != null) &&
        (v.direita ? fila.last : fila.first) == null &&
        !fila.any((b) => b != null && fase.pedra(b.casa + (v.direita ? 1 : -1)));
  }

  bool soprar(int i) {
    if (!podeSoprar(i)) return false;
    _guardar();
    _empurrar(i);
    return true;
  }

  void _empurrar(int i) {
    final v = fase.ventos[i], p = v.direita ? 1 : -1;
    ventosUsados.add(i);
    final fila = [for (final b in em.values) if (b.casa ~/ fase.lado == v.linha) b];
    for (final b in fila) {
      em.remove(b.casa);
    }
    for (final b in fila) {
      em[b.casa + p] = Borboleta(b.id, b.casa + p, b.direcao, b.dorme);
    }
  }

  bool get podeDesfazer => _historia.isNotEmpty;
  void desfazer() {
    if (!podeDesfazer) return;
    final (antes, ventos) = _historia.removeLast();
    em = antes;
    ventosUsados = ventos;
  }

  Jardim get _copia => Jardim._(fase, {...em}, {...ventosUsados});

  /// Solta todas as que conseguem sair. Tirar uma nunca atrapalha as outras.
  List<Object> _soltarTodas() {
    final passos = <Object>[];
    while (true) {
      final b = em.values.where(podeSair).firstOrNull;
      if (b == null) return passos;
      _tirar(b);
      passos.add(b);
    }
  }

  /// Uma ordem que esvazia o jardim: borboletas e, quando preciso, o número do vento.
  List<Object>? solucao() {
    final j = _copia, passos = j._soltarTodas();
    if (j.acabou) return passos;
    // o vento depois de soltar quem dá; ou antes, para quem dorme não perder a vizinha
    for (final (de, antes) in [(j, passos), if (passos.isNotEmpty) (this, const <Object>[])]) {
      for (var i = 0; i < fase.ventos.length; i++) {
        if (!de.podeSoprar(i)) continue;
        final resto = (de._copia.._empurrar(i)).solucao();
        if (resto != null) return [...antes, i, ...resto];
      }
    }
    return null;
  }
}
