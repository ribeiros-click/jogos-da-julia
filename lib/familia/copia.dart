import 'dart:convert';
import 'dart:ui' show Rect;

import 'package:file_selector/file_selector.dart';
import 'package:share_plus/share_plus.dart';

import '../common.dart';
import '../games/atelie/pecas.dart' show Personagem;
import '../recompensas/recompensas.dart';
import 'diario.dart';
import 'perfis.dart';

enum ErroCopia { estragada, maisNova }

class CriancaCopiada {
  final String nome;
  final Personagem rosto;
  final Map<String, Object> dados;
  const CriancaCopiada(this.nome, this.rosto, this.dados);
  int get estrelas => dados['estrelas'] as int? ?? 0;
}

/// Uma cópia já conferida, pronta para entrar no aparelho.
class CopiaLida {
  final List<CriancaCopiada> criancas;
  final Map<String, String> aparelho;
  const CopiaLida(this.criancas, this.aparelho);
}

/// Guarda todas as crianças num arquivo e traz de volta em outro aparelho.
class Copia {
  static const versao = 1, tamanhoMaximo = 8 * 1024 * 1024;
  static const _doAparelho = ['placares', 'jogador_0', 'jogador_1'];

  /// O que pode entrar por um arquivo, e de que tipo. O resto é ignorado.
  static final _tipos = <RegExp, bool Function(Object?)>{
    RegExp(r'^(estrelas|estrelas_vida|nivel_visto|pula_recorde|piano_recorde|corrida_(moedas|fruta|fruta_usar|cesta|vestido|vestidos|\d+)|(lab|jardim|blocos|borboletas|detetive|doces|lagarta|acampamento|golfe|reino)_\d+|(blocos|doces|lagarta)_recorde|junta_(maior|recorde_\w+)|caca_tamanho|(pizza|relogio)_n_\w+|(cont|aberto)_\w+)$'):
        (v) => v is int && v >= 0,
    RegExp(r'^(pint_done_\w+|moda_d_\w+|voz|calmo|vibrar|reino_calmo|tabuada_rapida|inicio_lista)$'): (v) => v is bool,
    RegExp(r'^(idioma|missoes|vila|bicho|acamp_\d|blocos_(dia|livre)|junta_(dia|jogo_\w+)|quarto|moda_(looks|livre|quarto)|ap_\w+)$'): (v) => v is String,
    RegExp(r'^(figurinhas|quarto_itens|forca_vistas|pizza_(iguais|rever)|pint_(?!done_)\w+)$'): (v) => v is List && v.every((x) => x is String),
  };

  static bool aceita(String chave, Object? v) =>
      _tipos.entries.where((t) => t.key.hasMatch(chave)).firstOrNull?.value(v) ?? false;

  static int _soma(Object o) {
    var a = 1, b = 0;
    for (final x in utf8.encode(jsonEncode(o))) {
      a = (a + x) % 65521;
      b = (b + a) % 65521;
    }
    return b * 65536 + a;
  }

  static String gerar() {
    final criancas = [
      for (final p in Perfis.lista)
        {
          'nome': p.nome,
          'rosto': p.rosto.name,
          'dados': {
            for (final k in Perfis.dadosDe(p.id).getKeys())
              if (aceita(k, Perfis.dadosDe(p.id).get(k))) k: Perfis.dadosDe(p.id).get(k),
          },
        },
    ];
    final aparelho = {for (final k in _doAparelho) k: ?Store.prefs.getString(k)};
    return jsonEncode({
      'app': 'jogos-da-julia',
      'versao': versao,
      'soma': _soma([criancas, aparelho]),
      'criancas': criancas,
      'aparelho': aparelho,
    });
  }

