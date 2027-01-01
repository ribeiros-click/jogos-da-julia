import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'conforto.dart';
import 'dados.dart';
import 'estatisticas.dart';
import 'familia/perfis.dart';
import 'i18n.dart';
import 'recompensas/recompensas.dart';
import 'recompensas/telas.dart';
import 'voz.dart';

final rng = Random();
int rand(int a, int b) => a + rng.nextInt(b - a + 1);
T pick<T>(List<T> l) => l[rng.nextInt(l.length)];
List<T> shuffled<T>(Iterable<T> l) => l.toList()..shuffle(rng);

String semAcento(String s) {
  const de = 'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ';
  const para = 'AAAAAEEEEIIIIOOOOOUUUUCN';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = de.indexOf(ch);
    b.write(i >= 0 ? para[i] : ch);
  }
  return b.toString();
}

/// Cores do app
class Cores {
  static const ink = Color(0xFF4A2C5A);
  static const ink2 = Color(0xFF7A5A8A);
  static const pink = Color(0xFFFF7EB6);
  static const pinkDark = Color(0xFFE0548F);
  static const purple = Color(0xFF8B7CF6);
  static const purpleDark = Color(0xFF6A5BD6);
  static const gold = Color(0xFFFFC93C);
  static const goldDark = Color(0xFFE0A800);
  static const green = Color(0xFF2ECC71);
  static const red = Color(0xFFFF6B6B);
  static const lilac = Color(0xFFE2CFE9);
  static const confete = [pink, purple, gold, green, Color(0xFF48DBFB), Color(0xFFFF9F43)];
}

TextStyle fonte(double size, {FontWeight w = FontWeight.w600, Color color = Cores.ink}) =>
    TextStyle(fontFamily: 'Fredoka', fontSize: size, fontWeight: w, color: color);

/// Dados salvos no celular (estrelas, recordes, pinturas) de quem está jogando
class Store {
  static late Dados prefs;

  /// Muda quando outra criança passa a jogar: o app inteiro é refeito.
  static final trocas = ValueNotifier<int>(0);
  static final estrelas = ValueNotifier<int>(0);
  static int vida = 0; // estrelas ganhas desde sempre (definem o nível)
  static bool som = true;

  static Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    if (p.getKeys().isEmpty) await p.setBool('estat_novo', true); // primeira vez neste aparelho
    Perfis.iniciar(p);
    _carregar();
  }

  /// Passa a vez para a criança [id].
  static void trocar(int id) {
    Voz.parar();
    Perfis.escolher(id);
    _carregar();
    trocas.value++;
  }

  static void _carregar() {
    prefs = Perfis.dadosDe(Perfis.atual.id);
    estrelas.value = prefs.getInt('estrelas') ?? 0;
    vida = prefs.getInt('estrelas_vida') ?? estrelas.value;
    som = prefs.getBool('som') ?? true;
    I18n.iniciar(prefs.getString('idioma'));
    Recompensas.iniciar();
  }

  static void setIdioma(Idioma i) {
    prefs.setString('idioma', i.name);
    I18n.atual.value = i;
  }

  static void addEstrelas(int n) {
    if (n <= 0) return;
    estrelas.value += n;
    vida += n;
    prefs.setInt('estrelas', estrelas.value);
    prefs.setInt('estrelas_vida', vida);
  }

  /// Gasta estrelas no quartinho. O nível conta as ganhas na vida e não cai.
  static bool gastar(int n) {
    if (n < 0 || estrelas.value < n) return false;
    estrelas.value -= n;
    prefs.setInt('estrelas_vida', vida);
    prefs.setInt('estrelas', estrelas.value);
    return true;
  }

  static void setSom(bool v) {
    som = v;
    prefs.setBool('som', v);
  }
}

/// Efeitos sonoros
class Sfx {
  static final _pool = <AudioPlayer>[];
  static int _i = 0;

