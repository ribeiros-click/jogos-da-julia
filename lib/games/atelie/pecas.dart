import 'dart:convert';

import 'package:flutter/painting.dart' show Color;

import '../../common.dart';

/// Lugar do corpo que a peça ocupa. Só cabe uma peça em cada lugar.
enum Lugar { vestido, blusa, baixo, casaco, sapato, cabeca, rosto, pescoco, mao }

/// Abas do guarda-roupa.
enum Gaveta {
  vestidos('👗', [Lugar.vestido]),
  blusas('👚', [Lugar.blusa]),
  baixos('👖', [Lugar.baixo]),
  casacos('🧥', [Lugar.casaco]),
  sapatos('👟', [Lugar.sapato]),
  cabeca('🎀', [Lugar.cabeca]),
  extras('👜', [Lugar.rosto, Lugar.pescoco, Lugar.mao]);

  final String icone;
  final List<Lugar> lugares;
  const Gaveta(this.icone, this.lugares);
  List<Peca> get pecas => [for (final p in Peca.values) if (lugares.contains(p.lugar)) p];
}

/// Peças do guarda-roupa, com a cor em que aparecem na primeira vez.
/// O nome é usado nos looks salvos: não renomear.
enum Peca {
  rodado(Lugar.vestido, 0),
  longo(Lugar.vestido, 5),
  tutu(Lugar.vestido, 1),
  jardineira(Lugar.vestido, 7),
  maio(Lugar.vestido, 6),
  pijama(Lugar.vestido, 4),
  camiseta(Lugar.blusa, 3),
  regata(Lugar.blusa, 2),
  camisa(Lugar.blusa, 10),
  sueter(Lugar.blusa, 2),
  moletom(Lugar.blusa, 5),
  bata(Lugar.blusa, 1),
  saiaRodada(Lugar.baixo, 0),
  saiaReta(Lugar.baixo, 7),
  short(Lugar.baixo, 6),
  calca(Lugar.baixo, 7),
  legging(Lugar.baixo, 11),
  pantalona(Lugar.baixo, 5),
  jaqueta(Lugar.casaco, 7),
  sobretudo(Lugar.casaco, 9),
  capaChuva(Lugar.casaco, 3),
  cardiga(Lugar.casaco, 4),
  tenis(Lugar.sapato, 2),
  sapatilha(Lugar.sapato, 0),
  sandalia(Lugar.sapato, 9),
  bota(Lugar.sapato, 9),
  galocha(Lugar.sapato, 3),
  patins(Lugar.sapato, 6),
  laco(Lugar.cabeca, 0),
  coroa(Lugar.cabeca, 3),
  bone(Lugar.cabeca, 1),
  chapeuSol(Lugar.cabeca, 3),
  gorro(Lugar.cabeca, 2),
  flores(Lugar.cabeca, 0),
  chapeuFesta(Lugar.cabeca, 5),
  oculosSol(Lugar.rosto, 11),
  oculos(Lugar.rosto, 1),
  cachecol(Lugar.pescoco, 1),
  colar(Lugar.pescoco, 3),
  guardaChuva(Lugar.mao, 6),
  bolsa(Lugar.mao, 0),
  balao(Lugar.mao, 1),
  varinha(Lugar.mao, 3);

  final Lugar lugar;
  final int corInicial;
  const Peca(this.lugar, this.corInicial);
  String get chave => 'peca_$name';
  bool get estampavel => lugar.index <= Lugar.casaco.index;
}

const coresRoupa = [
  Color(0xFFFF7EB6), Color(0xFFE8505B), Color(0xFFFF9F43), Color(0xFFFFC93C),
  Color(0xFF8FD8B5), Color(0xFF8B7CF6), Color(0xFF3FB4E8), Color(0xFF3D6FC4),
  Color(0xFF4AA957), Color(0xFF9A6A45), Color(0xFFFFFFFF), Color(0xFF4A4458),
];

enum Estampa { liso, bolinhas, listras, xadrez, coracoes, estrelas }

enum Personagem {
  luna('Luna'),
  maya('Maya'),
  sofi('Sofi');

  final String nome;
  const Personagem(this.nome);
}

/// Uma peça vestida, com cor e estampa.
class Vestida {
  final Peca peca;
  final int cor;
  final Estampa estampa;
  const Vestida(this.peca, this.cor, [this.estampa = Estampa.liso]);
  Vestida com({int? cor, Estampa? estampa}) => Vestida(peca, cor ?? this.cor, estampa ?? this.estampa);
}

/// A personagem e tudo o que ela veste. Nunca muda: cada troca devolve outro look.
class Look {
  final Personagem quem;
  final Map<Lugar, Vestida> roupa;
  const Look(this.quem, this.roupa);

