import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'configuracoes.dart';
import 'conforto.dart';
import 'estatisticas.dart';
import 'familia/diario.dart';
import 'familia/perfis.dart';
import 'familia/quem_joga.dart';
import 'familia/rosto.dart';
import 'i18n.dart';
import 'games/atelie/atelie.dart';
import 'games/blocos/blocos.dart';
import 'games/borboletas/borboletas.dart';
import 'games/caca_palavras.dart';
import 'games/corrida/corrida.dart';
import 'games/acampamento/acampamento.dart';
import 'games/detetive/detetive.dart';
import 'games/doces/doces.dart';
import 'games/forca.dart';
import 'games/jardim/jardim.dart';
import 'games/bicho/bicho.dart';
import 'games/golfe/golfe.dart';
import 'games/junta/junta.dart';
import 'games/labirinto/labirinto.dart';
import 'games/lagarta/lagarta.dart';
import 'games/memoria.dart';
import 'games/pintura.dart';
import 'games/piano/piano.dart';
import 'games/pizzaria/pizzaria.dart';
import 'games/placar.dart';
import 'games/pula_estrela.dart';
import 'games/quatro/quatro.dart';
import 'games/reino/reino.dart';
import 'games/relogio/relogio.dart';
import 'games/tabuada.dart';
import 'games/velha/velha.dart';
import 'games/vila/vila.dart';
import 'quartinho/quartinho.dart';
import 'loja.dart';
import 'mapa.dart';
import 'recompensas/recompensas.dart';
import 'recompensas/telas.dart';
import 'sobre.dart';
import 'voz.dart';
import 'voz_nativa.dart' if (dart.library.js_interop) 'voz_web.dart';

export 'mapa.dart' show Grupo;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(['Fredoka'],
        'Fredoka font, Copyright 2016 The Fredoka Project Authors. Licensed under the SIL Open Font License 1.1 (https://openfontlicense.org).');
  });
  await Store.init();
  await Sfx.init();
  Voz.iniciar(VozDoAparelho());
  Estatisticas.appAberto();
  Loja.iniciar();
  runApp(const JogosDaJulia());
}

class JogosDaJulia extends StatelessWidget {
  const JogosDaJulia({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([I18n.atual, Store.trocas]),
        builder: (_, _) => MaterialApp(
          key: ValueKey((idioma, Store.trocas.value)), // refaz todas as telas no idioma e com os dados novos
          title: 'Jogos da Julia',
          debugShowCheckedModeBanner: false,
          locale: Locale(idioma.name),
          theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Cores.pink)),
          home: Perfis.perguntar ? const QuemJoga(aoAbrir: true) : const Inicio(),
        ),
      );
}

class Jogo {
  final Grupo grupo;
  final String id, icone;
  final List<Color> cores;
  final Widget Function() tela;
  final bool novo;
  const Jogo(this.grupo, this.id, this.icone, this.cores, this.tela, {this.novo = false});
  String get nome => tr(id);
}

