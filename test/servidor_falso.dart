/// As mesmas regras de loja/site/api/partida.php, na memória.
class ServidorFalso {
  final partidas = <String, Map<String, dynamic>>{};
  bool fora = false;
  int _n = 0;

  /// Faz o pedido valer, mas perde a resposta no caminho.
  bool perderResposta = false;

  Future<(int, Map<String, dynamic>)> pedir(Map<String, Object?> d) async {
    if (fora) throw Exception('sem internet');
    final r = _pedir(d);
    if (perderResposta && d.containsKey('v')) {
      perderResposta = false;
      throw Exception('resposta perdida');
    }
    return r;
  }

  (int, Map<String, dynamic>) _pedir(Map<String, Object?> d) {
    if (d['a'] == 'criar') {
      final c = 'AF2${2 + partidas.length}';
      partidas[c] = {'jogo': d['jogo'], 'chaves': ['k${_n++}'], 'lances': <List<int>>[], 'saiu': false, 'sumiu': 0};
      return (200, {'codigo': c, 'chave': partidas[c]!['chaves'][0]});
    }
    final p = partidas[d['codigo']];
    if (p == null) return (404, {'erro': 'acabou'});
    final chaves = p['chaves'] as List;
    if (d['a'] == 'entrar') {
      if (chaves.length > 1 || p['saiu'] == true) return (404, {'erro': 'codigo'});
      chaves.add('k${_n++}');
      return (200, {'chave': chaves[1]});
    }
    final eu = chaves.indexOf(d['chave']);
    if (eu < 0) return (403, {'erro': 'acabou'});
    if (d['a'] == 'sair') p['saiu'] = true;
    final lances = p['lances'] as List<List<int>>;
    if (d['v'] is int && d['n'] == lances.length && chaves.length > 1 && p['saiu'] == false) lances.add([eu, d['v'] as int]);
    return (200, {'dois': chaves.length > 1, 'lances': [...lances], 'saiu': p['saiu'], 'sumiu': p['sumiu']});
  }
}
