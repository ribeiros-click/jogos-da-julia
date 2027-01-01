import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:http/http.dart' as http;

import 'common.dart';
import 'i18n.dart';
import 'sobre.dart' show versaoApp;

/// Contador anônimo: manda só avisos como "qual jogo foi aberto" e "uma fase foi concluída" para o site do app.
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

  static void appAberto() {
    _enviar('app');
    usou((Store.prefs.getBool('inicio_lista') ?? false) ? 'lista' : 'mapa');
    _ativoHoje();
    _vida ??= AppLifecycleListener(onShow: _ativoHoje); // o app pode ficar dias aberto
  }

  static AppLifecycleListener? _vida;
  static bool _avisando = false;

  /// Uma vez por dia o aparelho diz "usaram o app hoje". Quem lembra que já
  /// avisou é ele mesmo, e por isso não precisa de identificador. O dia é o do
  /// servidor (UTC). Sem resposta, tenta de novo na próxima vez.
  static Future<void> _ativoHoje() async {
    final hoje = agora().toUtc().toIso8601String().substring(0, 10);
    if (!ativo || _avisando || Store.prefs.getString('estat_dia') == hoje) return;
    _avisando = true;
    try {
      if (!await _enviar('dia', extra: {if (Store.prefs.getBool('estat_novo') ?? false) 'n': 1})) return;
      await Store.prefs.setString('estat_dia', hoje);
      await Store.prefs.remove('estat_novo');
    } finally {
      _avisando = false;
    }
  }

  /// Trocado nos testes.
  @visibleForTesting
  static DateTime Function() agora = DateTime.now;

  static void jogoAberto(String jogo) {
    _jogo = jogo;
    _enviar('jogo', jogo: jogo);
  }

  /// Uma fase ou partida do jogo aberto terminou bem.
  static void faseConcluida() {
    if (_jogo != null) _enviar('fase', jogo: _jogo);
  }

  /// A partida terminou sem vitória: mostra os jogos difíceis demais.
  static void semVitoria() {
    if (_jogo != null) _enviar('perda', jogo: _jogo);
  }

  /// Um recurso do app foi usado: mapa, lista, album, continuar ou distancia.
  static void usou(String recurso) => _enviar('uso', extra: {'u': recurso});

  /// Devolve se o site recebeu.
  static Future<bool> _enviar(String evento, {String? jogo, Map<String, Object> extra = const {}}) async {
    if (!ativo) return false;
    final aviso = <String, Object>{
      'e': evento,
      'j': ?jogo,
      'l': idioma.name,
      'v': versaoApp,
      'p': kIsWeb ? 'web' : defaultTargetPlatform.name,
      if (deTeste) 't': 1,
      ...extra,
    };
    if (espiao != null) {
      espiao!(aviso);
      return true;
    }
    if (kDebugMode) return false;
    final corpo = jsonEncode(aviso);
    try {
      final r = await http
          .post(Uri.parse(_url), headers: {'Content-Type': 'application/json'}, body: corpo)
          .timeout(const Duration(seconds: 8));
      return r.statusCode == 200;
    } catch (_) {
      return false; // sem internet: tudo bem, não conta
    }
  }
}
