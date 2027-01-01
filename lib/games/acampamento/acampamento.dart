import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../conforto.dart';
import '../../estatisticas.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import 'cena.dart';
import 'regras.dart';

const _capas = ['🌲', '🏞️', '⛰️'];
const _tempos = ['🌙', '❄️', '🌧️'];
String _bicho(int v) => tr('aca_b$v');

/// Acampamento da Luna: planejar o dia e cuidar da fogueira à noite.
class AcampamentoDaLuna extends StatefulWidget {
  const AcampamentoDaLuna({super.key});
  @override
  State<AcampamentoDaLuna> createState() => AcampamentoDaLunaState();
}

class AcampamentoDaLunaState extends State<AcampamentoDaLuna> with SingleTickerProviderStateMixin {
  late final _fogo = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  Acampamento? jogo;
  String _aviso = '';
  bool _ruim = false, _espera = false;

  static int melhor(int j) => Store.prefs.getInt('acampamento_$j') ?? 0;
  static bool liberada(int j) => j == 0 || melhor(j - 1) > 0;

  @override
  void dispose() {
    _fogo.dispose();
    super.dispose();
  }

  void _abrir(int j) {
    final salvo = Store.prefs.getString('acamp_$j');
    var a = Acampamento.deTexto(j, salvo);
    if (a.acabou) {
      a = Acampamento(j);
    } else if (salvo != null) {
      Estatisticas.usou('continuar');
    }
    setState(() {
      jogo = a;
      _espera = false;
      _bomDia();
    });
    if (!Conforto.calmo) _fogo.repeat(reverse: true);
  }

  void _sair() {
    _fogo.stop();
    setState(() => jogo = null);
  }

  void _salvar() => Store.prefs.setString('acamp_${jogo!.jornada}', jogo!.texto);
  void _diz(String t, {bool ruim = false}) {
    _aviso = t;
    _ruim = ruim;
  }

  void _bomDia() {
    final j = jogo!;
    if (j.anoiteceu) {
      _diz(j.chegou ? tr('aca_chegou', {'s': _bicho(j.visita)}) : tr('aca_comeco'));
    } else {
      _diz(j.presente != null && j.acoes == acoesPorDia
          ? tr('aca_presente', {'s': _bicho(j.amigos.last), 'r': recursos[j.presente!]})
          : tr('aca_ir'));
    }
  }

  /// Faz a jogada, toca o som e guarda.
  void _fazer(bool Function() acao, String bom, String ruim, [void Function()? som]) {
    if (_espera) return;
    setState(() {
      if (acao()) {
        (som ?? Sfx.pop)();
        _diz(bom);
      } else {
        Sfx.bad();
        _diz(ruim, ruim: true);
      }
    });
    _salvar();
  }

  void _lugar(int l) {
    final j = jogo!;
    if (!j.aberto(l)) {
      _fazer(() => false, '', tr('aca_precisa', {'a': tr('aca_r${lugares[l].receita}')}));
    } else if (l == j.onde) {
      _fazer(j.colher, _depois(), j.acoes == 0 ? tr('aca_cansou') : tr('aca_vazio'), Sfx.coin);
    } else {
      _fazer(() => j.ir(l), '${lugares[l].icone} ${tr('aca_l$l')}', tr('aca_cansou'), Sfx.jump);
    }
  }

  String _depois() => jogo!.acoes == 1 ? tr('aca_cansou') : '${lugares[jogo!.onde].icone} ${tr('aca_l${jogo!.onde}')}';

  void _montar(int r) {
    final j = jogo!, l = lugares.indexWhere((x) => x.receita == r);
    _fazer(() => j.montar(r), tr('aca_abriu', {'a': tr('aca_r$r'), 'b': tr('aca_l$l')}), j.acoes == 0 ? tr('aca_cansou') : tr('aca_falta'), Sfx.ok);
  }

  void _anoitecer() {
    setState(() {
      jogo!.anoitecer();
      _diz(tr('aca_comeco'));
    });
    _salvar();
  }

