import 'dart:math';
import 'dart:ui';

import 'chefe.dart';

/// Jeito do pulo: altura, tempo de subida, tempo de descida e velocidade de andar.
abstract final class Pulo {
  static const altura = 130.0, sobe = .40, desce = .34, anda = 215.0;
  static const gSobe = 2 * altura / (sobe * sobe), gDesce = 2 * altura / (desce * desce);

  /// Velocidade para chegar na altura [h].
  static double impulso(double h) => sqrt(2 * gSobe * h);
}

enum Poder { bolha, asas, guarda, estrela }

enum TipoPiso { chao, bloco, ponte, movel, cai, carona, caixa }

/// Onde dá para pisar. Chão, bloco e caixa são sólidos; nos outros dá para subir por baixo.
class Piso {
  final TipoPiso tipo;
  final double x, y, l, h;

  /// Quanto anda (o que balança vai e volta; a carona vai uma vez só).
  final double dx, dy, periodo, fase;
  final Poder? dentro;
  const Piso(this.tipo, this.x, this.y, this.l, {this.h = 24, this.dx = 0, this.dy = 0, this.periodo = 4, this.fase = 0, this.dentro});
  double get fim => x + l;
  bool get solido => tipo == TipoPiso.chao || tipo == TipoPiso.bloco || tipo == TipoPiso.caixa;
  bool get parado => solido || tipo == TipoPiso.ponte;
}

/// Vai de 0 a 1 e volta, com a mesma velocidade.
double _vaivem(double t) => 1 - (2 * (t - t.floorToDouble()) - 1).abs();

enum TipoBicho {
  resmungo(17, 32, true),
  espinhudo(21, 28, false),
  saltitao(17, 32, true),
  zumzum(17, 26, true),
  aguaviva(17, 34, false),
  baiacu(18, 30, false);

  const TipoBicho(this.meia, this.altura, this.pisa);
  final double meia, altura;
  final bool pisa; // dá para pular em cima
}

/// Um bicho passeia entre [de] e [ate]; o lugar dele depende só do tempo.
class Bicho {
  final TipoBicho tipo;
  final double de, ate, y, vel, sobe, fase;
  const Bicho(this.tipo, this.de, this.ate, this.y, {this.vel = 46, this.sobe = 0, this.fase = 0});

  double _volta(double t) => ate <= de ? 0 : t * vel / (2 * (ate - de)) + fase;
  Offset em(double t) {
    final x = ate <= de ? de : de + (ate - de) * _vaivem(_volta(t));
    return switch (tipo) {
      TipoBicho.saltitao => Offset(x, y - 62 * sin(pi * ((t * 1.15 + fase) % 1)).abs()),
      TipoBicho.zumzum || TipoBicho.aguaviva || TipoBicho.baiacu => Offset(x, y - sobe * (.5 + .5 * sin(t * 2 + fase * 2 * pi))),
      _ => Offset(x, y),
    };
  }

  int lado(double t) => ate <= de || (_volta(t) % 1) < .5 ? 1 : -1;
  Rect corpo(Offset p) => Rect.fromLTRB(p.dx - tipo.meia, p.dy - tipo.altura, p.dx + tipo.meia, p.dy);
}

enum TipoPerigo { espinhos, roda, pedra, lancador, peixe, planta }

/// Coisas que machucam e seguem sempre o mesmo ritmo, para dar para aprender.
class Perigo {
  final TipoPerigo tipo;
  final double x, y, tam, periodo, fase;

  /// [tam]: largura dos espinhos, raio da roda, queda da pedra, alcance do lançador, altura do peixe.
  const Perigo(this.tipo, this.x, this.y, this.tam, {this.periodo = 3, this.fase = 0});

  double _v(double t) => (t / periodo + fase) % 1;

  /// Pedra: 0 em cima, 1 no chão. Planta e peixe: quanto está para fora.
  double quanto(double t) {
    final v = _v(t);
    return switch (tipo) {
      TipoPerigo.pedra => v < .42 ? 0 : v < .54 ? pow((v - .42) / .12, 2).toDouble() : v < .7 ? 1 : 1 - (v - .7) / .3,
      TipoPerigo.planta => v < .4 ? 0 : v < .5 ? (v - .4) * 10 : v < .86 ? 1 : 1 - (v - .86) / .14,
      TipoPerigo.peixe => v < .45 ? 0 : sin(pi * (v - .45) / .55),
      _ => 0,
    };
  }

