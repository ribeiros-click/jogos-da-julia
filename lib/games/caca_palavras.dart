import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../recompensas/recompensas.dart';
import '../i18n.dart';
import '../palavras.dart';

/// Conta só as tentativas erradas, nunca o tempo: ler devagar não tira estrela.
int estrelasCaca(int erros) => erros <= 6 ? 3 : erros <= 12 ? 2 : 1;

class CacaPalavras extends StatefulWidget {
  const CacaPalavras({super.key});
  @override
  State<CacaPalavras> createState() => _CacaPalavrasState();
}

class _CacaPalavrasState extends State<CacaPalavras> {
  static const n = 9;
  static const coresPalavras = [Cores.pink, Cores.purple, Cores.green, Color(0xFFFF9F43), Color(0xFF48A9F0), Color(0xFFE056FD)];

  String? tema;
  late List<List<String>> grade;
  late List<String> palavras;
  final extras = <String, String>{}; // em chinês: PINGGUO → 苹果
  final achadas = <String>[];
  final corCelula = <int, Color>{};
  List<int> selecao = [];
  int? inicio, atual;
  bool arrastando = false;
  int erros = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _sair() {
    _timer?.cancel();
    setState(() => tema = null);
  }

  void jogar(String t) {
    final g = List.generate(n, (_) => List.filled(n, ''));
    final colocadas = <String>[];
    const dirs = [(0, 1), (1, 0), (1, 1)];
    extras.clear();
    for (final original in shuffled(temasCaca[t]!)) {
      final w = palavraBase(original);
      if (colocadas.length == 6) break;
      for (var tent = 0; tent < 300; tent++) {
        final (dr, dc) = pick(dirs);
        final maxR = n - 1 - dr * (w.length - 1), maxC = n - 1 - dc * (w.length - 1);
        if (maxR < 0 || maxC < 0) break;
        final r = rand(0, maxR), c = rand(0, maxC);
        var cabe = true;
        for (var i = 0; i < w.length; i++) {
          final x = g[r + dr * i][c + dc * i];
          if (x.isNotEmpty && x != w[i]) {
            cabe = false;
            break;
          }
        }
        if (!cabe) continue;
        for (var i = 0; i < w.length; i++) {
          g[r + dr * i][c + dc * i] = w[i];
        }
        colocadas.add(w);
        if (palavraExtra(original) case final e?) extras[w] = e;
        break;
      }
    }
    final letras = letrasDeEnchimento;
    for (final linha in g) {
      for (var c = 0; c < n; c++) {
        if (linha[c].isEmpty) linha[c] = letras[rng.nextInt(letras.length)];
      }
    }
    setState(() {
      tema = t;
      grade = g;
      palavras = colocadas;
      achadas.clear();
      corCelula.clear();
      selecao = [];
      inicio = atual = null;
      erros = 0;
    });
  }

  List<int>? linha(int a, int b) {
    final r1 = a ~/ n, c1 = a % n, r2 = b ~/ n, c2 = b % n;
    final dr = r2 - r1, dc = c2 - c1;
    if (!(dr == 0 || dc == 0 || dr.abs() == dc.abs())) return null;
    final k = max(dr.abs(), dc.abs()), sr = dr.sign, sc = dc.sign;
    return [for (var i = 0; i <= k; i++) (r1 + sr * i) * n + (c1 + sc * i)];
  }

  void conferir(int a, int b) {
    final l = linha(a, b);
    setState(() {
      selecao = [];
      inicio = null;
    });
    if (l == null || l.length < 2 || achadas.length == palavras.length) return;
    final s = l.map((i) => grade[i ~/ n][i % n]).join();
    final rs = s.split('').reversed.join();
    final w = palavras.where((w) => !achadas.contains(w) && (w == s || w == rs)).firstOrNull;
    if (w == null) {
      Sfx.bad();
      erros++;
      return;
    }
    Sfx.ok();
    Recompensas.registrar('caca_palavra');
    setState(() {
      achadas.add(w);
      final cor = coresPalavras[(achadas.length - 1) % coresPalavras.length];
      for (final i in l) {
        corCelula[i] = cor;
      }
    });
    if (achadas.length == palavras.length) {
      final est = estrelasCaca(erros);
      Store.addEstrelas(est); // guarda já, mesmo que ela volte antes da janela
      _timer = Timer(const Duration(milliseconds: 600), () async {
        if (!mounted) return;
        final deNovo = await mostrarResultado(context,
            titulo: tr('caca_fim'), msg: tr('caca_fim_msg', {'n': palavras.length}), estrelas: est, ganhar: 0);
        if (!mounted) return;
        deNovo ? jogar(tema!) : _sair();
      });
    }
  }

