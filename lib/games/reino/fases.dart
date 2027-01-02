import 'dart:math';
import 'dart:ui';

import 'regras.dart';

const fasesPorMundo = 9, totalReino = 54;

/// Cada fase é uma brincadeira e uma receita: cada letra é um trecho e a barra é a bandeira do meio.
/// Skate, torre, voo e lua têm trechos só deles (veja [_Obra]).
/// Em cada mundo as nove brincadeiras são diferentes, e a última é o chefe.
const receitas = [
  // Vale das Flores
  (Jeito.passeio, 'abac/mbja'), (Jeito.skate, 'acg/bea'), (Jeito.resgate, 'cajg/lacg'), (Jeito.torre, 'aba/da'), (Jeito.voo, 'aba/da'),
  (Jeito.festa, 'agz/cjz'), (Jeito.lua, 'adg/fa'), (Jeito.fuga, 'abec/dvab'), (Jeito.chefe, 'acmb/eg'),
  // Gruta dos Cristais
  (Jeito.resgate, 'tcol/jgtc'), (Jeito.voo, 'dca/fd'), (Jeito.passeio, 'uolt/mifp'), (Jeito.fuga, 'bfve/dbkf'), (Jeito.lua, 'bec/da'),
  (Jeito.torre, 'dca/be'), (Jeito.skate, 'bdh/fcb'), (Jeito.festa, 'tzg/czt'), (Jeito.chefe, 'otml/bi'),
  // Mar das Conchas: as maiúsculas são debaixo da água
  (Jeito.mergulho, 'ABCA/BDEC'), (Jeito.festa, 'zgc/azg'), (Jeito.skate, 'fae/hdg'), (Jeito.lua, 'cfa/bd'), (Jeito.torre, 'bea/cd'),
  (Jeito.fuga, 'kbdf/ekvb'), (Jeito.resgate, 'DBACEB/ABDCEB'), (Jeito.voo, 'ebd/ae'), (Jeito.chefe, 'kfmk/hg'),
  // Pico Nevado
  (Jeito.skate, 'hcba/edfc'), (Jeito.lua, 'gec/fbd'), (Jeito.fuga, 'refb/vdrc'), (Jeito.passeio, 'eonk/mrsf'), (Jeito.torre, 'cfb/ea'),
  (Jeito.resgate, 'nclo/jgvc'), (Jeito.voo, 'fdab/cf'), (Jeito.festa, 'gzct/zga'), (Jeito.chefe, 'nrme/og'),
  // Bosque da Noite
  (Jeito.festa, 'zlgt/czg'), (Jeito.torre, 'ebc/fd'), (Jeito.passeio, 'qslf/mnqi'), (Jeito.voo, 'cbfa/de'), (Jeito.resgate, 'qlcj/tovg'),
  (Jeito.skate, 'dgfh/cebd'), (Jeito.fuga, 'vfbk/edfbv'), (Jeito.lua, 'bfge/cda'), (Jeito.chefe, 'qlmf/iv'),
  // Castelo nas Nuvens
  (Jeito.voo, 'dcbe/afd'), (Jeito.torre, 'fcb/ed'), (Jeito.fuga, 'rbfe/kvdrf'), (Jeito.resgate, 'nqct/jlovg'), (Jeito.skate, 'hbfdc/eghf'),
  (Jeito.passeio, 'rqsnu/mofqph'), (Jeito.festa, 'zgtcz/lzgj'), (Jeito.lua, 'ecbf/gdbe'), (Jeito.chefe, 'qomr/nf'),
];

/// Onde começa cada trecho (para os testes dizerem em qual parou).
final marcasReino = <int, List<(double, String)>>{};

final _prontas = <int, Fase>{};
Fase faseDoReino(int n) => _prontas[n] ??= _Obra(n).fazer();

/// Sorteio que dá a mesma coisa no celular e no navegador.
class _Dado {
  int _s;
  _Dado(int semente) : _s = (semente * 48271 + 11) % 2147483647 {
    d();
    d();
  }
  double d() => (_s = _s * 16807 % 2147483647) / 2147483647;
  double entre(double a, double b) => a + (b - a) * d();
  int i(int n) => min(n - 1, (d() * n).floor());
  T um<T>(List<T> l) => l[i(l.length)];
}

/// Um lugar bom para esconder lanterna ou gatinho; [dif] é o trabalho para chegar lá.
typedef _Canto = ({Offset onde, int dif});

class _Obra {
  final int n;
  final _Dado r;
  final pisos = <Piso>[], vaga = <Offset>[], molas = <Offset>[], bichos = <Bicho>[], perigos = <Perigo>[], ventos = <Vento>[], cantos = <_Canto>[];
  double x = -200, g = 300;
  late final int mundo = (n - 1) ~/ fasesPorMundo;
  late final Jeito jeito = receitas[n - 1].$1;
  late final String receita = receitas[n - 1].$2;
  late final bool agua = receita[0].toUpperCase() == receita[0];

  /// Na torre: onde está o último degrau e para que lado o caminho vai.
  double px = 400, py = 300;
  int vira = 1;

