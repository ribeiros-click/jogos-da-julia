import 'dart:convert';
import 'dart:math';

import '../../common.dart';
import '../../quartinho/itens.dart' show Item, Quarto;
import '../../recompensas/recompensas.dart';

/// Os filhotes. O nome é usado no que fica salvo: não renomear.
enum Especie {
  panda('🎋'),
  gato('🐟'),
  cachorro('🍖'),
  coelho('🥕'),
  raposa('🍇'),
  coruja('🍓');

  /// A comida preferida.
  final String gosta;
  const Especie(this.gosta);
}

const comidas = ['🍎', '🎋', '🐟', '🍖', '🥕', '🍇', '🍓', '🍪'];

enum Cuidado { comer, banho, brincar, dormir }

enum Onde { cabeca, olhos, pescoco, cama }

/// Enfeites, com o preço em estrelas. O nome é usado no que fica salvo: não renomear.
enum Enfeite {
  lacoRosa(Onde.cabeca, 10),
  lacoAzul(Onde.cabeca, 10),
  flor(Onde.cabeca, 15),
  bone(Onde.cabeca, 20),
  festa(Onde.cabeca, 20),
  coroa(Onde.cabeca, 50),
  oculos(Onde.olhos, 15),
  sol(Onde.olhos, 20),
  coracoes(Onde.olhos, 25),
  gravata(Onde.pescoco, 15),
  cachecol(Onde.pescoco, 20),
  medalha(Onde.pescoco, 30),
  almofada(Onde.cama, 25),
  nuvem(Onde.cama, 40);

  final Onde onde;
  final int preco;
  const Enfeite(this.onde, this.preco);
}

const totalTruques = 12, vezesParaAprender = 3, coracoes = 5;

class Filhote {
  final Especie especie;
  String nome;
  int carinho;
  final List<int> truques;
  Filhote(this.especie, this.nome, {this.carinho = 0, List<int>? truques}) : truques = truques ?? List.filled(totalTruques, 0);

  /// Cada cinco corações cheios são um nível de amizade, que libera mais um truque.
  int get amizade => carinho ~/ coracoes;
  int get coracoesCheios => carinho % coracoes;
  int get liberados => min(totalTruques, 2 + amizade);
  bool sabe(int t) => truques[t] >= vezesParaAprender;
  Iterable<int> get sabidos => [for (var t = 0; t < totalTruques; t++) if (sabe(t)) t];

  Map<String, Object> toJson() => {'n': nome, 'c': carinho, 't': truques};
}

/// Os filhotes desta criança, guardados só no aparelho. Nada aqui diminui com
/// o tempo: quem fica uma semana sem jogar encontra tudo como deixou.
class Bichinhos {
  final Map<Especie, Filhote> todos = {};
  final Set<Enfeite> comprados = {};
  final Map<Onde, Enfeite> usando = {};
  Especie? atual;
  Cuidado pedido = Cuidado.comer;

  /// Passou uma semana ou mais sem aparecer: ele só fica mais feliz.
  bool saudade = false;

  Filhote? get filhote => todos[atual];

  static Bichinhos ler() {
    final b = Bichinhos();
    try {
      final d = jsonDecode(Store.prefs.getString('bicho') ?? '') as Map<String, dynamic>;
      for (final e in (d['todos'] as Map<String, dynamic>).entries) {
        final esp = Especie.values.asNameMap()[e.key], f = e.value as Map<String, dynamic>;
        if (esp == null) continue;
        final t = (f['t'] as List).cast<int>();
        b.todos[esp] = Filhote(esp, f['n'] as String,
            carinho: max(0, f['c'] as int), truques: [for (var i = 0; i < totalTruques; i++) i < t.length ? t[i].clamp(0, vezesParaAprender) : 0]);
      }
      for (final n in d['tem'] as List) {
        if (Enfeite.values.asNameMap()[n] case final e?) b.comprados.add(e);
      }
      for (final n in d['usa'] as List) {
        if (Enfeite.values.asNameMap()[n] case final e? when b.comprados.contains(e)) b.usando[e.onde] = e;
      }
      final a = Especie.values.asNameMap()[d['atual']];
      b.atual = b.todos.containsKey(a) ? a : b.todos.keys.firstOrNull;
      b.saudade = _dia - (d['dia'] as int? ?? _dia) >= 7;
      b.pedido = Cuidado.values.asNameMap()[d['quer']] ?? Cuidado.comer;
    } catch (_) {
      b.atual = b.todos.keys.firstOrNull; // sem dados ou dados estragados: fica o que deu para ler
    }
    return b;
  }

  static int get _dia => Recompensas.agora().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

  /// O maior número de truques que um filhote sabe.
  int get maisTruques => todos.values.fold(0, (m, f) => max(m, f.sabidos.length));

  void salvar() => Store.prefs.setString(
      'bicho',
      jsonEncode({
        'dia': _dia,
        'atual': atual?.name,
        'quer': pedido.name,
        'todos': {for (final e in todos.entries) e.key.name: e.value.toJson()},
        'tem': [for (final e in comprados) e.name],
        'usa': [for (final e in usando.values) e.name],
      }));

  void adotar(Especie e, String nome) {
    final primeiro = todos.isEmpty;
    todos[e] ??= Filhote(e, nome);
    atual = e;
    salvar();
    if (primeiro) Quarto.ler().usar(Item.filhote); // vai morar no quartinho também
  }

  /// Um cuidado feito até o fim. O que ele estava pedindo vale em dobro.
  /// Devolve quantos corações ganhou.
  int cuidar(Cuidado c) {
    final n = c == pedido ? 2 : 1;
    filhote!.carinho += n;
    if (c == pedido) pedido = pick([for (final x in Cuidado.values) if (x != c) x]);
    salvar();
    Recompensas.registrar('bicho_cuidado');
    return n;
  }

  /// Acertou o gesto. Devolve true se acabou de aprender.
  bool ensinar(int t) {
    final f = filhote!;
    if (f.sabe(t)) return false;
    f.truques[t]++;
    final novo = f.sabe(t);
    if (novo) {
      f.carinho++;
      Store.addEstrelas(1);
    }
    salvar();
    return novo;
  }

  bool comprar(Enfeite e) {
    if (comprados.contains(e) || !Store.gastar(e.preco)) return false;
    comprados.add(e);
    usando[e.onde] = e;
    salvar();
    return true;
  }

  void vestir(Enfeite e) {
    usando[e.onde] == e ? usando.remove(e.onde) : usando[e.onde] = e;
    salvar();
  }
}
