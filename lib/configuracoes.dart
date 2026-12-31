import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'conforto.dart';
import 'estatisticas.dart';
import 'familia/pais.dart';
import 'i18n.dart';
import 'loja.dart';
import 'sobre.dart' show versaoApp;
import 'voz.dart';

/// Idioma, sons e estatísticas anônimas.
class Configuracoes extends StatefulWidget {
  const Configuracoes({super.key});
  @override
  State<Configuracoes> createState() => _ConfiguracoesState();
}

class _ConfiguracoesState extends State<Configuracoes> {
  @override
  Widget build(BuildContext context) => TelaJogo(
        titulo: tr('config'),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Text(tr('versao', {'v': versaoApp}),
                key: const Key('versao_app'),
                textAlign: TextAlign.center,
                style: fonte(16, w: FontWeight.w500, color: Cores.ink2)),
            _titulo('🌍 ${tr('idioma')}'),
            for (final i in Idioma.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BotaoFofo(
                  cor: i == idioma ? Cores.pink : Colors.white,
                  sombra: i == idioma ? Cores.pinkDark : Cores.lilac,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  onTap: () {
                    Sfx.tap();
                    // o app inteiro é refeito no idioma novo; esta tela some e a inicial volta
                    Store.setIdioma(i);
                  },
                  child: Row(children: [
                    Text(i.bandeira, style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: 14),
                    Expanded(child: Text(i.nome, style: fonte(21, color: i == idioma ? Colors.white : Cores.ink))),
                    if (i == idioma) const Icon(Icons.check_circle_rounded, color: Colors.white, size: 28),
                  ]),
                ),
              ),
            const SizedBox(height: 14),
            _cartao(
              icone: Store.som ? '🔊' : '🔇',
              titulo: tr('sons'),
              valor: Store.som,
              mudar: (v) => setState(() => Store.setSom(v)),
            ),
            const SizedBox(height: 12),
            if (Voz.pronta.value) ...[
              _cartao(
                icone: '🗣️',
                titulo: tr('voz_ler'),
                sub: tr('voz_ler_sub'),
                valor: Voz.automatica,
                mudar: (v) => setState(() {
                  Voz.automatica = v;
                  v ? Voz.lerSozinha(tr('voz_ler_sub')) : Voz.parar();
                }),
              ),
              const SizedBox(height: 12),
            ],
            _cartao(
              icone: '🍃',
              titulo: tr('calmo'),
              sub: tr('calmo_sub'),
              valor: Conforto.calmo,
              mudar: (v) => setState(() => Conforto.calmo = v),
            ),
            const SizedBox(height: 12),
            if (!kIsWeb) ...[
              _cartao(
                icone: '📳',
                titulo: tr('vibrar'),
                valor: Conforto.vibrar,
                mudar: (v) => setState(() {
                  Conforto.vibrar = v;
                  Conforto.acerto();
                }),
              ),
              const SizedBox(height: 12),
            ],
            _cartao(
              icone: '📊',
              titulo: tr('estat'),
              sub: tr('estat_sub'),
              valor: Estatisticas.ativo,
              mudar: (v) => setState(() => Estatisticas.ativo = v),
            ),
            if (Estatisticas.ativo) ...[
              const SizedBox(height: 12),
              _cartao(
                icone: '🧪',
                titulo: tr('estat_teste'),
                sub: tr('estat_teste_sub'),
                valor: Estatisticas.deTeste,
                mudar: (v) => setState(() => Estatisticas.deTeste = v),
              ),
            ],
            const SizedBox(height: 18),
            if (Loja.podeAvaliar) ...[
              BotaoFofo(
                key: const Key('avaliar'),
                onTap: () => Loja.avaliar(context),
                child: Center(
                  child: Text('⭐ ${tr(Loja.origem == Origem.apple ? 'loja_avaliar_apple' : 'loja_avaliar_play')}',
                      textAlign: TextAlign.center, style: fonte(19)),
                ),
              ),
              const SizedBox(height: 14),
            ],
            BotaoFofo(
              key: const Key('abrir_pais'),
              onTap: () => abrirEspacoDosPais(context),
              child: Center(child: Text('🔒 ${tr('pais')}', style: fonte(19))),
            ),
          ],
        ),
      );

  Widget _titulo(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
        child: Text(t, style: fonte(22)),
      );

  Widget _cartao({
    required String icone,
    required String titulo,
    String? sub,
    required bool valor,
    required ValueChanged<bool> mudar,
  }) =>
      Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 5))],
        ),
        child: Row(children: [
          Text(icone, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo, style: fonte(19)),
              if (sub != null) Text(sub, style: fonte(14, w: FontWeight.w400, color: Cores.ink2)),
            ]),
          ),
          Switch(value: valor, activeTrackColor: Cores.pink, onChanged: mudar),
        ]),
      );
}
