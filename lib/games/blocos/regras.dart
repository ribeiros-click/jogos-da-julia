import 'dart:convert';
import 'dart:math';

const lado = 8;

/// Sorteio próprio, para a mesma semente dar as mesmas peças em qualquer aparelho.
class Sorteio {
  int _s;
  Sorteio(int semente) : _s = semente.abs() % 2147483646 + 1 {
    for (var i = 0; i < 4; i++) {
      ate(2);
    }
  }
  int ate(int n) => (_s = _s * 48271 % 2147483647) % n;
}

/// Uma peça: cada linha é um número com os quadradinhos em bits.
class Peca {
  final int id;
  final List<int> linhas;
  final int largura, tamanho;
  Peca._(this.id, this.linhas)
      : largura = linhas.fold(0, (m, l) => max(m, l.bitLength)),
        tamanho = linhas.fold(0, (t, l) => t + _bits(l));
  int get altura => linhas.length;
  int get cor => id % 6 + 1;
  bool tem(int x, int y) => linhas[y] >> x & 1 == 1;
}

int _bits(int v) {
  var n = 0;
  for (; v > 0; v &= v - 1) {
    n++;
  }
  return n;
}

/// As pequenas vêm primeiro: as fases do começo usam só elas.
final pecas = [
  for (final (i, d) in const [
    'X', 'XX', 'X/X', 'XXX', 'X/X/X', 'XX/X', 'XX/.X', 'X/XX', '.X/XX', 'XX/XX', //
    'XXXX', 'X/X/X/X', 'X/XXX', '..X/XXX', 'XXX/X', 'XXX/..X', 'XX/X/X', 'XX/.X/.X', 'X/X/XX', '.X/.X/XX', //
    'XXX/.X', '.X/XXX', 'X/XX/X', '.X/XX/.X', 'XX/.XX', '.XX/XX', 'X/XX/.X', '.X/XX/X', //
    'XXX/XXX', 'XX/XX/XX', 'XXXXX', 'X/X/X/X/X', 'XXX/X/X', 'XXX/..X/..X', 'X/X/XXX', '..X/..X/XXX', 'XXX/XXX/XXX',
  ].indexed)
    Peca._(i, [
      for (final l in d.split('/')) [for (final (x, c) in l.split('').indexed) c == 'X' ? 1 << x : 0].fold(0, (a, b) => a | b),
    ]),
];
const pequenas = 10, medias = 28;

bool _cabe(List<int> t, Peca p, int x, int y) {
  if (x < 0 || y < 0 || x + p.largura > lado || y + p.altura > lado) return false;
  for (var i = 0; i < p.altura; i++) {
    if (t[y + i] & p.linhas[i] << x != 0) return false;
  }
  return true;
}

bool _cabeEmAlgum(List<int> t, Peca p) {
  for (var y = 0; y + p.altura <= lado; y++) {
    for (var x = 0; x + p.largura <= lado; x++) {
      if (_cabe(t, p, x, y)) return true;
    }
  }
  return false;
}

/// As linhas e colunas cheias, em bits.
(int, int) _cheias(List<int> t) {
  var ls = 0, cs = 255;
  for (var y = 0; y < lado; y++) {
    if (t[y] == 255) ls |= 1 << y;
    cs &= t[y];
  }
  return (ls, cs);
}

/// Três peças; pelo menos uma sempre cabe em [t].
List<Peca> sortearMao(List<int> t, int semente, int numero, int ateQual) {
  final s = Sorteio(semente * 97 + numero * 7919);
  final mao = [for (var i = 0; i < 3; i++) pecas[s.ate(ateQual)]];
  if (!mao.any((p) => _cabeEmAlgum(t, p))) {
    // uma linha cheia sempre some, então ao menos a peça de um quadradinho cabe
    mao[s.ate(3)] = [for (final p in pecas.take(ateQual)) if (_cabeEmAlgum(t, p)) p].last;
  }
  return mao;
}

enum Modo { livre, fase, dia }

class Partida {
  final Modo modo;
  final int semente, ateQual, numero; // [numero]: qual fase
  final int meta; // com quantas peças o computador conseguiu
  final int totalGemas;

  List<int> cores; // 0 é vazio
  Set<int> gemas;
  List<Peca?> mao = [];
  int pontos = 0, jogadas = 0, _maos = 0;
  Partida? _antes;

  Partida(this.modo, this.semente, {this.ateQual = 37, this.numero = 0, this.meta = 0, List<int>? cores, Set<int>? gemas})
      : cores = cores ?? List.filled(lado * lado, 0),
        gemas = gemas ?? {},
        totalGemas = gemas?.length ?? 0 {
    mao = <Peca?>[...sortearMao(ocupadas, semente, _maos++, ateQual)];
  }

  Partida._copia(Partida p)
      : modo = p.modo,
        semente = p.semente,
        ateQual = p.ateQual,
        numero = p.numero,
        meta = p.meta,
        totalGemas = p.totalGemas,
        cores = [...p.cores],
        gemas = {...p.gemas},
        mao = [...p.mao],
        pontos = p.pontos,
        jogadas = p.jogadas,
        _maos = p._maos;