  int? celula(Offset p, double lado) {
    final c = (p.dx / lado).floor(), r = (p.dy / lado).floor();
    if (r < 0 || c < 0 || r >= n || c >= n) return null;
    return r * n + c;
  }

  void _down(int? i) {
    if (i == null) return;
    if (inicio != null && !arrastando && inicio != i) {
      conferir(inicio!, i);
      return;
    }
    Sfx.pop();
    setState(() {
      inicio = atual = i;
      arrastando = true;
      selecao = [i];
    });
  }

  void _move(int? i) {
    if (!arrastando || i == null || i == atual) return;
    setState(() {
      atual = i;
      selecao = linha(inicio!, i) ?? [inicio!];
    });
  }

  void _up() {
    if (!arrastando) return;
    arrastando = false;
    if (atual != null && atual != inicio) {
      conferir(inicio!, atual!);
    } else {
      setState(() => selecao = [inicio!]);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: tema == null,
        onPopInvokedWithResult: (pop, _) {
          if (!pop) _sair();
        },
        child: TelaJogo(
          titulo: '🔍 ${tr('caca')}',
          fala: tr(tema == null ? 'como_caca' : 'caca_dica'),
          child: tema == null
              ? Escolha<String>(
                  titulo: tr('escolha_tema'),
                  opcoes: [for (final t in temasCaca.keys) Opcao(tr(t), iconesTemas[t]!, t)],
                  onEscolha: jogar,
                )
              : _jogo(),
        ),
      );

  Widget _jogo() => SingleChildScrollView(
        child: Column(children: [
          Hud(children: [
            Text('${iconesTemas[tema]} ${tr(tema!)}', style: fonte(17, w: FontWeight.w500)),
            Text(tr('achadas_n', {'a': achadas.length, 'b': palavras.length}), style: fonte(17, w: FontWeight.w500)),
          ]),
          LayoutBuilder(builder: (_, box) {
            final tam = min(box.maxWidth, 440.0);
            final lado = tam / n;
            return Center(
              child: Listener(
                onPointerDown: (e) => _down(celula(e.localPosition, lado)),
                onPointerMove: (e) => _move(celula(e.localPosition, lado)),
                onPointerUp: (_) => _up(),
                onPointerCancel: (_) => _up(),
                child: SizedBox(
                  width: tam,
                  height: tam,
                  child: Wrap(children: [
                    for (var i = 0; i < n * n; i++) _celula(i, lado),
                  ]),
                ),
              ),
            );
          }),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
            for (final w in palavras)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: achadas.contains(w) ? coresPalavras[achadas.indexOf(w) % coresPalavras.length] : Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: const [BoxShadow(color: Color(0xFFECDCF3), offset: Offset(0, 3))],
                ),
                child: Text(extras[w] == null ? w : '${extras[w]} $w',
                    style: fonte(17, color: achadas.contains(w) ? Colors.white : Cores.ink).copyWith(
                      decoration: achadas.contains(w) ? TextDecoration.lineThrough : null,
                      decorationColor: Colors.white,
                      decorationThickness: 2,
                    )),
              ),
          ]),
          const SizedBox(height: 14),
          Text(tr('caca_dica'),
              textAlign: TextAlign.center, style: fonte(15, w: FontWeight.w400, color: Cores.ink2)),
        ]),
      );

  Widget _celula(int i, double lado) {
    final sel = selecao.contains(i);
    final cor = corCelula[i];
    return SizedBox(
      width: lado,
      height: lado,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: AnimatedScale(
          scale: sel ? 1.1 : 1,
          duration: const Duration(milliseconds: 120),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: sel ? const Color(0xFFFFE08A) : (cor ?? Colors.white),
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [BoxShadow(color: Color(0xFFECDCF3), offset: Offset(0, 3))],
            ),
            child: Text(grade[i ~/ n][i % n],
                style: fonte(lado * .5, color: cor != null && !sel ? Colors.white : Cores.ink)),
          ),
        ),
      ),
    );
  }
}