  static Future<void> init() async {
    for (var i = 0; i < 4; i++) {
      final p = AudioPlayer();
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setPlayerMode(PlayerMode.lowLatency);
      _pool.add(p);
    }
  }

  static void _play(String nome) {
    if (!Store.som || _pool.isEmpty) return;
    final p = _pool[_i++ % _pool.length];
    p.stop().then((_) => p.play(AssetSource('sounds/$nome.wav'))).catchError((_) {});
  }

  static void tap() => _play('tap');
  static void ok() {
    _play('ok');
    Conforto.acerto();
  }

  static void bad() => _play('bad');
  static void win() {
    _play('win');
    Conforto.vitoria();
  }

  static void jump() => _play('jump');
  static void coin() => _play('coin');
  static void pop() => _play('pop');
}

/// Fundo em degradê rosa/lilás usado em todas as telas
class FundoBonito extends StatelessWidget {
  final Widget child;
  const FundoBonito({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFE4F1), Color(0xFFFFF0F7), Color(0xFFE6E0FF)],
          ),
        ),
        child: child,
      );
}

/// Botão "fofinho" com sombra sólida que afunda ao tocar
class BotaoFofo extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color cor;
  final Color sombra;
  final Gradient? gradiente;
  final double raio;
  final EdgeInsets padding;
  final bool somAoTocar;
  final String? nome; // lido pelos leitores de tela quando o botão só tem desenho
  const BotaoFofo({
    super.key,
    required this.child,
    this.onTap,
    this.cor = Colors.white,
    this.sombra = Cores.lilac,
    this.gradiente,
    this.raio = 22,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    this.somAoTocar = true,
    this.nome,
  });
  @override
  State<BotaoFofo> createState() => _BotaoFofoState();
}

class _BotaoFofoState extends State<BotaoFofo> {
  bool down = false;
  @override
  Widget build(BuildContext context) {
    const h = 5.0;
    final botao = GestureDetector(
      onTapDown: (_) => setState(() => down = true),
      onTapCancel: () => setState(() => down = false),
      onTapUp: (_) => setState(() => down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.somAoTocar) Sfx.tap();
              widget.onTap!();
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        margin: EdgeInsets.only(top: down ? h - 1 : 0, bottom: down ? 0 : h - 1),
        padding: widget.padding,
        decoration: BoxDecoration(
          color: widget.gradiente == null ? widget.cor : null,
          gradient: widget.gradiente,
          borderRadius: BorderRadius.circular(widget.raio),
          boxShadow: [BoxShadow(color: widget.sombra, offset: Offset(0, down ? 1 : h))],
        ),
        child: widget.child,
      ),
    );
    return Semantics(button: true, enabled: widget.onTap != null, label: widget.nome, child: botao);
  }
}

/// Selo com o total de estrelas
class SeloEstrelas extends StatelessWidget {
  final double tamanho;
  const SeloEstrelas({super.key, this.tamanho = 20});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Store.estrelas,
        builder: (_, v, _) => TweenAnimationBuilder<double>(
          key: ValueKey(v),
          tween: Tween(begin: 1.35, end: 1),
          duration: const Duration(milliseconds: 450),
          curve: Curves.elasticOut,
          builder: (_, s, child) => Transform.scale(scale: s, child: child),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: tamanho * .7, vertical: tamanho * .35),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
              boxShadow: const [BoxShadow(color: Color(0xFFF6D98A), offset: Offset(0, 4))],
            ),
            child: Text('⭐ $v', style: fonte(tamanho, color: const Color(0xFFB7791F))),
          ),
        ),
      );
}

/// Barra de informações dentro dos jogos
class Hud extends StatelessWidget {
  final List<Widget> children;
  const Hud({super.key, required this.children});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .8), borderRadius: BorderRadius.circular(18)),
        // encolhe um pouco quando os textos não cabem; quem já usa Flexible se ajusta sozinho
        child: children.any((c) => c is Flexible)
            ? Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: children)
            : LayoutBuilder(
                builder: (_, box) => FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: box.maxWidth),
                        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, spacing: 8, children: children),
                      ),
                    )),
      );
}