  /// Dificuldade: cresce no jogo todo e um pouco dentro de cada mundo.
  late final double d = min(1, (n - 1) / 62 + ((n - 1) % fasesPorMundo) / 50);

  _Obra(this.n) : r = _Dado(n * 7 + 3);

  Fase fazer() {
    if (jeito == Jeito.torre) return _torre();
    if (agua) g = 335;
    chao(jeito == Jeito.skate ? 620 : 480);
    linha(x - 190, g - 38, 3);
    var bandeira = 0.0;
    for (final c in receita.split('')) {
      if (c == '/') {
        bandeira = x + 70;
        chao(jeito == Jeito.skate ? 320 : 170);
        continue;
      }
      nivel();
      (marcasReino[n] ??= []).add((x, c));
      switch (jeito) {
        case Jeito.skate:
          _noSkate(c);
          chao(190);
        case Jeito.voo:
          _noVoo(c);
        case Jeito.lua:
          _naLua(c);
          chao(r.entre(120, 180));
        default:
          _trecho(c);
          _juntar(c);
      }
    }
    Arena? arena;
    if (n % fasesPorMundo == 0) {
      g = 300;
      chao(260);
      arena = Arena(x - 40, x + 660, g);
      chao(700);
      bandeira = arena.de - 150;
    } else {
      chao(420);
    }
    final fim = x;
    final (lanternas, gatinho, alvos) = _esconder(300, fim - 380, (o) => o.dx);
    return Fase(
      numero: n,
      largura: fim,
      inicio: Offset(90, agua ? 335 : jeito == Jeito.voo ? 210 : 300),
      bandeira: bandeira,
      mastro: arena == null ? fim - 190 : fim * 2,
      gatinho: gatinho,
      pisos: pisos,
      vagalumes: vaga,
      lanternas: lanternas,
      molas: molas,
      bichos: bichos,
      perigos: perigos,
      ventos: ventos,
      arena: arena,
      agua: agua,
      jeito: jeito,
      alvos: alvos,
    );
  }

  /// A torre sobe entre degraus; de trecho em trecho há um lugar largo para descansar.
  Fase _torre() {
    pisos.add(const Piso(TipoPiso.chao, -200, 300, 1800, h: 700));
    linha(170, 262, 3);
    Offset? bandeira;
    for (final c in receita.split('')) {
      if (c == '/') {
        bandeira = Offset(px, py);
        continue;
      }
      (marcasReino[n] ??= []).add((py, c));
      _naTorre(c);
      // o descanso
      _degrau(88, 60);
      ponte(px - 125, py, 250);
      if (d > .25) bichos.add(Bicho(TipoBicho.resmungo, px - 95, px + 95, py, vel: 26 + 16 * d));
      vaga.add(Offset(px, py - 36));
      canto(px - vira * 92, py - 142, 2);
    }
    final (lanternas, gatinho, _) = _esconder(0, 300 - py, (o) => 300 - o.dy);
    return Fase(
      numero: n,
      largura: 900,
      inicio: const Offset(90, 300),
      bandeira: bandeira!.dx,
      altoBandeira: bandeira.dy,
      mastro: px + 70,
      altoMastro: py,
      gatinho: gatinho,
      pisos: pisos,
      vagalumes: vaga,
      lanternas: lanternas,
      molas: molas,
      bichos: bichos,
      perigos: perigos,
      jeito: jeito,
    );
  }

  /// O próximo degrau: [sobe] para cima e mais ou menos [lado] para o lado.
  void _degrau(double sobe, double lado) {
    py -= sobe;
    if (px + vira * lado > 740 || px + vira * lado < 150) vira = -vira;
    px += vira * lado;
  }

  void _naTorre(String c) {
    final l = 108 - 30 * d;
    switch (c) {
      case 'a': // zigue-zague
        for (var k = 0; k < 4; k++) {
          _degrau(86, r.entre(110, 150));
          ponte(px - l / 2, py, l);
          vaga.add(Offset(px, py - 32));
          if (k == 2) canto(px + vira * 20, py - 138, 2);
        }
      case 'b': // degraus que balançam
        for (var k = 0; k < 3; k++) {
          _degrau(86, 120);
          pisos.add(Piso(TipoPiso.movel, px - l / 2 - 4, py, l + 8, dx: 44 + 26 * d, periodo: 4.2 - .9 * d, fase: k * .5));
          vaga.add(Offset(px, py - 36));
          if (k == 1) canto(px, py - 140, 3);
        }
      case 'c': // folhas que caem
        for (var k = 0; k < 4; k++) {
          _degrau(82, r.entre(100, 130));
          pisos.add(Piso(TipoPiso.cai, px - l / 2, py, l));
          vaga.add(Offset(px, py - 32));
          if (k == 2) canto(px, py - 138, 3);
        }
      case 'd': // flores que jogam para cima
        for (var k = 0; k < 2; k++) {
          _degrau(k == 0 ? 84 : 196, 110);
          ponte(px - 70, py, 140);
          molas.add(Offset(px, py));
          for (var j = 0; j < 3; j++) {
            vaga.add(Offset(px, py - 80 - j * 40));
          }
          if (k == 1) canto(px + vira * 84, py - 120, 2);
        }
        py -= 108;
      case 'e': // Zum-zuns no caminho
        for (var k = 0; k < 4; k++) {
          _degrau(86, 130);
          ponte(px - l / 2 - 8, py, l + 16);
          if (k.isOdd) bichos.add(Bicho(TipoBicho.zumzum, px - vira * 100, px - vira * 100, py - 20, sobe: 60 + 30 * d, fase: k * .3));
          vaga.add(Offset(px, py - 32));
          if (k == 2) canto(px, py - 140, 3);
        }
      case 'f': // roda de faíscas
        for (var k = 0; k < 4; k++) {
          _degrau(86, 125);
          ponte(px - l / 2 - 6, py, l + 12);
          vaga.add(Offset(px, py - 32));
          if (k == 1) perigos.add(Perigo(TipoPerigo.roda, px - vira * 150, py - 20, 48 + 10 * d, periodo: 3.4, fase: r.d()));
          if (k == 2) canto(px, py - 138, 3);
        }
    }
  }