  bool avisando(double t) => tipo == TipoPerigo.pedra && _v(t) > .3 && _v(t) < .42;
  double giro(double t) => t * 2 * pi / periodo + fase * 2 * pi;

  Iterable<Rect> areas(double t) sync* {
    switch (tipo) {
      case TipoPerigo.espinhos:
        yield Rect.fromLTRB(x + 4, y - 15, x + tam - 4, y);
      case TipoPerigo.roda:
        for (var r = 22.0; r <= tam; r += 20) {
          yield Rect.fromCircle(center: Offset(x + r * cos(giro(t)), y + r * sin(giro(t))), radius: 8);
        }
      case TipoPerigo.pedra:
        final b = y + tam * quanto(t);
        yield Rect.fromLTRB(x - 25, b - 48, x + 25, b - 2);
      case TipoPerigo.lancador:
        for (final s in sopros(t)) {
          yield Rect.fromCircle(center: s, radius: 10);
        }
      case TipoPerigo.peixe:
        if (quanto(t) > .05) yield Rect.fromCircle(center: Offset(x, y - tam * quanto(t)), radius: 14);
      case TipoPerigo.planta:
        if (quanto(t) > .3) yield Rect.fromLTRB(x - 13, y - 44 * quanto(t), x + 13, y);
    }
  }

  /// As bolotas que o lançador já soprou e ainda estão no caminho.
  Iterable<Offset> sopros(double t) sync* {
    const vel = 128.0;
    for (var s = _v(t) * periodo; s * vel < tam; s += periodo) {
      yield Offset(x - 20 - s * vel, y - 17);
    }
  }
}

/// Um pedaço do caminho em que o vento empurra quem está no ar.
class Vento {
  final double de, ate, forca;
  const Vento(this.de, this.ate, this.forca);
}

class Arena {
  final double de, ate, chao;
  const Arena(this.de, this.ate, this.chao);
}

/// A brincadeira de cada fase: em um mundo nenhuma se repete.
enum Jeito {
  passeio('🌿'), // andar e pular até a lanterna
  mergulho('🫧'), // nadar
  skate('🛹'), // ela corre sozinha; só se pula
  resgate('🐱'), // achar todos os gatinhos
  torre('🗼'), // subir
  voo('✈️'), // voar no avião de papel
  festa('🎉'), // deixar todos os bichos contentes
  lua('🌙'), // pulos enormes e leves
  fuga('🏃'), // a bola gigante vem atrás
  chefe('👑');

  const Jeito(this.icone);
  final String icone;

  /// Anda sem precisar das setas.
  bool get sozinha => this == skate || this == voo;
}

/// O desenho de uma fase. A altura da tela vale 390; o chão comum fica em 300.
class Fase {
  final int numero;
  final double largura, bandeira, mastro;
  final Offset inicio, gatinho;
  final List<Piso> pisos;
  final List<Offset> vagalumes, lanternas, molas;
  final List<Bicho> bichos;
  final List<Perigo> perigos;
  final List<Vento> ventos;
  final Arena? arena;
  final bool agua;
  final Jeito jeito;

  /// Os gatinhos que precisam ser achados no resgate (o escondido conta junto).
  final List<Offset> alvos;

  /// Na torre, a altura da bandeira e da lanterna do fim.
  final double? altoBandeira, altoMastro;
  const Fase({
    required this.numero,
    required this.largura,
    required this.inicio,
    required this.bandeira,
    required this.mastro,
    required this.gatinho,
    required this.pisos,
    required this.vagalumes,
    required this.lanternas,
    required this.molas,
    required this.bichos,
    this.perigos = const [],
    this.ventos = const [],
    this.arena,
    this.agua = false,
    this.jeito = Jeito.passeio,
    this.alvos = const [],
    this.altoBandeira,
    this.altoMastro,
  });

