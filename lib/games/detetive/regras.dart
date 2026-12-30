import '../../i18n.dart';
import '../blocos/regras.dart' show Sorteio;

const casosDetetive = 30, casosPorNivel = 10;
const bichos = ['🐱', '🐻', '🐰', '🦊', '🐼', '🐷', '🐸', '🐵'];
const lugares = ['🍳', '🌳', '🏖️', '📚'], horas = ['🐓', '☀️', '🌙'];
const objetos = [
  '🎂', '🎈', '⚽', '📖', '🌷', '🍦', '🧸', '🪁', '☂️', '🍕', //
  '🎸', '🔑', '🎨', '🚲', '🎁', '🍪', '🗺️', '🔦', '⏰', '👑',
  '⛵', '📷', '🏆', '🌱', '🔭', '🥁', '🔔', '💎', '🚀', '🎩',
];

class Suspeito {
  final int bicho, cachecol, lugar, hora; // cachecol 0 é nenhum
  final bool chapeu, oculos;
  const Suspeito(this.bicho, this.chapeu, this.oculos, this.cachecol, this.lugar, this.hora);
  bool usa(int i) => switch (i) { 0 => chapeu, 1 => oculos, _ => cachecol > 0 };
  (bool, bool, int, int, int) get jeito => (chapeu, oculos, cachecol, lugar, hora);
}

enum TipoPista { usa, nao, cor, ncor, em, nem, ou, foi, nfoi, se }

class Pista {
  final TipoPista tipo;
  final int a, b;
  const Pista(this.tipo, this.a, [this.b = 0]);

  bool combina(Suspeito s) => switch (tipo) {
        TipoPista.usa => s.usa(a),
        TipoPista.nao => !s.usa(a),
        TipoPista.cor => s.cachecol == a,
        TipoPista.ncor => s.cachecol != a,
        TipoPista.em => s.lugar == a,
        TipoPista.nem => s.lugar != a,
        TipoPista.ou => s.lugar == a || s.lugar == b,
        TipoPista.foi => s.hora == a,
        TipoPista.nfoi => s.hora != a,
        TipoPista.se => s.lugar != a || s.hora == b,
      };

  String get texto => switch (tipo) {
        TipoPista.usa || TipoPista.nao || TipoPista.cor || TipoPista.ncor => tr('det_${tipo.name}_$a'),
        TipoPista.em || TipoPista.nem => tr('det_${tipo.name}', {'a': tr('det_lugar_$a')}),
        TipoPista.ou => tr('det_ou', {'a': tr('det_lugar_$a'), 'b': tr('det_lugar_$b')}),
        TipoPista.foi || TipoPista.nfoi => tr('det_${tipo.name}', {'a': tr('det_hora_$a')}),
        TipoPista.se => tr('det_se', {'a': tr('det_lugar_$a'), 'b': tr('det_hora_$b')}),
      };
}

class Caso {
  final int numero, culpado; // posição na lista
  final List<Suspeito> suspeitos;
  final List<Pista> pistas;
  const Caso(this.numero, this.suspeitos, this.culpado, this.pistas);

  /// 0 aprendiz, 1 detetive, 2 mestre.
  int get nivel => (numero - 1) ~/ casosPorNivel;
  bool get mestre => nivel == 2;

  Iterable<int> restam(Iterable<Pista> p) =>
      [for (var i = 0; i < suspeitos.length; i++) if (p.every((x) => x.combina(suspeitos[i]))) i];

  /// A primeira pista que não combina com o suspeito [i], ou -1.
  int pistaContra(int i) => pistas.indexWhere((p) => !p.combina(suspeitos[i]));
}

List<Pista> _possiveis(int nivel) => [
      for (var i = 0; i < 3; i++) Pista(TipoPista.usa, i),
      if (nivel > 0) for (var i = 0; i < 3; i++) Pista(TipoPista.nao, i),
      for (var c = 1; c < 4; c++) Pista(TipoPista.cor, c),
      if (nivel > 0) for (var c = 1; c < 4; c++) Pista(TipoPista.ncor, c),
      if (nivel > 1) ...[
        for (var l = 0; l < 4; l++) Pista(TipoPista.nem, l),
        for (var l = 0; l < 4; l++) for (var m = l + 1; m < 4; m++) Pista(TipoPista.ou, l, m),
        for (var h = 0; h < 3; h++) Pista(TipoPista.nfoi, h),
        for (var l = 0; l < 4; l++) for (var h = 0; h < 3; h++) Pista(TipoPista.se, l, h),
      ],
    ];

/// O caso [n] é sempre o mesmo, em qualquer aparelho. As pistas deixam um só
/// suspeito e nenhuma sobra: sem qualquer uma delas ficaria mais de um.
Caso casoDetetive(int n) {
  final nivel = (n - 1) ~/ casosPorNivel, quantos = const [4, 6, 8][nivel];
  final passo = (n - 1) % casosPorNivel;
  final alvo = nivel == 0 ? (passo < 4 ? 2 : 3) : nivel == 1 ? (passo < 5 ? 3 : 4) : (passo < 5 ? 4 : 5);
  for (var tentativa = 0;; tentativa++) {
    final s = Sorteio(n * 7919 + tentativa * 104729 + 17);
    List<T> embaralhar<T>(List<T> l) {
      for (var i = l.length - 1; i > 0; i--) {
        final j = s.ate(i + 1), x = l[i];
        l[i] = l[j];
        l[j] = x;
      }
      return l;
    }

    final quem = embaralhar([for (var i = 0; i < 8; i++) i]).take(quantos).toList();
    final gente = [
      for (final b in quem)
        Suspeito(b, s.ate(2) == 0, s.ate(2) == 0, s.ate(5) < 2 ? 0 : 1 + s.ate(3), nivel == 2 ? s.ate(4) : 0, nivel == 2 ? s.ate(3) : 0),
    ];
    if (gente.map((x) => x.jeito).toSet().length != quantos) continue;
    final culpado = s.ate(quantos);
    final livres = embaralhar(_possiveis(nivel).where((p) => p.combina(gente[culpado])).toList());
    final pistas = <Pista>[], caso = Caso(n, gente, culpado, pistas);
    var restam = quantos;
    for (final p in livres) {
      final r = caso.restam([...pistas, p]).length;
      if (r == restam) continue;
      // só uma pista "se" por caso, e cada uma fala de algo diferente
      if (p.tipo == TipoPista.se && pistas.any((x) => x.tipo == TipoPista.se)) continue;
      pistas.add(p);
      restam = r;
      if (r == 1) break;
    }
    if (restam != 1 || pistas.length != alvo) continue;
    if (pistas.any((p) => caso.restam(pistas.where((x) => x != p)).length == 1)) continue;
    if (nivel == 1 && !pistas.any((p) => p.tipo == TipoPista.nao || p.tipo == TipoPista.ncor)) continue;
    if (nivel == 2 && (!pistas.any((p) => p.tipo == TipoPista.nfoi || p.tipo == TipoPista.se) || !pistas.any((p) => const [TipoPista.nem, TipoPista.ou, TipoPista.se].contains(p.tipo)))) continue;
    return caso;
  }
}
