import 'dart:math';

import 'buracos.dart';

/// Um ponto ou uma direção no campo. Cada quadradinho do desenho mede 1.
class P {
  final double x, y;
  const P(this.x, this.y);
  P operator +(P o) => P(x + o.x, y + o.y);
  P operator -(P o) => P(x - o.x, y - o.y);
  P operator *(double k) => P(x * k, y * k);
  double ponto(P o) => x * o.x + y * o.y;
  double get tam => sqrt(x * x + y * y);
}

/// Parede reta entre dois pontos.
class Parede {
  final P a, b;
  const Parede(this.a, this.b);

  P perto(P p) {
    final d = b - a, t = ((p - a).ponto(d) / d.ponto(d)).clamp(0.0, 1.0);
    return a + d * t;
  }
}

/// Um buraco lido do desenho em letras (ver buracos.dart).
class Campo {
  final int numero; // 1 a 36
  final List<String> mapa;
  final int meta;
  late final int largura = mapa.first.length, altura = mapa.length;
  late final P saida = _achar('S').first, copo = _achar('H').first;
  late final List<P> gelatinas = _achar('o'), moinhos = _achar('M');
  late final List<Parede> paredes = _montarParedes();

  Campo(this.numero, this.mapa, this.meta);
  factory Campo.numero(int n) => Campo(n, buracos[n - 1].$2, buracos[n - 1].$1);

  /// Jardim, Praia, Neve ou Doces.
  int get lugar => (numero - 1) ~/ 9;

  String em(int x, int y) => x < 0 || y < 0 || x >= largura || y >= altura ? '#' : mapa[y][x];
  String chao(P p) => em(p.x.floor(), p.y.floor());

  List<P> _achar(String l) => [
        for (var y = 0; y < altura; y++)
          for (var x = 0; x < largura; x++)
            if (mapa[y][x] == l) P(x + .5, y + .5),
      ];

  /// Se o lado [lado] (0 cima, 1 direita, 2 baixo, 3 esquerda) do quadrado é fechado.
  bool _fechado(int x, int y, int lado) => switch (em(x, y)) {
        '#' => true,
        '1' => lado == 0 || lado == 3,
        '2' => lado == 0 || lado == 1,
        '3' => lado == 2 || lado == 3,
        '4' => lado == 2 || lado == 1,
        _ => false,
      };

  /// Junta os pedaços em linha: emendas no meio de uma parede fariam a bolinha pular.
  List<Parede> _montarParedes() {
    final r = <Parede>[];
    void trechos(int fim, bool Function(int) tem, Parede Function(double, double) criar) {
      int? de;
      for (var i = 0; i <= fim; i++) {
        final p = i < fim && tem(i);
        if (p) {
          de ??= i;
        } else if (de != null) {
          r.add(criar(de.toDouble(), i.toDouble()));
          de = null;
        }
      }
    }

    for (var y = 0; y <= altura; y++) {
      trechos(largura, (x) => _fechado(x, y - 1, 2) != _fechado(x, y, 0), (a, b) => Parede(P(a, y.toDouble()), P(b, y.toDouble())));
    }
    for (var x = 0; x <= largura; x++) {
      trechos(altura, (y) => _fechado(x - 1, y, 1) != _fechado(x, y, 3), (a, b) => Parede(P(x.toDouble(), a), P(x.toDouble(), b)));
    }
    for (var y = 0; y < altura; y++) {
      for (var x = 0; x < largura; x++) {
        final a = x.toDouble(), b = y.toDouble(), l = mapa[y][x];
        if (l == '1' || l == '4') r.add(Parede(P(a, b + 1), P(a + 1, b)));
        if (l == '2' || l == '3') r.add(Parede(P(a, b), P(a + 1, b + 1)));
      }
    }
    return r;
  }
}

enum Lance { nada, parede, gelatina, areia, agua, copo }

/// Uma bolinha em jogo. Tudo anda em passos fixos: a mesma tacada dá sempre o mesmo resultado.
class Bolinha {
  static const raio = .2, raioCopo = .31, forcaMaxima = 9.0, passo = 1 / 120;
  static const _grama = 2.6, _areia = 11.0, _gelo = .55, _ladeira = 1.9, pa = .9;

  final Campo campo;
  P pos, vel = const P(0, 0);
  late P _antes = pos; // de onde saiu a última tacada
  double tempo;
  int tacadas = 0, _quiques = 0;
  bool dentro = false;

  Bolinha(this.campo, {P? onde, this.tempo = 0}) : pos = onde ?? campo.saida;

