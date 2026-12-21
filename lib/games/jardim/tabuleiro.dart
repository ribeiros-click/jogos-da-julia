import 'dart:math';

/// Lógica pura do Jardim Encantado (combinar 3). Não desenha nada:
/// devolve a sequência de passos para a tela animar.

enum Especial { nenhum, linhaH, linhaV, bomba, arcoIris }

class Peca {
  final int id;
  int tipo; // 0..5; -1 = arco-íris
  Especial esp;
  Peca(this.id, this.tipo, [this.esp = Especial.nenhum]);
  bool get especial => esp != Especial.nenhum;
}

/// Uma peça caindo (ou nascendo acima do tabuleiro) até [para].
class Queda {
  final Peca peca;
  final int deLinha, coluna, para;
  final bool nova;
  const Queda(this.peca, this.deLinha, this.coluna, this.para, this.nova);
}

/// Efeito visual de um especial disparado.
class Disparo {
  final int indice;
  final Especial esp;
  final int tipoAlvo; // usado pelo arco-íris
  const Disparo(this.indice, this.esp, [this.tipoAlvo = -1]);
}

/// Uma rodada de cascata: o que sumiu, o que virou especial e o que caiu.
class Passo {
  final Map<int, Peca> removidas = {};
  final Map<int, int> gelo = {}; // índice -> gelo restante
  final Map<int, Peca> criadas = {}; // índice -> peça que virou especial
  final List<Disparo> disparos = [];
  final List<Queda> quedas = [];
  int pontos = 0;
}

class Jogada {
  final List<Passo> passos = [];
  bool embaralhou = false;
}

class Fase {
  final int numero;
  final List<String> mapa; // '.' normal, '#' buraco, '1' gelo, '2' gelo duplo
  final int tipos, jogadas;
  final Map<int, int> coletar;
  const Fase(this.numero, this.mapa, {required this.tipos, required this.jogadas, this.coletar = const {}});
  int get linhas => mapa.length;
  int get colunas => mapa[0].length;
  bool get temGelo => mapa.any((l) => l.contains('1') || l.contains('2'));
}

class Tabuleiro {
  final int linhas, colunas, tipos;
  final List<bool> jogavel;
  final List<int> gelo;
  final List<Peca?> pecas;
  final Random rng;
  int _id = 0;

  Tabuleiro(Fase f, {Random? rng})
      : linhas = f.linhas,
        colunas = f.colunas,
        tipos = f.tipos,
        rng = rng ?? Random(),
        jogavel = [for (final l in f.mapa) for (final ch in l.split('')) ch != '#'],
        gelo = [for (final l in f.mapa) for (final ch in l.split('')) ch == '1' ? 1 : ch == '2' ? 2 : 0],
        pecas = List.filled(f.linhas * f.colunas, null) {
    _preencher();
  }

  int idx(int r, int c) => r * colunas + c;
  int lin(int i) => i ~/ colunas;
  int col(int i) => i % colunas;
  bool dentro(int r, int c) => r >= 0 && r < linhas && c >= 0 && c < colunas;
  int get geloRestante => gelo.fold(0, (a, b) => a + b);

  Peca _nova(int tipo) => Peca(_id++, tipo);

  /// Enche o tabuleiro sem trincas prontas e com pelo menos uma jogada.
  void _preencher() {
    do {
      for (var r = 0; r < linhas; r++) {
        for (var c = 0; c < colunas; c++) {
          final i = idx(r, c);
          if (!jogavel[i]) continue;
          int t;
          do {
            t = rng.nextInt(tipos);
          } while (_formariaTrinca(r, c, t));
          pecas[i] = _nova(t);
        }
      }
    } while (dica() == null);
  }

  int _tipoEm(int r, int c) {
    if (!dentro(r, c)) return -9;
    final p = pecas[idx(r, c)];
    return p == null || p.tipo < 0 ? -9 : p.tipo;
  }

  bool _formariaTrinca(int r, int c, int t) =>
      (_tipoEm(r, c - 1) == t && _tipoEm(r, c - 2) == t) || (_tipoEm(r - 1, c) == t && _tipoEm(r - 2, c) == t);

  bool adjacentes(int a, int b) {
    final dr = (lin(a) - lin(b)).abs(), dc = (col(a) - col(b)).abs();
    return dr + dc == 1;
  }

