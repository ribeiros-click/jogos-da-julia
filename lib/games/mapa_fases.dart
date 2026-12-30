import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../i18n.dart';

/// Um trecho do mapa: de qual a qual fase, com nome e cores.
class TrechoMapa {
  final String icone, nome;
  final int de, ate;
  final Color fundo, cor;
  const TrechoMapa(this.icone, this.nome, this.de, this.ate, this.fundo, this.cor);
}

/// Mapa com as fases em caminho: cada uma abre quando a anterior ganha estrela.
class MapaFases extends StatefulWidget {
  final String prefixo; // onde as estrelas ficam guardadas
  final List<TrechoMapa> trechos;
  final ValueChanged<int> onEscolha;
  const MapaFases({super.key, required this.prefixo, required this.trechos, required this.onEscolha});

  static const _porLinha = 5;

  static int estrelas(String prefixo, int n) => Store.prefs.getInt('${prefixo}_$n') ?? 0;
  static bool liberada(String prefixo, int n) => n == 1 || estrelas(prefixo, n - 1) > 0;
  static int total(String prefixo, int fases) => [for (var n = 1; n <= fases; n++) estrelas(prefixo, n)].fold(0, (a, b) => a + b);

  /// Guarda o melhor resultado e dá só as estrelas que faltavam.
  static void guardar(String prefixo, int n, int est) {
    final antes = estrelas(prefixo, n);
    if (est <= antes) return;
    Store.prefs.setInt('${prefixo}_$n', est);
    Store.addEstrelas(est - antes);
  }

  @override
  State<MapaFases> createState() => _MapaFasesState();
}

class _MapaFasesState extends State<MapaFases> {
  final _atual = GlobalKey();
  String get prefixo => widget.prefixo;

  /// A primeira fase aberta que ainda não tem estrela, ou a última.
  late final int _vez = [
    for (var n = 1; n <= widget.trechos.last.ate; n++)
      if (MapaFases.estrelas(prefixo, n) == 0) n,
  ].firstOrNull ?? widget.trechos.last.ate;

  @override
  void initState() {
    super.initState();
    // o mapa abre onde ela parou
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _atual.currentContext;
      if (c != null && _vez > MapaFases._porLinha) Scrollable.ensureVisible(c, alignment: .5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final fases = widget.trechos.last.ate;
    return SingleChildScrollView(padding: const EdgeInsets.only(bottom: 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(tr('estrelas_corrida', {'a': MapaFases.total(prefixo, fases), 'b': fases * 3}),
          textAlign: TextAlign.center, style: fonte(17, w: FontWeight.w500, color: Cores.ink2)),
      for (final t in widget.trechos)
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
          decoration: BoxDecoration(color: t.fundo, borderRadius: BorderRadius.circular(22), border: Border.all(color: t.cor, width: 3)),
          child: Column(children: [
            Text('${t.icone} ${tr(t.nome)}', textAlign: TextAlign.center, style: fonte(20)),
            const SizedBox(height: 8),
            for (var a = t.de; a <= t.ate; a += MapaFases._porLinha)
              Row(children: [
                for (var n = a; n < a + MapaFases._porLinha; n++) Expanded(child: n <= t.ate ? _no(context, n, t) : const SizedBox()),
              ]),
          ]),
        ),
    ]));
  }

  Widget _no(BuildContext context, int n, TrechoMapa t) {
    final aberta = MapaFases.liberada(prefixo, n), est = MapaFases.estrelas(prefixo, n);
    return Padding(
      key: n == _vez ? _atual : null,
      padding: const EdgeInsets.fromLTRB(3, 0, 3, 6),
      child: Column(children: [
        BotaoFofo(
          key: Key('${prefixo}_fase_$n'),
          raio: 16,
          nome: aberta ? null : '$n 🔒',
          padding: EdgeInsets.zero,
          cor: !aberta ? const Color(0xFFEDE5F2) : (est > 0 ? Colors.white : t.cor),
          sombra: aberta ? t.cor.withValues(alpha: .55) : Cores.lilac,
          onTap: () => aberta ? widget.onEscolha(n) : avisar(context, tr('termine_fase', {'n': n - 1})),
          child: SizedBox(
            height: 46,
            width: double.infinity,
            child: Center(
              child: aberta
                  ? Text('$n', style: fonte(22, w: FontWeight.w700, color: est > 0 ? Cores.ink : Colors.white))
                  : const Icon(Icons.lock_rounded, color: Cores.ink2, size: 20),
            ),
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 1; i <= 3; i++) Icon(Icons.star_rounded, size: 15, color: i <= est ? Cores.goldDark : const Color(0x337A5A8A)),
        ]),
      ]),
    );
  }
}