  Offset get pontoBandeira => Offset(bandeira, altoBandeira ?? sob(bandeira, 0)?.y ?? 300);
  Offset get pontoMastro => Offset(mastro, altoMastro ?? sob(mastro, 0)?.y ?? 300);
  bool get torre => jeito == Jeito.torre;

  int get mundo => (numero - 1) ~/ 9;
  bool get gelo => mundo == 3;
  bool get escuro => mundo == 4;

  /// O chão em [x], mais perto da altura [y] para baixo.
  Piso? sob(double x, double y) {
    Piso? melhor;
    for (final p in pisos) {
      if (p.parado && x >= p.x && x <= p.fim && p.y >= y - 1 && (melhor == null || p.y < melhor.y)) melhor = p;
    }
    return melhor;
  }
}

/// O que ela está apertando agora.
class Controles {
  bool esquerda = false, direita = false, pulo = false;
  void soltar() => esquerda = direita = pulo = false;
}

enum Aviso { pulou, asas, pousou, mola, vagalume, lanterna, gatinho, feliz, tocou, bolha, bandeira, chegou, caixa, poder, semPoder, tremeu, chefeTocado, chefeFeliz, chefeChao, resgatou, falta }

/// Uma partida: a Julia e tudo o que já mudou na fase.
class Partida {
  static const meia = 13.0, alta = 58.0;

  /// Ainda pula um instante depois da beirada, e o toque um pouco antes de pousar também vale.
  static const _tolerancia = .10, _guardado = .13;

  /// A folha que cai treme um pouco, cai e depois volta.
  static const treme = .5, volta = 3.4, velCarona = 125.0, velSkate = 285.0, velVoo = 170.0, raioBola = 74.0;

  final Fase fase;
  final bool calmo;
  List<Aviso> avisos = [];

  double x, y, vx = 0, vy = 0;
  bool noChao = true, subindo = false, fim = false, naBandeira = false, comGatinho = false;
  int lado = 1, coracoes = 3, vagalumes = 0;
  double tempo = 0, protegida = 0, estrela = 0;
  Poder? poder;
  Set<int> pegos = {}, lanternas = {}, caixas = {}, resgatados = {};

  /// Na fuga, onde está a bola gigante.
  double bola = 0;
  double _faltou = 0;

  /// No skate e no avião, ela espera um toque para sair.
  bool parada;
  Map<int, Offset> felizes = {};
  Map<int, double> pisadas = {}; // quando ela pisou na folha ou na carona
  Chefe? chefe;
  bool trancada = false;

  int _sobre = -1;
  double _beirada = 0, _pedido = 0;
  bool _antes = false, _asa = false;
  Offset _seguro;
  Offset? _bolhaDe, _bolhaAte;
  double _bolha = 0;

  Partida(this.fase, {this.calmo = true})
      : x = fase.inicio.dx,
        y = fase.inicio.dy,
        _seguro = fase.inicio,
        parada = fase.jeito.sozinha,
        bola = fase.inicio.dx - 420,
        chefe = fase.arena == null ? null : Chefe(fase.mundo, fase.arena!);

  /// Uma cópia que segue por conta própria (o jogador automático experimenta caminhos).
  Partida.de(Partida o)
      : fase = o.fase,
        calmo = o.calmo,
        x = o.x,
        y = o.y,
        vx = o.vx,
        vy = o.vy,
        noChao = o.noChao,
        subindo = o.subindo,
        fim = o.fim,
        naBandeira = o.naBandeira,
        comGatinho = o.comGatinho,
        lado = o.lado,
        coracoes = o.coracoes,
        vagalumes = o.vagalumes,
        tempo = o.tempo,
        protegida = o.protegida,
        estrela = o.estrela,
        poder = o.poder,
        pegos = {...o.pegos},
        lanternas = {...o.lanternas},
        caixas = {...o.caixas},
        resgatados = {...o.resgatados},
        bola = o.bola,
        _faltou = o._faltou,
        parada = o.parada,
        felizes = {...o.felizes},
        pisadas = {...o.pisadas},
        chefe = o.chefe?.copia(),
        trancada = o.trancada,
        _sobre = o._sobre,
        _beirada = o._beirada,
        _pedido = o._pedido,
        _antes = o._antes,
        _asa = o._asa,
        _seguro = o._seguro,
        _bolhaDe = o._bolhaDe,
        _bolhaAte = o._bolhaAte,
        _bolha = o._bolha;

