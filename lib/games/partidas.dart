import 'dart:convert';

import '../common.dart';
import '../i18n.dart';
import '../nomes.dart';

/// Uma brincadeira marcada no contador, por exemplo "No restaurante".
class Partida {
  String nome;
  final List<int> pontos;

  /// Nomes trocados dos jogadores; null é o nome original.
  List<String?> jogadores;
  final DateTime dia;

  Partida({this.nome = '', List<int>? pontos, List<String?>? jogadores, DateTime? dia})
      : pontos = pontos ?? [0, 0],
        jogadores = jogadores ?? Jogadores.trocados,
        dia = dia ?? DateTime.now();

  Partida.deJson(Map<String, dynamic> j)
      : nome = j['nome'] as String,
        pontos = List<int>.from(j['pontos'] as List),
        jogadores = List<String?>.from(j['jogadores'] as List),
        dia = DateTime.parse(j['dia'] as String);

  Map<String, dynamic> toJson() => {'nome': nome, 'pontos': pontos, 'jogadores': jogadores, 'dia': dia.toIso8601String()};

  bool get zerada => pontos[0] == 0 && pontos[1] == 0;
  String get titulo => nome.isEmpty ? tr('sem_nome') : nome;
  String get diaMes => switch (idioma) {
        Idioma.en || Idioma.zh => '${dia.month}/${dia.day}',
        _ => '${dia.day}/${dia.month}',
      };
}

/// Todas as partidas salvas. A primeira é a que está na tela.
class Partidas {
  final List<Partida> lista;
  Partidas._(this.lista);

  Partida get atual => lista.first;

  factory Partidas.ler() {
    final salvo = Store.prefs.getString('placares');
    if (salvo != null) {
      return Partidas._([for (final j in jsonDecode(salvo) as List) Partida.deJson(j as Map<String, dynamic>)]);
    }
    // Até a versão 1.4.0 havia um placar só, sem nome.
    return Partidas._([
      Partida(pontos: [for (var i = 0; i < 2; i++) Store.prefs.getInt('placar_$i') ?? 0]),
    ]);
  }

  void salvar() {
    atual.jogadores = Jogadores.trocados;
    Store.prefs.setString('placares', jsonEncode(lista));
  }

  /// Começa outra partida; a atual fica guardada, a não ser que esteja vazia.
  void nova(String nome) {
    salvar();
    if (atual.zerada && atual.nome.isEmpty) lista.removeAt(0);
    lista.insert(0, Partida(nome: nome));
    salvar();
  }

  void abrir(Partida p) {
    salvar();
    lista
      ..remove(p)
      ..insert(0, p);
    Jogadores.trocados = p.jogadores;
    salvar();
  }

  void apagar(Partida p) {
    salvar();
    lista.remove(p);
    if (lista.isEmpty) lista.add(Partida());
    Jogadores.trocados = atual.jogadores;
    salvar();
  }
}