final jogos = [
  Jogo(Grupo.pensar, 'memoria', '🃏', const [Color(0xFFC3B5FF), Color(0xFF8B7CF6), Color(0xFF6A5BD6)], () => const Memoria()),
  Jogo(Grupo.aprender, 'tabuada', '🍉', const [Color(0xFFFFB38A), Color(0xFFFF8A5B), Color(0xFFE0623A)], () => const Tabuada()),
  Jogo(Grupo.aprender, 'caca', '🔍', const [Color(0xFF7FE3C4), Color(0xFF2EC4A0), Color(0xFF1F9A7C)], () => const CacaPalavras()),
  Jogo(Grupo.aprender, 'forca', '🌷', const [Color(0xFFFFA8CF), Color(0xFFFF7EB6), Color(0xFFE0548F)], () => const Forca()),
  Jogo(Grupo.criar, 'vila', '🏡', const [Color(0xFF9ADB8A), Color(0xFF3F8F4C), Color(0xFF2A6B36)], () => const VilaDaJulia()),
  Jogo(Grupo.criar, 'pintura', '🎨', const [Color(0xFFFFE08A), Color(0xFFFFC93C), Color(0xFFD9A514)], () => const Pintura()),
  Jogo(Grupo.criar, 'bicho', '🐾', const [Color(0xFFFFC2A8), Color(0xFFE8785A), Color(0xFFB54F36)], () => const MeuBichinho(), novo: true),
  Jogo(Grupo.aventura, 'reino', '🏮', const [Color(0xFFFFB46A), Color(0xFFE8603C), Color(0xFFB13F26)], () => const ReinoDasLanternas(), novo: true),
  Jogo(Grupo.aventura, 'golfe', '⛳', const [Color(0xFF8ADFB0), Color(0xFF2FA06A), Color(0xFF1E7049)], () => const MiniGolfe(), novo: true),
  Jogo(Grupo.aventura, 'acampamento', '🏕️', const [Color(0xFF8C86DC), Color(0xFF4A3F8C), Color(0xFF2C2766)], () => const AcampamentoDaLuna()),
  Jogo(Grupo.aventura, 'doces', '🍬', const [Color(0xFFFFA9CF), Color(0xFFD9508F), Color(0xFFA83468)], () => const ChuvaDeDocesJogo()),
  Jogo(Grupo.aventura, 'lagarta', '🐛', const [Color(0xFFA6DC7A), Color(0xFF4F9A35), Color(0xFF356F22)], () => const LagartaComilona()),
  Jogo(Grupo.aventura, 'junta', '🐼', const [Color(0xFFFFC98A), Color(0xFFE07B3C), Color(0xFFB2551E)], () => const JuntaBichinhosJogo()),
  Jogo(Grupo.aventura, 'lab', '🐱', const [Color(0xFF8FE0E8), Color(0xFF2F9AA8), Color(0xFF1F7683)], () => const LabirintoDoGatinho()),
  Jogo(Grupo.aventura, 'pula', '⭐', const [Color(0xFF8FD3FF), Color(0xFF48A9F0), Color(0xFF2B82C9)], () => const PulaEstrela()),
  Jogo(Grupo.aventura, 'jardim', '🌻', const [Color(0xFFB8F2A0), Color(0xFF6BCB77), Color(0xFF3E9E4F)], () => const JardimEncantado()),
  Jogo(Grupo.aventura, 'corrida', '🍅', const [Color(0xFFFFD08A), Color(0xFFFF9F43), Color(0xFFD9782A)], () => const CorridaDasFrutas()),
  Jogo(Grupo.pensar, 'velha', '⭕', const [Color(0xFFD9A8FF), Color(0xFFB36BE8), Color(0xFF8A46BD)], () => const JogoDaVelha()),
  Jogo(Grupo.pensar, 'quatro', '🔴', const [Color(0xFFFFA3A3), Color(0xFFF0626E), Color(0xFFC23F4C)], () => const QuatroEmLinha()),
  Jogo(Grupo.criar, 'piano', '🎹', const [Color(0xFFA5B4FF), Color(0xFF5B6FE0), Color(0xFF4252B5)], () => const Pianinho()),
  Jogo(Grupo.aprender, 'pizza', '🍕', const [Color(0xFFFFB08F), Color(0xFFD9592B), Color(0xFFAB3F18)], () => const PizzariaDaJulia()),
  Jogo(Grupo.criar, 'moda', '👗', const [Color(0xFFF3A6DD), Color(0xFFD24FB0), Color(0xFFA2378A)], () => const AtelieDeModa()),
  Jogo(Grupo.aprender, 'relogio', '🦉', const [Color(0xFFA9A0F0), Color(0xFF6558C8), Color(0xFF463A9C)], () => const RelogioDaCoruja()),
  Jogo(Grupo.pensar, 'blocos', '💎', const [Color(0xFFB3A7FF), Color(0xFF7565E0), Color(0xFF5041AE)], () => const BlocosMagicos()),
  Jogo(Grupo.pensar, 'borboletas', '🦋', const [Color(0xFF86D3A2), Color(0xFF2F9160), Color(0xFF1F6B45)], () => const SoltaAsBorboletas()),
  Jogo(Grupo.pensar, 'detetive', '🕵️', const [Color(0xFFE79AC4), Color(0xFFC04A85), Color(0xFF8C2F5E)], () => const DetetiveCoruja()),
];