  bool get emBolha => _bolhaAte != null;
  bool get planando => poder == Poder.guarda && !noChao && vy > 0 && _antes && !fase.agua;
  Rect get corpo => Rect.fromLTRB(x - meia, y - alta, x + meia, y);

  /// Quantos gatinhos ou bichos ainda faltam para a lanterna do fim acender.
  int get faltam => switch (fase.jeito) {
        Jeito.resgate => fase.alvos.length - resgatados.length + (comGatinho ? 0 : 1),
        Jeito.festa => [for (final (i, b) in fase.bichos.indexed) if (b.tipo.pisa && !felizes.containsKey(i)) i].length,
        _ => 0,
      };

  /// Onde estão os que faltam, para a setinha na beirada da tela.
  Iterable<Offset> get procurados sync* {
    if (fase.jeito == Jeito.resgate) {
      for (final (i, a) in fase.alvos.indexed) {
        if (!resgatados.contains(i)) yield a;
      }
      if (!comGatinho) yield fase.gatinho;
    } else if (fase.jeito == Jeito.festa) {
      for (final (i, b) in fase.bichos.indexed) {
        if (b.tipo.pisa && !felizes.containsKey(i)) yield b.em(tempo);
      }
    }
  }

  /// Na lua tudo pesa menos da metade.
  double get _leve => fase.jeito == Jeito.lua ? .45 : 1;
  double _impulso(double h) => Pulo.impulso(h) * sqrt(_leve);

  /// Quanto o piso [i] está longe do lugar dele agora.
  Offset desvio(int i, [double? quando]) {
    final p = fase.pisos[i], t = quando ?? tempo;
    switch (p.tipo) {
      case TipoPiso.movel:
        final s = sin(2 * pi * (t / p.periodo + p.fase));
        return Offset(p.dx * s, p.dy * s);
      case TipoPiso.carona:
        final de = pisadas[i];
        return de == null ? Offset.zero : Offset(min(p.dx, max(0, t - de) * velCarona), 0);
      case TipoPiso.cai:
        final de = pisadas[i], q = de == null ? 0.0 : t - de - treme;
        return q <= 0 ? Offset.zero : Offset(0, 480 * q * q);
      default:
        return Offset.zero;
    }
  }

  void passo(Controles c, double dt) {
    if (fim) return;
    if (parada) {
      if (c.pulo && !_antes) parada = false;
      _antes = c.pulo;
      return;
    }
    tempo += dt;
    protegida = max(0, protegida - dt);
    estrela = max(0, estrela - dt);
    pisadas.removeWhere((i, de) {
      final p = fase.pisos[i];
      return p.tipo == TipoPiso.cai ? tempo - de > volta : i != _sobre && tempo - de > p.dx / velCarona + 5;
    });
    _faltou = max(0, _faltou - dt);
    _andarChefe(dt);
    if (fim) return;
    if (fase.jeito == Jeito.fuga) _rolarBola(dt);
    if (emBolha) return _flutuar(c, dt);

    if (_sobre >= 0) {
      // vai junto com a plataforma
      final d = desvio(_sobre) - desvio(_sobre, tempo - dt);
      x += d.dx;
      y += d.dy;
    }
    // andar: acelera rápido, para mais rápido ainda, e no ar muda de lado com calma
    final quer = fase.jeito.sozinha ? 1 : (c.direita ? 1 : 0) - (c.esquerda ? 1 : 0);
    if (quer != 0) lado = quer;
    var alvo = quer *
        switch (fase.jeito) {
          Jeito.skate => velSkate,
          Jeito.voo => velVoo,
          _ => Pulo.anda * (fase.agua ? .8 : 1),
        };
    for (final v in fase.ventos) {
      if (x > v.de && x < v.ate) alvo += v.forca * (noChao ? .3 : 1);
    }
    var forca = (quer == 0 || vx * quer < 0 ? 2100.0 : 1300.0) * (noChao ? 1 : .8);
    if (fase.gelo && noChao) forca *= quer == 0 ? .16 : .42;
    vx = vx < alvo ? min(alvo, vx + forca * dt) : max(alvo, vx - forca * dt);

    final apertou = c.pulo && !_antes;
    _pedido = apertou ? _guardado : max(0, _pedido - dt);
    _antes = c.pulo;
    fase.agua || fase.jeito == Jeito.voo ? _nadar(dt) : _pular(c, apertou, dt);
    _mover(dt);
    _tocar(c);
    if (y > 450 || fase.torre && !noChao && y > _seguro.dy + 190) _cair();
  }