  Future<void> _esperar() async {
    if (_espera) return;
    final j = jogo!, v = j.visita, tinhaSopa = j.sopa;
    late Fim f;
    setState(() {
      f = j.esperar();
      if (f == Fim.segue) {
        j.hora == 1 ? Sfx.coin() : Sfx.tap();
        _diz(tinhaSopa ? tr('aca_gostou', {'s': _bicho(v)}) : tr('aca_chegou', {'s': _bicho(v)}));
      } else {
        _espera = true;
      }
    });
    _salvar();
    if (f == Fim.segue) return;
    if (f == Fim.apagou) {
      final de = await mostrarResultado(context, titulo: tr('aca_apagou'), msg: tr('aca_apagou_msg'), vitoria: false, textoDeNovo: tr('aca_tentar'));
      if (mounted && jogo == j) _seguir(de);
      return;
    }
    Recompensas.registrar('acampamento_noite');
    final est = j.estrelas.last;
    if (j.acabou) {
      final total = j.estrelas.reduce((a, b) => a + b);
      if (total > melhor(j.jornada)) Store.prefs.setInt('acampamento_${j.jornada}', total);
    }
    final de = await mostrarResultado(
      context,
      titulo: tr(j.acabou ? 'aca_fim' : 'aca_amanheceu'),
      msg: '${tr(tinhaSopa ? 'aca_ficou' : 'aca_seguiu', {'s': _bicho(v)})} '
          '${j.acabou ? tr('aca_fim_msg', {'n': j.amigos.length}) : (j.fogoBaixou ? tr('aca_brasa') : '')}',
      estrelas: est,
      textoDeNovo: tr(j.acabou ? 'aca_escolher' : 'aca_proximo'),
    );
    if (mounted && jogo == j) _seguir(de && !j.acabou);
  }

  void _seguir(bool continua) {
    _espera = false;
    if (!continua) return _sair();
    setState(_bomDia);
  }