class Inicio extends StatefulWidget {
  const Inicio({super.key});
  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(seconds: 3));

  /// Balança o logo e os ícones, a não ser com "menos movimento".
  void _balancar() {
    if (Conforto.calmo) {
      _anim
        ..stop()
        ..value = 0;
    } else if (!_anim.isAnimating) {
      _anim.repeat();
    }
  }

  int _aba = 0;

  @override
  void initState() {
    super.initState();
    _balancar();
    Loja.mudou.addListener(_refazer);
    WidgetsBinding.instance.addPostFrameCallback((_) => _novidades());
  }

  void _refazer() {
    if (mounted) setState(() {});
  }

  /// Mostra o que ela ganhou e atualiza a tela.
  Future<void> _novidades() async {
    if (!mounted) return;
    await mostrarNovidades(context);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    Loja.mudou.removeListener(_refazer);
    _anim.dispose();
    super.dispose();
  }

  String get saudacao {
    final h = DateTime.now().hour;
    return tr(h < 12 ? 'bom_dia' : h < 18 ? 'boa_tarde' : 'boa_noite');
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _aba == 0,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) setState(() => _aba = 0);
        },
        child: Scaffold(
          body: FundoBonito(
            child: Stack(children: [
              if (!Conforto.calmo && (_aba != 0 || _emLista)) const Positioned.fill(child: ExcludeSemantics(child: IgnorePointer(child: Enfeites()))),
              SafeArea(
                bottom: false,
                child: Column(children: [
                  Expanded(
                    child: switch (_aba) {
                      0 => _emLista ? Proporcao(child: _jogos()) : _mapa(),
                      1 => const Proporcao(child: TelaMissoes()),
                      2 => const Proporcao(child: TelaAlbum()),
                      _ => const Proporcao(child: TelaQuarto()),
                    },
                  ),
                  _barraDeBaixo(),
                ]),
              ),
            ]),
          ),
        ),
      );

  Widget _barraDeBaixo() => Container(
        color: Colors.white,
        child: SafeArea(
          top: false,
          child: Row(children: [
            for (final (i, (icone, chave)) in const [('🎮', 'aba_jogos'), ('🎯', 'aba_missoes'), ('📒', 'aba_album'), ('🛏️', 'aba_quarto')].indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: _aba == i,
                  child: GestureDetector(
                    key: Key(chave),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Sfx.tap();
                      if (i == 3 && _aba != 3) Estatisticas.jogoAberto('quarto');
                      if (i == 2 && _aba != 2) Estatisticas.usou('album');
                      setState(() => _aba = i);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        AnimatedScale(
                          scale: _aba == i ? 1.15 : 1,
                          duration: const Duration(milliseconds: 200),
                          child: Text(icone, style: const TextStyle(fontSize: 25)),
                        ),
                        Text(tr(chave),
                            style: fonte(15,
                                w: _aba == i ? FontWeight.w600 : FontWeight.w400,
                                color: _aba == i ? Cores.pinkDark : Cores.ink2)),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      );

  /// Quantos cartões em cada linha do grupo: 3 = 3, 4 = 2+2, 5 = 3+2.
  static List<int> _linhas(int n) => switch (n) {
        <= 0 => const [],
        1 => const [1],
        2 || 4 => [2, ..._linhas(n - 2)],
        _ => [3, ..._linhas(n - 3)],
      };

  static Iterable<List<Jogo>> _emLinhas(List<Jogo> l) sync* {
    var k = 0;
    for (final n in _linhas(l.length)) {
      yield l.sublist(k, k += n);
    }
  }

  // ----- mapa ou lista -----

  bool get _emLista => Store.prefs.getBool('inicio_lista') ?? false;
  void _mostrar({required bool lista}) {
    Store.prefs.setBool('inicio_lista', lista);
    _refazer();
  }

  List<Jogo> _doGrupo(Grupo g) => [for (final j in jogos) if (j.grupo == g) j];

  /// O mapa é desenhado antes, para o céu passar por trás dos botões.
  Widget _mapa() => Column(verticalDirection: VerticalDirection.up, children: [
        Expanded(
          child: MapaDaJulia(
            abrir: _abrirArea,
            verLista: () => _mostrar(lista: true),
            quantos: (g) => _doGrupo(g).length,
            // o selo some quando ela já abriu todos os novos dali
            novidades: {for (final j in jogos) if (j.novo && Store.prefs.getInt('aberto_${j.id}') == null) j.grupo},
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(children: [
            // deitado, o nome cabe entre os botões e sobra mais altura para o mapa
            if (MediaQuery.sizeOf(context) case final t when t.width > t.height && t.width >= 760)
              Stack(alignment: Alignment.center, children: [_botoes(), IgnorePointer(child: SizedBox(height: 50, child: _logo()))])
            else ...[
              _botoes(),
              const SizedBox(height: 4),
              SizedBox(height: 50, child: _logo()),
            ],
            _quemJoga(),
            RecadoDaLoja(aoMudar: _refazer),
          ]),
        ),
      ]);

  void _abrirArea(Grupo g) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => TelaJogo(titulo: tr('grupo_${g.name}'), child: _area(g))))
      .then((_) => _refazer());

  /// Os jogos de uma construção do mapa: dois por linha, ou mais com a tela deitada.
  Widget _area(Grupo g) => LayoutBuilder(builder: (_, box) {
        final lista = _doGrupo(g), n = box.maxWidth < box.maxHeight ? 2 : (box.maxWidth > 860 ? 4 : 3), linhas = (lista.length / n).ceil();
        final altura = ((box.maxHeight - 118) / linhas - 16).clamp(92.0, 190.0);
        return ListView(padding: const EdgeInsets.only(bottom: 12), children: [
          SizedBox(
            height: 100,
            child: Center(child: SizedBox(width: 136, child: ExcludeSemantics(child: CustomPaint(size: const Size(136, 100), painter: PredioPainter(g))))),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < lista.length; i += n)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(spacing: 12, children: [
                for (var k = i; k < i + n; k++) Expanded(child: k < lista.length ? _cartao(lista[k], k, altura, 2, grande: true) : const SizedBox()),
              ]),
            ),
        ]);
      });

  Widget _botoes() => Row(children: [
        BotaoFofo(
          nome: tr('sons'),
          raio: 99,
          padding: const EdgeInsets.all(10),
          onTap: () => setState(() => Store.setSom(!Store.som)),
          child: Icon(Store.som ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: Cores.ink, size: 26),
        ),
        const SizedBox(width: 10),
        BotaoFofo(
          nome: tr('sobre'),
          raio: 99,
          padding: const EdgeInsets.all(10),
          onTap: _abrirSobre,
          child: const Icon(Icons.favorite_rounded, color: Cores.pink, size: 26),
        ),
        const SizedBox(width: 10),
        BotaoFofo(
          nome: tr('config'),
          raio: 99,
          padding: const EdgeInsets.all(10),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Configuracoes())).then((_) {
            if (mounted) setState(_balancar);
          }),
          child: const Icon(Icons.settings_rounded, color: Cores.purple, size: 26),
        ),
        const SizedBox(width: 10),
        BotaoFofo(
          nome: tr('placar'),
          key: const Key('abrir_placar'),
          raio: 99,
          padding: const EdgeInsets.all(10),
          onTap: _abrirPlacar,
          child: const Icon(Icons.emoji_events_rounded, color: Cores.goldDark, size: 26),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(fit: BoxFit.scaleDown, child: SeloEstrelas()),
          ),
        ),
      ]);

  Widget _jogos() => LayoutBuilder(builder: (_, box) {
        final grupos = [for (final g in Grupo.values) (g, jogos.where((j) => j.grupo == g).toList())];
        final linhas = [for (final g in grupos) ..._linhas(g.$2.length)];
        // o que sobra da tela é dividido entre as linhas de cartões;
        // as de três precisam de 80 para o nome caber embaixo do desenho
        final sobra = box.maxHeight - 246 - grupos.length * 30 - linhas.length * 12, tres = linhas.where((n) => n == 3).length;
        final igual = sobra / linhas.length;
        final altura = (igual >= 80 || tres == linhas.length ? igual : (sobra - tres * 80) / (linhas.length - tres)).clamp(65.0, 128.0);
        var i = 0;
        return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 20), children: [
          _botoes(),
          const SizedBox(height: 6),
          Center(child: SizedBox(height: 54, child: _logo())),
          _quemJoga(),
          RecadoDaLoja(aoMudar: _refazer),
          for (final (g, lista) in grupos) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
              child: g != Grupo.values.first
                  ? Text(tr('grupo_${g.name}'), style: fonte(18))
                  : Row(children: [
                      Expanded(child: Text(tr('grupo_${g.name}'), style: fonte(18))),
                      BotaoFofo(
                        key: const Key('ver_mapa'),
                        raio: 99,
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
                        onTap: () => _mostrar(lista: false),
                        child: Text('🗺️ ${tr('ver_mapa')}', style: fonte(15, w: FontWeight.w500)),
                      ),
                    ]),
            ),
              for (final linha in _emLinhas(lista))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(spacing: 10, children: [
                  for (final j in linha)
                    Expanded(child: _cartao(j, i++, linha.length == 3 ? max(80, altura) : altura, linha.length)),
                ]),
              ),
          ],
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _abrirSobre,
            child: Text(tr('feito_amor'), textAlign: TextAlign.center, style: fonte(15, w: FontWeight.w400, color: Cores.ink2)),
          ),
        ]);
      });

  /// O rosto de quem está jogando; tocar troca de criança.
  Widget _quemJoga() => Center(
        child: BotaoFofo(
          key: const Key('trocar_crianca'),
          raio: 99,
          padding: const EdgeInsets.fromLTRB(4, 3, 16, 3),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QuemJoga())).then((_) {
            if (mounted) setState(() {});
          }),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Rosto(Perfis.atual.rosto, tamanho: 32),
            const SizedBox(width: 9),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(tr('convite', {'s': saudacao, 'n': Perfis.atual.nome}), style: fonte(16, w: FontWeight.w500)),
              ),
            ),
          ]),
        ),
      );

  void _abrirSobre() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Sobre()));

  void _abrirPlacar() {
    Estatisticas.jogoAberto('placar');
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Placar()));
  }

  Widget _logo() {
    const cores = [Cores.pink, Cores.purple, Color(0xFFFF9F43), Color(0xFF2EC4A0), Color(0xFF48A9F0), Color(0xFFE056FD)];
    final letras = 'Jogos da Julia'.split('');
    // índice de cada letra (ignorando espaços), calculado uma única vez
    final indice = <int>[];
    var k = 0;
    for (final ch in letras) {
      indice.add(ch == ' ' ? -1 : k++);
    }
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, _) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var p = 0; p < letras.length; p++)
            if (letras[p] == ' ')
              const SizedBox(width: 14)
            else
              Builder(builder: (_) {
                final j = indice[p];
                final ch = letras[p];
                final fase = (_anim.value * 2 * pi) - j * .45;
                return Transform.translate(
                  offset: Offset(0, -max(0.0, sin(fase)) * 8),
                  child: Text(ch,
                      style: fonte(48, w: FontWeight.w700, color: cores[j % cores.length]).copyWith(shadows: [
                        Shadow(color: Cores.ink.withValues(alpha: .12), offset: const Offset(0, 4)),
                      ])),
                );
              }),
        ]),
      ),
    );
  }

  void _abrirJogo(Jogo j) {
    Estatisticas.jogoAberto(j.id);
    Recompensas.abriu(j.id);
    Relogio.abrir(j.id);
    Navigator.of(context)
        .push(PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (_, _, _) => j.tela(),
          transitionsBuilder: (_, a, _, c) => FadeTransition(
            opacity: a,
            child: SlideTransition(position: Tween(begin: const Offset(0, .05), end: Offset.zero).animate(a), child: c),
          ),
        ))
        .then((_) {
          Relogio.fechar();
          _novidades();
        });
  }

  Widget _cartao(Jogo j, int i, double altura, int colunas, {bool grande = false}) {
    final icone = AnimatedBuilder(
      animation: _anim,
      builder: (_, c) => Transform.translate(
        offset: Offset(0, sin(_anim.value * 2 * pi + i) * 3),
        child: Transform.rotate(angle: sin(_anim.value * 2 * pi + i) * .06, child: c),
      ),
      child: Text(j.icone, style: TextStyle(fontSize: grande ? 42 : colunas == 3 ? 26 : (MediaQuery.sizeOf(context).width < 360 ? 29 : 40), height: 1.15)),
    );
    final nome = LayoutBuilder(
      builder: (_, b) => FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: b.maxWidth),
          child: Text(j.nome,
              textAlign: TextAlign.center,
              style: fonte(!grande && (colunas == 3 || b.maxWidth < 100) ? 15 : 19, color: Colors.white).copyWith(height: 1.1, shadows: [
                Shadow(color: Colors.black.withValues(alpha: .25), offset: const Offset(0, 1.5)),
              ])),
        ),
      ),
    );
    return Entrada(
      atraso: 60 * i,
      child: Stack(clipBehavior: Clip.none, children: [
        BotaoFofo(
          key: Key('jogo_${j.id}'),
          raio: 24,
          sombra: j.cores[2],
          gradiente: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [j.cores[0], j.cores[1]]),
          padding: const EdgeInsets.all(6),
          onTap: () => _abrirJogo(j),
          child: SizedBox(
            width: double.infinity,
            height: altura - 16,
            child: grande
                ? Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 4, children: [icone, Flexible(child: nome)])
                : colunas == 3
                ? Column(children: [icone, Expanded(child: Center(child: nome))])
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const SizedBox(width: 4),
                    icone,
                    const SizedBox(width: 8),
                    Flexible(child: nome),
                    const SizedBox(width: 4),
                  ]),
          ),
        ),
        if (j.novo)
          Positioned(
            right: 8,
            top: -11,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 1),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                child: Text(tr('novo'), style: fonte(12, w: FontWeight.w700, color: j.cores[2])),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Corações, estrelas e flores flutuando no fundo
class Enfeites extends StatefulWidget {
  const Enfeites({super.key});
  @override
  State<Enfeites> createState() => _EnfeitesState();
}

class _EnfeitesState extends State<Enfeites> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 30))..repeat();
  final _itens = List.generate(12, (i) => [i / 12 + rng.nextDouble() * .05, rng.nextDouble(), .5 + rng.nextDouble(), 16 + rng.nextDouble() * 18]);
  static const _emojis = ['⭐', '💖', '🌸', '✨', '🎈', '🦋'];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, box) => AnimatedBuilder(
          animation: _c,
          builder: (_, _) => Stack(children: [
            for (var i = 0; i < _itens.length; i++)
              Builder(builder: (_) {
                final it = _itens[i];
                final p = (_c.value * it[2] + it[1]) % 1.0;
                return Positioned(
                  left: it[0] * box.maxWidth,
                  top: box.maxHeight + 40 - p * (box.maxHeight + 100),
                  child: Opacity(
                    opacity: .35,
                    child: Transform.rotate(angle: p * 2 * pi, child: Text(_emojis[i % _emojis.length], style: TextStyle(fontSize: it[3]))),
                  ),
                );
              }),
          ]),
        ),
      );
}
