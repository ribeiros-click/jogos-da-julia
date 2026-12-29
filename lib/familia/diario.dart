import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../dados.dart';
import '../games/pizzaria/regras.dart' show Pedido;
import '../recompensas/recompensas.dart';

enum Dominio { nada, treinar, quase, sabe }

/// O que ela acertou, errou e jogou, para o Espaço dos pais.
/// Fica só no aparelho, junto com os outros dados da criança.
class Diario {
  static const _ultimas = 5, _diasDeTempo = 35, _diasDePalavras = 14;

  static String dia(DateTime d) => '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';

  /// Os últimos sete dias, do mais antigo até hoje.
  static List<DateTime> get semana {
    final h = Recompensas.agora();
    return [for (var n = 6; n >= 0; n--) DateTime(h.year, h.month, h.day - n)];
  }

  static Map<String, dynamic> _ler(Dados d, String chave) {
    try {
      return jsonDecode(d.getString(chave) ?? '{}') as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  static void _salvar(String chave, Map<String, dynamic> m) => Store.prefs.setString(chave, jsonEncode(m));

  /// Mantém só os [n] dias mais recentes.
  static void _aparar(Map<String, dynamic> m, int n) {
    final dias = m.keys.toList()..sort();
    for (final d in dias.take(dias.length > n ? dias.length - n : 0)) {
      m.remove(d);
    }
  }

  static void _anotar(Map<String, dynamic> m, String chave, bool certo) {
    final h = '${m[chave] ?? ''}${certo ? 1 : 0}';
    m[chave] = h.length > _ultimas ? h.substring(h.length - _ultimas) : h;
  }

  /// Sabe quem acertou as duas últimas vezes; errar a última pede treino.
  static Dominio _dominio(Object? h) => switch ('${h ?? ''}') {
        '' => Dominio.nada,
        final s when s.endsWith('11') => Dominio.sabe,
        final s when s.endsWith('1') => Dominio.quase,
        _ => Dominio.treinar,
      };

  // ----- o que os jogos contam -----
  static void conta(int a, int b, bool dePrimeira) {
    final m = _ler(Store.prefs, 'ap_tabuada');
    _anotar(m, '${a}x$b', dePrimeira);
    _salvar('ap_tabuada', m);
  }

  static void pedido(Pedido p, {required bool pizza, required bool troco}) {
    final m = _ler(Store.prefs, 'ap_pizza');
    for (final d in {for (final (_, f) in p.itens) f.d}) {
      _anotar(m, '$d', pizza);
    }
    if (p.temTroco) _anotar(m, 'troco', troco);
    _salvar('ap_pizza', m);
  }

  /// Uma hora posta no relógio; [nivel] é cheias, meias ou cinco.
  static void hora(String nivel, bool dePrimeira) {
    final m = _ler(Store.prefs, 'ap_relogio');
    _anotar(m, nivel, dePrimeira);
    _salvar('ap_relogio', m);
  }

  static void palavra(String p) {
    final m = _ler(Store.prefs, 'ap_palavras'), hoje = dia(Recompensas.agora());
    m[hoje] = {...((m[hoje] ?? []) as List).cast<String>(), p}.toList();
    _aparar(m, _diasDePalavras);
    _salvar('ap_palavras', m);
  }

  static void tempo(String jogo, int segundos) {
    if (segundos < 1) return;
    final m = _ler(Store.prefs, 'ap_tempo'), hoje = dia(Recompensas.agora());
    final d = Map<String, dynamic>.of((m[hoje] ?? <String, dynamic>{}) as Map<String, dynamic>);
    d[jogo] = ((d[jogo] ?? 0) as int) + segundos;
    m[hoje] = d;
    _aparar(m, _diasDeTempo);
    _salvar('ap_tempo', m);
  }

  // ----- o que os pais veem -----
  static Map<(int, int), Dominio> tabuada(Dados d) {
    final m = _ler(d, 'ap_tabuada');
    return {
      for (var a = 2; a <= 10; a++)
        for (var b = 1; b <= 10; b++) (a, b): _dominio(m['${a}x$b']),
    };
  }

  /// Até três contas para treinar juntos, primeiro as que ela errou.
  static List<(int, int)> paraTreinar(Dados d) {
    final t = tabuada(d);
    return [
      for (final q in [Dominio.treinar, Dominio.quase])
        for (final e in t.entries) if (e.value == q) e.key,
    ].take(3).toList();
  }

  /// '2' metades, '4' quartos, '8' oitavos e 'troco'.
  static Map<String, Dominio> pizzaria(Dados d) {
    final m = _ler(d, 'ap_pizza');
    return {for (final k in const ['2', '4', '8', 'troco']) k: _dominio(m[k])};
  }

  static Map<String, Dominio> relogio(Dados d) {
    final m = _ler(d, 'ap_relogio');
    return {for (final k in const ['cheias', 'meias', 'cinco']) k: _dominio(m[k])};
  }

  static Set<String> palavrasDaSemana(Dados d) {
    final m = _ler(d, 'ap_palavras');
    return {for (final x in semana) ...((m[dia(x)] ?? []) as List).cast<String>()};
  }

  static List<int> minutosPorDia(Dados d) {
    final m = _ler(d, 'ap_tempo');
    return [
      for (final x in semana)
        (((m[dia(x)] ?? const {}) as Map).values.fold<int>(0, (t, s) => t + (s as int)) / 60).round(),
    ];
  }

  /// Os três jogos em que ela ficou mais tempo na semana.
  static List<String> preferidos(Dados d) {
    final m = _ler(d, 'ap_tempo'), total = <String, int>{};
    for (final x in semana) {
      ((m[dia(x)] ?? const {}) as Map).forEach((j, s) => total['$j'] = (total['$j'] ?? 0) + (s as int));
    }
    return (total.keys.toList()..sort((a, b) => total[b]!.compareTo(total[a]!))).take(3).toList();
  }
}

/// Conta o tempo de um jogo aberto; para quando o app sai da tela.
class Relogio {
  static String? _jogo;
  static DateTime? _desde;
  static AppLifecycleListener? _vida;

  static void abrir(String jogo) {
    fechar();
    _vida ??= AppLifecycleListener(onHide: _guardar, onShow: () => _desde = Recompensas.agora());
    _jogo = jogo;
    _desde = Recompensas.agora();
  }

  static void _guardar() {
    final d = _desde, j = _jogo;
    _desde = null;
    if (d == null || j == null) return;
    // hora do celular mudada no meio do jogo não vira um dia inteiro jogado
    Diario.tempo(j, Recompensas.agora().difference(d).inSeconds.clamp(0, 3 * 3600));
  }

  static void fechar() {
    _guardar();
    _jogo = null;
  }
}