  // ---------- busca de trincas ----------

  /// Sequências de 3+ iguais (horizontais e verticais).
  List<List<int>> _sequencias() {
    final res = <List<int>>[];
    void varre(int n, int m, int Function(int, int) ix) {
      for (var a = 0; a < n; a++) {
        var b = 0;
        while (b < m) {
          final i0 = ix(a, b);
          final t = pecas[i0]?.tipo ?? -9;
          var e = b + 1;
          while (e < m && t >= 0 && (pecas[ix(a, e)]?.tipo ?? -9) == t) {
            e++;
          }
          if (t >= 0 && e - b >= 3) res.add([for (var k = b; k < e; k++) ix(a, k)]);
          b = e;
        }
      }
    }

    varre(linhas, colunas, (r, c) => idx(r, c));
    varre(colunas, linhas, (c, r) => idx(r, c));
    return res;
  }

  bool _temTrincaEm(int i) {
    final t = pecas[i]?.tipo ?? -9;
    if (t < 0) return false;
    final r = lin(i), c = col(i);
    int conta(int dr, int dc) {
      var n = 0, rr = r + dr, cc = c + dc;
      while (_tipoEm(rr, cc) == t) {
        n++;
        rr += dr;
        cc += dc;
      }
      return n;
    }

    return conta(0, -1) + conta(0, 1) >= 2 || conta(-1, 0) + conta(1, 0) >= 2;
  }

  /// Uma troca válida (para dica e para saber se precisa embaralhar).
  (int, int)? dica() {
    for (var i = 0; i < pecas.length; i++) {
      if (pecas[i] == null) continue;
      for (final j in [if (col(i) + 1 < colunas) i + 1, if (lin(i) + 1 < linhas) i + colunas]) {
        if (pecas[j] == null) continue;
        if (_trocaValida(i, j)) return (i, j);
      }
    }
    return null;
  }

  bool _trocaValida(int a, int b) {
    final pa = pecas[a]!, pb = pecas[b]!;
    if (pa.esp == Especial.arcoIris || pb.esp == Especial.arcoIris) return true;
    if (pa.especial && pb.especial) return true;
    _trocar(a, b);
    final ok = _temTrincaEm(a) || _temTrincaEm(b);
    _trocar(a, b);
    return ok;
  }

  void _trocar(int a, int b) {
    final t = pecas[a];
    pecas[a] = pecas[b];
    pecas[b] = t;
  }

  // ---------- jogada ----------

