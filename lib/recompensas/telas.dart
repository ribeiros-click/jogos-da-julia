import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../i18n.dart';
import '../voz.dart';
import '../quartinho/desenhos.dart' show ItemPainter;
import '../quartinho/itens.dart' show Item;
import 'recompensas.dart';

const _iconesJogo = {
  'memoria': '🃏',
  'velha': '⭕',
  'quatro': '🔴',
  'blocos': '💎',
  'borboletas': '🦋',
  'detetive': '🕵️',
  'doces': '🍬',
  'lagarta': '🐛',
  'junta': '🐼',
  'reino': '🏮',
  'golfe': '⛳',
  'bicho': '🐾',
  'vila': '🏡',
  'acampamento': '🏕️',
  'tabuada': '🍉',
  'caca': '🔍',
  'forca': '🌷',
  'pizza': '🍕',
  'relogio': '🦉',
  'pintura': '🎨',
  'piano': '🎹',
  'moda': '👗',
  'pula': '⭐',
  'corrida': '🍅',
  'jardim': '🌻',
  'lab': '🐱',
};

String nomeDoNivel(int n) => tr('nivel_${n.clamp(1, nomesDeNivel)}');

String iconeFigurinha(String f) {
  final p = f.lastIndexOf('_');
  return f.startsWith('esp_') ? especiais[f.substring(p + 1)]!.$1 : _iconesJogo[f.substring(0, p)]!;
}

String textoFigurinha(String f) {
  final (_, meta) = Recompensas.andamento(f);
  final p = f.lastIndexOf('_');
  final chave = !f.startsWith('esp_')
      ? 'fig_${f.substring(0, p)}'
      : f.startsWith('esp_nivel')
          ? 'fig_nivel'
          : 'fig_${f.substring(p + 1)}';
  return tr(chave, {'n': meta});
}

class _Caixa extends StatelessWidget {
  final Widget child;
  final Color cor;
  const _Caixa({required this.child, this.cor = Colors.white});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cor,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 4))],
        ),
        child: child,
      );
}

class _Barra extends StatelessWidget {
  final double valor;
  const _Barra(this.valor);
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(
          value: valor.clamp(0, 1),
          minHeight: 11,
          color: Cores.pink,
          backgroundColor: const Color(0xFFEADFF5),
        ),
      );
}

class _EstrelaNivel extends StatelessWidget {
  final int nivel;
  final double tamanho;
  const _EstrelaNivel(this.nivel, this.tamanho);
  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: tamanho,
        child: Stack(alignment: Alignment.center, children: [
          Icon(Icons.star_rounded, size: tamanho, color: Cores.gold, shadows: const [
            Shadow(color: Cores.goldDark, offset: Offset(0, 4)),
          ]),
          Text('$nivel', style: fonte(tamanho * .28, w: FontWeight.w700)),
        ]),
      );
}

/// Nome do nível, barra e quanto falta.
class _Andamento extends StatelessWidget {
  final CrossAxisAlignment lado;
  const _Andamento({this.lado = CrossAxisAlignment.start});
  @override
  Widget build(BuildContext context) {
    final n = Recompensas.nivel, piso = estrelasDoNivel(n), teto = estrelasDoNivel(n + 1);
    return Column(crossAxisAlignment: lado, children: [
      Text(nomeDoNivel(n), style: fonte(22, w: FontWeight.w700, color: Cores.pinkDark)),
      const SizedBox(height: 6),
      _Barra((Store.vida - piso) / (teto - piso)),
      const SizedBox(height: 6),
      Text(tr('faltam_nivel', {'f': teto - Store.vida, 'n': n + 1}), style: fonte(15, w: FontWeight.w400, color: Cores.ink2)),
    ]);
  }
}

class _Topo extends StatelessWidget {
  final String titulo;
  final String? fala;
  const _Topo(this.titulo, {this.fala});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(titulo, style: fonte(26, w: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 10),
          if (fala case final f?) ...[BotaoVoz(f), const SizedBox(width: 8)],
          const SeloEstrelas(tamanho: 17),
        ]),
      );
}

class TelaMissoes extends StatelessWidget {
  const TelaMissoes({super.key});
  @override
  Widget build(BuildContext context) {
    final ms = Recompensas.missoes();
    final prontas = ms.every((m) => m.pronta);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
      _Topo('🎯 ${tr('missoes_hoje')}',
          fala: [
            if (!prontas) for (final m in ms) if (!m.pronta) tr('missao_${m.def.id}', {'n': m.def.meta}),
            prontas ? tr('missoes_fim') : tr('missoes_bonus', {'n': Recompensas.premioDia}),
          ].join('. ')),
      _Caixa(
        child: Row(children: [
          _EstrelaNivel(Recompensas.nivel, 76),
          const SizedBox(width: 12),
          const Expanded(child: _Andamento()),
        ]),
      ),
      for (final m in ms)
        _Caixa(
          child: Row(children: [
            Text(_iconesJogo[m.def.jogo]!, style: const TextStyle(fontSize: 34)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('missao_${m.def.id}', {'n': m.def.meta}), style: fonte(17)),
                const SizedBox(height: 6),
                _Barra(m.feito / m.def.meta),
                const SizedBox(height: 4),
                Text(m.pronta ? tr('missao_pronta') : '${m.feito}/${m.def.meta}',
                    style: fonte(15, w: FontWeight.w400, color: Cores.ink2)),
              ]),
            ),
            const SizedBox(width: 10),
            Text('+${Recompensas.premioMissao} ⭐', style: fonte(17, color: const Color(0xFF8F5D12))),
          ]),
        ),
      _Caixa(
        cor: const Color(0xFFFFF1C9),
        child: Text(
          prontas ? tr('missoes_fim') : tr('missoes_bonus', {'n': Recompensas.premioDia}),
          textAlign: TextAlign.center,
          style: fonte(18),
        ),
      ),
    ]);
  }
}

