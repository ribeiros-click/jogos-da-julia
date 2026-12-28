import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../dados.dart';
import '../games/atelie/pecas.dart' show Personagem;

class Perfil {
  final int id;
  final String nome;
  final Personagem rosto;
  const Perfil(this.id, this.nome, this.rosto);
}

/// As crianças deste aparelho. Quem troca de criança é o `Store.trocar`.
class Perfis {
  static const maximo = 6, tamanhoNome = 14;
  static const _primeira = Perfil(1, 'Julia', Personagem.luna);

  static late SharedPreferences _p;
  static List<Perfil> lista = const [_primeira];
  static int _atual = 1;

  /// Verdadeiro até alguém dizer quem vai jogar (só com duas ou mais crianças).
  static bool perguntar = false;

  static void iniciar(SharedPreferences p) {
    _p = p;
    lista = _ler();
    final salvo = p.getInt('perfil_atual') ?? 1;
    _atual = lista.any((x) => x.id == salvo) ? salvo : lista.first.id;
    perguntar = lista.length > 1;
  }

  static List<Perfil> _ler() {
    try {
      final rostos = Personagem.values.asNameMap();
      final l = [
        for (final d in jsonDecode(_p.getString('perfis') ?? '[]') as List)
          Perfil(d['id'] as int, d['nome'] as String, rostos[d['rosto']] ?? Personagem.luna),
      ];
      if (l.isNotEmpty) return l;
    } catch (_) {} // lista estragada: volta para a primeira criança
    return [_primeira];
  }

  static void _salvar() => _p.setString(
      'perfis', jsonEncode([for (final x in lista) {'id': x.id, 'nome': x.nome, 'rosto': x.rosto.name}]));

  static Perfil get atual => lista.firstWhere((x) => x.id == _atual, orElse: () => lista.first);
  static bool get cheio => lista.length >= maximo;
  static Dados dadosDe(int id) => Dados(_p, id);

  static void escolher(int id) {
    _atual = id;
    perguntar = false;
    _p.setInt('perfil_atual', id);
  }

  /// Nome limpo e diferente dos que já existem ("Bia", "Bia 2"...).
  static String _nomeLivre(String nome, {int? menos}) {
    final usados = {for (final x in lista) if (x.id != menos) x.nome.toLowerCase()};
    var limpo = nome.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (limpo.runes.length > tamanhoNome) limpo = String.fromCharCodes(limpo.runes.take(tamanhoNome)).trim();
    var livre = limpo;
    for (var n = 2; usados.contains(livre.toLowerCase()); n++) {
      livre = '$limpo $n';
    }
    return livre;
  }

  static Perfil criar(String nome, Personagem rosto) {
    // o 1 é sempre da primeira criança, mesmo que ela seja apagada
    final id = lista.fold(1, (m, x) => max(m, x.id)) + 1;
    final novo = Perfil(id, _nomeLivre(nome), rosto);
    lista = [...lista, novo];
    _salvar();
    return novo;
  }

  static void mudar(int id, String nome, Personagem rosto) {
    lista = [for (final x in lista) x.id == id ? Perfil(id, _nomeLivre(nome, menos: id), rosto) : x];
    _salvar();
  }

  /// Apaga a criança e tudo o que é dela. Sempre sobra pelo menos uma.
  static Future<bool> apagar(int id) async {
    if (lista.length < 2) return false;
    lista = [for (final x in lista) if (x.id != id) x];
    _salvar();
    await dadosDe(id).apagarTudo();
    return true;
  }
}
