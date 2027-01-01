import 'dart:convert';
import 'dart:math';

import '../common.dart';
import '../games/bicho/regras.dart' show Bichinhos;
import '../games/golfe/buracos.dart';
import '../games/reino/fases.dart' show totalReino;
import '../games/atelie/pecas.dart' show Atelie;
import '../games/borboletas/regras.dart' show fasesBorboletas;
import '../games/corrida/fases.dart' show totalFases;
import '../games/detetive/regras.dart' show casosDetetive;
import '../games/jardim/fases.dart' show fases;
import '../games/lagarta/regras.dart' show fasesLagarta;
import '../games/labirinto/fases.dart' show mapasLabirinto;

/// Estrelas ganhas na vida para chegar ao nível [n].
int estrelasDoNivel(int n) => 5 * (n * n - 1);

int nivelDe(int estrelas) {
  var n = 1;
  while (estrelasDoNivel(n + 1) <= estrelas) {
    n++;
  }
  return n;
}

/// Quantos nomes de nível existem (`nivel_1`...); depois disso o nome se repete.
const nomesDeNivel = 10;

/// Metas de bronze, prata e ouro de cada jogo.
const metasFigurinha = <String, List<int>>{
  'memoria': [1, 5, 15],
  'velha': [3, 10, 25],
  'quatro': [3, 10, 25],
  'blocos': [15, 80, 250],
  'borboletas': [5, 20, 45],
  'detetive': [3, 12, 25],
  'doces': [15, 80, 250],
  'lagarta': [3, 12, 25],
  'junta': [6, 8, 10],
  'reino': [5, 20, 54],
  'golfe': [3, 12, 36],
  'bicho': [1, 6, 12],
  'vila': [5, 20, 40],
  'acampamento': [3, 12, 30],
  'tabuada': [10, 50, 150],
  'caca': [6, 30, 90],
  'forca': [3, 10, 30],
  'pizza': [6, 30, 90],
  'relogio': [6, 30, 90],
  'pintura': [1, 2, 4],
  'piano': [1, 4, 12],
  'moda': [1, 5, 10],
  'pula': [60, 200, 400],
  'corrida': [1, 7, 15],
  'jardim': [1, 10, 20],
  'lab': [1, 8, 24],
};

/// Figurinhas especiais: ícone e meta.
const especiais = <String, (String, int)>{
  'nivel3': ('🌼', 3),
  'nivel5': ('🧭', 5),
  'nivel10': ('👑', 10),
  'dia': ('🎯', 1),
  'missoes': ('🏅', 20),
  'todos': ('🎪', 26),
};

final todasFigurinhas = [
  for (final j in metasFigurinha.keys)
    for (var i = 0; i < 3; i++) '${j}_$i',
  for (final e in especiais.keys) 'esp_$e',
];

class DefMissao {
  final String jogo, evento;
  final int meta;
  const DefMissao(this.jogo, this.evento, this.meta);
  String get id => jogo;
}

const defsMissao = [
  DefMissao('memoria', 'memoria_par', 6),
  DefMissao('velha', 'velha_partida', 2),
  DefMissao('quatro', 'quatro_partida', 2),
  DefMissao('blocos', 'blocos_linha', 6),
  DefMissao('borboletas', 'borboletas_solta', 12),
  DefMissao('detetive', 'detetive_caso', 1),
  DefMissao('doces', 'doces_linha', 5),
  DefMissao('lagarta', 'lagarta_fruta', 10),
  DefMissao('junta', 'junta_une', 20),
  DefMissao('reino', 'reino_fase', 2),
  DefMissao('golfe', 'golfe_buraco', 3),
  DefMissao('bicho', 'bicho_cuidado', 2),
  DefMissao('vila', 'vila_pedido', 2),
  DefMissao('acampamento', 'acampamento_noite', 1),
  DefMissao('tabuada', 'tabuada_conta', 10),
  DefMissao('caca', 'caca_palavra', 6),
  DefMissao('forca', 'forca_palavra', 2),
  DefMissao('pizza', 'pizza_cliente', 4),
  DefMissao('relogio', 'relogio_hora', 4),
  DefMissao('pintura', 'pintura_desenho', 1),
  DefMissao('piano', 'piano_melodia', 4),
  DefMissao('moda', 'moda_look', 1),
  DefMissao('pula', 'pula_coracao', 10),
  DefMissao('corrida', 'corrida_fase', 1),
  DefMissao('jardim', 'jardim_fase', 1),
  DefMissao('lab', 'lab_fase', 1),
];