  void _pular(Controles c, bool apertou, double dt) {
    _beirada = noChao ? _tolerancia : max(0, _beirada - dt);
    if (noChao) _asa = true;
    if (_pedido > 0 && _beirada > 0) {
      vy = -_impulso(fase.jeito == Jeito.lua ? 210 : Pulo.altura);
      noChao = false;
      subindo = true;
      _pedido = _beirada = 0;
      avisos.add(Aviso.pulou);
    } else if (apertou && !noChao && _asa && poder == Poder.asas) {
      vy = -_impulso(105);
      subindo = true;
      _asa = false;
      _pedido = 0;
      avisos.add(Aviso.asas);
    }
    // soltou o botão no meio da subida: pulo baixinho
    if (subindo && !c.pulo && vy < 0) {
      vy *= .45;
      subindo = false;
    }
    if (vy >= 0) subindo = false;
    vy = min(planando ? 92 : 620, vy + (vy < 0 ? Pulo.gSobe : Pulo.gDesce) * _leve * dt);
  }

  /// Debaixo da água cada toque é uma braçada; no avião, um ventinho para cima.
  void _nadar(double dt) {
    if (_pedido > 0) {
      vy = -215;
      noChao = false;
      _pedido = 0;
      avisos.add(Aviso.pulou);
    }
    vy = min(135, vy + 430 * dt);
  }

  void _mover(double dt) {
    final antesY = y, pisos = fase.pisos;
    x = (x + vx * dt).clamp(20.0, fase.largura - 20);
    if (trancada) x = x.clamp(fase.arena!.de + 16, fase.arena!.ate - 16);
    for (final p in pisos) {
      if (!p.solido || x + meia <= p.x || x - meia >= p.fim || y <= p.y + 6 || y - alta >= p.y + p.h - 1) continue;
      x = x < p.x + p.l / 2 ? p.x - meia : p.fim + meia;
      vx = 0;
    }
    y += vy * dt;
    if (fase.jeito == Jeito.voo && y > 334) {
      y = 334;
      vy = -170;
    }
    if ((fase.agua || fase.jeito == Jeito.voo) && y < alta + 8) {
      y = alta + 8;
      vy = max(0, vy);
    }
    final voando = !noChao;
    noChao = false;
    _sobre = -1;
    for (var i = 0; i < pisos.length; i++) {
      final p = pisos[i], folga = p.dx.abs();
      if (x + meia - 3 <= p.x - folga || x - meia + 3 >= p.fim + folga) continue;
      final d = p.parado ? Offset.zero : desvio(i), topo = p.y + d.dy;
      if (x + meia - 3 <= p.x + d.dx || x - meia + 3 >= p.fim + d.dx) continue;
      if (p.tipo == TipoPiso.cai && d.dy > 40) continue;
      if (vy >= 0 && antesY <= topo + 6 && y >= topo) {
        y = topo;
        if (voando) avisos.add(Aviso.pousou);
        vy = 0;
        noChao = true;
        _sobre = p.parado ? -1 : i;
        if ((p.tipo == TipoPiso.cai || p.tipo == TipoPiso.carona) && !pisadas.containsKey(i)) {
          pisadas[i] = tempo;
          avisos.add(Aviso.tremeu);
        }
        if (p.tipo == TipoPiso.chao || fase.torre && p.tipo == TipoPiso.ponte && p.l >= 200) _guardarLugar(p);
      } else if (p.solido && vy < 0 && antesY - alta >= p.y + p.h - 6 && y - alta < p.y + p.h) {
        // bateu a cabeça
        y = p.y + p.h + alta;
        vy = 30;
        subindo = false;
        if (p.tipo == TipoPiso.caixa && caixas.add(i)) _abrir(p);
      }
    }
  }