  List<int> get ocupadas => [
        for (var y = 0; y < lado; y++)
          [for (var x = 0; x < lado; x++) cores[y * lado + x] > 0 ? 1 << x : 0].fold(0, (a, b) => a | b),
      ];

  bool cabe(Peca p, int x, int y) => _cabe(ocupadas, p, x, y);
  bool cabeEmAlgum(Peca p) => _cabeEmAlgum(ocupadas, p);
  bool get venceu => modo != Modo.livre && gemas.isEmpty;
  bool get travou => !venceu && !mao.any((p) => p != null && cabeEmAlgum(p));

  /// As casas que somem se [p] cair em ([x], [y]).
  Set<int> completa(Peca p, int x, int y) {
    final t = ocupadas;
    for (var i = 0; i < p.altura; i++) {
      t[y + i] |= p.linhas[i] << x;
    }
    return _casas(_cheias(t));
  }

  static Set<int> _casas((int, int) cheias) => {
        for (var c = 0; c < lado * lado; c++)
          if (cheias.$1 >> c ~/ lado & 1 == 1 || cheias.$2 >> c % lado & 1 == 1) c,
      };

  /// Solta a peça [i] da mão e devolve quantas linhas e colunas sumiram, ou null se não cabe.
  int? colocar(int i, int x, int y) {
    final p = mao[i];
    if (p == null || !cabe(p, x, y)) return null;
    _antes = Partida._copia(this);
    for (var a = 0; a < p.altura; a++) {
      for (var b = 0; b < p.largura; b++) {
        if (p.tem(b, a)) cores[(y + a) * lado + x + b] = p.cor;
      }
    }
    mao[i] = null;
    jogadas++;
    final cheias = _cheias(ocupadas), n = _bits(cheias.$1) + _bits(cheias.$2);
    for (final c in _casas(cheias)) {
      cores[c] = 0;
      gemas.remove(c);
    }
    pontos += p.tamanho + 10 * n * n;
    if (!venceu && mao.every((p) => p == null)) mao = <Peca?>[...sortearMao(ocupadas, semente, _maos++, ateQual)];
    return n;
  }

  bool get podeDesfazer => _antes != null;

  /// Volta a última jogada. As próximas peças continuam as mesmas.
  void desfazer() {
    final a = _antes;
    if (a == null) return;
    cores = a.cores;
    gemas = a.gemas;
    mao = a.mao;
    pontos = a.pontos;
    jogadas = a.jogadas;
    _maos = a._maos;
    _antes = null;
  }

  int get para3 => meta + max(2, meta ~/ 2);
  int get para2 => meta * 2 + 3;
  int get estrelas => modo == Modo.livre
      ? (pontos >= 1200 ? 3 : (pontos >= 500 ? 2 : (pontos >= 150 ? 1 : 0)))
      : !venceu
          ? 0
          : (jogadas <= para3 ? 3 : (jogadas <= para2 ? 2 : 1));

  /// A partida livre fica guardada para continuar depois.
  String get texto => jsonEncode({
        's': semente, 'c': cores, 'p': pontos, 'j': jogadas, 'n': _maos, 'm': [for (final p in mao) p?.id ?? -1], //
      });

  static Partida? deTexto(String? t) {
    try {
      final d = jsonDecode(t ?? '') as Map<String, dynamic>;
      final c = (d['c'] as List).cast<int>().toList(), m = (d['m'] as List).cast<int>().toList();
      if (c.length != lado * lado || c.any((v) => v < 0 || v > 6)) return null;
      if (m.length != 3 || m.any((v) => v < -1 || v >= pecas.length) || m.every((v) => v < 0)) return null;
      final p = Partida(Modo.livre, d['s'] as int, cores: c)
        ..mao = [for (final v in m) v < 0 ? null : pecas[v]]
        ..pontos = max(0, d['p'] as int)
        ..jogadas = max(0, d['j'] as int)
        .._maos = max(1, d['n'] as int);
      final (ls, cs) = _cheias(p.ocupadas);
      return ls + cs > 0 || p.travou ? null : p;
    } catch (_) {
      return null; // sem partida ou dados estragados
    }
  }
}

/// Um tabuleiro com blocos embaixo e [cristais] para recolher.
(List<int>, Set<int>) montar(int semente, int altura, int cristais) {
  final s = Sorteio(semente), cores = List.filled(lado * lado, 0), cheias = <int>[];
  for (var y = lado - altura; y < lado; y++) {
    final buracos = <int>{};
    while (buracos.length < 2 + s.ate(3)) {
      buracos.add(s.ate(lado));
    }
    for (var x = 0; x < lado; x++) {
      if (buracos.contains(x)) continue;
      cores[y * lado + x] = 1 + s.ate(6);
      cheias.add(y * lado + x);
    }
  }
  // nenhuma coluna começa cheia porque o tabuleiro nunca vai até em cima
  final gemas = <int>{};
  while (gemas.length < cristais) {
    gemas.add(cheias[s.ate(cheias.length)]);
  }
  return (cores, gemas);
}