class Missao {
  final DefMissao def;
  int feito;
  Missao(this.def, [this.feito = 0]);
  bool get pronta => feito >= def.meta;
}

/// O que ela ganhou desde a última vez que contamos.
class Novidades {
  int? nivel; // nível novo, se subiu
  int antes = 0; // nível de antes
  final missoes = <DefMissao>[];
  bool bonus = false;
  final figurinhas = <String>[];
  bool get vazia => nivel == null && missoes.isEmpty && figurinhas.isEmpty;
}

/// Níveis, missões do dia e álbum. Tudo fica só no aparelho.
/// Os jogos chamam apenas [registrar].
class Recompensas {
  static const premioMissao = 2, premioDia = 4;
  static DateTime Function() agora = DateTime.now; // trocado nos testes

  static List<Missao> _missoes = [];
  static String _dia = '';
  static bool _bonus = false;
  static Set<String> _ganhas = {};
  static Novidades _novas = Novidades();

  static void iniciar() {
    _missoes = [];
    _dia = '';
    _bonus = false;
    _novas = Novidades();
    _ganhas = (Store.prefs.getStringList('figurinhas') ?? []).toSet();
    _lerMissoes();
  }

  static int get nivel => nivelDe(Store.vida);
  static bool tem(String figurinha) => _ganhas.contains(figurinha);
  static int get totalGanhas => todasFigurinhas.where(tem).length;

  // ----- contagem -----
  static int _cont(String chave) => Store.prefs.getInt('cont_$chave') ?? 0;
  static void _somar(String chave, int n) => Store.prefs.setInt('cont_$chave', _cont(chave) + n);

  static int _aberto(String jogo) => Store.prefs.getInt('aberto_$jogo') ?? 0;
  static void abriu(String jogo) => Store.prefs.setInt('aberto_$jogo', _aberto(jogo) + 1);

  /// Avisa que algo aconteceu num jogo (um par, uma conta certa, uma fase...).
  static void registrar(String evento, [int n = 1]) {
    if (n <= 0) return;
    _somar(evento, n);
    final hoje = missoes();
    for (final m in hoje) {
      if (m.def.evento != evento || m.pronta) continue;
      m.feito = min(m.def.meta, m.feito + n);
      if (!m.pronta) continue;
      _somar('missoes', 1);
      _novas.missoes.add(m.def);
      Store.addEstrelas(premioMissao);
    }
    if (!_bonus && hoje.every((m) => m.pronta)) {
      _bonus = true;
      _somar('dias', 1);
      _novas.bonus = true;
      Store.addEstrelas(premioDia);
    }
    _salvarMissoes();
    _conferirFigurinhas();
  }

  // ----- missões -----
  static String get _hoje {
    final d = agora();
    return '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
  }

  static List<Missao> missoes() {
    if (_dia != _hoje || _missoes.length != 3) _sortear();
    return _missoes;
  }

  /// Uma do jogo que ela mais abre, uma do que menos abre e outra qualquer.
  static void _sortear() {
    final l = shuffled(defsMissao)..sort((a, b) => _aberto(b.jogo).compareTo(_aberto(a.jogo)));
    final meio = pick(l.sublist(1, l.length - 1));
    _missoes = [Missao(l.first), Missao(meio), Missao(l.last)];
    _dia = _hoje;
    _bonus = false;
    _salvarMissoes();
  }

  static void _salvarMissoes() => Store.prefs.setString(
      'missoes',
      jsonEncode({
        'dia': _dia,
        'bonus': _bonus,
        'itens': [for (final m in _missoes) {'id': m.def.id, 'n': m.feito}],
      }));