/// Tela base de cada jogo: botão voltar, título, voz e estrelas
class TelaJogo extends StatefulWidget {
  final String titulo;
  final Widget child;
  final VoidCallback? onVoltar;

  /// O que o botão de voz lê. Quem prefere ouvir nem precisa tocar.
  final String? fala;
  final bool estrelas;
  const TelaJogo({super.key, required this.titulo, required this.child, this.onVoltar, this.fala, this.estrelas = true});
  @override
  State<TelaJogo> createState() => _TelaJogoState();
}

class _TelaJogoState extends State<TelaJogo> {
  @override
  void initState() {
    super.initState();
    Voz.lerSozinha(widget.fala);
  }

  @override
  void didUpdateWidget(TelaJogo antes) {
    super.didUpdateWidget(antes);
    if (widget.fala == antes.fala) return;
    widget.fala == null ? Voz.parar() : Voz.lerSozinha(widget.fala);
  }

  @override
  void dispose() {
    Voz.parar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: FundoBonito(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(children: [
                Row(children: [
                  BotaoFofo(
                    nome: tr('voltar'),
                    raio: 99,
                    padding: const EdgeInsets.all(10),
                    onTap: widget.onVoltar ?? () => Navigator.of(context).maybePop(),
                    child: const Icon(Icons.arrow_back_rounded, color: Cores.ink, size: 26),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      // com pouco espaço, o título quebra em duas linhas em vez de encolher muito
                      builder: (_, b) => FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          constraints: BoxConstraints(maxWidth: b.maxWidth < 200 ? 190 : double.infinity),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(widget.titulo, textAlign: TextAlign.center, style: fonte(b.maxWidth < 200 ? 20 : 24).copyWith(height: 1.1)),
                        ),
                      ),
                    ),
                  ),
                  if (widget.fala case final f?) ...[BotaoVoz(f), const SizedBox(width: 8)],
                  if (widget.estrelas) const SeloEstrelas(tamanho: 17),
                ]),
                const SizedBox(height: 12),
                Expanded(child: Proporcao(child: widget.child)),
              ]),
            ),
          ),
        ),
      );
}

/// No monitor, que é muito mais largo que alto, segura a largura do conteúdo
/// para nada ficar esticado. No celular e no tablet não muda nada.
class Proporcao extends StatelessWidget {
  final double vezes; // largura máxima, em alturas
  final Widget child;
  const Proporcao({super.key, this.vezes = 1.5, required this.child});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, b) => Center(
          child: SizedBox(width: min(b.maxWidth, max(640, b.maxHeight * vezes)), height: b.maxHeight, child: child),
        ),
      );
}

/// "⭐⭐☆": o melhor resultado num nível.
String estrelinhas(int n) => '⭐' * n.clamp(0, 3) + '☆' * (3 - n.clamp(0, 3));

class Opcao<T> {
  final String rotulo;
  final String icone;
  final String? sub;
  final T valor;
  final bool larga;
  const Opcao(this.rotulo, this.icone, this.valor, {this.sub, this.larga = false});
}

