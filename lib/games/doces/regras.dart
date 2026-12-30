import 'dart:math';

import '../blocos/regras.dart' show Sorteio;

const colunas = 8, linhas = 11, fasesDoces = 30;

/// Formatos de até três doces, cada um com suas casas (x, y) sem girar.
const formatos = <List<(int, int)>>[
  [(0, 0)],
  [(0, 0), (1, 0)],
  [(0, 0), (1, 0), (2, 0)],
  [(0, 0), (1, 0), (1, 1)],
];

class Doce {
  final int formato, cor; // cor de 1 a 5
  const Doce(this.formato, this.cor);

  /// As casas depois de [giros] quartos de volta, encostadas no zero.
  List<(int, int)> casas(int giros) {
    var l = formatos[formato];
    for (var i = 0; i < giros % 4; i++) {
      l = [for (final (x, y) in l) (-y, x)];
    }
    final mx = l.map((c) => c.$1).reduce(min), my = l.map((c) => c.$2).reduce(min);
    return [for (final (x, y) in l) (x - mx, y - my)];
  }
}

class ChuvaDeDoces {
  final int fase; // 0 é o modo livre
  final Sorteio _s;
  final List<int> grade = List.filled(colunas * linhas, 0);
  late Doce atual, proximo;
  int x = 0, y = 0, giros = 0, feitas = 0, usados = 0;
  bool travou = false;

  ChuvaDeDoces(this.fase, [int? semente]) : _s = Sorteio(semente ?? fase * 6007 + 31) {
    // nas fases já há doces no chão, com um ou dois buracos por linha
    for (var l = linhas - restos; l < linhas; l++) {
      final a = _s.ate(colunas), b = _s.ate(3) == 0 ? _s.ate(colunas) : a;
      for (var c = 0; c < colunas; c++) {
        if (c != a && c != b) grade[l * colunas + c] = 1 + _s.ate(5);
      }
    }
    proximo = _sortear();
    _nova();
  }

  int get restos => fase == 0 ? 0 : min(5, (fase - 1) % 10 ~/ 2 + (fase - 1) ~/ 10);
  int get meta => fase == 0 ? 0 : 4 + (fase - 1) ~/ 3;
  bool get venceu => fase > 0 && feitas >= meta;
  bool get acabou => venceu || travou;

  /// Segundos entre uma casa e outra.
  double get ritmo => fase == 0 ? max(.3, .85 - feitas ~/ 8 * .06) : .9 - .5 * (fase - 1) / (fasesDoces - 1);

  int get _ideal => (meta * colunas / 2.3).ceil();
  int get para3 => (_ideal * 1.25).ceil() + 2;
  int get para2 => (_ideal * 1.7).ceil() + 4;
  int get estrelas => !venceu ? 0 : (usados <= para3 ? 3 : (usados <= para2 ? 2 : 1));

  Doce _sortear() {
    final n = _s.ate(20);
    return Doce(n < 3 ? 0 : (n < 8 ? 1 : (n < 13 ? 2 : 3)), 1 + _s.ate(5));
  }

  void _nova() {
    atual = proximo;
    proximo = _sortear();
    giros = 0;
    x = (colunas - 1) ~/ 2;
    y = 0;
    if (!cabe(x, y, giros)) travou = true;
  }

  bool cabe(int px, int py, int g) => atual.casas(g).every((c) {
        final a = px + c.$1, b = py + c.$2;
        return a >= 0 && a < colunas && b >= 0 && b < linhas && grade[b * colunas + a] == 0;
      });

  bool mover(int dx) {
    if (acabou || !cabe(x + dx, y, giros)) return false;
    x += dx;
    return true;
  }

  /// Gira; perto da parede ou de outro doce, dá um passinho para caber.
  bool girar() {
    if (acabou) return false;
    for (final (dx, dy) in const [(0, 0), (-1, 0), (1, 0), (-2, 0), (0, -1)]) {
      if (cabe(x + dx, y + dy, giros + 1)) {
        x += dx;
        y += dy;
        giros = (giros + 1) % 4;
        return true;
      }
    }
    return false;
  }

  /// Onde o doce vai parar se cair daqui.
  int get chao {
    var b = y;
    while (cabe(x, b + 1, giros)) {
      b++;
    }
    return b;
  }

  /// Desce uma casa. Devolve null enquanto cai, ou as linhas que sumiram ao pousar.
  List<int>? descer() {
    if (acabou) return null;
    if (cabe(x, y + 1, giros)) {
      y++;
      return null;
    }
    return _pousar();
  }

  List<int> soltar() {
    y = chao;
    return _pousar();
  }

  List<int> _pousar() {
    for (final (a, b) in atual.casas(giros)) {
      grade[(y + b) * colunas + x + a] = atual.cor;
    }
    usados++;
    final cheias = [for (var l = 0; l < linhas; l++) if (!grade.sublist(l * colunas, (l + 1) * colunas).contains(0)) l];
    for (final l in cheias) {
      grade.setRange(colunas, (l + 1) * colunas, grade.sublist(0, l * colunas));
      grade.fillRange(0, colunas, 0);
    }
    feitas += cheias.length;
    if (!venceu) _nova();
    return cheias;
  }
}
