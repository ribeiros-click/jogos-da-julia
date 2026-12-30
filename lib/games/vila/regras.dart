import 'dart:convert';
import 'dart:math';

import '../../i18n.dart';

const colunasVila = 7, linhasVila = 8, moedasIniciais = 120;

class Construcao {
  final String id, placa; // placa: o desenho na fachada
  final int preco, parede, telhado;
  const Construcao(this.id, this.placa, this.preco, this.parede, this.telhado);
  String get nome => tr('vil_$id');
  bool get casa => id.startsWith('casa_');
  bool get enfeite => parede == 0;
}

const construcoes = [
  Construcao('casa_rosa', '', 30, 0xFFFFD9E6, 0xFFD9478A),
  Construcao('casa_azul', '', 30, 0xFFD7F0FF, 0xFF2B7CC0),
  Construcao('casa_verde', '', 30, 0xFFDFF5E3, 0xFF2F9E5B),
  Construcao('casa_amarela', '', 30, 0xFFFFF2CC, 0xFFD59A17),
  Construcao('padaria', '🥐', 50, 0xFFFFF2CC, 0xFFE07B1A),
  Construcao('correio', '✉️', 50, 0xFFE2DCFF, 0xFF6658C8),
  Construcao('flores', '🌷', 55, 0xFFDFF5E3, 0xFF2F9E5B),
  Construcao('sorvete', '🍦', 60, 0xFFFFE3D6, 0xFFF0626E),
  Construcao('atelie', '🎨', 60, 0xFFFFF2CC, 0xFFC04A85),
  Construcao('mercado', '🍎', 65, 0xFFFFE3D6, 0xFFC23F36),
  Construcao('pizzaria', '🍕', 70, 0xFFFFF2CC, 0xFFC23F36),
  Construcao('biblioteca', '📚', 70, 0xFFE2DCFF, 0xFF5A4BC4),
  Construcao('brinquedo', '🧸', 75, 0xFFFFD9E6, 0xFF6658C8),
  Construcao('parque', '🎠', 75, 0xFFD7F0FF, 0xFFE07B1A),
  Construcao('piscina', '🏊', 80, 0xFFD7F0FF, 0xFF1F96A8),
  Construcao('bombeiro', '🚒', 85, 0xFFFFE3D6, 0xFFC23F36),
  Construcao('saude', '🩺', 90, 0xFFFFFFFF, 0xFF2F9E9A),
  Construcao('escola', '✏️', 90, 0xFFFFF2CC, 0xFF2B7CC0),
  Construcao('cinema', '🎬', 95, 0xFFE2DCFF, 0xFF4A2C5A),
  Construcao('teatro', '🎭', 100, 0xFFFFD9E6, 0xFF9A2F63),
  Construcao('museu', '🦕', 110, 0xFFF1EBDD, 0xFF8A5A3C),
  Construcao('estacao', '🚂', 120, 0xFFF1EBDD, 0xFF356F22),
  Construcao('observa', '🔭', 130, 0xFFE2DCFF, 0xFF2E2A6B),
  Construcao('castelo', '👑', 200, 0xFFEDE6F7, 0xFF8B7CF6),
  Construcao('caminho', '', 2, 0, 0),
  Construcao('arvore', '', 5, 0, 0),
  Construcao('flor', '', 5, 0, 0),
  Construcao('lago', '', 15, 0, 0),
];
final _porId = {for (final c in construcoes) c.id: c};
Construcao construcao(String id) => _porId[id]!;

enum TipoPedido { ter, perto, longe, quantos, falta, soma, vezes, divide }

/// Um pedido de morador. 'casa' vale para qualquer cor.
class Pedido {
  final String bicho, a, b;
  final TipoPedido tipo;
  final int n, m;
  const Pedido(this.bicho, this.tipo, this.a, {this.b = '', this.n = 0, this.m = 0});

  bool get conta => tipo.index >= TipoPedido.falta.index;

  int get resposta => switch (tipo) {
        TipoPedido.falta => n - m,
        TipoPedido.soma => n + m,
        TipoPedido.vezes => n * m,
        TipoPedido.divide => n ~/ m,
        _ => 0,
      };

  /// Três respostas possíveis, sempre na mesma ordem para o mesmo pedido.
  List<int> get opcoes {
    final r = resposta, d = r >= 20 ? 10 : (r > 3 ? 2 : 1);
    final l = [r, r + d, r > d ? r - d : r + 2 * d];
    final k = (n + m) % 3;
    return [...l.sublist(k), ...l.sublist(0, k)];
  }

