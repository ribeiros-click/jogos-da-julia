import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../estatisticas.dart';
import '../i18n.dart';
import '../voz.dart';

enum ErroPartida { semInternet, codigo, cheio }

/// Letras e números do código: os mesmos do servidor (partida.php).
const letrasCodigo = 'AFHJKLMRSX', numerosCodigo = '23456789';

/// Pede algo ao servidor e devolve (status, resposta). Trocado nos testes.
Future<(int, Map<String, dynamic>)> Function(Map<String, Object?>) pedirAoServidor = (corpo) async {
  const url = String.fromEnvironment('PARTIDA', defaultValue: 'https://juju.ribeiros.click/api/partida.php');
  final r = await http
      .post(Uri.parse(url), headers: {'Content-Type': 'application/json'}, body: jsonEncode(corpo))
      .timeout(const Duration(seconds: 8));
  return (r.statusCode, jsonDecode(r.body) as Map<String, dynamic>);
};

/// Uma partida entre dois aparelhos. Só jogadas passam pelo servidor.
class PartidaDistante extends ChangeNotifier {
  static const querDeNovo = -1;

  final String jogo;
  PartidaDistante(this.jogo);

  String codigo = '';
  String _chave = '';
  int eu = 0; // 0 criou a partida, 1 entrou pelo código
  bool dois = false, saiu = false, quieto = false, semInternet = false;

  /// Avisa cada lance novo: de quem é e qual foi.
  void Function(int quem, int lance)? aoLance;

  int _vistos = 0;
  int? _mandando;
  Timer? _timer;
  bool _ocupada = false, _fim = false;
  AppLifecycleListener? _vida;

  /// Enquanto é a vez do outro, olha mais vezes.
  bool esperando = true;

  Future<ErroPartida?> criar() => _comecar({'a': 'criar', 'jogo': jogo}, 0);
  Future<ErroPartida?> entrar(String c) {
    codigo = c;
    return _comecar({'a': 'entrar', 'jogo': jogo, 'codigo': c}, 1);
  }

  Future<ErroPartida?> _comecar(Map<String, Object?> corpo, int quem) async {
    try {
      final (st, r) = await pedirAoServidor(corpo);
      if (st == 404) return ErroPartida.codigo;
      if (st == 503) return ErroPartida.cheio;
      if (st != 200) return ErroPartida.semInternet;
      codigo = r['codigo'] as String? ?? codigo;
      _chave = r['chave'] as String;
    } catch (_) {
      return ErroPartida.semInternet;
    }
    eu = quem;
    dois = quem == 1;
    if (_fim) {
      _avisarSaida(); // a pessoa voltou enquanto o servidor respondia
      return null;
    }
    // com o app fora da tela, para de perguntar
    _vida = AppLifecycleListener(onHide: () => _timer?.cancel(), onShow: olhar);
    _marcar();
    return null;
  }

  void mandar(int lance) {
    _mandando = lance;
    olhar();
  }

  void _marcar() {
    _timer?.cancel();
    if (_fim || saiu) return;
    final pressa = esperando || _mandando != null || semInternet;
    _timer = Timer(Duration(milliseconds: pressa ? 1500 : 4000), olhar);
  }

  /// Conta o que fez e pergunta o que o outro fez.
  Future<void> olhar() async {
    if (_ocupada || _fim || saiu) return;
    _ocupada = true;
    _timer?.cancel();
    final v = _mandando;
    try {
      final (st, r) = await pedirAoServidor({
        'a': 'ver',
        'codigo': codigo,
        'chave': _chave,
        if (v != null) ...{'n': _vistos, 'v': v},
      });
      if (_fim) return;
      if (st == 404 || st == 403) {
        saiu = true;
      } else if (st != 200) {
        semInternet = true;
      } else {
        semInternet = false;
        dois = r['dois'] as bool;
        saiu = r['saiu'] as bool;
        quieto = dois && (r['sumiu'] as int) > 15;
        for (final l in (r['lances'] as List).skip(_vistos)) {
          final quem = l[0] as int, lance = l[1] as int;
          _vistos++;
          if (quem == eu && lance == _mandando) _mandando = null;
          aoLance?.call(quem, lance);
        }
      }
    } catch (_) {
      semInternet = true;
    } finally {
      _ocupada = false;
    }
    if (_fim) return;
    notifyListeners();
    // um lance feito enquanto esta pergunta estava no caminho sai já
    _mandando != null && _mandando != v ? unawaited(olhar()) : _marcar();
  }