  static const inicial = Look(Personagem.luna, {
    Lugar.blusa: Vestida(Peca.camiseta, 10, Estampa.coracoes),
    Lugar.baixo: Vestida(Peca.saiaRodada, 0),
    Lugar.sapato: Vestida(Peca.tenis, 5),
  });

  bool usa(Peca p) => roupa[p.lugar]?.peca == p;

  Look trocarQuem(Personagem p) => Look(p, roupa);

  Look vestir(Vestida v) {
    final r = {...roupa, v.peca.lugar: v};
    // Vestido ocupa o lugar da blusa e da parte de baixo, e vice-versa.
    if (v.peca.lugar == Lugar.vestido) r..remove(Lugar.blusa)..remove(Lugar.baixo);
    if (v.peca.lugar == Lugar.blusa || v.peca.lugar == Lugar.baixo) r.remove(Lugar.vestido);
    return Look(quem, r);
  }

  Look tirar(Lugar l) => Look(quem, {...roupa}..remove(l));

  Map<String, Object> toJson() => {
        'q': quem.name,
        'r': [for (final v in roupa.values) [v.peca.name, v.cor, v.estampa.name]],
      };

  /// Lê um look salvo; peça que não existe mais é ignorada.
  static Look? ler(Object? d) {
    if (d is! Map) return null;
    final quem = Personagem.values.asNameMap()[d['q']];
    final lista = d['r'];
    if (quem == null || lista is! List) return null;
    var look = Look(quem, const {});
    for (final v in lista) {
      if (v is! List || v.length != 3) continue;
      final p = Peca.values.asNameMap()[v[0]], cor = v[1], e = Estampa.values.asNameMap()[v[2]];
      if (p == null || e == null || cor is! int || cor < 0 || cor >= coresRoupa.length) continue;
      look = look.vestir(Vestida(p, cor, e));
    }
    return look;
  }
}

/// Pedido de um desafio: cada item aceita qualquer uma das peças da lista.
class Desafio {
  final String id, icone;
  final List<List<Peca>> pede;
  const Desafio(this.id, this.icone, this.pede);
  bool tem(int i, Look l) => pede[i].any(l.usa);
  bool cumprido(Look l) => [for (var i = 0; i < pede.length; i++) i].every((i) => tem(i, l));
}

const desafios = [
  Desafio('chuva', '🌧️', [[Peca.guardaChuva], [Peca.galocha]]),
  Desafio('praia', '🏖️', [[Peca.maio], [Peca.chapeuSol]]),
  Desafio('festa', '🎂', [[Peca.chapeuFesta], [Peca.balao]]),
  Desafio('frio', '⛄', [[Peca.gorro], [Peca.cachecol]]),
  Desafio('dormir', '🌙', [[Peca.pijama]]),
  Desafio('castelo', '🏰', [[Peca.coroa], [Peca.longo]]),
  Desafio('bale', '🩰', [[Peca.tutu], [Peca.sapatilha]]),
  Desafio('esporte', '🏃‍♀️', [[Peca.tenis], [Peca.short, Peca.legging]]),
  Desafio('horta', '🥕', [[Peca.jardineira], [Peca.bota, Peca.galocha]]),
  Desafio('parque', '🛼', [[Peca.patins], [Peca.oculosSol]]),
];

/// Looks guardados e desafios feitos. Fica só no aparelho.
class Atelie {
  static const maximo = 24;

  static List<Look> looks() {
    try {
      return [
        for (final d in jsonDecode(Store.prefs.getString('moda_looks') ?? '[]') as List)
          ?Look.ler(d),
      ];
    } catch (_) {
      return []; // dados estragados não travam o jogo
    }
  }

  static void _salvar(List<Look> l) =>
      Store.prefs.setString('moda_looks', jsonEncode([for (final x in l) x.toJson()]));

  /// Guarda no começo do álbum. Devolve false se o álbum está cheio.
  static bool guardar(Look l) {
    final todos = looks();
    if (todos.length >= maximo) return false;
    _salvar([l, ...todos]);
    return true;
  }

  static void excluir(int i) {
    _salvar(looks()..removeAt(i));
  }

  static bool feito(String desafio) => Store.prefs.getBool('moda_d_$desafio') ?? false;
  static int get feitos => desafios.where((d) => feito(d.id)).length;

  /// Marca o desafio e diz se foi a primeira vez.
  static bool concluir(String desafio) {
    if (feito(desafio)) return false;
    Store.prefs.setBool('moda_d_$desafio', true);
    return true;
  }

  /// Quem aparece no quartinho: a escolhida ou, sem escolha, o último look guardado.
  static Look doQuarto() {
    try {
      final l = Look.ler(jsonDecode(Store.prefs.getString('moda_quarto') ?? 'null'));
      if (l != null) return l;
    } catch (_) {}
    return looks().firstOrNull ?? Look.inicial;
  }

  static void levarAoQuarto(Look l) => Store.prefs.setString('moda_quarto', jsonEncode(l.toJson()));
}