  String get texto => switch (tipo) {
        TipoPedido.ter => tr('vil_ter', {'a': tr('vil_a_$a')}),
        TipoPedido.perto || TipoPedido.longe => tr('vil_${tipo.name}', {'a': tr('vil_a_$a'), 'b': tr('vil_a_$b')}),
        TipoPedido.quantos => tr('vil_quantos', {'n': n, 'a': tr('vil_p_$a')}),
        TipoPedido.falta => tr('vil_c_falta', {'a': tr('vil_a_$a'), 'x': n, 'y': m}),
        TipoPedido.soma => tr('vil_c_soma', {'a': tr('vil_a_$a'), 'b': tr('vil_a_$b'), 'x': n, 'y': m}),
        TipoPedido.vezes || TipoPedido.divide => tr('vil_c_${tipo.name}', {'x': n, 'y': m}),
      };

  static int _preco(String id) => id == 'casa' ? 30 : construcao(id).preco;

  /// Paga o que foi pedido e ainda sobra um pouco.
  int get premio => conta ? 25 : 20 + (tipo == TipoPedido.quantos ? _preco(a) * n ~/ 2 : _preco(a));
}

const _t = TipoPedido.ter, _p = TipoPedido.perto, _l = TipoPedido.longe, _q = TipoPedido.quantos;
const pedidos = [
  Pedido('🐰', _t, 'casa'),
  Pedido('🐻', _q, 'arvore', n: 3),
  Pedido('🐰', _p, 'casa', b: 'lago'),
  Pedido('🦊', TipoPedido.falta, 'padaria', n: 50, m: 35),
  Pedido('🐻', _t, 'padaria'),
  Pedido('🐱', _q, 'casa', n: 3),
  Pedido('🐼', _p, 'casa', b: 'padaria'),
  Pedido('🐷', _q, 'caminho', n: 6),
  Pedido('🐸', TipoPedido.vezes, 'arvore', n: 5, m: 4),
  Pedido('🐵', _t, 'correio'),
  Pedido('🐱', _p, 'flor', b: 'casa'),
  Pedido('🦊', _t, 'flores'),
  Pedido('🐰', TipoPedido.soma, 'correio', b: 'padaria', n: 50, m: 50),
  Pedido('🐸', _t, 'sorvete'),
  Pedido('🐼', _p, 'sorvete', b: 'lago'),
  Pedido('🐵', _p, 'atelie', b: 'flor'),
  Pedido('🐷', TipoPedido.divide, '', n: 12, m: 3),
  Pedido('🐻', _t, 'mercado'),
  Pedido('🐱', _q, 'casa', n: 5),
  Pedido('🦊', _p, 'biblioteca', b: 'arvore'),
  Pedido('🐰', TipoPedido.falta, 'pizzaria', n: 70, m: 42),
  Pedido('🐷', _t, 'pizzaria'),
  Pedido('🐸', _p, 'parque', b: 'casa'),
  Pedido('🐼', _l, 'biblioteca', b: 'parque'),
  Pedido('🐵', _t, 'brinquedo'),
  Pedido('🐻', TipoPedido.soma, 'mercado', b: 'brinquedo', n: 65, m: 75),
  Pedido('🐸', _t, 'piscina'),
  Pedido('🐱', _q, 'flor', n: 6),
  Pedido('🐷', _t, 'bombeiro'),
  Pedido('🐰', _p, 'saude', b: 'casa'),
  Pedido('🦊', TipoPedido.vezes, 'arvore', n: 5, m: 9),
  Pedido('🐼', _p, 'escola', b: 'biblioteca'),
  Pedido('🐵', _t, 'cinema'),
  Pedido('🐻', _p, 'teatro', b: 'atelie'),
  Pedido('🐷', TipoPedido.divide, '', n: 24, m: 4),
  Pedido('🐸', _p, 'museu', b: 'escola'),
  Pedido('🐱', _l, 'estacao', b: 'saude'),
  Pedido('🦊', _q, 'arvore', n: 8),
  Pedido('🐼', _l, 'observa', b: 'cinema'),
  Pedido('🐰', _p, 'castelo', b: 'lago'),
];