  static void _lerMissoes() {
    try {
      final d = jsonDecode(Store.prefs.getString('missoes') ?? '') as Map<String, dynamic>;
      final itens = [
        for (final i in d['itens'] as List) Missao(defsMissao.firstWhere((x) => x.id == i['id']), i['n'] as int),
      ];
      final bonus = d['bonus'] as bool;
      _dia = d['dia'] as String;
      _bonus = bonus;
      _missoes = itens;
    } catch (_) {
      _missoes = []; // sem dados ou dados estragados: [missoes] cria outras
    }
  }

  // ----- álbum -----
  /// Quanto ela já fez para as figurinhas de [jogo]. O que já estava salvo vale.
  static int progresso(String jogo) {
    final p = Store.prefs;
    int comEstrela(String prefixo, int total) =>
        [for (var n = 1; n <= total; n++) p.getInt('${prefixo}_$n') ?? 0].where((e) => e > 0).length;
    return switch (jogo) {
      'memoria' => _cont('memoria_fim'),
      'velha' => _cont('velha_partida'),
      'quatro' => _cont('quatro_partida'),
      'piano' => _cont('piano_musica'),
      'blocos' => _cont('blocos_linha'),
      'borboletas' => comEstrela('borboletas', fasesBorboletas.length),
      'detetive' => comEstrela('detetive', casosDetetive),
      'doces' => _cont('doces_linha'),
      'lagarta' => comEstrela('lagarta', fasesLagarta),
      'junta' => p.getInt('junta_maior') ?? 0,
      'reino' => comEstrela('reino', totalReino),
      'golfe' => comEstrela('golfe', buracos.length),
      'bicho' => Bichinhos.ler().maisTruques,
      'vila' => _cont('vila_pedido'),
      'acampamento' => _cont('acampamento_noite'),
      'tabuada' => _cont('tabuada_conta'),
      'caca' => _cont('caca_palavra'),
      'forca' => _cont('forca_palavra'),
      'pizza' => _cont('pizza_cliente'),
      'relogio' => _cont('relogio_hora'),
      'pintura' => p.getKeys().where((k) => k.startsWith('pint_done_') && p.get(k) == true).length,
      'moda' => Atelie.feitos,
      'pula' => p.getInt('pula_recorde') ?? 0,
      'corrida' => comEstrela('corrida', totalFases),
      'jardim' => comEstrela('jardim', fases.length),
      'lab' => comEstrela('lab', mapasLabirinto.length),
      _ => 0,
    };
  }

  static int progressoEspecial(String id) => switch (id) {
        'dia' => _cont('dias'),
        'missoes' => _cont('missoes'),
        'todos' => metasFigurinha.keys.where((j) => _aberto(j) > 0).length,
        _ => nivel,
      };

  /// (feito, meta) de uma figurinha.
  static (int, int) andamento(String figurinha) {
    final corte = figurinha.lastIndexOf('_');
    final a = figurinha.substring(0, corte), b = figurinha.substring(corte + 1);
    return a == 'esp' ? (progressoEspecial(b), especiais[b]!.$2) : (progresso(a), metasFigurinha[a]![int.parse(b)]);
  }

  static void _conferirFigurinhas() {
    final novas = todasFigurinhas.where((f) {
      if (tem(f)) return false;
      final (feito, meta) = andamento(f);
      return feito >= meta;
    }).toList();
    if (novas.isEmpty) return;
    _ganhas.addAll(novas);
    _novas.figurinhas.addAll(novas);
    Store.prefs.setStringList('figurinhas', _ganhas.toList());
  }

  /// Entrega o que há de novo (uma vez só) ou null.
  static Novidades? pegarNovidades() {
    _conferirFigurinhas();
    final visto = Store.prefs.getInt('nivel_visto') ?? 1;
    if (nivel > visto) {
      _novas.nivel = nivel;
      _novas.antes = visto;
      Store.prefs.setInt('nivel_visto', nivel);
    }
    if (_novas.vazia) return null;
    final n = _novas;
    _novas = Novidades();
    return n;
  }
}