  // ----- em cima do skate: ela não para, então tudo vem espaçado -----
  void _noSkate(String c) {
    final x0 = x;
    switch (c) {
      case 'a': // buracos
        for (var k = 0; k < 2; k++) {
          final b = 92 + 56 * d;
          arco(x - 20, g - 54, b + 40, 62);
          if (k == 1) canto(x + b / 2, g - 150, 2);
          x += b;
          chao(250 - 30 * d);
        }
      case 'b': // caixotes
        chao(700);
        bloco(x0 + 130, g - 44, 50);
        bloco(x0 + 400, g - 44, 50);
        bloco(x0 + 450, g - 88, 56);
        arco(x0 + 90, g - 80, 130, 50, 3);
        canto(x0 + 478, g - 222, 2);
      case 'c': // espinhos
        chao(170);
        for (var k = 0; k < 2 + (d > .4 ? 1 : 0); k++) {
          final l = 36 + 44 * d;
          perigos.add(Perigo(TipoPerigo.espinhos, x, g, l));
          arco(x - 30, g - 66, l + 60, 46, 3);
          if (k == 1) canto(x + l / 2, g - 154, 2);
          chao(l + 230 - 30 * d);
        }
      case 'd': // por cima ou por baixo
        chao(860);
        ponte(x0 + 150, g - 96, 170);
        ponte(x0 + 420, g - 150, 190);
        linha(x0 + 440, g - 186, 4);
        linha(x0 + 180, g - 132, 3);
        canto(x0 + 590, g - 290, 3);
        bichos.add(Bicho(TipoBicho.resmungo, x0 + 380, x0 + 620, g, vel: 30));
      case 'e': // a flor joga por cima do buraco grande
        chao(170);
        molas.add(Offset(x - 22, g));
        arco(x + 10, g - 130, 210, 110, 6);
        canto(x + 128, g - 262, 2);
        x += 190 + 30 * d;
        chao(300);
      case 'f': // pontes no mar
        for (var k = 0; k < 3; k++) {
          x += 104 + 30 * d;
          final l = 190 - 40 * d, y = g - const [0, 34, 10][k];
          ponte(x, y, l);
          linha(x + 50, y - 34, 2);
          if (k == 1) canto(x + l / 2, y - 148, 3);
          x += l;
        }
        x += 100;
        chao(120);
      case 'g': // bichinhos no caminho
        chao(640);
        bichos
          ..add(Bicho(TipoBicho.resmungo, x0 + 170, x0 + 230, g, vel: 30))
          ..add(Bicho(TipoBicho.resmungo, x0 + 430, x0 + 490, g, vel: 30, fase: .4));
        if (d > .3) bichos.add(Bicho(TipoBicho.resmungo, x0 + 520, x0 + 560, g, vel: 30));
        linha(x0 + 280, g - 38, 3);
        canto(x0 + 330, g - 152, 1);
      case 'h': // folhas que caem atrás dela
        for (var k = 0; k < 4; k++) {
          x += 76 + 24 * d;
          final y = (g - 16.0 * (k % 3)).clamp(190.0, 300.0);
          pisos.add(Piso(TipoPiso.cai, x, y, 124));
          linha(x + 40, y - 34, 2);
          if (k == 2) canto(x + 62, y - 150, 3);
          x += 124;
        }
        x += 84;
        chao(120);
    }
  }