class _No {
  final List<int> t, g; // blocos e cristais
  final List<Peca?> mao;
  final int jogadas, maos;
  final double nota;
  _No(this.t, this.g, this.mao, this.jogadas, this.maos, this.nota);
}

/// Com quantas peças o computador recolhe tudo, ou null se não achou um jeito.
int? resolver(Partida p, {int largura = 14, int limite = 60}) {
  List<int> bits(bool Function(int) f) =>
      [for (var y = 0; y < lado; y++) [for (var x = 0; x < lado; x++) f(y * lado + x) ? 1 << x : 0].fold(0, (a, b) => a | b)];
  var nos = [_No(p.ocupadas, bits(p.gemas.contains), p.mao, p.jogadas, p._maos, 0)];
  while (nos.isNotEmpty && nos.first.jogadas < limite) {
    final novos = <_No>[];
    final vistos = <String>{};
    for (final n in nos) {
      for (var i = 0; i < 3; i++) {
        final q = n.mao[i];
        if (q == null) continue;
        for (var y = 0; y + q.altura <= lado; y++) {
          for (var x = 0; x + q.largura <= lado; x++) {
            if (!_cabe(n.t, q, x, y)) continue;
            final t = [...n.t], g = [...n.g];
            for (var a = 0; a < q.altura; a++) {
              t[y + a] |= q.linhas[a] << x;
            }
            final (ls, cs) = _cheias(t);
            var faltam = 0, nota = 0.0;
            for (var l = 0; l < lado; l++) {
              final some = ls >> l & 1 == 1 ? 255 : cs;
              t[l] &= ~some;
              g[l] &= ~some;
              faltam += _bits(g[l]);
              // linha com cristal quase cheia vale mais
              if (g[l] != 0) nota += _bits(t[l]) * 1.5;
              nota -= _bits((t[l] ^ t[l] >> 1) & 127) * .6 + _bits(t[l]) * .5;
              if (l > 0) nota -= _bits(t[l] ^ t[l - 1]) * .4;
            }
            if (faltam == 0) return n.jogadas + 1;
            var mao = <Peca?>[for (var k = 0; k < 3; k++) k == i ? null : n.mao[k]], maos = n.maos;
            if (mao.every((p) => p == null)) mao = sortearMao(t, p.semente, maos++, p.ateQual);
            if (!mao.any((p) => p != null && _cabeEmAlgum(t, p))) continue;
            if (!vistos.add('$t${[for (final m in mao) m?.id]}')) continue;
            novos.add(_No(t, g, mao, n.jogadas + 1, maos, nota - faltam * 14));
          }
        }
      }
    }
    novos.sort((a, b) => b.nota.compareTo(a.nota));
    nos = novos.take(largura).toList();
  }
  return null;
}

/// (peças usadas, altura dos blocos, cristais) de cada fase.
(int, int, int) dificuldade(int fase) => (
      fase <= 8 ? pequenas : (fase <= 24 ? medias : pecas.length),
      min(6, 2 + (fase - 1) ~/ 8),
      min(9, 2 + (fase - 1) ~/ 5),
    );

Partida _comCristais(Modo modo, int semente, int fase, int meta) {
  final (ate, altura, cristais) = dificuldade(fase);
  final (cores, gemas) = montar(semente, altura, cristais);
  return Partida(modo, semente, ateQual: ate, numero: fase, meta: meta, cores: cores, gemas: gemas);
}

Partida partidaDaFase(int n) => _comCristais(Modo.fase, fasesBlocos[n - 1].$1, n, fasesBlocos[n - 1].$2);

/// O tabuleiro do dia sai da data e só vale se o computador conseguir terminar.
Partida partidaDoDia(DateTime d) {
  final base = (d.year * 372 + d.month * 31 + d.day) * 64;
  for (var t = 0; ; t++) {
    final meta = resolver(_comCristais(Modo.dia, base + t, 21, 0));
    if (meta != null) return _comCristais(Modo.dia, base + t, 21, meta);
  }
}

/// (semente, peças usadas pelo computador) das fases.
const fasesBlocos = [
  (1000, 4), (2001, 5), (3006, 5), (4007, 7), (5009, 6), (6004, 7), (7001, 7), (8011, 7), //
  (9000, 8), (10000, 8), (11002, 10), (12002, 10), (13010, 10), (14000, 10), (15001, 10), (16007, 11), //
  (17002, 10), (18003, 10), (19006, 13), (20004, 13), (21012, 14), (22009, 14), (23005, 14), (24004, 14), //
  (25001, 13), (26007, 15), (27008, 16), (28012, 16), (29006, 16), (30007, 17), (31000, 18), (32001, 17), //
  (33001, 16), (34013, 19), (35002, 20), (36008, 18), (37001, 22), (38006, 16), (39011, 14), (40010, 19), //
];
