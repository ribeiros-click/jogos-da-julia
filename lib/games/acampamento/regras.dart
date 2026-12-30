import 'dart:convert';
import 'dart:math';

const jornadas = 3, noites = 10, acoesPorDia = 12, horas = 4, colheitas = 4;
const fogoInicial = 4, fogoMaximo = 10, fogoPorLenha = 2;
const recursos = ['🪵', '🍓', '🌿', '🪨'];

/// Um lugar rende [quanto] do [recurso]; [receita] é o que precisa montar antes (-1: aberto).
class Lugar {
  final String icone;
  final int recurso, quanto, receita;
  const Lugar(this.icone, this.recurso, this.quanto, [this.receita = -1]);
}

const lugaresPorJornada = 7;
const lugares = [
  // bosque
  Lugar('🌲', 0, 2), Lugar('🫐', 1, 2), Lugar('🌿', 2, 2), //
  Lugar('🍎', 1, 3, 0), Lugar('🪵', 0, 3, 1), Lugar('🕳️', 3, 2, 2), Lugar('🍓', 1, 4, 3),
  // lago
  Lugar('🏞️', 0, 2), Lugar('🍇', 1, 2), Lugar('🌾', 2, 2), //
  Lugar('🌧️', 2, 3, 4), Lugar('🌳', 0, 3, 5), Lugar('🪷', 3, 2, 6), Lugar('🏝️', 1, 4, 7),
  // montanha
  Lugar('⛰️', 0, 2), Lugar('🍒', 1, 2), Lugar('🪨', 3, 2), //
  Lugar('🥾', 2, 2, 8), Lugar('❄️', 0, 3, 9), Lugar('🌄', 3, 3, 10), Lugar('🏔️', 1, 4, 11),
];

class Receita {
  final String icone;
  final List<int> custo; // na ordem de [recursos]
  const Receita(this.icone, this.custo);
}

const receitasPorJornada = 4;
const receitas = [
  Receita('🧺', [0, 0, 2, 0]), Receita('🛒', [2, 0, 2, 0]), Receita('🏮', [2, 0, 3, 0]), Receita('🌉', [3, 0, 0, 3]), //
  Receita('🧥', [0, 0, 4, 0]), Receita('🪜', [4, 0, 2, 0]), Receita('👢', [1, 0, 3, 0]), Receita('🛶', [4, 0, 0, 2]), //
  Receita('🧭', [0, 0, 0, 3]), Receita('🧣', [0, 0, 4, 0]), Receita('🪢', [0, 0, 4, 0]), Receita('🔭', [3, 0, 0, 4]),
];
const capaDeChuva = 4, manta = 9;

const visitas = [
  '🐿️', '🦔', '🦌', '🐰', '🦊', '🐦', '🐭', '🦉', '🦡', '🐻', //
  '🐸', '🦆', '🐢', '🦫', '🦦', '🦢', '🐌', '🐞', '🦩', '🐴',
  '🐐', '🐑', '🦙', '🦅', '🐮', '🐼', '🐨', '🦘', '🦚', '🦄',
];

/// 0 calma, 1 fria, 2 chuva.
const _tempo = [
  [0, 0, 1, 0, 1, 0, 1, 0, 1, 0],
  [0, 2, 0, 1, 2, 0, 2, 1, 2, 0],
  [1, 0, 2, 1, 0, 1, 2, 1, 1, 0],
];

enum Fim { segue, apagou, amanheceu }

class Acampamento {
  final int jornada;
  int noite = 1, acoes = acoesPorDia, onde = -1; // onde -1: no acampamento
  List<int> tem = [2, 2, 0, 0];
  final montadas = <int>{};
  final amigos = <int>[];
  final estrelas = <int>[]; // uma por noite passada
  Map<int, int> colhidos = {};
  bool anoiteceu = false, sopa = false;
  int fogo = fogoInicial, hora = 0, menorFogo = fogoInicial;
  bool fogoBaixou = false; // na última noite
  int? presente; // recurso que um amigo trouxe de manhã
  late String _manha; // como o dia começou

  Acampamento(this.jornada) {
    _manha = _guardar();
  }

  bool get acabou => noite > noites;
  int get tempo => _tempo[jornada][min(noite, noites) - 1];
  int get visita => jornada * noites + (acabou ? noites : noite) - 1;
  bool get protegida => tempo == 1 && montadas.contains(manta) || tempo == 2 && montadas.contains(capaDeChuva);

  /// Quanto a fogueira baixa por hora nesta noite.
  int get queda {
    if (tempo == 0 || protegida) return 2;
    return jornada == 1 && noite >= 7 || jornada == 2 && noite >= 4 ? 4 : 3;
  }

  int get custoSopa => 2 + amigos.length ~/ 3;

  /// Lenha para a fogueira ficar alta a noite toda.
  int get lenhaIdeal => ((queda * horas + 3 - fogoInicial) / fogoPorLenha).ceil();

  List<int> get lugaresDaqui => [for (var i = 0; i < lugaresPorJornada; i++) jornada * lugaresPorJornada + i];
  List<int> get receitasDaqui => [for (var i = 0; i < receitasPorJornada; i++) jornada * receitasPorJornada + i];
  bool aberto(int l) => lugares[l].receita < 0 || montadas.contains(lugares[l].receita);
  int resta(int l) => colheitas - (colhidos[l] ?? 0);

  bool ir(int l) {
    if (anoiteceu || acoes == 0 || l == onde || !aberto(l)) return false;
    onde = l;
    acoes--;
    return true;
  }