  // ----- no avião de papel: o ar inteiro é o caminho -----
  void _noVoo(String c) {
    g = 300;
    final x0 = x += 60;
    void coluna(double px, double meio, double vao, double l) {
      bloco(px, -500, l, 500 + meio - vao / 2);
      bloco(px, meio + vao / 2, l, 420 - meio - vao / 2);
    }

    switch (c) {
      case 'a': // portões
        var antes = 185.0;
        for (var k = 0; k < 3; k++) {
          final meio = r.entre(135, 235), px = x0 + 60 + k * 230.0;
          coluna(px, meio, 178 - 42 * d, 54);
          vaga.add(Offset(px + 27, meio));
          if (k > 0) canto(px - 88, antes + (k == 1 ? -52 : 52), 2);
          antes = meio;
        }
        x = x0 + 640;
      case 'b': // Zum-zuns
        for (var k = 0; k < 4; k++) {
          bichos.add(Bicho(TipoBicho.zumzum, x0 + 80 + k * 145, x0 + 80 + k * 145, k.isEven ? 200 : 290, sobe: 100, fase: k * .3));
          vaga.add(Offset(x0 + 150 + k * 145, k.isEven ? 240 : 130));
        }
        canto(x0 + 300, 78, 2);
        canto(x0 + 445, 296, 2);
        x = x0 + 640;
      case 'c': // rodas de faíscas
        for (var k = 0; k < 3; k++) {
          final px = x0 + 90 + k * 215.0, y = k.isEven ? 108.0 : 262.0;
          bloco(px - 16, y - 16, 32, 32);
          perigos.add(Perigo(TipoPerigo.roda, px, y, 58 + 12 * d, periodo: k.isEven ? 3.4 : -3.4, fase: k * .3));
          linha(px - 24, k.isEven ? 250 : 110, 2);
          if (k > 0) canto(px - 104, k == 1 ? 290 : 84, 2);
        }
        x = x0 + 620;
      case 'd': // corredor que faz ondas
        final f = r.d() * 6;
        for (var k = 0; k < 8; k++) {
          final meio = 185 + 46 * sin(k * .75 + f);
          coluna(x0 + 40 + k * 74, meio, 184 - 34 * d, 76);
          if (k.isOdd) vaga.add(Offset(x0 + 78 + k * 74, meio));
          if (k == 3) canto(x0 + 78 + k * 74, meio + 62, 3);
        }
        x = x0 + 700;
      case 'e': // peixes que pulam do mar
        for (var k = 0; k < 4; k++) {
          perigos.add(Perigo(TipoPerigo.peixe, x0 + 90 + k * 150, 372, k.isEven ? 250 : 170, periodo: 2.6, fase: k * .31));
          vaga.add(Offset(x0 + 165 + k * 150, 190));
        }
        canto(x0 + 315, 146, 2);
        canto(x0 + 165, 82, 2);
        x = x0 + 680;
      case 'f': // pedras que despencam
        for (var k = 0; k < 3; k++) {
          perigos.add(Perigo(TipoPerigo.pedra, x0 + 110 + k * 190, 40, 270, periodo: 3.2, fase: k * .38));
          vaga.add(Offset(x0 + 205 + k * 190, 160 + 50.0 * (k % 2)));
        }
        canto(x0 + 205, 86, 2);
        canto(x0 + 395, 290, 2);
        x = x0 + 660;
    }
  }

  // ----- na lua: pulos altos, compridos e lentos -----
  void _naLua(String c) {
    final x0 = x;
    switch (c) {
      case 'a': // ilhas longe uma da outra
        for (var k = 0; k < 3; k++) {
          x += 180 + 44 * d;
          final l = 128 - 40 * d, y = const [250.0, 200.0, 270.0][(k + n) % 3];
          ponte(x, y, l);
          arco(x - 150, y - 110, 130, 70, 4);
          if (k == 1) canto(x + l / 2, y - 224, 3);
          x += l;
        }
        x += 170 + 30 * d;
      case 'b': // folhas
        for (var k = 0; k < 4; k++) {
          x += 150 + 40 * d;
          final y = 290.0 - 40 * (k % 3);
          pisos.add(Piso(TipoPiso.cai, x, y, 92));
          vaga.add(Offset(x + 46, y - 40));
          if (k == 2) canto(x + 46, y - 222, 3);
          x += 92;
        }
        x += 150;
      case 'c': // Zum-zuns no meio do céu
        for (var k = 0; k < 2; k++) {
          final b = 210 + 40 * d;
          bichos.add(Bicho(TipoBicho.zumzum, x + b / 2, x + b / 2, g - 30, sobe: 120, fase: k * .5));
          arco(x - 10, g - 130, b + 20, 90, 6);
          if (k == 1) canto(x + b / 2, g - 226, 3);
          x += b;
          chao(170);
        }
      case 'd': // escada até as estrelas
        chao(120);
        for (var k = 0; k < 4; k++) {
          ponte(x0 + 130 + k * 190, g - 150 * (k + 1), 110);
          linha(x0 + 150 + k * 190, g - 150 * (k + 1) - 40, 2);
        }
        canto(x0 + 375, g - 300 - 222, 3);
        canto(x0 + 755, g - 600 - 150, 4);
        arco(x0 + 830, g - 560, 120, 30, 4);
        x = x0 + 860;
        chao(260);
      case 'e': // rodas grandes
        chao(760);
        for (var k = 0; k < 2; k++) {
          final cx = x0 + 180 + k * 330.0;
          bloco(cx - 18, g - 84, 36, 36);
          perigos.add(Perigo(TipoPerigo.roda, cx, g - 66, 74 + 12 * d, periodo: k.isEven ? 3.6 : -3.6, fase: r.d()));
          arco(cx - 90, g - 170, 180, 50, 5);
        }
        canto(x0 + 345, g - 226, 2);
      case 'f': // disco voador que balança
        final vao = 430 + 60 * d;
        pisos.add(Piso(TipoPiso.movel, x + vao / 2 - 50, g - 20, 100, dx: 90, periodo: 4.4));
        arco(x + 40, g - 150, vao - 80, 60, 7);
        canto(x + vao / 2, g - 236, 3);
        x += vao;
      case 'g': // espinhos largos
        chao(140);
        for (var k = 0; k < 2; k++) {
          final l = 150 + 50 * d;
          perigos.add(Perigo(TipoPerigo.espinhos, x, g, l));
          arco(x - 20, g - 120, l + 40, 90, 5);
          if (k == 0) canto(x + l / 2, g - 230, 2);
          chao(l + 170);
        }
    }
  }

