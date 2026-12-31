import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../adulto.dart';
import '../common.dart';
import '../dados.dart';
import '../i18n.dart';
import '../loja.dart';
import 'copia.dart';
import 'diario.dart';
import 'perfis.dart';
import 'quem_joga.dart';
import 'rosto.dart';

/// Abre o Espaço dos pais depois da continha para adultos.
Future<void> abrirEspacoDosPais(BuildContext context) async {
  if (await pedirAdulto(context, motivo: 'so_adultos_pais') != true || !context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EspacoDosPais()));
  await Loja.convidarNoIPhone(); // aqui é um adulto, não a criança
}

const _coresDominio = {
  Dominio.nada: Color(0xFFF1EBFF),
  Dominio.treinar: Color(0xFFFFC2B8),
  Dominio.quase: Color(0xFFFFE59A),
  Dominio.sabe: Color(0xFFBFE8C8),
};

class EspacoDosPais extends StatefulWidget {
  const EspacoDosPais({super.key});
  @override
  State<EspacoDosPais> createState() => _EspacoDosPaisState();
}

class _EspacoDosPaisState extends State<EspacoDosPais> {
  int _vendo = Perfis.atual.id;
  bool _ocupado = false;

  Perfil get _p => Perfis.lista.firstWhere((x) => x.id == _vendo, orElse: () => Perfis.atual);

