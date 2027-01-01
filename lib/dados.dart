import 'package:shared_preferences/shared_preferences.dart';

/// O que vale para o aparelho todo, seja quem for que esteja jogando.
const chavesDoAparelho = {
  'som', 'estatisticas', 'aparelho_teste', 'estat_dia', 'estat_novo', 'jogador_0', 'jogador_1', 'placar_0', 'placar_1', 'placares', 'perfis', 'perfil_atual', //
  'loja_inicio', 'loja_conferiu', 'loja_versao', 'loja_depois', 'loja_play_aberta', 'avaliar_convite', 'avaliou', //
};

/// Os dados de uma criança.
///
/// A criança 1 usa as chaves sem prefixo: são as mesmas de antes da versão 2.0,
/// então o que já estava salvo continua no lugar, sem copiar nada. As outras
/// guardam tudo com `p2/`, `p3/`...
class Dados {
  final SharedPreferences bruto;
  final int perfil;
  const Dados(this.bruto, this.perfil);

  static final _deOutra = RegExp(r'^p\d+/');
  String get _prefixo => perfil == 1 ? '' : 'p$perfil/';
  String _k(String c) => chavesDoAparelho.contains(c) ? c : '$_prefixo$c';

  Object? get(String c) => bruto.get(_k(c));
  int? getInt(String c) => bruto.getInt(_k(c));
  bool? getBool(String c) => bruto.getBool(_k(c));
  String? getString(String c) => bruto.getString(_k(c));
  List<String>? getStringList(String c) => bruto.getStringList(_k(c));
  Future<bool> setInt(String c, int v) => bruto.setInt(_k(c), v);
  Future<bool> setBool(String c, bool v) => bruto.setBool(_k(c), v);
  Future<bool> setString(String c, String v) => bruto.setString(_k(c), v);
  Future<bool> setStringList(String c, List<String> v) => bruto.setStringList(_k(c), v);
  Future<bool> remove(String c) => bruto.remove(_k(c));

  /// As chaves desta criança, sem prefixo e sem as do aparelho.
  Set<String> getKeys() => perfil == 1
      ? {for (final k in bruto.getKeys()) if (!_deOutra.hasMatch(k) && !chavesDoAparelho.contains(k)) k}
      : {for (final k in bruto.getKeys()) if (k.startsWith(_prefixo)) k.substring(_prefixo.length)};

  Future<void> apagarTudo() async {
    for (final k in getKeys()) {
      await remove(k);
    }
  }
}
