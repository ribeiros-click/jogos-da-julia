import 'dart:convert';

import 'package:jogos_da_julia/recompensas/recompensas.dart';

/// As missões do dia são sorteadas; com estas, a janela de "missão cumprida"
/// não aparece no meio do teste de outro jogo.
String missoesFixas([List<String> jogos = const ['memoria', 'velha', 'quatro']]) => jsonEncode({
      'dia': Recompensas.agora().toIso8601String().substring(0, 10),
      'bonus': false,
      'itens': [for (final j in jogos) {'id': j, 'n': 0}],
    });
