import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'common.dart';
import 'i18n.dart';
import 'sobre.dart' show versaoApp;

/// Contador anônimo: manda só "qual jogo foi aberto" para o site do app.
/// Sem identificador, sem dados do aparelho; a criança pode jogar sem internet.
class Estatisticas {
  static const _url = 'https://juju.ribeiros.click/api/contar.php';

  static bool get ativo => Store.prefs.getBool('estatisticas') ?? true;
  static set ativo(bool v) => Store.prefs.setBool('estatisticas', v);

  static void appAberto() => _enviar('app');
  static void jogoAberto(String jogo) => _enviar('jogo', jogo);

  static void _enviar(String evento, [String? jogo]) {
    if (!ativo || kDebugMode) return;
    final corpo = jsonEncode({
      'e': evento,
      'j': ?jogo,
      'l': idioma.name,
      'v': versaoApp,
      'p': kIsWeb ? 'web' : defaultTargetPlatform.name,
    });
    http
        .post(Uri.parse(_url), headers: {'Content-Type': 'application/json'}, body: corpo)
        .timeout(const Duration(seconds: 8))
        .then((_) {}, onError: (_) {}); // sem internet: tudo bem, não conta
  }
}