  void _avisarSaida() {
    if (_chave.isEmpty || saiu) return;
    pedirAoServidor({'a': 'sair', 'codigo': codigo, 'chave': _chave}).then((_) {}, onError: (_) {});
  }

  @override
  void dispose() {
    _fim = true;
    _timer?.cancel();
    _vida?.dispose();
    _avisarSaida();
    super.dispose();
  }
}

/// Cria a partida ou digita o código. Chama [aoComecar] quando os dois chegam.
class SalaDistante extends StatefulWidget {
  final String jogo;
  final ValueChanged<PartidaDistante> aoComecar;
  const SalaDistante({super.key, required this.jogo, required this.aoComecar});
  @override
  State<SalaDistante> createState() => _SalaDistanteState();
}

class _SalaDistanteState extends State<SalaDistante> {
  PartidaDistante? _p;
  bool _digitando = false, _ocupada = false;
  String _codigo = '';
  ErroPartida? _erro;

  @override
  void dispose() {
    _largar();
    super.dispose();
  }

  void _largar() {
    _p?.removeListener(_mudou);
    _p?.dispose();
    _p = null;
  }

  void _mudou() {
    final p = _p!;
    if (p.dois && !p.saiu) return _pronta();
    if (p.saiu) {
      _largar(); // o código venceu antes de alguém chegar
      _erro = ErroPartida.codigo;
    }
    setState(() {});
  }

  void _pronta() {
    final p = _p!..removeListener(_mudou);
    _p = null; // agora quem cuida dela é o jogo
    Sfx.ok();
    if (p.eu == 0) Estatisticas.usou('distancia'); // só um dos dois aparelhos conta a partida
    widget.aoComecar(p);
  }

  Future<void> _criar() => _abrir((p) => p.criar());
  Future<void> _entrar() => _abrir((p) => p.entrar(_codigo));

  Future<void> _abrir(Future<ErroPartida?> Function(PartidaDistante) como) async {
    if (_ocupada) return;
    _largar();
    final p = _p = PartidaDistante(widget.jogo);
    setState(() {
      _ocupada = true;
      _erro = null;
    });
    final erro = await como(p);
    if (!mounted) return;
    _ocupada = false;
    if (erro != null) {
      _largar();
      Sfx.bad();
      return setState(() {
        _erro = erro;
        _codigo = '';
      });
    }
    if (p.dois) return _pronta();
    p.addListener(_mudou);
    setState(() {});
    Voz.lerSozinha(_falaCodigo(p));
  }

  String _falaCodigo(PartidaDistante p) => '${tr('dist_fale')} ${p.codigo.split('').join(', ')}';