  /// Troca [a] com [b]. Devolve null se a troca não vale (a tela desfaz).
  Jogada? jogar(int a, int b) {
    if (!adjacentes(a, b) || pecas[a] == null || pecas[b] == null) return null;
    if (!_trocaValida(a, b)) return null;
    _trocar(a, b);
    final j = Jogada();
    final pa = pecas[a]!, pb = pecas[b]!; // depois da troca: pa está em a, pb em b

    // Combinações de especiais trocados entre si
    if (pa.esp == Especial.arcoIris || pb.esp == Especial.arcoIris) {
      final passo = Passo();
      final alvo = <int>{a, b};
      if (pa.esp == Especial.arcoIris && pb.esp == Especial.arcoIris) {
        for (var i = 0; i < pecas.length; i++) {
          if (pecas[i] != null) alvo.add(i);
        }
        passo.disparos.add(Disparo(b, Especial.arcoIris, -1));
      } else {
        final (iris, outra) = pa.esp == Especial.arcoIris ? (a, pb) : (b, pa);
        final t = outra.tipo;
        for (var i = 0; i < pecas.length; i++) {
          if (pecas[i]?.tipo == t) alvo.add(i);
        }
        passo.disparos.add(Disparo(iris, Especial.arcoIris, t));
      }
      for (final p in [pa, pb]) {
        if (p.esp == Especial.arcoIris) p.esp = Especial.nenhum; // já disparou
      }
      _resolver(passo, alvo, {}, 1);
      j.passos.add(passo);
    } else if (pa.especial && pb.especial) {
      final passo = Passo();
      final alvo = <int>{a, b};
      final bombas = (pa.esp == Especial.bomba ? 1 : 0) + (pb.esp == Especial.bomba ? 1 : 0);
      final r = lin(b), c = col(b);
      if (bombas == 2) {
        alvo.addAll(_area(r, c, 2));
        passo.disparos.add(Disparo(b, Especial.bomba));
      } else if (bombas == 1) {
        for (var d = -1; d <= 1; d++) {
          alvo.addAll(_linha(r + d));
          alvo.addAll(_coluna(c + d));
        }
        passo.disparos
          ..add(Disparo(b, Especial.linhaH))
          ..add(Disparo(b, Especial.linhaV));
      } else {
        alvo
          ..addAll(_linha(r))
          ..addAll(_coluna(c));
        passo.disparos
          ..add(Disparo(b, Especial.linhaH))
          ..add(Disparo(b, Especial.linhaV));
      }
      // as duas peças já "dispararam": não dispara de novo
      pa.esp = Especial.nenhum;
      pb.esp = Especial.nenhum;
      _resolver(passo, alvo, {}, 1);
      j.passos.add(passo);
    }

    // Cascatas de trincas
    var rodada = j.passos.length + 1;
    while (true) {
      final seqs = _sequencias();
      if (seqs.isEmpty) break;
      final passo = Passo();
      final alvo = <int>{};
      final protegidas = <int>{};
      for (final grupo in _agrupar(seqs)) {
        final cel = grupo.expand((s) => s).toSet();
        final esp = _especialDoGrupo(grupo);
        if (esp != Especial.nenhum) {
          final lugar = _lugarDoEspecial(grupo, cel, {a, b});
          if (lugar != null) {
            final p = pecas[lugar]!;
            p.esp = esp;
            if (esp == Especial.arcoIris) p.tipo = -1;
            passo.criadas[lugar] = p;
            protegidas.add(lugar);
            cel.remove(lugar);
          }
        }
        alvo.addAll(cel);
      }
      _resolver(passo, alvo, protegidas, rodada);
      j.passos.add(passo);
      rodada++;
      a = b = -1; // especiais das próximas rodadas vão para o meio
    }

    if (dica() == null) {
      _embaralhar();
      j.embaralhou = true;
    }
    return j;
  }

  /// Remove [alvo] disparando especiais em cadeia, quebra gelo e faz cair.
  void _resolver(Passo passo, Set<int> alvo, Set<int> protegidas, int rodada) {
    final fila = alvo.toList();
    final vistos = <int>{...alvo};
    var k = 0;
    while (k < fila.length) {
      final i = fila[k++];
      final p = pecas[i];
      if (p == null || protegidas.contains(i) || !p.especial) continue;
      final r = lin(i), c = col(i);
      Iterable<int> area;
      switch (p.esp) {
        case Especial.linhaH:
          area = _linha(r);
        case Especial.linhaV:
          area = _coluna(c);
        case Especial.bomba:
          area = _area(r, c, 1);
        case Especial.arcoIris:
          final t = _tipoMaisComum();
          area = [for (var x = 0; x < pecas.length; x++) if (pecas[x]?.tipo == t) x];
          passo.disparos.add(Disparo(i, Especial.arcoIris, t));
        case Especial.nenhum:
          area = const [];
      }
      if (p.esp != Especial.arcoIris) passo.disparos.add(Disparo(i, p.esp));
      for (final x in area) {
        if (vistos.add(x)) fila.add(x);
      }
    }
    for (final i in vistos) {
      if (protegidas.contains(i)) continue;
      final p = pecas[i];
      if (p == null) continue;
      passo.removidas[i] = p;
      pecas[i] = null;
      if (gelo[i] > 0) {
        gelo[i]--;
        passo.gelo[i] = gelo[i];
      }
    }
    passo.pontos = passo.removidas.length * 10 * rodada + passo.criadas.length * 50;
    _cair(passo);
  }

  int _tipoMaisComum() {
    final n = List.filled(tipos, 0);
    for (final p in pecas) {
      if (p != null && p.tipo >= 0) n[p.tipo]++;
    }
    var m = 0;
    for (var t = 1; t < tipos; t++) {
      if (n[t] > n[m]) m = t;
    }
    return m;
  }

