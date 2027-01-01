import 'dart:convert';
import 'dart:ui';

import '../common.dart';
import '../games/bicho/regras.dart' show Bichinhos;

/// Espaço do quarto. A parede vai até [chao]; daí para baixo é o piso.
const quartoL = 300.0, quartoA = 330.0, chao = 210.0;

enum Aba {
  moveis('🛏️'),
  parede('🖼️'),
  enfeites('🧸'),
  bichos('🐾'),
  cores('🎨');

  final String icone;
  const Aba(this.icone);
}

/// Onde o item fica: pendurado, em pé no chão, deitado no chão (tapete),
/// ou trocando a parede e o piso inteiros.
enum Lugar { parede, chao, tapete, papel, piso }

/// Itens do quartinho. O nome é usado no que fica salvo: não renomear.
/// Preço em estrelas, nível que libera, tamanho e lugar em que aparece ao chegar.
enum Item {
  cama(Aba.moveis, Lugar.chao, 0, 1, Size(122, 70), Offset(232, 262)),
  banquinho(Aba.moveis, Lugar.chao, 10, 1, Size(40, 38), Offset(170, 300)),
  puff(Aba.moveis, Lugar.chao, 20, 1, Size(58, 42), Offset(60, 306)),
  mesa(Aba.moveis, Lugar.chao, 40, 2, Size(100, 74), Offset(70, 262)),
  estante(Aba.moveis, Lugar.chao, 40, 2, Size(70, 122), Offset(42, 236)),
  sofa(Aba.moveis, Lugar.chao, 45, 3, Size(112, 64), Offset(90, 316)),
  guardaRoupa(Aba.moveis, Lugar.chao, 50, 3, Size(82, 138), Offset(46, 238)),
  penteadeira(Aba.moveis, Lugar.chao, 60, 4, Size(80, 118), Offset(150, 238)),
  barraca(Aba.moveis, Lugar.chao, 60, 5, Size(104, 120), Offset(70, 290)),
  casinha(Aba.moveis, Lugar.chao, 70, 6, Size(84, 104), Offset(250, 314)),
  camaPrincesa(Aba.moveis, Lugar.chao, 80, 7, Size(136, 150), Offset(226, 268)),
  janela(Aba.parede, Lugar.parede, 0, 1, Size(86, 88), Offset(64, 122)),
  quadro(Aba.parede, Lugar.parede, 15, 1, Size(52, 46), Offset(150, 76)),
  bandeirinhas(Aba.parede, Lugar.parede, 15, 1, Size(150, 40), Offset(150, 44)),
  relogio(Aba.parede, Lugar.parede, 20, 2, Size(44, 44), Offset(210, 66)),
  luzinhas(Aba.parede, Lugar.parede, 20, 2, Size(160, 40), Offset(180, 48)),
  prateleira(Aba.parede, Lugar.parede, 25, 3, Size(88, 48), Offset(222, 128)),
  espelho(Aba.parede, Lugar.parede, 30, 4, Size(50, 78), Offset(160, 158)),
  luaEstrelas(Aba.parede, Lugar.parede, 35, 5, Size(76, 62), Offset(220, 92)),
  planta(Aba.enfeites, Lugar.chao, 10, 1, Size(44, 66), Offset(134, 236)),
  bola(Aba.enfeites, Lugar.chao, 10, 1, Size(30, 30), Offset(204, 314)),
  urso(Aba.enfeites, Lugar.chao, 15, 1, Size(48, 56), Offset(262, 312)),
  tapete(Aba.enfeites, Lugar.tapete, 15, 1, Size(150, 48), Offset(126, 316)),
  abajur(Aba.enfeites, Lugar.chao, 20, 2, Size(42, 84), Offset(160, 240)),
  tapeteCoracao(Aba.enfeites, Lugar.tapete, 25, 3, Size(130, 58), Offset(150, 318)),
  globo(Aba.enfeites, Lugar.chao, 30, 4, Size(42, 56), Offset(190, 244)),
  aquario(Aba.enfeites, Lugar.chao, 45, 5, Size(66, 78), Offset(120, 246)),
  coelho(Aba.bichos, Lugar.chao, 50, 3, Size(42, 54), Offset(100, 310)),
  gato(Aba.bichos, Lugar.chao, 60, 4, Size(52, 56), Offset(200, 318)),
  cachorro(Aba.bichos, Lugar.chao, 60, 5, Size(56, 58), Offset(56, 318)),
  baleia(Aba.bichos, Lugar.chao, 0, 1, Size(74, 70), Offset(236, 316)),
  filhote(Aba.bichos, Lugar.chao, 0, 1, Size(64, 86), Offset(176, 320)),
  papelRosa(Aba.cores, Lugar.papel, 0, 1, Size(60, 60), Offset.zero),
  papelListras(Aba.cores, Lugar.papel, 10, 1, Size(60, 60), Offset.zero),
  papelFlores(Aba.cores, Lugar.papel, 20, 3, Size(60, 60), Offset.zero),
  papelCeu(Aba.cores, Lugar.papel, 30, 5, Size(60, 60), Offset.zero),
  pisoMadeira(Aba.cores, Lugar.piso, 0, 1, Size(60, 60), Offset.zero),
  pisoXadrez(Aba.cores, Lugar.piso, 15, 2, Size(60, 60), Offset.zero),
  pisoCarpete(Aba.cores, Lugar.piso, 20, 4, Size(60, 60), Offset.zero);

  final Aba aba;
  final Lugar lugar;
  final int preco, nivel;
  final Size tam;
  final Offset inicio; // centro embaixo
  const Item(this.aba, this.lugar, this.preco, this.nivel, this.tam, this.inicio);
  String get chave => 'item_$name';