class TelaAlbum extends StatelessWidget {
  const TelaAlbum({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
        _Topo('📒 ${tr('aba_album')}'),
        _Caixa(
          child: Column(children: [
            Text(tr('figurinhas_n', {'a': Recompensas.totalGanhas, 'b': todasFigurinhas.length}),
                textAlign: TextAlign.center, style: fonte(18)),
            const SizedBox(height: 8),
            _Barra(Recompensas.totalGanhas / todasFigurinhas.length),
          ]),
        ),
        for (final j in metasFigurinha.keys) ..._grupo(context, tr(j), [for (var i = 0; i < 3; i++) '${j}_$i']),
        ..._grupo(context, tr('especiais'), [for (final e in especiais.keys) 'esp_$e']),
      ]);

  List<Widget> _grupo(BuildContext context, String titulo, List<String> fs) => [
        Padding(padding: const EdgeInsets.only(left: 4, bottom: 6), child: Text(titulo, style: fonte(17))),
        for (var i = 0; i < fs.length; i += 3)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(children: [
              for (final f in fs.sublist(i, i + 3))
                Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: _quadro(context, f))),
            ]),
          ),
      ];

  Widget _quadro(BuildContext context, String f) => Semantics(
        button: true,
        label: textoFigurinha(f),
        child: GestureDetector(
          key: Key('fig_$f'),
          onTap: () {
            Sfx.tap();
            final (feito, meta) = Recompensas.andamento(f);
            avisar(context, Recompensas.tem(f) ? '✅ ${textoFigurinha(f)}' : '${textoFigurinha(f)} ($feito/$meta)');
          },
          child: Figurinha(f, ganha: Recompensas.tem(f)),
        ),
      );
}

class Figurinha extends StatelessWidget {
  final String id;
  final bool ganha;
  final double altura;
  const Figurinha(this.id, {super.key, required this.ganha, this.altura = 68});
  @override
  Widget build(BuildContext context) {
    const cores = [Color(0xFFF1CFAE), Color(0xFFDFE3F1), Color(0xFFFFE08A)]; // bronze, prata e ouro
    final cor = id.startsWith('esp_') ? const Color(0xFFFFD3E6) : cores[int.parse(id[id.length - 1])];
    return Container(
      height: altura,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: ganha ? cor : Colors.white.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ganha ? Colors.white : const Color(0xFFCDB6DA), width: 2.5),
      ),
      child: ganha
          ? Text(iconeFigurinha(id), style: TextStyle(fontSize: altura * .5))
          : Text('?', style: fonte(altura * .36, color: Cores.ink2)),
    );
  }
}

/// Mostra de uma vez o que ela ganhou: nível, missões e figurinhas.
Future<void> mostrarNovidades(BuildContext context) async {
  final n = Recompensas.pegarNovidades();
  if (n == null) return;
  Sfx.win();
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Cores.ink.withValues(alpha: .45),
    transitionDuration: const Duration(milliseconds: 350),
    transitionBuilder: (_, a, _, child) =>
        ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: child),
    pageBuilder: (ctx, _, _) => Stack(children: [
      const Positioned.fill(child: IgnorePointer(child: Confete())),
      SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(child: SingleChildScrollView(child: _conteudo(n))),
                    const SizedBox(height: 16),
                    BotaoFofo(
                      key: const Key('oba'),
                      cor: Cores.purple,
                      sombra: Cores.purpleDark,
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Center(child: Text(tr('oba'), style: fonte(20, color: Colors.white))),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    ]),
  );
}

Widget _conteudo(Novidades n) => Column(mainAxisSize: MainAxisSize.min, children: [
      if (n.nivel != null) ...[
        Text(tr('subiu_nivel'), textAlign: TextAlign.center, style: fonte(24, w: FontWeight.w700)),
        _EstrelaNivel(n.nivel!, 130),
        const _Andamento(lado: CrossAxisAlignment.center),
        const SizedBox(height: 14),
        if (Item.values.where((i) => i.nivel > n.antes && i.nivel <= n.nivel!).toList() case final itens when itens.isNotEmpty) ...[
          Text(tr('quarto_novidade'), textAlign: TextAlign.center, style: fonte(18, color: Cores.pinkDark)),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 8, alignment: WrapAlignment.center, children: [
            for (final i in itens.reversed.take(8))
              Semantics(
                label: tr(i.chave),
                child: SizedBox(width: 50, height: 50, child: CustomPaint(painter: ItemPainter(i))),
              ),
          ]),
          const SizedBox(height: 14),
        ],
      ],
      for (final m in n.missoes)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('🎯 ${tr('missao_${m.id}', {'n': m.meta})}  +${Recompensas.premioMissao} ⭐',
              textAlign: TextAlign.center, style: fonte(18)),
        ),
      if (n.bonus)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('🎉 ${tr('missoes_fim')}  +${Recompensas.premioDia} ⭐', textAlign: TextAlign.center, style: fonte(18)),
        ),
      if (n.figurinhas.isNotEmpty) ...[
        Text(tr(n.figurinhas.length == 1 ? 'figurinha_nova' : 'figurinhas_novas'),
            textAlign: TextAlign.center, style: fonte(20, color: Cores.pinkDark)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          for (final f in n.figurinhas) SizedBox(width: 62, child: Figurinha(f, ganha: true, altura: 58)),
        ]),
        if (n.figurinhas.length <= 3)
          for (final f in n.figurinhas)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(textoFigurinha(f), textAlign: TextAlign.center, style: fonte(16, w: FontWeight.w400, color: Cores.ink2)),
            ),
      ],
    ]);