  void _letra(String l) {
    if (_ocupada || _codigo.length > 3) return;
    setState(() {
      _erro = null;
      _codigo += l;
    });
    if (_codigo.length == 4) _entrar();
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return Center(
      child: SingleChildScrollView(
        child: Column(children: [
          if (p != null && p.codigo.isNotEmpty && !_digitando)
            ..._mostrar(p)
          else if (_digitando)
            ..._digitar()
          else
            ..._escolher(),
          if (_erro case final e?)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(tr('dist_erro_${e.name}'),
                  key: const Key('dist_erro'), textAlign: TextAlign.center, style: fonte(18, color: Cores.pinkDark)),
            ),
          if (_ocupada) const Padding(padding: EdgeInsets.only(top: 14), child: Text('⏳', style: TextStyle(fontSize: 30))),
        ]),
      ),
    );
  }

  List<Widget> _escolher() => [
        const Text('📱💕📱', style: TextStyle(fontSize: 46)),
        const SizedBox(height: 8),
        Text(tr('dist_como'), textAlign: TextAlign.center, style: fonte(18, w: FontWeight.w500)),
        const SizedBox(height: 20),
        _botao('dist_criar', '✨', _criar, rosa: true),
        const SizedBox(height: 14),
        _botao('dist_tenho', '⌨️', () => setState(() {
              _digitando = true;
              _erro = null;
            })),
      ];

  Widget _botao(String chave, String icone, VoidCallback aoTocar, {bool rosa = false}) => BotaoFofo(
        key: Key(chave),
        cor: rosa ? Cores.pink : Colors.white,
        sombra: rosa ? Cores.pinkDark : Cores.lilac,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        onTap: aoTocar,
        child: SizedBox(
          width: 260,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('$icone ${tr(chave)}', style: fonte(21, color: rosa ? Colors.white : Cores.ink)),
          ),
        ),
      );

  List<Widget> _mostrar(PartidaDistante p) => [
        Text(tr('dist_fale'), textAlign: TextAlign.center, style: fonte(21)),
        const SizedBox(height: 16),
        Semantics(label: p.codigo.split('').join(' '), excludeSemantics: true, child: _casas(p.codigo)),
        const SizedBox(height: 14),
        BotaoVoz(_falaCodigo(p)),
        const SizedBox(height: 14),
        Text('⏳ ${tr(p.semInternet ? 'dist_erro_semInternet' : 'dist_esperando')}',
            textAlign: TextAlign.center, style: fonte(18, w: FontWeight.w500, color: Cores.ink2)),
      ];

  Widget _casas(String c) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < 4; i++)
          Container(
            key: Key('codigo_$i'),
            width: 58,
            height: 70,
            margin: EdgeInsets.fromLTRB(i == 2 ? 14 : 4, 0, 4, 0),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: i == c.length ? Cores.pink : Cores.lilac, width: 3),
            ),
            child: Text(i < c.length ? c[i] : '', style: fonte(38, w: FontWeight.w700, color: Cores.purpleDark)),
          ),
      ]);

  /// Primeiro só letras, depois só números: não tem como trocar O por 0.
  List<Widget> _digitar() {
    final teclas = (_codigo.length < 2 ? letrasCodigo : numerosCodigo).split('');
    return [
      Text(tr('dist_digite'), textAlign: TextAlign.center, style: fonte(21)),
      const SizedBox(height: 14),
      _casas(_codigo),
      const SizedBox(height: 18),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340, minHeight: 186), // não pula de lugar ao trocar as teclas
        child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 10, children: [
          for (final t in teclas) _tecla(t, Text(t, style: fonte(26)), () => _letra(t)),
          _tecla(
            'apagar',
            const Icon(Icons.backspace_rounded, color: Cores.purpleDark, size: 26),
            () => _codigo.isEmpty || _ocupada ? null : setState(() => _codigo = _codigo.substring(0, _codigo.length - 1)),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      TextButton(
        key: const Key('dist_voltar'),
        onPressed: _ocupada
            ? null
            : () => setState(() {
                  _digitando = false;
                  _codigo = '';
                  _erro = null;
                }),
        child: Text(tr('voltar'), style: fonte(18, color: Cores.purpleDark)),
      ),
    ];
  }

  Widget _tecla(String id, Widget desenho, VoidCallback aoTocar) => BotaoFofo(
        key: Key('tecla_$id'),
        nome: id == 'apagar' ? tr('excluir') : null,
        raio: 16,
        padding: EdgeInsets.zero,
        onTap: aoTocar,
        child: SizedBox(width: 50, height: 50, child: Center(child: desenho)),
      );
}