  bool colher() {
    if (anoiteceu || acoes == 0 || onde < 0 || resta(onde) == 0) return false;
    acoes--;
    colhidos[onde] = (colhidos[onde] ?? 0) + 1;
    tem[lugares[onde].recurso] += lugares[onde].quanto;
    return true;
  }

  bool podeMontar(int r) => !montadas.contains(r) && [for (var i = 0; i < 4; i++) tem[i] >= receitas[r].custo[i]].every((x) => x);

  bool montar(int r) {
    if (anoiteceu || acoes == 0 || !podeMontar(r)) return false;
    acoes--;
    for (var i = 0; i < 4; i++) {
      tem[i] -= receitas[r].custo[i];
    }
    montadas.add(r);
    return true;
  }

  void anoitecer() {
    if (anoiteceu || acabou) return;
    anoiteceu = true;
    onde = -1;
    fogo = menorFogo = fogoInicial;
    hora = 0;
    sopa = false;
  }

  bool get chegou => hora > 0;

  bool porLenha() {
    if (!anoiteceu || tem[0] == 0 || fogo + fogoPorLenha > fogoMaximo) return false;
    tem[0]--;
    fogo += fogoPorLenha;
    return true;
  }

  bool fazerSopa() {
    if (!anoiteceu || !chegou || sopa || tem[1] < custoSopa) return false;
    tem[1] -= custoSopa;
    sopa = true;
    return true;
  }

  /// Passa uma hora. Se apagar, o dia volta ao começo.
  Fim esperar() {
    if (!anoiteceu) return Fim.segue;
    fogo -= queda;
    if (fogo <= 0) {
      _ler(jsonDecode(_manha) as Map<String, dynamic>);
      return Fim.apagou;
    }
    menorFogo = min(menorFogo, fogo);
    if (++hora < horas) return Fim.segue;
    estrelas.add(1 + (sopa ? 1 : 0) + (menorFogo >= 3 ? 1 : 0));
    fogoBaixou = menorFogo < 3;
    if (sopa) amigos.add(visita);
    noite++;
    anoiteceu = false;
    sopa = false;
    fogo = menorFogo = fogoInicial;
    hora = 0;
    acoes = acoesPorDia;
    colhidos = {};
    presente = null;
    if (amigos.isNotEmpty && !acabou) {
      presente = noite % 4;
      tem[presente!]++;
    }
    _manha = _guardar();
    return Fim.amanheceu;
  }

  String _guardar() => jsonEncode({'n': noite, 't': tem, 'r': montadas.toList(), 'a': amigos, 'e': estrelas, 'p': presente});

  void _ler(Map<String, dynamic> d) {
    List<int> l(String k) => (d[k] as List).cast<int>().toList();
    noite = d['n'] as int;
    tem = l('t');
    montadas
      ..clear()
      ..addAll(l('r'));
    amigos
      ..clear()
      ..addAll(l('a'));
    estrelas
      ..clear()
      ..addAll(l('e'));
    presente = d['p'] as int?;
    acoes = acoesPorDia;
    onde = -1;
    colhidos = {};
    anoiteceu = false;
    sopa = false;
    fogo = menorFogo = fogoInicial;
    hora = 0;
  }

  /// Guarda o dia inteiro: a manhã e o que já foi feito desde então.
  String get texto => jsonEncode({
        'm': _manha,
        'h': _guardar(),
        'ac': acoes,
        'o': onde,
        'c': {for (final e in colhidos.entries) '${e.key}': e.value},
        'nt': anoiteceu,
        's': sopa,
        'f': [fogo, hora, menorFogo],
      });

  static Acampamento deTexto(int jornada, String? s) {
    try {
      final d = jsonDecode(s!) as Map<String, dynamic>, a = Acampamento(jornada);
      a._ler(jsonDecode(d['m'] as String) as Map<String, dynamic>);
      if (!a._valido) return Acampamento(jornada);
      a._manha = d['m'] as String;
      a._ler(jsonDecode(d['h'] as String) as Map<String, dynamic>);
      a.acoes = d['ac'] as int;
      a.onde = d['o'] as int;
      a.colhidos = {for (final e in (d['c'] as Map<String, dynamic>).entries) int.parse(e.key): e.value as int};
      a.anoiteceu = d['nt'] as bool;
      a.sopa = d['s'] as bool;
      final f = (d['f'] as List).cast<int>();
      a.fogo = f[0];
      a.hora = f[1];
      a.menorFogo = f[2];
      return a._valido ? a : Acampamento(jornada);
    } catch (_) {
      return Acampamento(jornada); // primeira vez ou dados estragados
    }
  }

  bool get _valido {
    final meus = lugaresDaqui, minhas = receitasDaqui;
    return noite >= 1 &&
        noite <= noites + 1 &&
        estrelas.length == noite - 1 &&
        estrelas.every((e) => e >= 1 && e <= 3) &&
        tem.length == 4 &&
        tem.every((x) => x >= 0) &&
        montadas.every(minhas.contains) &&
        amigos.length < noite &&
        amigos.every((v) => v ~/ noites == jornada && v >= 0) &&
        (presente == null || presente! >= 0 && presente! < 4) &&
        acoes >= 0 &&
        acoes <= acoesPorDia &&
        (onde == -1 || meus.contains(onde)) &&
        colhidos.entries.every((e) => meus.contains(e.key) && e.value >= 0 && e.value <= colheitas) &&
        fogo > 0 &&
        fogo <= fogoMaximo &&
        hora >= 0 &&
        hora < horas;
  }
}
