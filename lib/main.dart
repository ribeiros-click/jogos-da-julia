import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'configuracoes.dart';
import 'estatisticas.dart';
import 'i18n.dart';
import 'games/caca_palavras.dart';
import 'games/corrida/corrida.dart';
import 'games/forca.dart';
import 'games/jardim/jardim.dart';
import 'games/memoria.dart';
import 'games/pintura.dart';
import 'games/placar.dart';
import 'games/pula_estrela.dart';
import 'games/tabuada.dart';
import 'games/velha/velha.dart';
import 'sobre.dart';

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
  Estatisticas.appAberto();
  runApp(const JogosDaJulia());
}

class JogosDaJulia extends StatelessWidget {
  const JogosDaJulia({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Idioma>(
        valueListenable: I18n.atual,
        builder: (_, idioma, _) => MaterialApp(
          key: ValueKey(idioma), // refaz todas as telas no idioma novo
          title: 'Jogos da Julia',
          debugShowCheckedModeBanner: false,
          locale: Locale(idioma.name),
          theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Cores.pink)),
          home: const Inicio(),
        ),
      );
}

class Jogo {
  final String id, icone;
  final List<Color> cores;
  final Widget Function() tela;
  final bool novo;
  const Jogo(this.id, this.icone, this.cores, this.tela, {this.novo = false});
  String get nome => tr(id);
  String get sub => tr('${id}_sub');
}

final jogos = [
  Jogo('memoria', '🃏', const [Color(0xFFC3B5FF), Color(0xFF8B7CF6), Color(0xFF6A5BD6)], () => const Memoria()),
  Jogo('tabuada', '🍉', const [Color(0xFFFFB38A), Color(0xFFFF8A5B), Color(0xFFE0623A)], () => const Tabuada()),
  Jogo('caca', '🔍', const [Color(0xFF7FE3C4), Color(0xFF2EC4A0), Color(0xFF1F9A7C)], () => const CacaPalavras()),
  Jogo('forca', '🌷', const [Color(0xFFFFA8CF), Color(0xFFFF7EB6), Color(0xFFE0548F)], () => const Forca()),
  Jogo('pintura', '🎨', const [Color(0xFFFFE08A), Color(0xFFFFC93C), Color(0xFFD9A514)], () => const Pintura()),
  Jogo('pula', '⭐', const [Color(0xFF8FD3FF), Color(0xFF48A9F0), Color(0xFF2B82C9)], () => const PulaEstrela()),
  Jogo('jardim', '🌻', const [Color(0xFFB8F2A0), Color(0xFF6BCB77), Color(0xFF3E9E4F)], () => const JardimEncantado()),
  Jogo('corrida', '🍅', const [Color(0xFFFFD08A), Color(0xFFFF9F43), Color(0xFFD9782A)], () => const CorridaDasFrutas()),
  Jogo('velha', '⭕', const [Color(0xFFD9A8FF), Color(0xFFB36BE8), Color(0xFF8A46BD)], () => const JogoDaVelha(), novo: true),
];

class Inicio extends StatefulWidget {
  const Inicio({super.key});
  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  String get saudacao {
    final h = DateTime.now().hour;
    return tr(h < 12 ? 'bom_dia' : h < 18 ? 'boa_tarde' : 'boa_noite');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FundoBonito(
        child: Stack(children: [
          const Positioned.fill(child: IgnorePointer(child: Enfeites())),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Row(children: [
                  BotaoFofo(
                    raio: 99,
                    padding: const EdgeInsets.all(10),
                    onTap: () => setState(() => Store.setSom(!Store.som)),
                    child: Icon(Store.som ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: Cores.ink, size: 26),
                  ),
                  const SizedBox(width: 10),
                  BotaoFofo(
                    raio: 99,
                    padding: const EdgeInsets.all(10),
                    onTap: _abrirSobre,
                    child: const Icon(Icons.favorite_rounded, color: Cores.pink, size: 26),
                  ),
                  const SizedBox(width: 10),
                  BotaoFofo(
                    raio: 99,
                    padding: const EdgeInsets.all(10),
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const Configuracoes()))
                        .then((_) => setState(() {})),
                    child: const Icon(Icons.settings_rounded, color: Cores.purple, size: 26),
                  ),
                  const SizedBox(width: 10),
                  Semantics(
                    button: true,
                    label: tr('placar'),
                    child: BotaoFofo(
                      key: const Key('abrir_placar'),
                      raio: 99,
                      padding: const EdgeInsets.all(10),
                      onTap: _abrirPlacar,
                      child: const Icon(Icons.emoji_events_rounded, color: Cores.goldDark, size: 26),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(fit: BoxFit.scaleDown, child: SeloEstrelas()),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                _logo(),
                const SizedBox(height: 6),
                Text(tr('convite', {'s': saudacao}),
                    textAlign: TextAlign.center, style: fonte(19, w: FontWeight.w400, color: Cores.ink2)),
                const SizedBox(height: 20),
                for (var i = 0; i < jogos.length; i += 2)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: i + 1 < jogos.length
                        ? Row(children: [
                            Expanded(child: _cartao(jogos[i], i)),
                            const SizedBox(width: 14),
                            Expanded(child: _cartao(jogos[i + 1], i + 1)),
                          ])
                        : _cartao(jogos[i], i),
                  ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _abrirSobre,
                  child: Text(tr('feito_amor'), textAlign: TextAlign.center, style: fonte(15, w: FontWeight.w400, color: Cores.ink2)),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }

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

  Widget _cartao(Jogo j, int i) => Entrada(
        atraso: 80 * i,
        child: BotaoFofo(
          raio: 26,
          sombra: j.cores[2],
          gradiente: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [j.cores[0], j.cores[1]]),
          padding: const EdgeInsets.fromLTRB(8, 18, 8, 16),
          onTap: () {
            Estatisticas.jogoAberto(j.id);
            Navigator.of(context).push(PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 350),
            pageBuilder: (_, _, _) => j.tela(),
            transitionsBuilder: (_, a, _, c) => FadeTransition(
              opacity: a,
              child: SlideTransition(position: Tween(begin: const Offset(0, .05), end: Offset.zero).animate(a), child: c),
            ),
          )).then((_) => setState(() {}));
          },
          child: SizedBox(
            width: double.infinity,
            child: Column(children: [
              AnimatedBuilder(
                animation: _anim,
                builder: (_, c) => Transform.translate(
                  offset: Offset(0, sin(_anim.value * 2 * pi + i) * 4),
                  child: Transform.rotate(angle: sin(_anim.value * 2 * pi + i) * .06, child: c),
                ),
                child: Text(j.icone, style: const TextStyle(fontSize: 50)),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(j.nome,
                    style: fonte(19, color: Colors.white).copyWith(shadows: [
                      Shadow(color: Colors.black.withValues(alpha: .15), offset: const Offset(0, 2)),
                    ])),
              ),
              Text(j.sub, style: fonte(14, w: FontWeight.w400, color: Colors.white), textAlign: TextAlign.center),
              if (j.novo)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                  child: Text(tr('novo'), style: fonte(13, w: FontWeight.w700, color: j.cores[2])),
                ),
            ]),
          ),
        ),
      );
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
