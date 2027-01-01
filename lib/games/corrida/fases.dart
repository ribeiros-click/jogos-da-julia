import 'dart:math';

/// Regras e fases da Corrida das Frutas (sem nada de tela, para dar para testar).

enum TipoOp { soma, menos, vezes }

/// O que um portal faz com as frutas da cesta.
class Op {
  final TipoOp tipo;
  final int n;
  const Op(this.tipo, this.n);
  int aplicar(int f) => switch (tipo) {
        TipoOp.soma => f + n,
        TipoOp.menos => max(0, f - n),
        TipoOp.vezes => f * n,
      };
  bool get boa => tipo != TipoOp.menos;
  String get rotulo => switch (tipo) { TipoOp.soma => '+$n', TipoOp.menos => '-$n', TipoOp.vezes => 'x$n' };
}

/// Um bichinho que pode aparecer na trilha.
class Especie {
  final String emoji;
  final double tamanho; // largura na trilha (a trilha vai de -1 a 1)
  const Especie(this.emoji, this.tamanho);
}

class Mundo {
  final String nome, icone;
  final List<Especie> bichos;
  final List<String> enfeites;
  final int ceu, chao, trilha, faixa, poca; // cores
  final double vel; // cada mundo corre um pouco mais
  const Mundo(this.nome, this.icone, this.bichos, this.enfeites, this.ceu, this.chao, this.trilha, this.faixa, this.poca, this.vel);
}

const mundosCorrida = [
  Mundo('corrida_mundo1', '🌾', [Especie('🐷', .5), Especie('🐐', .5), Especie('🐑', .55), Especie('🐄', .7)],
      ['🌻', '🌳', '🌾', '🏡', '🌼', '🐓'], 0xFFBDE7FF, 0xFF8FD16A, 0xFFF3D9A4, 0xFFFFF4DC, 0xFF8A5A34, 5.5),
  Mundo('corrida_mundo2', '🌲', [Especie('🐰', .45), Especie('🦊', .5), Especie('🦌', .65), Especie('🐻', .75)],
      ['🌲', '🍄', '🌳', '🌿', '🌲', '🦋'], 0xFFCDEFD8, 0xFF5FB36B, 0xFFD9B48A, 0xFFF1DFC6, 0xFF6B4423, 5.8),
  Mundo('corrida_mundo3', '🏖️', [Especie('🦀', .45), Especie('🐢', .55), Especie('🦭', .7), Especie('🦛', .8)],
      ['🌴', '🐚', '⛱️', '🌴', '🪸', '🦩'], 0xFFFFE3C2, 0xFF7FD3E8, 0xFFFFE8B0, 0xFFFFF6DA, 0xFF3FA9D8, 6.1),
  Mundo('corrida_mundo4', '❄️', [Especie('🐧', .5), Especie('🐇', .5), Especie('🐺', .65), Especie('🐻', .75)],
      ['🎄', '⛄', '🌲', '🎄', '❄️', '🌲'], 0xFFC9DDF7, 0xFFF4F9FF, 0xFFCFE0F2, 0xFFFFFFFF, 0xFF5FA8DC, 6.4),
  Mundo('corrida_mundo5', '🦁', [Especie('🐒', .5), Especie('🦓', .6), Especie('🦁', .7), Especie('🦏', .8)],
      ['🌴', '🌿', '🌵', '🌳', '🌺', '🌿'], 0xFFFFC58F, 0xFFDDB04E, 0xFFF0D6A0, 0xFFFFF0CF, 0xFF7A4A2B, 6.8),
];

const bocao = Especie('🐘', 1.6);

/// Frutas da loja: quanto cada uma enche a barriga e quanto custa.
class Fruta {
  final String emoji, nome;
  final int valor, preco;
  const Fruta(this.emoji, this.nome, this.valor, this.preco);
}

const frutas = [
  Fruta('🍅', 'fruta_tomate', 1, 0),
  Fruta('🍌', 'fruta_banana', 2, 150),
  Fruta('🍉', 'fruta_melancia', 3, 400),
];

/// Preço de cada nível da cesta (cada nível começa com +3 frutas).
const precosCesta = [80, 160, 300];
const frutasPorCesta = 3;
const frutasIniciais = 3;

sealed class Evento {
  final double z; // distância desde a largada
  const Evento(this.z);
}

/// Dois portais lado a lado (esquerda e direita) ou um portal só que anda de um lado pro outro.
class Portais extends Evento {
  final Op esq;
  final Op? dir;
  const Portais(super.z, this.esq, this.dir);
  bool get movel => dir == null;
}

class Bicho extends Evento {
  final Especie especie;
  final double x;
  final int fome; // em "tomates"
  final bool anda;
  const Bicho(super.z, this.especie, this.x, this.fome, {this.anda = false});
}

/// Um montinho de frutas soltas na trilha.
class Fruteira extends Evento {
  final double x;
  final int qtd;
  const Fruteira(super.z, this.x, this.qtd);
}

/// Uma moeda na trilha: vale na loja.
class Moeda extends Evento {
  final double x;
  const Moeda(super.z, this.x);
}