  Iterable<int> _linha(int r) => r < 0 || r >= linhas ? const [] : [for (var c = 0; c < colunas; c++) if (jogavel[idx(r, c)]) idx(r, c)];
  Iterable<int> _coluna(int c) => c < 0 || c >= colunas ? const [] : [for (var r = 0; r < linhas; r++) if (jogavel[idx(r, c)]) idx(r, c)];
  Iterable<int> _area(int r, int c, int raio) => [
        for (var rr = r - raio; rr <= r + raio; rr++)
          for (var cc = c - raio; cc <= c + raio; cc++)
            if (dentro(rr, cc) && jogavel[idx(rr, cc)]) idx(rr, cc)
      ];

  /// Junta sequências que se cruzam (formam L ou T).
  List<List<List<int>>> _agrupar(List<List<int>> seqs) {
    final grupos = <List<List<int>>>[];
    final usado = List.filled(seqs.length, false);
    for (var s = 0; s < seqs.length; s++) {
      if (usado[s]) continue;
      usado[s] = true;
      final g = [seqs[s]];
      final cel = seqs[s].toSet();
      var mudou = true;
      while (mudou) {
        mudou = false;
        for (var o = 0; o < seqs.length; o++) {
          if (!usado[o] && seqs[o].any(cel.contains)) {
            usado[o] = true;
            g.add(seqs[o]);
            cel.addAll(seqs[o]);
            mudou = true;
          }
        }
      }
      grupos.add(g);
    }
    return grupos;
  }

  Especial _especialDoGrupo(List<List<int>> g) {
    final maior = g.map((s) => s.length).reduce(max);
    if (maior >= 5) return Especial.arcoIris;
    if (g.length >= 2) return Especial.bomba;
    if (maior == 4) {
      final s = g.first;
      return lin(s[0]) == lin(s[1]) ? Especial.linhaH : Especial.linhaV;
    }
    return Especial.nenhum;
  }

  int? _lugarDoEspecial(List<List<int>> g, Set<int> cel, Set<int> trocadas) {
    bool livre(int i) => pecas[i] != null && !pecas[i]!.especial;
    for (final t in trocadas) {
      if (t >= 0 && cel.contains(t) && livre(t)) return t;
    }
    if (g.length >= 2) {
      // cruzamento do L/T
      for (final i in cel) {
        if (g.where((s) => s.contains(i)).length >= 2 && livre(i)) return i;
      }
    }
    final s = g.reduce((x, y) => x.length >= y.length ? x : y);
    final meio = s[s.length ~/ 2];
    if (livre(meio)) return meio;
    for (final i in cel) {
      if (livre(i)) return i;
    }
    return null;
  }

  /// Gravidade: em cada coluna as peças descem pulando buracos; novas nascem em cima.
  void _cair(Passo passo) {
    for (var c = 0; c < colunas; c++) {
      final casas = [for (var r = 0; r < linhas; r++) if (jogavel[idx(r, c)]) r];
      if (casas.isEmpty) continue;
      final existentes = <(Peca, int)>[];
      for (final r in casas.reversed) {
        final p = pecas[idx(r, c)];
        if (p != null) existentes.add((p, r));
      }
      var k = 0;
      for (final r in casas.reversed) {
        final i = idx(r, c);
        if (k < existentes.length) {
          final (p, de) = existentes[k];
          pecas[i] = p;
          if (de != r) passo.quedas.add(Queda(p, de, c, i, false));
        } else {
          final nova = _nova(rng.nextInt(tipos));
          pecas[i] = nova;
          final faltam = casas.length - existentes.length;
          final ordem = k - existentes.length; // 0 = a mais de baixo das novas
          passo.quedas.add(Queda(nova, casas.first - faltam + (faltam - 1 - ordem), c, i, true));
        }
        k++;
      }
    }
  }

  void _embaralhar() {
    final pos = [for (var i = 0; i < pecas.length; i++) if (pecas[i] != null) i];
    final todas = [for (final i in pos) pecas[i]!];
    for (var tent = 0; tent < 200; tent++) {
      todas.shuffle(rng);
      for (var k = 0; k < pos.length; k++) {
        pecas[pos[k]] = todas[k];
      }
      if (_sequencias().isEmpty && dica() != null) return;
    }
    // não achou: troca os tipos das peças normais até ter jogada
    for (final i in pos) {
      if (!pecas[i]!.especial) pecas[i]!.tipo = rng.nextInt(tipos);
    }
    if (_sequencias().isNotEmpty || dica() == null) _embaralhar();
  }
}