  /// Três lanternas espalhadas, o gatinho no canto mais difícil que sobrar e, no resgate, mais quatro gatinhos.
  /// [onde] diz quanto do caminho já passou em cada canto.
  (List<Offset>, Offset, List<Offset>) _esconder(double comeco, double fim, double Function(Offset) onde) {
    final l = <_Canto>[];
    bool longe(_Canto c) => l.every((o) => (o.onde - c.onde).distance > 84);
    for (var k = 0; k < 3; k++) {
      final de = comeco + (fim - comeco) * k / 3, ate = comeco + (fim - comeco) * (k + 1) / 3;
      final aqui = [for (final c in cantos) if (onde(c.onde) >= de && onde(c.onde) < ate && longe(c)) c]..sort((a, b) => a.dif - b.dif);
      if (aqui.isEmpty) continue;
      // a primeira é fácil; as outras pedem coragem
      l.add(k == 0 ? aqui.first : aqui[(aqui.length - 1) * (k == 1 ? 1 : 2) ~/ 2]);
    }
    final resto = [for (final c in cantos) if (!l.contains(c)) c]..sort((a, b) => b.dif != a.dif ? b.dif - a.dif : a.onde.dx.compareTo(b.onde.dx));
    while (l.length < 3) {
      l.add(resto.removeAt(resto.lastIndexWhere(longe)));
    }
    final lanternas = [for (final c in l) c.onde]..sort((a, b) => onde(a).compareTo(onde(b)));
    final melhor = resto.firstWhere(longe);
    l.add(melhor);
    final alvos = <Offset>[];
    if (jeito == Jeito.resgate) {
      for (final c in resto) {
        if (alvos.length == 4 || !longe(c)) continue;
        l.add(c);
        alvos.add(c.onde + const Offset(0, 18));
      }
      alvos.sort((a, b) => a.dx.compareTo(b.dx));
    }
    return (lanternas, melhor.onde + const Offset(0, 18), alvos);
  }

  // ----- peças -----

  void chao(double l) {
    final u = pisos.lastWhere((p) => p.tipo == TipoPiso.chao, orElse: () => const Piso(TipoPiso.chao, -9999, 0, 0));
    if (u.y == g && (u.fim - x).abs() < .5) {
      pisos[pisos.lastIndexOf(u)] = Piso(TipoPiso.chao, u.x, g, u.l + l, h: 700);
    } else {
      pisos.add(Piso(TipoPiso.chao, x, g, l, h: 700));
    }
    x += l;
  }

  void ponte(double px, double y, double l) => pisos.add(Piso(TipoPiso.ponte, px, y, l));
  void bloco(double px, double y, double l, [double h = 0]) => pisos.add(Piso(TipoPiso.bloco, px, y, l, h: h == 0 ? g - y + 4 : h));
  void linha(double px, double y, int q) {
    for (var k = 0; k < q; k++) {
      vaga.add(Offset(px + k * 46, y));
    }
  }

  void arco(double px, double y, double l, double h, [int q = 5]) {
    for (var k = 0; k < q; k++) {
      vaga.add(Offset(px + l * k / (q - 1), y - h * sin(pi * k / (q - 1))));
    }
  }

  void canto(double px, double y, int dif) => cantos.add((onde: Offset(px, y), dif: dif));

  /// O chão sobe um degrau ou desce um pouco entre um trecho e outro.
  void nivel() {
    if (agua) return;
    final quer = g + r.um(const [-50.0, -40.0, 0.0, 0.0, 40.0, 60.0]);
    if (quer >= 200 && quer <= 300) g = quer;
  }

  /// Às vezes os trechos se separam por um buraco pequeno, para o passeio não ficar reto.
  void _juntar(String c) {
    if (agua) return chao(r.entre(60, 110));
    chao(r.entre(120, 190) - 40 * d);
    if (r.d() < .25 + .3 * d) {
      final b = 64 + 30 * d;
      arco(x - 10, g - 50, b + 20, 46);
      x += b;
      chao(90);
    }
  }