  /// O lugar para onde a bolha traz de volta: no chão firme, longe da beirada e dos espinhos.
  void _guardarLugar(Piso p) {
    // no skate precisa sobrar chão para pegar velocidade
    final s = Offset(x.clamp(max(30, p.x + 34), max(p.x + 35, p.fim - (fase.jeito == Jeito.skate ? 170 : 34))), p.y);
    for (final q in fase.perigos) {
      if ((q.x + (q.tipo == TipoPerigo.espinhos ? q.tam / 2 : 0) - s.dx).abs() < 60 + (q.tipo == TipoPerigo.espinhos ? q.tam / 2 : 0)) return;
    }
    _seguro = s;
  }

  void _abrir(Piso p) {
    avisos.add(Aviso.caixa);
    if (p.dentro == null) {
      vagalumes += 3;
      return;
    }
    avisos.add(Aviso.poder);
    p.dentro == Poder.estrela ? estrela = 8 : poder = p.dentro;
  }

  void _tocar(Controles c) {
    for (final m in fase.molas) {
      if (vy >= 0 && (x - m.dx).abs() < 30 && y > m.dy - 24 && y <= m.dy) {
        y = m.dy - 24;
        vy = -_impulso(225);
        noChao = subindo = false;
        _beirada = 0;
        _asa = true;
        avisos.add(Aviso.mola);
      }
    }
    final meio = Offset(x, y - alta / 2);
    bool perto(Offset o, double r) => (o.dx - meio.dx).abs() < r + meia && (o.dy - meio.dy).abs() < r + alta / 2;
    for (var i = 0; i < fase.vagalumes.length; i++) {
      final v = fase.vagalumes[i];
      if ((v.dx - x).abs() < 40 && perto(v, 9) && pegos.add(i)) {
        vagalumes++;
        avisos.add(Aviso.vagalume);
      }
    }
    for (var i = 0; i < fase.lanternas.length; i++) {
      if (perto(fase.lanternas[i], 14) && lanternas.add(i)) avisos.add(Aviso.lanterna);
    }
    if (!comGatinho && perto(fase.gatinho - const Offset(0, 18), 14)) {
      comGatinho = true;
      avisos.add(Aviso.gatinho);
    }
    for (var i = 0; i < fase.alvos.length; i++) {
      if (perto(fase.alvos[i] - const Offset(0, 18), 14) && resgatados.add(i)) avisos.add(Aviso.resgatou);
    }
    if (!naBandeira && (fase.torre ? y <= fase.altoBandeira! + 1 : x >= fase.bandeira)) {
      naBandeira = true;
      avisos.add(Aviso.bandeira);
    }
    final la = fase.torre ? noChao && y <= fase.altoMastro! + 1 && (x - fase.mastro).abs() < 40 : x >= fase.mastro && (noChao || fase.jeito == Jeito.voo);
    if (la && faltam > 0) {
      if (_faltou <= 0) avisos.add(Aviso.falta);
      _faltou = 3;
    } else if (la) {
      fim = true;
      avisos.add(Aviso.chegou);
      return;
    }
    final eu = corpo.deflate(2);
    for (var i = 0; i < fase.bichos.length; i++) {
      final b = fase.bichos[i];
      if (x < b.de - 60 || x > max(b.de, b.ate) + 60 || felizes.containsKey(i)) continue;
      final p = b.em(tempo);
      if (!eu.overlaps(b.corpo(p))) continue;
      if (estrela > 0 || b.tipo.pisa && vy > 0 && y < p.dy - b.tipo.altura * .35) {
        felizes[i] = p;
        if (vy > 0) _quicar(c);
        avisos.add(Aviso.feliz);
      } else {
        machucar(p.dx);
      }
    }
    for (final q in fase.perigos) {
      if (protegida > 0 || estrela > 0) break;
      final alcance = q.tipo == TipoPerigo.lancador || q.tipo == TipoPerigo.espinhos || q.tipo == TipoPerigo.roda ? q.tam + 40 : 60;
      if ((q.x - x).abs() > alcance) continue;
      for (final r in q.areas(tempo)) {
        if (!eu.overlaps(r)) continue;
        machucar(r.center.dx);
        break;
      }
    }
  }