  @override
  Widget build(BuildContext context) {
    final p = _p, d = Perfis.dadosDe(p.id);
    return TelaJogo(
      titulo: tr('pais'),
      estrelas: false,
      child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        if (Perfis.lista.length > 1) _quem(p),
        _semana(p, d),
        _tabuada(d),
        _outros(d),
        _criancas(),
        _copia(),
      ]),
    );
  }

  Widget _caixa(String titulo, List<Widget> filhos) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 4))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo, style: fonte(20)),
          const SizedBox(height: 10),
          ...filhos,
        ]),
      );

  Text _texto(String t) => Text(t, style: fonte(16, w: FontWeight.w400, color: Cores.ink2));

  Widget _quem(Perfil p) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
          for (final x in Perfis.lista)
            Semantics(
              selected: x.id == p.id,
              child: BotaoFofo(
                key: Key('ver_${x.id}'),
                raio: 99,
                cor: x.id == p.id ? const Color(0xFFEDE8FF) : Colors.white,
                sombra: x.id == p.id ? Cores.purple : Cores.lilac,
                padding: const EdgeInsets.fromLTRB(5, 4, 14, 4),
                onTap: () => setState(() => _vendo = x.id),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Rosto(x.rosto, tamanho: 34),
                  const SizedBox(width: 8),
                  Flexible(child: Text(x.nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: fonte(17))),
                ]),
              ),
            ),
        ]),
      );

  Widget _semana(Perfil p, Dados d) {
    final min = Diario.minutosPorDia(d), maior = min.reduce(max), jogos = Diario.preferidos(d);
    final letras = tr('dias_letras').split(' '); // de segunda a domingo
    return _caixa(tr('semana_de', {'n': p.nome}), [
      if (jogos.isEmpty)
        _texto(tr('pais_vazio', {'n': p.nome}))
      else ...[
        _texto(tr('minutos_dia')),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final (i, dia) in Diario.semana.indexed)
            Expanded(
              child: Column(children: [
                Text('${min[i]}', style: fonte(14, w: FontWeight.w500, color: Cores.ink2)),
                Container(
                  height: 4 + (maior == 0 ? 0 : 64 * min[i] / maior),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: min[i] == 0 ? Cores.lilac : Cores.purple,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(7)),
                  ),
                ),
                const SizedBox(height: 3),
                Text(letras[dia.weekday - 1], style: fonte(15)),
              ]),
            ),
        ]),
        const SizedBox(height: 12),
        _texto(tr('mais_jogou')),
        const SizedBox(height: 2),
        Text(jogos.map(tr).join(', '), key: const Key('mais_jogou'), style: fonte(17)),
      ],
    ]);
  }

  Widget _tabuada(Dados d) {
    final t = Diario.tabuada(d), treino = Diario.paraTreinar(d);
    final vazia = t.values.every((x) => x == Dominio.nada);
    return _caixa('🍉 ${tr('tabuada')}', [
      Row(children: [
        for (var a = 2; a <= 10; a++) Expanded(child: Center(child: FittedBox(child: Text('×$a', style: fonte(13))))),
      ]),
      for (var b = 1; b <= 10; b++)
        Row(children: [
          for (var a = 2; a <= 10; a++)
            Expanded(
              child: Semantics(
                label: '$a × $b: ${tr('dom_${t[(a, b)]!.name}')}',
                excludeSemantics: true,
                child: Container(
                  key: Key('conta_${a}x$b'),
                  height: 25,
                  margin: const EdgeInsets.all(1.5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: _coresDominio[t[(a, b)]!], borderRadius: BorderRadius.circular(7)),
                  child: FittedBox(child: Text('${a * b}', style: fonte(13))),
                ),
              ),
            ),
        ]),
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final x in const [Dominio.sabe, Dominio.quase, Dominio.treinar, Dominio.nada]) _selo(tr('dom_${x.name}'), x),
      ]),
      const SizedBox(height: 10),
      if (vazia)
        _texto(tr('tabuada_vazia'))
      else if (treino.isNotEmpty) ...[
        Text('🎯 ${tr('treinar_juntos')}', style: fonte(17)),
        Text(treino.map((c) => '${c.$1} × ${c.$2}').join('   '), key: const Key('treino'), style: fonte(20, w: FontWeight.w700)),
      ],
    ]);
  }

  Widget _selo(String t, Dominio x) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: _coresDominio[x], borderRadius: BorderRadius.circular(9)),
        child: Text(t, style: fonte(14, w: FontWeight.w500)),
      );

  Widget _linha(String nome, Dominio x) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Expanded(child: Text(nome, style: fonte(17, w: FontWeight.w500))),
          const SizedBox(width: 8),
          _selo(tr('dom_${x.name}'), x),
        ]),
      );

  Widget _outros(Dados d) {
    final palavras = Diario.palavrasDaSemana(d).length;
    return _caixa('🍕 ${tr('pizza')}', [
      for (final e in Diario.pizzaria(d).entries) _linha(tr('pz_${e.key}'), e.value),
      const SizedBox(height: 10),
      Text('🦉 ${tr('relogio')}', style: fonte(20)),
      const SizedBox(height: 4),
      for (final e in Diario.relogio(d).entries) _linha(tr('rel_${e.key}'), e.value),
      const SizedBox(height: 10),
      Text('🌷 ${tr('forca')}', style: fonte(20)),
      const SizedBox(height: 4),
      _texto(tr('palavras_semana', {'n': palavras})),
    ]);
  }

  // ----- crianças -----
  Widget _criancas() => _caixa(tr('criancas'), [
        for (final p in Perfis.lista)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Rosto(p.rosto, tamanho: 44),
              const SizedBox(width: 10),
              Expanded(child: Text(p.nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: fonte(19))),
              IconButton(
                key: Key('editar_${p.id}'),
                tooltip: tr('mudar_nome'),
                onPressed: () => _editar(p),
                icon: const Icon(Icons.edit_rounded, color: Cores.purpleDark),
              ),
              if (Perfis.lista.length > 1)
                IconButton(
                  key: Key('apagar_${p.id}'),
                  tooltip: tr('excluir'),
                  onPressed: () => _apagar(p),
                  icon: const Icon(Icons.delete_rounded, color: Cores.pinkDark),
                ),
            ]),
          ),
        if (!Perfis.cheio)
          BotaoFofo(
            key: const Key('pais_nova'),
            cor: const Color(0xFFF1EBFF),
            onTap: () => _editar(null),
            child: Center(child: Text('+ ${tr('nova_crianca')}', style: fonte(18))),
          ),
      ]);

  Future<void> _editar(Perfil? p) async {
    await Navigator.of(context).push<Perfil>(MaterialPageRoute(builder: (_) => EditarCrianca(perfil: p)));
    if (mounted) setState(() {});
  }

  Future<void> _apagar(Perfil p) async {
    final sim = await _confirmar(tr('excluir_jogo', {'n': p.nome}), Text(tr('apagar_crianca_sub'), style: fonte(17, w: FontWeight.w400)), tr('excluir'));
    if (!sim) return;
    final jogava = p.id == Perfis.atual.id;
    await Perfis.apagar(p.id);
    if (jogava) return Store.trocar(Perfis.lista.first.id);
    if (mounted) setState(() {});
  }

  Future<bool> _confirmar(String titulo, Widget corpo, String acao) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(titulo, style: fonte(21)),
          content: corpo,
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('voltar'), style: fonte(18, color: Cores.ink2))),
            TextButton(
              key: const Key('confirmar'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(acao, style: fonte(18, color: Cores.pinkDark)),
            ),
          ],
        ),
      ) ??
      false;

  // ----- cópia de segurança -----
  Widget _copia() => _caixa('📦 ${tr('copia')}', [
        _texto(tr('copia_sub')),
        const SizedBox(height: 12),
        Builder(
          builder: (ctx) => BotaoFofo(
            key: const Key('copia_guardar'),
            cor: Cores.pink,
            sombra: Cores.pinkDark,
            onTap: _ocupado ? null : () => _guardar(ctx),
            child: Center(child: Text(tr('copia_guardar'), textAlign: TextAlign.center, style: fonte(18, color: Colors.white))),
          ),
        ),
        const SizedBox(height: 12),
        BotaoFofo(
          key: const Key('copia_trazer'),
            cor: const Color(0xFFF1EBFF),
          onTap: _ocupado ? null : _trazer,
          child: Center(child: Text(tr('copia_trazer'), textAlign: TextAlign.center, style: fonte(18))),
        ),
      ]);

  Future<void> _guardar(BuildContext botao) async {
    final caixa = botao.findRenderObject() as RenderBox?;
    setState(() => _ocupado = true);
    try {
      await Copia.entregar(Copia.gerar(), caixa == null ? null : caixa.localToGlobal(Offset.zero) & caixa.size);
    } catch (_) {
      if (mounted) avisar(context, tr('copia_nao_guardou'));
    }
    if (mounted) setState(() => _ocupado = false);
  }

  Future<void> _trazer() async {
    setState(() => _ocupado = true);
    try {
      final texto = await Copia.escolher();
      if (texto != null && mounted) await _conferirETrazer(Copia.ler(texto));
    } on ErroCopia catch (e) {
      if (mounted) avisar(context, tr(e == ErroCopia.maisNova ? 'copia_mais_nova' : 'copia_estragada'));
    } catch (_) {
      if (mounted) avisar(context, tr('copia_estragada'));
    }
    if (mounted) setState(() => _ocupado = false);
  }

  Future<void> _conferirETrazer(CopiaLida c) async {
    final cabem = Copia.cabem;
    if (cabem < 1) return avisar(context, tr('copia_cheio', {'n': Perfis.maximo}));
    final entram = c.criancas.take(cabem).toList();
    final sim = await _confirmar(
      tr('copia_achei'),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final x in entram)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Rosto(x.rosto, tamanho: 40),
              const SizedBox(width: 10),
              Expanded(child: Text('${x.nome} · ⭐ ${x.estrelas}', style: fonte(18))),
            ]),
          ),
        if (entram.length < c.criancas.length)
          Text(tr('copia_nao_cabem', {'p': c.criancas.skip(cabem).map((x) => x.nome).join(', ')}), style: fonte(16, color: Cores.pinkDark)),
        Text(tr('copia_nada_apaga'), style: fonte(16, w: FontWeight.w400, color: Cores.ink2)),
      ]),
      tr('copia_trazer_sim'),
    );
    if (!sim) return;
    await Copia.trazer(c);
    if (mounted) avisar(context, tr('copia_pronta'));
  }
}
