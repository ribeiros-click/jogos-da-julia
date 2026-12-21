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
  final int ceu, chao, trilha, faixa; // cores
  const Mundo(this.nome, this.icone, this.bichos, this.enfeites, this.ceu, this.chao, this.trilha, this.faixa);
}

const mundosCorrida = [
  Mundo('corrida_mundo1', '🌾', [Especie('🐷', .5), Especie('🐐', .5), Especie('🐑', .55), Especie('🐄', .7)],
      ['🌻', '🌳', '🌾', '🏡', '🌼', '🐓'], 0xFFBDE7FF, 0xFF8FD16A, 0xFFF3D9A4, 0xFFFFF4DC),
  Mundo('corrida_mundo2', '🌲', [Especie('🐰', .45), Especie('🦊', .5), Especie('🦌', .65), Especie('🐻', .75)],
      ['🌲', '🍄', '🌳', '🌿', '🌲', '🦋'], 0xFFCDEFD8, 0xFF5FB36B, 0xFFD9B48A, 0xFFF1DFC6),
  Mundo('corrida_mundo3', '🏖️', [Especie('🦀', .45), Especie('🐢', .55), Especie('🦭', .7), Especie('🦛', .8)],
      ['🌴', '🐚', '⛱️', '🌴', '🪸', '🦩'], 0xFFFFE3C2, 0xFF7FD3E8, 0xFFFFE8B0, 0xFFFFF6DA),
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

const totalFases = 15;
const fasesPorMundo = 5;

final List<FaseCorrida> fasesCorrida = [for (var n = 1; n <= totalFases; n++) gerarFase(n)];

/// Monta a fase [n] sempre do mesmo jeito (a semente é o número da fase).
FaseCorrida gerarFase(int n) {
  final r = Random(n * 7919 + 13);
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
      final boa = opBoa(), ruim = opRuim();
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
    z += 7;
  }
  return FaseCorrida(n, mundo, z + 4, eventos, f);
}

T _sorteia<T>(Random r, List<T> l) => l[r.nextInt(l.length)];