  /// Confere o arquivo inteiro antes de mexer em qualquer coisa.
  static CopiaLida ler(String texto) {
    try {
      final d = jsonDecode(texto) as Map<String, dynamic>;
      if (d['app'] != 'jogos-da-julia') throw ErroCopia.estragada;
      if (d['versao'] as int > versao) throw ErroCopia.maisNova;
      if (d['soma'] != _soma([d['criancas'], d['aparelho']])) throw ErroCopia.estragada;
      final rostos = Personagem.values.asNameMap();
      final lidas = [
        for (final c in d['criancas'] as List)
          CriancaCopiada(c['nome'] as String, rostos[c['rosto']] ?? Personagem.luna, {
            for (final e in (c['dados'] as Map<String, dynamic>).entries)
              if (aceita(e.key, e.value)) e.key: e.value as Object,
          }),
      ];
      if (lidas.isEmpty || lidas.any((c) => c.nome.trim().isEmpty)) throw ErroCopia.estragada;
      return CopiaLida(lidas, {
        for (final e in (d['aparelho'] as Map<String, dynamic>).entries)
          if (_doAparelho.contains(e.key) && e.value is String) e.key: e.value as String,
      });
    } on ErroCopia {
      rethrow;
    } catch (_) {
      throw ErroCopia.estragada;
    }
  }

  /// Num aparelho novo, a criança que ainda não jogou dá lugar às da cópia.
  static Perfil? get _semUso {
    if (Perfis.lista.length != 1) return null;
    final p = Perfis.lista.single;
    const nadaDemais = {'idioma', 'missoes', 'nivel_visto', 'voz', 'calmo', 'vibrar'};
    return Perfis.dadosDe(p.id).getKeys().difference(nadaDemais).isEmpty ? p : null;
  }

  static int get cabem => Perfis.maximo - Perfis.lista.length + (_semUso == null ? 0 : 1);

  /// Traz as crianças como perfis novos. Nada do aparelho é apagado.
  /// Devolve quantas entraram.
  static Future<int> trazer(CopiaLida c) async {
    final semUso = _semUso;
    final novas = c.criancas.take(cabem).toList();
    if (novas.isEmpty) return 0;
    Future<void> gravar(int id, CriancaCopiada x) async {
      final d = Perfis.dadosDe(id);
      for (final e in x.dados.entries) {
        await switch (e.value) {
          final int v => d.setInt(e.key, v),
          final bool v => d.setBool(e.key, v),
          final String v => d.setString(e.key, v),
          final List v => d.setStringList(e.key, v.cast<String>()),
          _ => Future.value(false),
        };
      }
    }

    for (final (i, x) in novas.indexed) {
      if (i == 0 && semUso != null) {
        await Perfis.dadosDe(semUso.id).apagarTudo();
        Perfis.mudar(semUso.id, x.nome, x.rosto);
        await gravar(semUso.id, x);
      } else {
        await gravar(Perfis.criar(x.nome, x.rosto).id, x);
      }
    }
    for (final e in c.aparelho.entries) {
      if (Store.prefs.getString(e.key) == null) await Store.prefs.setString(e.key, e.value);
    }
    if (semUso != null) Store.trocar(semUso.id); // os dados de quem joga mudaram
    return novas.length;
  }

  // ----- arquivo; trocados nos testes -----
  static Future<void> Function(String texto, Rect? origem) entregar = (texto, origem) async {
    final nome = 'jogos-da-julia-${Diario.dia(Recompensas.agora())}.json';
    await SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(utf8.encode(texto), name: nome, mimeType: 'application/json')],
      fileNameOverrides: [nome],
      sharePositionOrigin: origem, // o iPad precisa saber de onde a janela sai
    ));
  };

  /// O texto do arquivo escolhido, ou null se a pessoa desistiu.
  static Future<String?> Function() escolher = () async {
    final f = await openFile(acceptedTypeGroups: const [
      XTypeGroup(
        label: 'Jogos da Julia',
        extensions: ['json'],
        mimeTypes: ['application/json', 'text/plain', 'application/octet-stream'],
        uniformTypeIdentifiers: ['public.json', 'public.plain-text'],
      ),
    ]);
    if (f == null) return null;
    if (await f.length() > tamanhoMaximo) throw ErroCopia.estragada;
    try {
      return utf8.decode(await f.readAsBytes());
    } on FormatException {
      throw ErroCopia.estragada;
    }
  };
}