/// Poça parada ou abelha que vai e vem: quem encosta derruba algumas frutas.
class Tropeco extends Evento {
  final double x;
  final bool abelha;
  const Tropeco(super.z, this.x, {this.abelha = false});

  static int perde(int cesta) => min(cesta, max(1, (cesta * .15).round()));
}

/// Puxa frutas e moedas por alguns segundos.
class Ima extends Evento {
  final double x;
  const Ima(super.z, this.x);
  static const dura = 6.0;
}

class FaseCorrida {
  final int numero;
  final Mundo mundo;
  final double comprimento;
  final List<Evento> eventos;

  /// Frutas que chegam ao Bocão jogando bem (escolhendo sempre o melhor portal), só com tomates.
  final int melhor;
  const FaseCorrida(this.numero, this.mundo, this.comprimento, this.eventos, this.melhor);

  int get meta3 => max(3, (melhor * .7).round());
  int get meta2 => max(2, (melhor * .4).round());
  int estrelas(int entregues) => entregues >= meta3 ? 3 : entregues >= meta2 ? 2 : 1;
}

const totalFases = 25;
const fasesPorMundo = 5;

final List<FaseCorrida> fasesCorrida = [for (var n = 1; n <= totalFases; n++) gerarFase(n)];

/// Monta a fase [n] sempre do mesmo jeito (a semente é o número da fase).
FaseCorrida gerarFase(int n) {
  final r = Random(n * 7919 + 13), extra = Random(n * 104729 + 5);
  final mundoIdx = (n - 1) ~/ fasesPorMundo;
  final mundo = mundosCorrida[mundoIdx];
  final eventos = <Evento>[];
  var f = frutasIniciais; // frutas de quem joga bem
  var z = 10.0;
  final blocos = 6 + n ~/ 2; // fases mais longas aos poucos
  const lanes = [-.5, 0.0, .5];

  Op opBoa() {
    if (f < 40 && r.nextDouble() < (n < 3 ? .25 : .4)) return Op(TipoOp.vezes, n >= 11 && f < 15 && r.nextBool() ? 3 : 2);
    return Op(TipoOp.soma, 2 + r.nextInt(3 + n ~/ 2));
  }

  Op opRuim() => r.nextDouble() < .7
      ? Op(TipoOp.menos, 1 + r.nextInt(2 + n ~/ 3))
      : Op(TipoOp.soma, 1); // às vezes os dois são bons, mas um é melhor

  for (var b = 0; b < blocos; b++) {
    // portais
    if (mundoIdx >= 1 && r.nextDouble() < .3) {
      final op = opBoa();
      eventos.add(Portais(z, op, null));
      f = op.aplicar(f); // quem joga bem pega o portal que anda
    } else {
      var boa = opBoa(), ruim = opRuim();
      if (mundoIdx >= 1 && f >= 4 && f <= 40 && extra.nextDouble() < .4) {
        // os dois são bons: tem que fazer a conta com as frutas da cesta
        final d = 1 + extra.nextInt(3);
        boa = const Op(TipoOp.vezes, 2);
        ruim = Op(TipoOp.soma, extra.nextBool() ? f + d : f - d);
      }
      final esqBoa = r.nextBool();
      eventos.add(Portais(z, esqBoa ? boa : ruim, esqBoa ? ruim : boa));
      f = max(boa.aplicar(f), ruim.aplicar(f));
    }
    z += 7;

    // frutinhas soltas de vez em quando
    if (r.nextDouble() < .45) {
      final q = 2 + r.nextInt(3);
      eventos.add(Fruteira(z - 3.5, _sorteia(r, lanes), q));
      f += q;
    }

    // bichinho com fome: pede uma parte do que a cesta deve ter
    final esp = mundo.bichos[r.nextInt(mundo.bichos.length)];
    final grande = esp.tamanho >= .65;
    final parte = grande ? .35 + r.nextDouble() * .15 : .2 + r.nextDouble() * .15;
    final fome = (f * parte).round().clamp(2, grande ? 18 : 10);
    if (f - fome >= 2) {
      final anda = mundoIdx >= 1 && r.nextDouble() < (mundoIdx == 1 ? .25 : .45);
      eventos.add(Bicho(z, esp, anda ? 0 : _sorteia(r, lanes), fome, anda: anda));
      f -= fome;
    }

    // entre o bichinho e o próximo portal: moedas, poças, abelhas e o ímã
    final faixas = [...lanes]..shuffle(extra);
    if (n >= 2 && extra.nextDouble() < .3 + n * .02) {
      eventos.add(Tropeco(z + 3.5, faixas[0], abelha: mundoIdx >= 2 && extra.nextDouble() < .4));
    }
    if (extra.nextDouble() < .55) {
      for (var k = 0; k < 3; k++) {
        eventos.add(Moeda(z + 2.8 + k * .7, faixas[1]));
      }
    }
    if (n >= 3 && b > 0 && b.isEven && extra.nextDouble() < .35) eventos.add(Ima(z + 3.5, faixas[2]));
    z += 7;
  }
  eventos.sort((a, b) => a.z.compareTo(b.z));
  return FaseCorrida(n, mundo, z + 4, eventos, f);
}

T _sorteia<T>(Random r, List<T> l) => l[r.nextInt(l.length)];