  void _trecho(String c) {
    final x0 = x;
    switch (c) {
      case 'a': // passeio com Resmungos
        chao(330 + 60 * d);
        final q = 1 + (d > .12 ? 1 : 0) + (d > .5 ? 1 : 0);
        for (var k = 0; k < q; k++) {
          bichos.add(Bicho(TipoBicho.resmungo, x0 + 90, x - 50, g, vel: 44 + 24 * d, fase: k / q));
        }
        linha(x0 + 110, g - 38, 4);
        canto(x0 + 200, g - 150, 1);
      case 'b': // buracos
        for (var k = 0; k < 1 + (d * 2.4).floor(); k++) {
          final b = 82 + 44 * d + r.entre(0, 10);
          arco(x - 10, g - 50, b + 20, 58);
          if (k == 1) canto(x + b / 2, g - 158, 2);
          x += b;
          chao(112 - 28 * d);
        }
      case 'c': // escadinha de blocos
        chao(470);
        for (final (k, (dx, h, l)) in const [(90.0, 52.0, 120.0), (210.0, 104.0, 100.0), (310.0, 156.0, 80.0)].indexed) {
          bloco(x0 + dx, g - h, l);
          if (k < 2) vaga.add(Offset(x0 + dx + l / 2 - 12, g - h - 34));
        }
        canto(x0 + 350, g - 156 - 92, 2);
        if (d > .1) bichos.add(Bicho(TipoBicho.resmungo, x0 + 410, x - 20, g, vel: 30));
      case 'd': // pontes sobre a água
        final q = 2 + (d * 2.5).round();
        var y = g;
        for (var k = 0; k < q; k++) {
          x += 74 + 28 * d;
          y = (y + r.um(const [-50.0, -36.0, 30.0, 46.0])).clamp(185, 290);
          final l = 96 - 32 * d;
          ponte(x, y, l);
          vaga.add(Offset(x + l / 2, y - 32));
          if (k == q ~/ 2) canto(x + l / 2, y - 150, 2);
          x += l;
        }
        x += 70 + 20 * d;
      case 'e': // espinhos
        final q = 2 + (d > .3 ? 1 : 0);
        chao(120);
        for (var k = 0; k < q; k++) {
          final l = 32 + 40 * d;
          perigos.add(Perigo(TipoPerigo.espinhos, x, g, l));
          arco(x - 24, g - 62, l + 48, 42, 3);
          chao(l + 150 - 46 * d);
        }
        canto(x0 + 190, g - 152, 2);
      case 'f': // folhas que caem
        final q = 3 + (d * 2.4).round();
        for (var k = 0; k < q; k++) {
          x += 56 + 30 * d;
          final l = 76 - 18 * d, y = (g - 20 * (k % 3)).clamp(190.0, 300.0);
          pisos.add(Piso(TipoPiso.cai, x, y, l));
          vaga.add(Offset(x + l / 2, y - 32));
          if (k == q - 2) canto(x + l / 2, y - 148, 3);
          x += l;
        }
        x += 56 + 20 * d;
      case 'g': // Saltitões
        chao(360 + 60 * d);
        bichos.add(Bicho(TipoBicho.saltitao, x0 + 120, x0 + 220, g, vel: 30 + 26 * d));
        if (d > .25) bichos.add(Bicho(TipoBicho.saltitao, x0 + 260, x - 30, g, vel: 40, fase: .4));
        linha(x0 + 120, g - 130, 3);
        canto(x0 + 300, g - 168, 2);
      case 'h': // plataforma que vai e vem
        for (var k = 0; k < 1 + (d > .45 ? 1 : 0); k++) {
          final l = 92 - 24 * d, vao = 250 + 70 * d, anda = (vao - l) / 2 - 26;
          pisos.add(Piso(TipoPiso.movel, x + (vao - l) / 2, g - 6, l, dx: anda, periodo: 4.2 - 1.1 * d, fase: r.d()));
          arco(x + 40, g - 70, vao - 80, 40);
          canto(x + vao / 2, g - 160, 3);
          x += vao;
          if (k == 0 && d > .45) chao(80);
        }
      case 'z': // roda de amigos
        chao(470);
        ponte(x0 + 130, g - 92, 210);
        bichos
          ..add(Bicho(TipoBicho.resmungo, x0 + 150, x0 + 320, g - 92, vel: 40))
          ..add(Bicho(TipoBicho.resmungo, x0 + 60, x0 + 400, g, vel: 50 + 20 * d))
          ..add(Bicho(TipoBicho.saltitao, x0 + 370, x0 + 440, g, vel: 30));
        linha(x0 + 170, g - 130, 3);
        canto(x0 + 235, g - 232, 2);
      case 'i': // Zum-zuns em cima do buraco
        for (var k = 0; k < 2; k++) {
          x += 76 + 24 * d;
          bichos.add(Bicho(TipoBicho.zumzum, x - 60, x - 20, g - 60, vel: 20, sobe: 70 + 30 * d, fase: k * .5));
          ponte(x, g - 24 * k, 84 - 20 * d);
          x += 84 - 20 * d;
        }
        canto(x - 130, g - 205, 4);
        x += 76 + 14 * d;
        bichos.add(Bicho(TipoBicho.zumzum, x + 60, x + 170, g - 34, vel: 50, sobe: 16));
        chao(200);
      case 'j': // flor que empurra, com um caminho no alto
        chao(420);
        molas.add(Offset(x0 + 90, g));
        for (var k = 0; k < 3; k++) {
          vaga.add(Offset(x0 + 90, g - 80 - k * 42));
        }
        ponte(x0 + 130, g - 182, 110);
        ponte(x0 + 300, g - 200, 92);
        linha(x0 + 150, g - 214, 2);
        canto(x0 + 346, g - 236, 2);
        ponte(x0 + 182, g - 306, 74);
        canto(x0 + 219, g - 342, 4);
        bichos.add(Bicho(TipoBicho.resmungo, x0 + 180, x - 40, g, vel: 50));
      case 'k': // peixes que pulam
        for (var k = 0; k < 2 + (d > .6 ? 1 : 0); k++) {
          final b = 98 + 28 * d;
          perigos.add(Perigo(TipoPerigo.peixe, x + b / 2, 372, 190, periodo: 2.8 - .7 * d, fase: k * .37));
          if (k == 1) canto(x + b / 2, g - 156, 3);
          x += b;
          chao(104 - 20 * d);
          vaga.add(Offset(x - 52, g - 36));
        }
      case 'l': // plantas que saem do vaso
        chao(430);
        for (final (k, dx) in const [100.0, 290.0].indexed) {
          bloco(x0 + dx, g - 44, 48);
          perigos.add(Perigo(TipoPerigo.planta, x0 + dx + 24, g - 44, 44, periodo: 3.2 - .8 * d, fase: k * .45));
        }
        linha(x0 + 180, g - 36, 2);
        canto(x0 + 314, g - 186, 2);
        if (d > .4) bichos.add(Bicho(TipoBicho.resmungo, x0 + 170, x0 + 270, g, vel: 50));
      case 'm': // caixas-surpresa
        chao(330);
        final dentro = Poder.values[(n + mundo) % 4];
        for (var k = 0; k < 3; k++) {
          pisos.add(Piso(TipoPiso.caixa, x0 + 150 + k * 42, g - 138, 40, h: 40, dentro: k == 1 ? dentro : null));
        }
        canto(x0 + 212, g - 250, 3);
        bloco(x0 + 40, g - 64, 54);
      case 'n': // o lançador de bolotas
        chao(560);
        bloco(x0 + 250, g - 40, 56);
        perigos.add(Perigo(TipoPerigo.lancador, x - 90, g, 410, periodo: 2.9 - .9 * d, fase: r.d()));
        bloco(x - 112, g - 46, 50);
        arco(x0 + 110, g - 60, 90, 50, 3);
        arco(x0 + 350, g - 60, 90, 50, 3);
        canto(x0 + 278, g - 182, 2);
      case 'o': // pedras que despencam
        chao(430);
        for (var k = 0; k < 2; k++) {
          perigos.add(Perigo(TipoPerigo.pedra, x0 + 140 + k * 150, g - 190, 190, periodo: 3.3 - .9 * d, fase: k * .5));
          vaga.add(Offset(x0 + 140 + k * 150, g - 30));
        }
        linha(x0 + 190, g - 36, 2);
        canto(x0 + 215, g - 156, 2);
      case 'p': // elevador para um lugar alto
        chao(60);
        pisos.add(Piso(TipoPiso.movel, x + 14, g - 78, 84, dy: 84, periodo: 4.4 - 1.0 * d));
        for (var k = 0; k < 3; k++) {
          vaga.add(Offset(x + 56, g - 60 - k * 54));
        }
        x += 112;
        bloco(x, g - 168, 210, 172);
        linha(x + 50, g - 204, 3);
        bichos.add(Bicho(TipoBicho.resmungo, x + 70, x + 180, g - 168, vel: 40 + 20 * d));
        canto(x + 105, g - 318, 3);
        final antes = x;
        chao(330);
        vaga.add(Offset(antes + 250, g - 120));
      case 'q': // roda de faíscas
        chao(440);
        for (var k = 0; k < (d > .8 ? 2 : 1); k++) {
          final cx = x0 + 160 + k * 170;
          bloco(cx - 18, g - 78, 36, 36);
          perigos.add(Perigo(TipoPerigo.roda, cx, g - 60, 62 + 16 * d, periodo: (3.4 - .8 * d) * (k.isOdd ? -1 : 1), fase: r.d()));
        }
        linha(x0 + 250, g - 36, 3);
        canto(x0 + 160, g - 196, 3);
      case 'r': // vento
        final contra = r.d() < .35 + .2 * d, de = x - 40;
        for (var k = 0; k < 3; k++) {
          x += contra ? 70 : 104 + 22 * d;
          final y = g - 22.0 * (k % 2), l = 88 - 20 * d;
          ponte(x, y, l);
          vaga.add(Offset(x + l / 2, y - 32));
          if (k == 1) canto(x + l / 2, y - 150, 3);
          x += l;
        }
        x += contra ? 64 : 100;
        ventos.add(Vento(de, x + 30, contra ? -58 : 62));
      case 's': // torre
        final andares = 3 + (d > .5 ? 1 : 0);
        chao(250);
        for (var k = 0; k < andares; k++) {
          final y = g - 88.0 * (k + 1), px = x0 + (k.isEven ? 40 : 142);
          k == 2 && d > .35 ? pisos.add(Piso(TipoPiso.cai, px, y, 84)) : ponte(px, y, 84);
          vaga.add(Offset(px + 42, y - 32));
        }
        bloco(x, g - 88.0 * andares, 56, 88.0 * andares + 4);
        canto(x0 + 84, g - 88.0 * andares - 112, 4);
        canto(x + 28, g - 88.0 * andares - 40, 2);
        chao(210);
        if (d > .2) bichos.add(Bicho(TipoBicho.resmungo, x - 130, x - 20, g, vel: 40));
      case 't': // túnel baixo
        chao(480);
        bloco(x0 + 56, g - 78, 52);
        bloco(x0 + 130, g - 190, 290, 66);
        bichos.add(Bicho(TipoBicho.resmungo, x0 + 190, x0 + 400, g, vel: 46 + 20 * d));
        if (d > .4) bichos.add(Bicho(TipoBicho.resmungo, x0 + 190, x0 + 400, g, vel: 46 + 20 * d, fase: .5));
        linha(x0 + 180, g - 36, 5);
        linha(x0 + 180, g - 226, 3);
        canto(x0 + 380, g - 228, 3);
      case 'u': // carona
        final vai = 620 + 260 * d;
        chao(70);
        pisos.add(Piso(TipoPiso.carona, x + 12, g - 4, 112, dx: vai));
        for (var k = 0; k < 3; k++) {
          final px = x + 250 + k * (vai - 200) / 3;
          k.isEven
              ? bichos.add(Bicho(TipoBicho.zumzum, px - 30, px + 30, g - 20, vel: 24, sobe: 56, fase: k * .3))
              : perigos.add(Perigo(TipoPerigo.peixe, px, 372, 180, periodo: 2.6));
          vaga
            ..add(Offset(px + 70, g - 90))
            ..add(Offset(px + 104, g - 110));
          if (k == 1) canto(px + 60, g - 160, 3);
        }
        x += vai + 150;
      case 'v': // Espinhudos
        chao(420);
        final q = d > .4 ? 3 : 2;
        for (var k = 0; k < q; k++) {
          final px = x0 + 110 + k * 130.0;
          bichos.add(Bicho(TipoBicho.espinhudo, px, d > .3 ? px + 44 : px, g, vel: 24, fase: k * .3));
          arco(px - 40, g - 66, 90, 46, 3);
        }
        canto(x0 + 180, g - 160, 2);

      // ----- debaixo da água -----
      case 'A': // passeio com peixes
        chao(460);
        bichos
          ..add(Bicho(TipoBicho.baiacu, x0 + 90, x0 + 400, 200, vel: 50 + 30 * d, sobe: 50))
          ..add(Bicho(TipoBicho.baiacu, x0 + 90, x0 + 400, 300, vel: 60, fase: .5));
        arco(x0 + 60, 220, 340, 100, 7);
        canto(x0 + 230, 60, 1);
      case 'B': // colunas de coral
        chao(560);
        for (var k = 0; k < 3; k++) {
          final vao = 158 - 44 * d, meio = r.entre(130, 230), px = x0 + 80 + k * 170;
          bloco(px, -300, 54, 300 + meio - vao / 2);
          bloco(px, meio + vao / 2, 54, g - meio - vao / 2 + 4);
          vaga.add(Offset(px + 27, meio));
          vaga.add(Offset(px + 110, meio + 30));
          if (k > 0) canto(px - 58, k == 1 ? 50 : 300, 2);
        }
      case 'C': // águas-vivas
        chao(500);
        for (var k = 0; k < 3 + (d > .5 ? 1 : 0); k++) {
          final px = x0 + 90 + k * 118.0;
          bichos.add(Bicho(TipoBicho.aguaviva, px, px, 320, sobe: 210, fase: k * .33));
          vaga.add(Offset(px + 58, 190));
        }
        canto(x0 + 266, 56, 2);
      case 'D': // jardim de ouriços
        chao(520);
        for (var k = 0; k < 3; k++) {
          perigos.add(Perigo(TipoPerigo.espinhos, x0 + 70 + k * 150, g, 96));
        }
        bloco(x0 + 150, 190, 70, 30);
        bloco(x0 + 320, 130, 70, 30);
        perigos.add(Perigo(TipoPerigo.roda, x0 + 430, 180, 58 + 20 * d, periodo: 3.8));
        linha(x0 + 162, 156, 2);
        linha(x0 + 332, 96, 2);
        canto(x0 + 400, 300, 3);
      case 'E': // cardume e caixas
        chao(520);
        for (var k = 0; k < 4; k++) {
          bichos.add(Bicho(TipoBicho.baiacu, x0 + 120, x0 + 480, 90 + k * 72.0, vel: 66 + 20 * d, fase: k * .27));
        }
        pisos.add(Piso(TipoPiso.caixa, x0 + 230, 190, 40, h: 40, dentro: Poder.bolha));
        arco(x0 + 90, 130, 350, 50, 6);
        canto(x0 + 300, 310, 2);
    }
  }
}
