import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import 'musicas.dart';
import 'som.dart';

/// Pianinho Mágico: repetir melodias, tocar músicas ou tocar à vontade.
class Pianinho extends StatefulWidget {
  const Pianinho({super.key});
  @override
  State<Pianinho> createState() => _PianinhoState();
}

enum _Modo { menu, repita, musicas, musica, livre }

const _cores = [
  Color(0xFFE8505B), Color(0xFFEC8420), Color(0xFFD9A514), Color(0xFF4AA957), //
  Color(0xFF2F9AA8), Color(0xFF3295DE), Color(0xFF6A5BD6), Color(0xFFD24FB0),
];

class _PianinhoState extends State<Pianinho> {
  final _som = SomPiano();
  var modo = _Modo.menu;
  String musica = '';
  List<int> notas = []; // a melodia ou a música; no livre, as últimas tocadas
  int feitas = 0, erros = 0, maior = 0;
  bool ouvindo = false, errou = false;
  final _acesas = <int, Timer>{}; // teclas iluminadas agora
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _som.carregar();
  }

  @override
  void dispose() {
    _parar();
    _som.fechar();
    super.dispose();
  }

  void _parar() {
    _timer?.cancel();
    for (final t in _acesas.values) {
      t.cancel();
    }
    _acesas.clear();
  }

  void _ir(_Modo m, {String nome = ''}) {
    _parar();
    setState(() {
      modo = m;
      musica = nome;
      notas = m == _Modo.musica ? musicas[nome]! : [];
      feitas = erros = maior = 0;
      ouvindo = errou = false;
      if (m == _Modo.repita) notas.add(proximaNota(notas, rng));
    });
    if (m == _Modo.repita) _aumentar();
  }

  /// Toca e ilumina a tecla [n].
  void _acender(int n) {
    _som.tocar(n);
    _acesas.remove(n)?.cancel();
    setState(() => _acesas[n] = Timer(const Duration(milliseconds: 330), () => setState(() => _acesas.remove(n))));
  }

  // ----- repita a melodia -----
  void _aumentar() {
    notas.add(proximaNota(notas, rng));
    _mostrar();
  }

  void _mostrar() {
    setState(() {
      ouvindo = true;
      feitas = 0;
    });
    _timer = Timer(const Duration(milliseconds: 900), () => _demonstrar(0));
  }

  void _demonstrar(int i) {
    if (i == notas.length) {
      setState(() => ouvindo = false);
      return;
    }
    _acender(notas[i]);
    _timer = Timer(const Duration(milliseconds: 560), () => _demonstrar(i + 1));
  }

  void _tocar(int n) {
    if (ouvindo) return;
    if (modo == _Modo.livre) {
      notas.add(n);
      _acender(n);
      return;
    }
    if (feitas == notas.length) return; // já terminou
    _acender(n);
    final certo = notas[feitas] == n;
    if (modo == _Modo.musica) {
      setState(() => certo ? feitas++ : erros++);
      if (feitas == notas.length) {
        Store.addEstrelas(estrelasMusica(erros)); // guarda já, mesmo que ela volte antes da janela
        Recompensas.registrar('piano_musica');
        _timer = Timer(const Duration(milliseconds: 900), _fimMusica);
      }
      return;
    }
    if (certo) {
      setState(() => feitas++);
      if (feitas < notas.length) return;
      maior = notas.length;
      if (maior >= metaNotas) _guardarMelodia();
      errou = false;
      Recompensas.registrar('piano_melodia');
      setState(() => ouvindo = true); // espera a próxima melodia
      _timer = Timer(const Duration(milliseconds: 900), maior >= metaNotas ? _fimRepita : _aumentar);
    } else if (!errou) {
      errou = true; // primeira vez: ouve de novo e tenta outra vez
      _timer = Timer(const Duration(milliseconds: 500), _mostrar);
      setState(() => ouvindo = true);
    } else {
      _guardarMelodia();
      setState(() => ouvindo = true);
      _timer = Timer(const Duration(milliseconds: 700), _fimRepita);
    }
  }

  bool _recorde = false;

  void _guardarMelodia() {
    _recorde = maior > (Store.prefs.getInt('piano_recorde') ?? 0);
    if (_recorde) Store.prefs.setInt('piano_recorde', maior);
    Store.addEstrelas(estrelasMelodia(maior));
  }

  Future<void> _fimRepita() async {
    final e = estrelasMelodia(maior);
    await _resultado(tr(_recorde ? 'novo_recorde' : e > 0 ? 'muito_bem_estrela' : 'piano_quase'),
        tr('piano_repetiu', {'n': maior}), e);
  }

  Future<void> _fimMusica() =>
      _resultado(tr('muito_bem_estrela'), tr('musica_$musica'), estrelasMusica(erros));

  Future<void> _resultado(String titulo, String msg, int estrelas) async {
    final deNovo = await mostrarResultado(context, titulo: titulo, msg: msg, estrelas: estrelas, ganhar: 0, vitoria: estrelas > 0);
    if (!mounted) return;
    if (deNovo) {
      _ir(modo, nome: musica);
    } else {
      _voltar();
    }
  }

  void _voltar() => _ir(modo == _Modo.musica ? _Modo.musicas : _Modo.menu);

  // ----- telas -----
  @override
  Widget build(BuildContext context) => PopScope(
        canPop: modo == _Modo.menu,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) _voltar();
        },
        child: TelaJogo(
          titulo: '🎹 ${tr('piano')}',
          fala: switch (modo) {
            _Modo.repita => null, // a voz atrapalharia a melodia
            _Modo.musica => tr('piano_siga'),
            _Modo.livre => tr('piano_livre_sub'),
            _ => tr('como_piano'),
          },
          child: switch (modo) {
            _Modo.menu => _menu(),
            _Modo.musicas => _escolherMusica(),
            _ => _piano(),
          },
        ),
      );

  Widget _menu() {
    final recorde = Store.prefs.getInt('piano_recorde') ?? 0;
    return Escolha<_Modo>(
      key: const ValueKey('menu'),
      titulo: tr('piano_pergunta'),
      opcoes: [
        Opcao(tr('piano_repita'), '👂', _Modo.repita,
            sub: recorde > 0 ? tr('piano_recorde', {'n': recorde}) : tr('piano_repita_sub'), larga: true),
        Opcao(tr('piano_musicas'), '🎼', _Modo.musicas, sub: tr('piano_musicas_sub'), larga: true),
        Opcao(tr('piano_livre'), '🎶', _Modo.livre, sub: tr('piano_livre_sub'), larga: true),
      ],
      onEscolha: _ir,
    );
  }

  Widget _escolherMusica() => Escolha<String>(
        key: const ValueKey('musicas'),
        titulo: tr('piano_qual'),
        opcoes: [
          for (final (id, icone) in const [('brilha', '⭐'), ('alegria', '😊'), ('jacques', '🔔'), ('jingle', '🎄')])
            Opcao(tr('musica_$id'), icone, id, larga: true),
        ],
        onEscolha: (m) => _ir(_Modo.musica, nome: m),
      );

  Widget _piano() => Column(children: [
        _painel(),
        if (!Store.som)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: BotaoFofo(
              key: const Key('ligar_som'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              onTap: () => setState(() => Store.setSom(true)),
              child: FittedBox(child: Text('🔇 ${tr('som_desligado')}', style: fonte(16))),
            ),
          ),
        Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: _caminho()))),
        Flexible(
          flex: 3,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420, maxWidth: 760),
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var n = 0; n < totalTeclas; n++) Expanded(child: _tecla(n)),
            ]),
          ),
        ),
      ]);

  Widget _painel() {
    final (titulo, sub) = switch (modo) {
      _Modo.repita when ouvindo && feitas == notas.length => (tr('muito_bem'), ''),
      _Modo.repita when ouvindo => (tr(errou ? 'piano_de_novo' : 'piano_ouca'), tr('piano_notas', {'n': notas.length})),
      _Modo.repita => (tr('piano_sua_vez'), tr('piano_repita_n', {'n': notas.length})),
      _Modo.musica => (tr('musica_$musica'), tr('piano_siga')),
      _ => (tr('piano_livre'), tr('piano_livre_sub')),
    };
    return Container(
      width: double.infinity,
      height: 112,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .85), borderRadius: BorderRadius.circular(22)),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(children: [
          Text(titulo, style: fonte(22, w: FontWeight.w700)),
          Text(sub, style: fonte(16, w: FontWeight.w400, color: Cores.ink2)),
          const SizedBox(height: 8),
          if (modo == _Modo.repita)
            Row(children: [
              for (var i = 0; i < notas.length; i++)
                Container(
                  width: 15,
                  height: 15,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: i < feitas ? Cores.pink : const Color(0xFFEADFF5)),
                ),
            ]),
          if (modo == _Modo.musica)
            SizedBox(
              width: 240,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: feitas / notas.length,
                  minHeight: 11,
                  color: Cores.pink,
                  backgroundColor: const Color(0xFFEADFF5),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  /// As próximas notas da música, ou as últimas tocadas no modo livre.
  Widget _caminho() {
    final lista = switch (modo) {
      _Modo.musica => notas.skip(feitas).take(6).toList(),
      _Modo.livre => notas.skip(max(0, notas.length - 6)).toList(),
      _ => const <int>[],
    };
    if (lista.isEmpty) return const Text('🎵', style: TextStyle(fontSize: 60));
    final destaque = modo == _Modo.musica ? 0 : lista.length - 1;
    return Row(children: [
      for (final (i, n) in lista.indexed)
        Container(
          width: i == destaque ? 60 : 42,
          height: i == destaque ? 60 : 42,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _cores[n].withValues(alpha: i == destaque ? 1 : .6),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: Text(_nota(n), style: fonte(i == destaque ? 19 : 14, color: Colors.white)),
        ),
    ]);
  }

  static String _nota(int n) => tr('notas').split(' ')[n];

  Widget _tecla(int n) {
    final acesa = _acesas.containsKey(n);
    final proxima = modo == _Modo.musica && feitas < notas.length && notas[feitas] == n;
    final cor = _cores[n];
    return Semantics(
      button: true,
      onTap: () => _tocar(n),
      // Listener em vez de botão: reage no instante em que o dedo encosta.
      child: Listener(
        key: Key('tecla_$n'),
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _tocar(n),
        child: AnimatedContainer(
          duration: Duration(milliseconds: acesa ? 0 : 160),
          margin: EdgeInsets.fromLTRB(2, acesa ? 8 : 0, 2, acesa ? 0 : 8),
          padding: const EdgeInsets.only(bottom: 14),
          alignment: Alignment.bottomCenter,
          decoration: BoxDecoration(
            color: acesa ? Color.lerp(cor, Colors.white, .55) : cor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(9), bottom: Radius.circular(18)),
            border: Border.all(color: acesa || proxima ? Colors.white : Colors.transparent, width: 4),
            boxShadow: [
              BoxShadow(color: Color.lerp(cor, Colors.black, .3)!, offset: Offset(0, acesa ? 0 : 6)),
              if (proxima) const BoxShadow(color: Cores.gold, blurRadius: 14, spreadRadius: 4),
            ],
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (proxima) const Flexible(child: FittedBox(child: Text('👇', style: TextStyle(fontSize: 26)))),
            FittedBox(child: Text(_nota(n), style: fonte(17, color: acesa ? Cores.ink : Colors.white))),
          ]),
        ),
      ),
    );
  }
}