  bool get parada => vel.x == 0 && vel.y == 0;

  /// Ângulo das pás do moinho.
  static double giro(double tempo) => tempo * 1.1;

  /// Bate com [forca] de 0 a 1 na direção [angulo].
  void bater(double angulo, double forca) {
    if (!parada || dentro) return;
    _antes = pos;
    _quiques = 0;
    tacadas++;
    vel = P(cos(angulo), sin(angulo)) * (forca.clamp(0, 1) * forcaMaxima);
  }

  /// Anda um passo e diz o que aconteceu de mais importante.
  Lance andar() {
    tempo += passo;
    if (dentro) return Lance.nada;
    var r = Lance.nada;
    for (final m in campo.moinhos) {
      if ((pos - m).tam > pa + raio) continue;
      final a = giro(tempo), d = P(cos(a), sin(a)) * pa;
      if (_encostar(Parede(m - d, m + d).perto(pos), raio, .7, empurra: true)) r = Lance.parede;
    }
    if (parada) return r;
    final chao = campo.chao(pos);
    if (chao == 'w') {
      pos = _antes;
      vel = const P(0, 0);
      return Lance.agua;
    }
    final ladeira = switch (chao) {
      '>' => const P(1, 0),
      '<' => const P(-1, 0),
      '^' => const P(0, -1),
      'v' => const P(0, 1),
      _ => const P(0, 0),
    };
    vel = vel + ladeira * (_ladeira * passo);
    final v = vel.tam, freio = switch (chao) { 'a' => _areia, 'g' => _gelo, _ => _grama } * passo;
    if (v <= freio) {
      vel = const P(0, 0);
      return r;
    }
    vel = vel * ((v - freio) / v);
    pos = pos + vel * passo;
    for (final p in campo.paredes) {
      if (_encostar(p.perto(pos), raio, .78)) r = Lance.parede;
    }
    for (final g in campo.gelatinas) {
      // depois de muitos quiques ela amolece, para a bolinha nunca ficar presa pulando
      if (_encostar(g, raio + .36, _quiques < 10 ? 1.15 : .5)) {
        _quiques++;
        r = Lance.gelatina;
      }
    }
    if (vel.tam > forcaMaxima) vel = vel * (forcaMaxima / vel.tam);
    final d = (pos - campo.copo).tam;
    if (d < raioCopo && vel.tam < 5.2) {
      pos = campo.copo;
      vel = const P(0, 0);
      dentro = true;
      return Lance.copo;
    }
    return r;
  }

  bool _encostar(P alvo, double dist, double quique, {bool empurra = false}) {
    final d = pos - alvo, t = d.tam;
    if (t >= dist) return false;
    final n = t == 0 ? const P(0, -1) : d * (1 / t), vn = vel.ponto(n);
    pos = alvo + n * dist;
    if (vn < 0) vel = vel - n * (vn * (1 + quique));
    if (empurra && vel.ponto(n) < 1) vel = vel + n * (1 - vel.ponto(n));
    return vn < -.4;
  }

  /// Anda até parar. Devolve se parou.
  bool ateParar([double segundos = 30]) {
    for (var i = 0; i < segundos / passo; i++) {
      andar();
      if (parada || dentro) return true;
    }
    return false;
  }
}

/// Estrelas de um buraco: na meta 3, até duas a mais 2, depois 1.
int estrelasGolfe(int tacadas, int meta) => tacadas <= meta ? 3 : (tacadas <= meta + 2 ? 2 : 1);

/// Joga sozinho com mira grossa (24 direções e 5 forças) e devolve em quantas
/// tacadas termina, ou null se passar de [limite].
int? jogarSozinho(Campo c, {int limite = 6}) {
  var vez = [(c.saida, 0.0)];
  final vistos = <int>{};
  for (var n = 1; n <= limite; n++) {
    final proximos = <(P, double)>[];
    for (final (p, t) in vez) {
      final reto = atan2(c.copo.y - p.y, c.copo.x - p.x);
      for (var a = 0; a <= 24; a++) {
        for (final f in const [1.0, .8, .6, .42, .28]) {
          final b = Bolinha(c, onde: p, tempo: t)..bater(a == 24 ? reto : a * pi / 12, f);
          if (!b.ateParar(20)) continue;
          if (b.dentro) return n;
          if (vistos.add((b.pos.x * 3).floor() * 100 + (b.pos.y * 3).floor())) proximos.add((b.pos, b.tempo));
        }
      }
    }
    vez = proximos;
  }
  return null;
}
