import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'common.dart';
import 'i18n.dart';
import 'sobre.dart' show versaoApp;

/// Contador anônimo: manda só "qual jogo foi aberto" e "uma fase foi concluída" para o site do app.
/// Sem identificador, sem dados do aparelho; a criança pode jogar sem internet.
class Estatisticas {
  static const _url = 'https://juju.ribeiros.click/api/contar.php';

  static bool get ativo => Store.prefs.getBool('estatisticas') ?? true;
  static set ativo(bool v) => Store.prefs.setBool('estatisticas', v);

  /// Aparelho de quem testa o app: conta separado de quem joga de verdade.
  static bool get deTeste => Store.prefs.getBool('aparelho_teste') ?? false;
  static set deTeste(bool v) => Store.prefs.setBool('aparelho_teste', v);

  static String? _jogo;

  /// Recebe o aviso no lugar da internet, só nos testes automáticos.
  @visibleForTesting
  static void Function(Map<String, Object> aviso)? espiao;

  static void appAberto() => _enviar('app');
  static void jogoAberto(String jogo) {
    _jogo = jogo;
    _enviar('jogo', jogo);
  }

  /// Uma fase ou partida do jogo aberto terminou bem.
  static void faseConcluida() {
    if (_jogo != null) _enviar('fase', _jogo);
  }

  static void _enviar(String evento, [String? jogo]) {
    if (!ativo) return;
    final aviso = <String, Object>{
      'e': evento,
      'j': ?jogo,
      'l': idioma.name,
      'v': versaoApp,
      'p': kIsWeb ? 'web' : defaultTargetPlatform.name,
      if (deTeste) 't': 1,
    };
    if (espiao != null) return espiao!(aviso);
    if (kDebugMode) return;
    final corpo = jsonEncode(aviso);
    http
        .post(Uri.parse(_url), headers: {'Content-Type': 'application/json'}, body: corpo)
        .timeout(const Duration(seconds: 8))
        .then((_) {}, onError: (_) {}); // sem internet: tudo bem, não conta
  }
}