/// Grade de opções (nível, tema, tabuada...)
class Escolha<T> extends StatelessWidget {
  final String titulo;
  final List<Opcao<T>> opcoes;
  final ValueChanged<T> onEscolha;
  final Color? corIcone;
  final Widget? topo; // ajustes do jogo, acima do título
  const Escolha({super.key, required this.titulo, required this.opcoes, required this.onEscolha, this.corIcone, this.topo});
  @override
  Widget build(BuildContext context) {
    final linhas = <Widget>[];
    var i = 0;
    while (i < opcoes.length) {
      final o = opcoes[i];
      if (o.larga || i + 1 >= opcoes.length || opcoes[i + 1].larga) {
        linhas.add(_item(o, i));
        i++;
      } else {
        linhas.add(Row(children: [
          Expanded(child: _item(o, i)),
          const SizedBox(width: 12),
          Expanded(child: _item(opcoes[i + 1], i + 1)),
        ]));
        i += 2;
      }
    }
    return SingleChildScrollView(
      child: Column(children: [
        ?topo,
        Padding(padding: const EdgeInsets.only(bottom: 14, top: 4), child: Text(titulo, textAlign: TextAlign.center, style: fonte(24))),
        for (final l in linhas) Padding(padding: const EdgeInsets.only(bottom: 12), child: l),
      ]),
    );
  }

  Widget _item(Opcao<T> o, int i) => Entrada(
        atraso: i * 40,
        child: BotaoFofo(
          sombra: Cores.confete[i % Cores.confete.length],
          onTap: () => onEscolha(o.valor),
          child: SizedBox(
            width: double.infinity,
            child: Column(children: [
              Text(o.icone, style: fonte(32, w: FontWeight.w700, color: corIcone ?? Cores.ink)),
              Text(o.rotulo, style: fonte(18), textAlign: TextAlign.center),
              if (o.sub != null) Text(o.sub!, textAlign: TextAlign.center, style: fonte(14, w: FontWeight.w400, color: Cores.ink2)),
            ]),
          ),
        ),
      );
}

/// Escolha de uma opção entre poucas, lado a lado.
class Seletor<T> extends StatelessWidget {
  final List<(T, String)> opcoes;
  final T valor;
  final ValueChanged<T> onMudar;
  const Seletor({super.key, required this.opcoes, required this.valor, required this.onMudar});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          for (final (v, texto) in opcoes)
            Expanded(
              child: Semantics(
                button: true,
                selected: v == valor,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (v == valor) return;
                    Sfx.tap();
                    onMudar(v);
                  },
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: v == valor ? Cores.purpleDark : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(texto, style: fonte(17, color: v == valor ? Colors.white : Cores.ink)),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );
}

/// Animação de entrada (cresce e aparece)
class Entrada extends StatefulWidget {
  final Widget child;
  final int atraso;
  const Entrada({super.key, required this.child, this.atraso = 0});
  @override
  State<Entrada> createState() => _EntradaState();
}

class _EntradaState extends State<Entrada> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);

  @override
  void initState() {
    super.initState();
    if (Conforto.calmo) {
      _c.value = 1; // já aparece no lugar
      return;
    }
    Future.delayed(Duration(milliseconds: widget.atraso), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _a,
        builder: (_, c) => Opacity(opacity: _a.value.clamp(0, 1), child: Transform.scale(scale: .6 + .4 * _a.value, child: c)),
        child: widget.child,
      );
}

