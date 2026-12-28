import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../games/atelie/pecas.dart' show Personagem;
import '../i18n.dart';
import '../recompensas/recompensas.dart';
import '../voz.dart';
import 'pais.dart';
import 'perfis.dart';
import 'rosto.dart';

/// Escolhe a criança que vai jogar.
class QuemJoga extends StatefulWidget {
  /// Primeira tela do app, quando há duas ou mais crianças.
  final bool aoAbrir;
  const QuemJoga({super.key, this.aoAbrir = false});
  @override
  State<QuemJoga> createState() => _QuemJogaState();
}

class _QuemJogaState extends State<QuemJoga> {
  void _escolher(Perfil p) {
    if (!widget.aoAbrir && p.id == Perfis.atual.id) return Navigator.of(context).pop();
    Store.trocar(p.id); // refaz o app com os dados dela
  }

  Future<void> _nova() async {
    final p = await Navigator.of(context).push<Perfil>(MaterialPageRoute(builder: (_) => const EditarCrianca()));
    if (p != null) Store.trocar(p.id);
  }

  @override
  Widget build(BuildContext context) {
    final cartoes = <Widget>[
      for (final p in Perfis.lista) _crianca(p),
      if (!Perfis.cheio)
        _cartao(
          key: const Key('nova_crianca'),
          onTap: _nova,
          filhos: [
            const SizedBox(height: 72, child: Icon(Icons.add_rounded, size: 60, color: Cores.purpleDark)),
            const SizedBox(height: 6),
            Text(tr('nova_crianca'), style: fonte(18)),
            Text('', style: fonte(15)),
          ],
        ),
    ];
    final corpo = Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.only(top: 8, bottom: 16), children: [
          for (var i = 0; i < cartoes.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                Expanded(child: cartoes[i]),
                const SizedBox(width: 12),
                Expanded(child: i + 1 < cartoes.length ? cartoes[i + 1] : const SizedBox()),
              ]),
            ),
        ]),
      ),
      BotaoFofo(
        key: const Key('pais_quem_joga'),
        onTap: () => abrirEspacoDosPais(context).then((_) {
          if (mounted) setState(() {});
        }),
        child: Center(child: Text('🔒 ${tr('pais')}', style: fonte(19))),
      ),
    ]);
    if (!widget.aoAbrir) return TelaJogo(titulo: tr('velha_contra'), estrelas: false, child: corpo);
    return Scaffold(
      body: FundoBonito(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
            child: Column(children: [
              Text(tr('velha_contra'), style: fonte(28, w: FontWeight.w700)),
              const SizedBox(height: 8),
              Expanded(child: corpo),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _crianca(Perfil p) {
    final d = Perfis.dadosDe(p.id), estrelas = d.getInt('estrelas') ?? 0;
    final nivel = nivelDe(max(0, d.getInt('estrelas_vida') ?? estrelas));
    return _cartao(
      key: Key('crianca_${p.id}'),
      onTap: () => _escolher(p),
      filhos: [
        Rosto(p.rosto),
        const SizedBox(height: 6),
        FittedBox(fit: BoxFit.scaleDown, child: Text(p.nome, style: fonte(21))),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('${tr('quarto_nivel_n', {'n': nivel})} · ⭐ $estrelas', style: fonte(15, w: FontWeight.w400, color: Cores.ink2)),
        ),
      ],
    );
  }

  Widget _cartao({required Key key, required VoidCallback onTap, required List<Widget> filhos}) => BotaoFofo(
        key: key,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        onTap: onTap,
        child: SizedBox(width: double.infinity, child: Column(children: filhos)),
      );
}

/// Cria uma criança ou, com [perfil], muda o nome e o rosto. Devolve o perfil.
class EditarCrianca extends StatefulWidget {
  final Perfil? perfil;
  const EditarCrianca({super.key, this.perfil});
  @override
  State<EditarCrianca> createState() => _EditarCriancaState();
}

class _EditarCriancaState extends State<EditarCrianca> {
  late final _nome = TextEditingController(text: widget.perfil?.nome)..addListener(() => setState(() {}));
  late var _rosto = widget.perfil?.rosto ?? Personagem.values[Perfis.lista.length % Personagem.values.length];
  bool _ouvir = false;

  bool get _pode => _nome.text.trim().isNotEmpty;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  void _pronto() {
    if (!_pode) return;
    final antiga = widget.perfil;
    if (antiga != null) {
      Perfis.mudar(antiga.id, _nome.text, _rosto);
      return Navigator.of(context).pop(antiga);
    }
    final p = Perfis.criar(_nome.text, _rosto);
    Perfis.dadosDe(p.id)
      ..setString('idioma', idioma.name)
      ..setBool('voz', _ouvir);
    Navigator.of(context).pop(p);
  }

  @override
  Widget build(BuildContext context) => TelaJogo(
        titulo: widget.perfil?.nome ?? tr('nova_crianca'),
        estrelas: false,
        child: Column(children: [
          Expanded(
            child: ListView(children: [
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                child: TextField(
                  key: const Key('nome_crianca'),
                  controller: _nome,
                  maxLength: Perfis.tamanhoNome,
                  textCapitalization: TextCapitalization.words,
                  style: fonte(22),
                  decoration: InputDecoration(
                    labelText: tr('nome_apelido'),
                    labelStyle: fonte(17, w: FontWeight.w400, color: Cores.ink2),
                    border: InputBorder.none,
                  ),
                ),
              ),
              _rotulo(tr('escolha_rosto')),
              Wrap(alignment: WrapAlignment.center, runSpacing: 6, children: [
                for (final p in Personagem.values)
                  Semantics(
                    button: true,
                    selected: _rosto == p,
                    label: p.nome,
                    child: GestureDetector(
                      key: Key('rosto_${p.name}'),
                      onTap: () {
                        Sfx.tap();
                        setState(() => _rosto = p);
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _rosto == p ? Cores.purpleDark : Colors.transparent, width: 4),
                        ),
                        child: Rosto(p),
                      ),
                    ),
                  ),
              ]),
              if (widget.perfil == null && Voz.pronta.value) ...[
                _rotulo(tr('como_prefere')),
                _opcao(false, '📖', tr('ja_le')),
                const SizedBox(height: 10),
                _opcao(true, '🔊', tr('prefere_ouvir'), tr('voz_ler_sub')),
              ],
              const SizedBox(height: 16),
            ]),
          ),
          Opacity(
            opacity: _pode ? 1 : .45,
            child: BotaoFofo(
              key: const Key('crianca_pronta'),
              cor: Cores.pink,
              sombra: Cores.pinkDark,
              onTap: _pode ? _pronto : null,
              child: Center(child: Text(tr(widget.perfil == null ? 'moda_pronto' : 'salvar'), style: fonte(20, color: Colors.white))),
            ),
          ),
        ]),
      );

  Widget _rotulo(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 10),
        child: Text(t, textAlign: TextAlign.center, style: fonte(19)),
      );

  Widget _opcao(bool ouvir, String icone, String titulo, [String? sub]) => Semantics(
        selected: _ouvir == ouvir,
        child: BotaoFofo(
          key: Key(ouvir ? 'prefere_ouvir' : 'ja_le'),
          cor: _ouvir == ouvir ? const Color(0xFFEDE8FF) : Colors.white,
          sombra: _ouvir == ouvir ? Cores.purple : Cores.lilac,
          onTap: () => setState(() => _ouvir = ouvir),
          child: Row(children: [
            Text(icone, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(titulo, style: fonte(18)),
                if (sub != null) Text(sub, style: fonte(14, w: FontWeight.w400, color: Cores.ink2)),
              ]),
            ),
            if (_ouvir == ouvir) const Icon(Icons.check_circle_rounded, color: Cores.purpleDark, size: 26),
          ]),
        ),
      );
}