  void _quicar(Controles c) {
    vy = -_impulso(c.pulo ? Pulo.altura : 55);
    subindo = false;
    noChao = false;
    _asa = true;
  }

  /// A bola nunca fica muito para trás; se encosta, dá um susto e recua.
  void _rolarBola(double dt) {
    if (emBolha) {
      bola = min(bola, _bolhaAte!.dx - 430);
      return;
    }
    // ela espera a Julia sair do lugar: dá tempo de ler a dica
    if (bola <= fase.inicio.dx - 420 && x < fase.inicio.dx + 120) return;
    bola = max(bola + (138 + fase.numero * .7) * dt, x - 620);
    if (bola + raioBola - 10 < x - meia) return;
    machucar(bola);
    bola -= 300;
  }

  void _andarChefe(double dt) {
    final ch = chefe, a = fase.arena;
    if (ch == null || a == null) return;
    if (!trancada) {
      if (x < a.de + 60 || emBolha) return;
      trancada = true;
    }
    if (ch.passo(dt, x)) avisos.add(Aviso.chefeChao);
    if (ch.vida == 0) {
      if (ch.t > 1.6) {
        fim = true;
        avisos.add(Aviso.chegou);
      }
      return;
    }
    if (emBolha) return;
    final eu = corpo.deflate(2);
    for (final q in ch.tiros) {
      if (protegida <= 0 && estrela <= 0 && eu.overlaps(q.corpo)) machucar(q.x);
    }
    if (ch.intocavel || !eu.overlaps(ch.corpo)) return;
    if (ch.tonto && vy > 0 && y < ch.corpo.top + ch.corpo.height * .6) {
      ch.levar();
      vy = -Pulo.impulso(110);
      noChao = subindo = false;
      protegida = max(protegida, .5);
      avisos.add(ch.vida == 0 ? Aviso.chefeFeliz : Aviso.chefeTocado);
    } else if (!ch.tonto && estrela <= 0) {
      machucar(ch.x);
    }
  }

  /// Um toque empurra para trás. O poder vai embora antes de um coração.
  void machucar(double deX) {
    if (protegida > 0 || estrela > 0 || emBolha) return;
    vx = (x < deX ? -1 : 1) * 240;
    vy = fase.agua || fase.jeito == Jeito.voo ? -120 : -260 * sqrt(_leve);
    noChao = subindo = false;
    _sobre = -1;
    protegida = 1.6;
    avisos.add(Aviso.tocou);
    if (poder != null) {
      poder = null;
      avisos.add(Aviso.semPoder);
    } else {
      _perderCoracao();
    }
  }

  void _cair() {
    avisos.add(Aviso.bolha);
    _bolhaPara(_seguro);
    _perderCoracao();
  }

  /// Na Aventura são três corações. Sem eles, volta para a bandeira (ou para o começo).
  void _perderCoracao() {
    if (calmo || --coracoes > 0) return;
    coracoes = 3;
    _bolhaPara(naBandeira ? fase.pontoBandeira : fase.inicio);
    if (!avisos.contains(Aviso.bolha)) avisos.add(Aviso.bolha);
  }

  void _bolhaPara(Offset onde) {
    _bolhaDe = Offset(x, min(y, 400));
    _bolhaAte = onde;
    _bolha = 0;
    vx = vy = 0;
    _sobre = -1;
    trancada = false;
    pisadas.clear();
  }

  void _flutuar(Controles c, double dt) {
    final de = _bolhaDe!, ate = _bolhaAte!;
    _bolha += dt / (.7 + (ate - de).distance / 1600);
    final t = suave(min(1, _bolha));
    x = lerpDouble(de.dx, ate.dx, t)!;
    y = lerpDouble(de.dy, ate.dy, t)! - 70 * sin(pi * t);
    _antes = c.pulo; // segurar o botão dentro da bolha não vira pulo na saída
    if (_bolha < 1) return;
    _bolhaDe = _bolhaAte = null;
    noChao = true;
    protegida = 1.6;
    parada = fase.jeito.sozinha;
  }
}

double suave(double t) => t * t * (3 - 2 * t);