/// Janela de resultado com estrelas e confete.
/// Retorna true se a criança tocou em "Jogar de novo".
Future<bool> mostrarResultado(
  BuildContext context, {
  required String titulo,
  String msg = '',
  int estrelas = 0,
  bool vitoria = true,
  String? textoDeNovo,
  int? ganhar, // estrelas somadas ao total (padrão: [estrelas])
}) async {
  if (vitoria) {
    Sfx.win();
  } else {
    Sfx.bad();
  }
  if (vitoria && estrelas > 0) Estatisticas.faseConcluida();
  if (!vitoria) Estatisticas.semVitoria();
  Store.addEstrelas(ganhar ?? estrelas);
  Voz.lerSozinha('$titulo. $msg');
  final r = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: Cores.ink.withValues(alpha: .45),
    transitionDuration: Duration(milliseconds: Conforto.calmo ? 0 : 350),
    transitionBuilder: (_, a, _, child) =>
        ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: child),
    pageBuilder: (ctx, _, _) => Stack(children: [
      if (vitoria) const Positioned.fill(child: IgnorePointer(child: Confete())),
      Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Material(
            color: Colors.transparent,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 360),
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 10))],
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(titulo, style: fonte(28, w: FontWeight.w700, color: Cores.pinkDark), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [for (var i = 1; i <= 3; i++) _EstrelaPulo(acesa: i <= estrelas, atraso: 200 + i * 200)],
                ),
                const SizedBox(height: 8),
                Text(msg, style: fonte(18, w: FontWeight.w400, color: Cores.ink2), textAlign: TextAlign.center),
                const SizedBox(height: 18),
                BotaoFofo(
                  cor: Cores.pink,
                  sombra: Cores.pinkDark,
                  onTap: () => Navigator.of(ctx).pop(true),
                  child: Center(child: Text(textoDeNovo ?? tr('jogar_de_novo'), style: fonte(19, color: Colors.white))),
                ),
                const SizedBox(height: 12),
                BotaoFofo(
                  onTap: () => Navigator.of(ctx).pop(false),
                  child: Center(child: Text(tr('voltar'), style: fonte(19))),
                ),
              ]),
            ),
          ),
        ),
      ),
    ]),
  );
  Voz.parar();
  if (context.mounted) await mostrarNovidades(context);
  return r ?? false;
}

class _EstrelaPulo extends StatelessWidget {
  final bool acesa;
  final int atraso;
  const _EstrelaPulo({required this.acesa, required this.atraso});
  @override
  Widget build(BuildContext context) => Entrada(
        atraso: atraso,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Icon(Icons.star_rounded, size: 58, color: acesa ? Cores.gold : const Color(0xFFEADCF0), shadows: [
            if (acesa) const Shadow(color: Cores.goldDark, offset: Offset(0, 4)),
          ]),
        ),
      );
}

/// Chuva de confete
class Confete extends StatefulWidget {
  const Confete({super.key});
  @override
  State<Confete> createState() => _ConfeteState();
}

class _ConfeteState extends State<Confete> with SingleTickerProviderStateMixin {
  late final Ticker _t;
  Duration _el = Duration.zero;
  final _p = List.generate(70, (_) => [rng.nextDouble(), rng.nextDouble() * .6, .25 + rng.nextDouble() * .35, rng.nextDouble() * 6, rng.nextInt(6).toDouble()]);
  @override
  void initState() {
    super.initState();
    _t = createTicker((e) => setState(() => _el = e))..start();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Conforto.calmo ? const SizedBox.shrink() : CustomPaint(painter: _ConfetePainter(_p, _el.inMilliseconds / 1000));
}

class _ConfetePainter extends CustomPainter {
  final List<List<double>> p;
  final double t;
  _ConfetePainter(this.p, this.t);
  @override
  void paint(Canvas c, Size s) {
    final paint = Paint();
    for (final q in p) {
      final tt = t - q[1];
      if (tt < 0) continue;
      final y = -20 + tt * q[2] * s.height;
      if (y > s.height + 20) continue;
      final x = q[0] * s.width + sin(tt * 3 + q[3]) * 18;
      paint.color = Cores.confete[q[4].toInt()];
      c.save();
      c.translate(x, y);
      c.rotate(tt * 5 + q[3]);
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -8, 10, 16), const Radius.circular(3)), paint);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfetePainter o) => true;
}

/// Com [noAlto], o aviso fica no meio da tela, sem cobrir os botões de baixo
/// nem os dos lados.
void avisar(BuildContext context, String msg, {bool noAlto = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg, style: fonte(17, color: Colors.white), textAlign: TextAlign.center),
      backgroundColor: Cores.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      margin: noAlto
          ? EdgeInsets.fromLTRB(72, 0, 72, MediaQuery.sizeOf(context).height * .5)
          : const EdgeInsets.fromLTRB(30, 0, 30, 30),
      duration: const Duration(seconds: 2),
    ));
}