class Vila {
  /// Começa com um caminho e um pouco de verde, para não parecer vazia.
  final List<String> grade = List.filled(colunasVila * linhasVila, '')
    ..fillRange(29, 34, 'caminho')
    ..[5] = 'arvore'
    ..[43] = 'arvore'
    ..[50] = 'flor';
  int moedas = moedasIniciais;
  final Set<int> feitos = {};
  int extras = 0; // continhas depois dos 40 pedidos

  /// Os três pedidos à vista, na ordem. Depois de todos, uma conta nova por vez.
  List<Pedido> get abertos {
    final l = [for (var i = 0; i < pedidos.length; i++) if (!feitos.contains(i)) pedidos[i]].take(3).toList();
    return l.isEmpty ? [_contaExtra] : l;
  }

  Pedido get _contaExtra {
    final k = extras, bicho = pedidos[k % 8].bicho, c = construcoes[4 + k * 7 % 20], d = construcoes[4 + (k * 3 + 1) % 20];
    return switch (k % 4) {
      0 => Pedido(bicho, TipoPedido.falta, c.id, n: c.preco, m: 5 + k * 13 % (c.preco - 10)),
      1 => Pedido(bicho, TipoPedido.vezes, 'arvore', n: 5, m: 3 + k * 5 % 8),
      2 => Pedido(bicho, TipoPedido.soma, c.id, b: d.id, n: c.preco, m: d.preco),
      _ => Pedido(bicho, TipoPedido.divide, '', n: (2 + k % 4) * (3 + k % 5), m: 2 + k % 4),
    };
  }

  bool _eh(int casa, String id) => id == 'casa' ? grade[casa].startsWith('casa_') : grade[casa] == id;
  List<int> _onde(String id) => [for (var i = 0; i < grade.length; i++) if (_eh(i, id)) i];
  static int distancia(int a, int b) =>
      max((a % colunasVila - b % colunasVila).abs(), (a ~/ colunasVila - b ~/ colunasVila).abs());

  bool atendido(Pedido p) => switch (p.tipo) {
        TipoPedido.ter => _onde(p.a).isNotEmpty,
        TipoPedido.perto => _onde(p.a).any((x) => _onde(p.b).any((y) => distancia(x, y) == 1)),
        TipoPedido.longe => _onde(p.b).isNotEmpty && _onde(p.a).any((x) => _onde(p.b).every((y) => distancia(x, y) >= 3)),
        TipoPedido.quantos => _onde(p.a).length >= p.n,
        _ => false,
      };

  bool construir(int casa, String id) {
    final preco = construcao(id).preco;
    if (grade[casa].isNotEmpty || moedas < preco) return false;
    grade[casa] = id;
    moedas -= preco;
    return true;
  }

  bool mudar(int de, int para) {
    if (grade[de].isEmpty || grade[para].isNotEmpty) return false;
    grade[para] = grade[de];
    grade[de] = '';
    return true;
  }

  /// Devolver paga o preço inteiro: experimentar não custa nada.
  void devolver(int casa) {
    if (grade[casa].isEmpty) return;
    moedas += construcao(grade[casa]).preco;
    grade[casa] = '';
  }

  /// Conclui o pedido; nas contas, [resposta] precisa estar certa.
  bool entregar(Pedido p, [int? resposta]) {
    if (p.conta ? resposta != p.resposta : !atendido(p)) return false;
    final i = pedidos.indexOf(p);
    i < 0 ? extras++ : feitos.add(i);
    moedas += p.premio;
    return true;
  }

  String get texto => jsonEncode({'m': moedas, 'g': grade, 'f': feitos.toList(), 'e': extras});

  static Vila deTexto(String? s) {
    try {
      final d = jsonDecode(s!) as Map<String, dynamic>, v = Vila();
      final g = (d['g'] as List).cast<String>(), f = (d['f'] as List).cast<int>(), m = d['m'] as int, e = d['e'] as int;
      if (g.length != v.grade.length || g.any((x) => x.isNotEmpty && !_porId.containsKey(x))) return v;
      if (m < 0 || e < 0 || f.any((i) => i < 0 || i >= pedidos.length)) return v;
      v.grade.setAll(0, g);
      v
        ..moedas = m
        ..extras = e
        ..feitos.addAll(f);
      return v;
    } catch (_) {
      return Vila(); // primeira vez ou dados estragados
    }
  }
}