  /// Não se compra: a baleia vem do Junta Bichinhos e o filhote, do Meu Bichinho.
  bool get premio => this == baleia || this == filhote;
  bool get _ganho => this == filhote ? Bichinhos.ler().atual != null : (Store.prefs.getInt('junta_maior') ?? 0) >= 11;
  bool get solto => lugar != Lugar.papel && lugar != Lugar.piso;
}

/// Onde algo está no quarto: ponto do meio, embaixo, e se está virado.
class Posto {
  final Offset pe;
  final bool virado;
  const Posto(this.pe, [this.virado = false]);
}

enum Compra { feita, semNivel, semEstrelas, jaTem }

/// O quarto dela. Tudo fica só no aparelho e nada se perde.
class Quarto {
  final Set<Item> meus;
  final Map<Item, Posto> postos; // o que está à mostra
  Item papel, piso;
  Posto ela;

  Quarto._(this.meus, this.postos, this.papel, this.piso, this.ela);

  static const tamEla = Size(76, 128);
  static const _elaInicio = Posto(Offset(128, 306));

  /// Mantém dentro do quarto: quadro na parede, móvel com o pé no chão.
  static Offset prender(Offset pe, Size tam, Lugar l) {
    final x = pe.dx.clamp(tam.width / 2, quartoL - tam.width / 2).toDouble();
    final (a, b) = switch (l) {
      Lugar.parede => (tam.height + 4, chao - 6),
      Lugar.tapete => (chao + tam.height + 4, quartoA - 4),
      _ => (chao + 16, quartoA - 6),
    };
    return Offset(x, pe.dy.clamp(a, b).toDouble());
  }

  static Quarto ler() {
    final p = Store.prefs;
    final nomes = Item.values.asNameMap();
    final meus = {
      for (final i in Item.values) if (i.premio ? i._ganho : i.preco == 0) i,
      for (final n in p.getStringList('quarto_itens') ?? const <String>[]) ?nomes[n],
    };
    var papel = Item.papelRosa, piso = Item.pisoMadeira, ela = _elaInicio;
    var postos = {Item.janela: Posto(Item.janela.inicio), Item.cama: Posto(Item.cama.inicio)};
    Posto? posto(Object? v, Size t, Lugar l) => v is List && v.length == 3 && v[0] is num && v[1] is num
        ? Posto(prender(Offset((v[0] as num).toDouble(), (v[1] as num).toDouble()), t, l), v[2] == true)
        : null;
    try {
      final d = jsonDecode(p.getString('quarto') ?? '') as Map<String, dynamic>;
      final lidos = <Item, Posto>{};
      (d['i'] as Map<String, dynamic>).forEach((n, v) {
        final i = nomes[n];
        if (i == null || !i.solto || !meus.contains(i)) return;
        if (posto(v, i.tam, i.lugar) case final q?) lidos[i] = q;
      });
      postos = lidos;
      final a = nomes[d['papel']], b = nomes[d['piso']];
      if (a?.lugar == Lugar.papel && meus.contains(a)) papel = a!;
      if (b?.lugar == Lugar.piso && meus.contains(b)) piso = b!;
      ela = posto(d['ela'], tamEla, Lugar.chao) ?? _elaInicio;
    } catch (_) {} // primeira vez ou dados estragados: quarto inicial, com o que ela comprou
    return Quarto._(meus, postos, papel, piso, ela);
  }

  void salvar() {
    List<Object> v(Posto p) => [p.pe.dx.round(), p.pe.dy.round(), p.virado];
    Store.prefs.setString(
        'quarto',
        jsonEncode({
          'i': {for (final e in postos.entries) e.key.name: v(e.value)},
          'papel': papel.name,
          'piso': piso.name,
          'ela': v(ela),
        }));
  }

  Compra podeComprar(Item i, int nivel) => meus.contains(i)
      ? Compra.jaTem
      : i.premio || nivel < i.nivel
          ? Compra.semNivel
          : Store.estrelas.value < i.preco
              ? Compra.semEstrelas
              : Compra.feita;

  Compra comprar(Item i, int nivel) {
    final r = podeComprar(i, nivel);
    if (r != Compra.feita) return r;
    meus.add(i);
    Store.prefs.setStringList('quarto_itens', [for (final m in meus) if (m.preco > 0) m.name]);
    Store.gastar(i.preco);
    usar(i);
    return r;
  }

  /// Põe no quarto (ou troca a parede e o piso).
  void usar(Item i) {
    switch (i.lugar) {
      case Lugar.papel:
        papel = i;
      case Lugar.piso:
        piso = i;
      default:
        postos[i] = Posto(prender(i.inicio, i.tam, i.lugar));
    }
    salvar();
  }

  bool emUso(Item i) => postos.containsKey(i) || papel == i || piso == i;

  void guardar(Item i) {
    postos.remove(i);
    salvar();
  }

  /// Do fundo para a frente: parede, tapetes e o resto pela altura do pé.
  /// `null` é a personagem.
  List<Item?> get ordem {
    int camada(Item? i) => switch (i?.lugar) { Lugar.parede => 0, Lugar.tapete => 1, _ => 2 };
    double pe(Item? i) => i == null ? ela.pe.dy : postos[i]!.pe.dy;
    return <Item?>[...postos.keys, null]..sort((a, b) {
        final c = camada(a).compareTo(camada(b));
        return c != 0 ? c : pe(a).compareTo(pe(b));
      });
  }

  Rect area(Item? i) {
    final t = i?.tam ?? tamEla, pe = i == null ? ela.pe : postos[i]!.pe;
    return Rect.fromLTWH(pe.dx - t.width / 2, pe.dy - t.height, t.width, t.height);
  }
}