  @override
  Widget build(BuildContext context) {
    final j = jogo;
    return PopScope(
      canPop: j == null,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) _sair();
      },
      child: TelaJogo(
        titulo: j == null ? '🏕️ ${tr('acampamento')}' : '${_capas[j.jornada]} ${tr(j.anoiteceu ? 'aca_noite' : 'aca_dia', {'n': j.noite > noites ? noites : j.noite})}',
        fala: j == null ? tr('como_acampamento') : _aviso,
        onVoltar: j == null ? null : _sair,
        child: j == null ? _jornadas() : (j.anoiteceu ? _noite(j) : _dia(j)),
      ),
    );
  }

  // ----- escolha da jornada -----

  Widget _jornadas() => Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(children: [
              Text(tr('como_acampamento'), textAlign: TextAlign.center, style: fonte(17, w: FontWeight.w400, color: Cores.ink2)),
              const SizedBox(height: 16),
              for (var i = 0; i < jornadas; i++) Padding(padding: const EdgeInsets.only(bottom: 14), child: _jornada(i)),
            ]),
          ),
        ),
      );

  Widget _jornada(int i) {
    final ok = liberada(i), a = Acampamento.deTexto(i, Store.prefs.getString('acamp_$i')), m = melhor(i);
    final emCurso = !a.acabou && (a.noite > 1 || a.acoes < acoesPorDia || a.anoiteceu);
    return BotaoFofo(
      key: Key('aca_jornada_$i'),
      cor: ok ? Colors.white : const Color(0xFFEDE7F6),
      onTap: ok ? () => _abrir(i) : null,
      child: Row(children: [
        Text(ok ? _capas[i] : '🔒', style: const TextStyle(fontSize: 38)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('aca_j$i'), style: fonte(22)),
            Text(
                !ok
                    ? tr('aca_fechada')
                    : m > 0 && !emCurso
                        ? tr('aca_feita', {'n': m})
                        : tr('aca_noite_de', {'n': a.acabou ? 1 : a.noite}),
                style: fonte(15, w: FontWeight.w500, color: Cores.ink2)),
            if (a.amigos.isNotEmpty) Text(a.amigos.map((v) => visitas[v]).join(' '), style: const TextStyle(fontSize: 18)),
          ]),
        ),
      ]),
    );
  }

  // ----- dia -----

  Widget _dia(Acampamento j) => LayoutBuilder(builder: (_, box) {
        final a = [_previsao(j), const SizedBox(height: 8), _mochila(j), const SizedBox(height: 10), _mapa(j)];
        final b = [_mensagem(), const SizedBox(height: 10), _oficina(j), const SizedBox(height: 8)];
        if (box.maxWidth > box.maxHeight) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 14, children: [
            Expanded(child: SingleChildScrollView(child: Column(children: a))),
            Expanded(child: SingleChildScrollView(child: Column(children: b))),
          ]);
        }
        return SingleChildScrollView(
          child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: Column(children: [...a, const SizedBox(height: 10), ...b]))),
        );
      });

  Widget _caixa(Widget f, {Color cor = Colors.white, EdgeInsets p = const EdgeInsets.symmetric(horizontal: 14, vertical: 8)}) => Container(
        width: double.infinity,
        padding: p,
        decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(18), boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 4))]),
        child: f,
      );

  Widget _previsao(Acampamento j) => _caixa(
        Row(children: [
          Text(_tempos[j.tempo], style: const TextStyle(fontSize: 30)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('aca_prev_${j.tempo}'), style: fonte(17, color: Colors.white)),
              Text(tr('aca_leve', {'a': j.lenhaIdeal, 'b': j.custoSopa}), style: fonte(15, w: FontWeight.w500, color: Colors.white)),
            ]),
          ),
        ]),
        cor: const Color(0xFF3F3A80),
      );

  Widget _mochila(Acampamento j) => _caixa(Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          for (var i = 0; i < 4; i++) Text('${recursos[i]} ${j.tem[i]}', key: Key('aca_tem_$i'), style: fonte(19)),
        ]),
        const SizedBox(height: 6),
        Semantics(
          label: '${tr('aca_acoes')}: ${j.acoes}',
          excludeSemantics: true,
          child: Row(children: [
            const Text('☀️', style: TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            for (var i = 0; i < acoesPorDia; i++)
              Expanded(
                child: Container(
                  height: 11,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(color: i < j.acoes ? Cores.gold : const Color(0xFFE9E2F5), borderRadius: BorderRadius.circular(6)),
                ),
              ),
            const SizedBox(width: 6),
            Text('${j.acoes}', key: const Key('aca_acoes'), style: fonte(17)),
          ]),
        ),
      ]));

  Widget _mapa(Acampamento j) {
    final tiles = [for (final l in j.lugaresDaqui) _tile(j, l), _tileNoite(j)];
    return Column(spacing: 8, children: [
      for (var i = 0; i < 8; i += 4) Row(spacing: 7, children: [for (final t in tiles.sublist(i, i + 4)) Expanded(child: t)]),
    ]);
  }

  Widget _tile(Acampamento j, int l) {
    final p = lugares[l], ok = j.aberto(l), aqui = j.onde == l;
    return _quadro(
      key: Key('aca_l$l'),
      rotulo: '${tr('aca_l$l')}${ok ? '' : ' 🔒'}',
      cor: aqui ? const Color(0xFFDFF5E3) : (ok ? Colors.white : const Color(0xFFEAE4F4)),
      borda: aqui ? const Color(0xFF2F9E5B) : null,
      onTap: () => _lugar(l),
      icone: ok ? p.icone : '🔒',
      nome: tr('aca_l$l'),
      baixo: !ok
          ? receitas[p.receita].icone
          : aqui
              ? (j.resta(l) == 0 ? '✔️' : '✋ +${p.quanto} ${recursos[p.recurso]}')
              : '+${p.quanto} ${recursos[p.recurso]}',
    );
  }

  Widget _tileNoite(Acampamento j) => _quadro(
        key: const Key('aca_anoitecer'),
        rotulo: tr('aca_anoitecer'),
        cor: j.acoes == 0 ? const Color(0xFF6658C8) : const Color(0xFF3F3A80),
        borda: j.acoes == 0 ? Cores.gold : null,
        onTap: _anoitecer,
        icone: '🏕️',
        nome: tr('aca_anoitecer'),
        baixo: '🌙',
        tinta: Colors.white,
      );

  Widget _quadro({required Key key, required String rotulo, required Color cor, Color? borda, required VoidCallback onTap, required String icone, required String nome, required String baixo, Color tinta = Cores.ink}) =>
      Semantics(
        button: true,
        label: rotulo,
        excludeSemantics: true,
        child: GestureDetector(
          key: key,
          onTap: onTap,
          child: Container(
            height: 98,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            decoration: BoxDecoration(
              color: cor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borda ?? Colors.transparent, width: 3),
              boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 4))],
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(icone, style: const TextStyle(fontSize: 26, height: 1.15)),
              SizedBox(
                height: 28,
                child: Center(child: Text(nome, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: fonte(12, w: FontWeight.w500, color: tinta).copyWith(height: 1.1))),
              ),
              FittedBox(child: Text(baixo, style: fonte(14, color: tinta))),
            ]),
          ),
        ),
      );

  Widget _mensagem() => _caixa(
        SizedBox(
          height: 40,
          child: Center(
            child: Text(_aviso,
                key: const Key('aca_aviso'),
                textAlign: TextAlign.center,
                maxLines: 2,
                style: fonte(16, w: FontWeight.w500, color: _ruim ? const Color(0xFFB03A74) : Cores.ink).copyWith(height: 1.2)),
          ),
        ),
        cor: const Color(0xFFFFF3C4),
      );

  Widget _oficina(Acampamento j) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('🔨 ${tr('aca_montar')}', style: fonte(17)),
        const SizedBox(height: 6),
        for (final par in [j.receitasDaqui.sublist(0, 2), j.receitasDaqui.sublist(2)])
          Padding(padding: const EdgeInsets.only(bottom: 9), child: Row(spacing: 9, children: [for (final r in par) Expanded(child: _receita(j, r))])),
      ]);

  Widget _receita(Acampamento j, int r) {
    final feita = j.montadas.contains(r), da = j.podeMontar(r), x = receitas[r];
    return BotaoFofo(
      key: Key('aca_r$r'),
      raio: 16,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      cor: feita ? const Color(0xFFDFF5E3) : (da ? const Color(0xFFFFF3C4) : Colors.white),
      somAoTocar: false,
      onTap: feita ? null : () => _montar(r),
      child: Row(children: [
        Text(x.icone, style: const TextStyle(fontSize: 27)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(child: Text(tr('aca_r$r'), style: fonte(15))),
            FittedBox(
              child: Text(feita ? '✅' : [for (var i = 0; i < 4; i++) if (x.custo[i] > 0) '${x.custo[i]} ${recursos[i]}'].join('  '), style: fonte(15, w: FontWeight.w500)),
            ),
          ]),
        ),
      ]),
    );
  }

  // ----- noite -----

  Widget _noite(Acampamento j) => LayoutBuilder(builder: (_, box) {
        final cena = Semantics(
          image: true,
          label: tr('aca_prev_${j.tempo}'),
          child: AnimatedBuilder(
            animation: _fogo,
            builder: (_, _) => CustomPaint(
              painter: CenaNoite(
                fogo: j.fogo / fogoMaximo,
                brilho: _fogo.value,
                tempo: j.tempo,
                bichos: [if (j.chegou) visitas[j.visita], ...j.amigos.map((v) => visitas[v])],
              ),
              child: const SizedBox.expand(),
            ),
          ),
        );
        final porcoes = j.tem[1] ~/ j.custoSopa;
        final botoes = Row(spacing: 9, children: [
          Expanded(child: _acao('aca_lenha', '🪵', '× ${j.tem[0]}', () => _fazer(j.porLenha, _aviso, j.tem[0] == 0 ? tr('aca_sem_lenha') : tr('aca_grande'), Sfx.ok))),
          Expanded(
              child: _acao(
                  'aca_sopa',
                  '🍲',
                  '× $porcoes',
                  () => _fazer(j.fazerSopa, tr('aca_gostou', {'s': _bicho(j.visita)}), tr(!j.chegou ? 'aca_sem_visita' : (j.sopa ? 'aca_ja_sopa' : 'aca_sem_fruta')), Sfx.coin))),
          Expanded(child: _acao('aca_esperar', '🌙', '${j.hora}/$horas', _esperar, cor: const Color(0xFFFFE7A8))),
        ]);
        final barras = Row(spacing: 9, children: [
          Expanded(flex: 3, child: _caixa(_barraFogo(j), p: const EdgeInsets.symmetric(horizontal: 10, vertical: 7))),
          Expanded(child: _caixa(SizedBox(height: 26, child: FittedBox(fit: BoxFit.scaleDown, child: Text('🍓 ${j.tem[1]}', style: fonte(18)))), p: const EdgeInsets.symmetric(horizontal: 8, vertical: 7))),
        ]);
        final lado = [_mensagem(), const SizedBox(height: 10), botoes, const SizedBox(height: 8)];
        if (box.maxWidth > box.maxHeight) {
          return Row(spacing: 14, children: [
            Expanded(child: cena),
            Expanded(child: SingleChildScrollView(child: Column(children: [barras, const SizedBox(height: 10), ...lado]))),
          ]);
        }
        return Column(children: [barras, const SizedBox(height: 10), Expanded(child: cena), const SizedBox(height: 10), ...lado]);
      });

  /// Dez brasas; as que vão apagar na próxima hora ficam mais claras.
  Widget _barraFogo(Acampamento j) => Semantics(
        label: '🔥 ${j.fogo}/$fogoMaximo',
        excludeSemantics: true,
        child: Row(children: [
          const Text('🔥', style: TextStyle(fontSize: 19)),
          const SizedBox(width: 5),
          for (var i = 0; i < fogoMaximo; i++)
            Expanded(
              child: Container(
                height: 15,
                margin: const EdgeInsets.symmetric(horizontal: 1.2),
                decoration: BoxDecoration(
                  color: i >= j.fogo ? const Color(0xFFE9E2F5) : (i >= j.fogo - j.queda ? const Color(0xFFFFC79E) : const Color(0xFFFF7A2F)),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
        ]),
      );

  Widget _acao(String id, String icone, String quanto, VoidCallback onTap, {Color cor = Colors.white}) => BotaoFofo(
        key: Key(id),
        cor: cor,
        raio: 18,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        somAoTocar: false,
        onTap: onTap,
        child: Column(children: [
          FittedBox(child: Text('$icone $quanto', style: fonte(20))),
          FittedBox(child: Text(tr(id), style: fonte(14, w: FontWeight.w500))),
        ]),
      );
}
