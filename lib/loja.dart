import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'adulto.dart';
import 'common.dart';
import 'i18n.dart';
import 'recompensas/recompensas.dart';
import 'sobre.dart' show versaoApp;

/// De onde o app foi instalado.
enum Origem { apple, play, site, nenhuma }

/// "3.10.0" vem depois de "3.9.2".
bool maisNova(String a, String b) {
  List<int> n(String v) => [for (final p in v.split('.')) int.tryParse(p) ?? 0];
  final x = n(a), y = n(b);
  for (var i = 0; i < 3; i++) {
    final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
    if (p != q) return p > q;
  }
  return false;
}

/// Aviso de versão nova (uma vez por semana) e convite para avaliar (uma vez
/// por mês, até a pessoa ir à loja). Só sugere: nada disso impede de jogar.
///
/// Na consulta não vai nada sobre o aparelho nem sobre quem joga.
class Loja {
  static const semana = 7, mes = 30, primeirosDias = 7;
  static const _canal = MethodChannel('jogosdajulia/loja');
  static final _apple = Uri.parse('https://apps.apple.com/app/id6850027335');
  static final _appleAvaliar = Uri.parse('https://apps.apple.com/app/id6850027335?action=write-review');
  static final _play = Uri.parse('https://play.google.com/store/apps/details?id=br.jogosdajulia.app');
  static final _site = Uri.parse('https://juju.ribeiros.click/');

  static Origem origem = Origem.nenhuma;

  /// Muda quando chega resposta, para a tela inicial se refazer.
  static final mudou = ValueNotifier<int>(0);

  /// Lê um endereço. Trocado nos testes.
  @visibleForTesting
  static Future<String> Function(Uri) ler = (u) async {
    final r = await http.get(u).timeout(const Duration(seconds: 8));
    if (r.statusCode != 200) throw http.ClientException('${r.statusCode}');
    return utf8.decode(r.bodyBytes);
  };

  static int get _hoje {
    final d = Recompensas.agora();
    return DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  }

  static int? _dia(String k) => Store.prefs.getInt(k);
  static bool _passou(String k, int dias) {
    final d = _dia(k);
    return d == null || (_hoje - d).abs() >= dias; // abs: o relógio pode ter sido atrasado
  }

  static Future<void> iniciar() async {
    if (kIsWeb) return; // no navegador é sempre a última
    if (_dia('loja_inicio') == null) Store.prefs.setInt('loja_inicio', _hoje);
    origem = await _descobrir();
    await conferir();
    mudou.value++;
  }

  static Future<Origem> _descobrir() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) return Origem.apple;
    if (defaultTargetPlatform != TargetPlatform.android) return Origem.nenhuma;
    try {
      return await _canal.invokeMethod<String>('instalador') == 'com.android.vending' ? Origem.play : Origem.site;
    } catch (_) {
      return Origem.nenhuma;
    }
  }

  // ----- versão nova -----

  /// Pergunta à App Store qual é a versão de lá. O Google não responde isso ao
  /// app, então no Android vale o arquivo do nosso site.
  static Future<void> conferir() async {
    if (origem == Origem.nenhuma || !_passou('loja_conferiu', semana)) return;
    try {
      final String? v;
      if (origem == Origem.apple) {
        final d = jsonDecode(await ler(Uri.parse('https://itunes.apple.com/lookup?id=6850027335&country=br'))) as Map<String, dynamic>;
        v = ((d['results'] as List).firstOrNull as Map<String, dynamic>?)?['version'] as String?;
      } else {
        final d = jsonDecode(await ler(Uri.parse('https://juju.ribeiros.click/versao.json'))) as Map<String, dynamic>;
        v = d[origem.name] as String?;
        await Store.prefs.setBool('loja_play_aberta', d['play_publico'] == true);
      }
      if (v == null || !RegExp(r'^\d+(\.\d+){0,2}$').hasMatch(v)) return;
      await Store.prefs.setString('loja_versao', v);
      await Store.prefs.setInt('loja_conferiu', _hoje);
      await Store.prefs.remove('loja_depois');
    } catch (_) {} // sem internet: tenta na próxima vez que abrir
  }

  /// A versão nova que vale a pena mostrar, ou null.
  static String? get versaoNova {
    final v = Store.prefs.getString('loja_versao');
    if (origem == Origem.nenhuma || v == null || !maisNova(v, versaoApp)) return null;
    return Store.prefs.getBool('loja_depois') == true ? null : v;
  }

  /// "Agora não": volta a lembrar só depois da próxima conferência.
  static void depois() => Store.prefs.setBool('loja_depois', true);

  static Future<void> atualizar(BuildContext context) => abrirParaAdulto(
        context,
        switch (origem) { Origem.apple => _apple, Origem.play => _play, _ => _site },
      );

  // ----- avaliar -----

  static bool _convidando = false;

  /// Onde dá para dar estrelas. No Google, só quando o app estiver aberto a todos.
  static bool get podeAvaliar => origem == Origem.apple || (origem == Origem.play && (Store.prefs.getBool('loja_play_aberta') ?? false));

  static bool get _horaDeConvidar =>
      podeAvaliar && Store.prefs.getBool('avaliou') != true && _passou('loja_inicio', primeirosDias) && _passou('avaliar_convite', mes);

  /// No Android: mostrar o recado na tela inicial?
  static bool get convite {
    if (origem != Origem.play) return false;
    if (!_convidando && _horaDeConvidar) {
      _convidando = true;
      Store.prefs.setInt('avaliar_convite', _hoje);
    }
    return _convidando;
  }

  static void semConvite() => _convidando = false;

  /// No iPhone, a Apple exige a janela dela, que já deixa de aparecer para quem
  /// avaliou. Só ao sair do Espaço dos pais, para a criança não dar nota sem querer.
  static Future<void> convidarNoIPhone() async {
    if (origem != Origem.apple || !_horaDeConvidar) return;
    Store.prefs.setInt('avaliar_convite', _hoje);
    try {
      await _canal.invokeMethod<void>('avaliar');
    } catch (_) {}
  }

  static Future<void> avaliar(BuildContext context) async {
    if (!await abrirParaAdulto(context, origem == Origem.apple ? _appleAvaliar : _play)) return;
    _convidando = false;
    Store.prefs.setBool('avaliou', true);
  }

  @visibleForTesting
  static void zerar(Origem o) {
    origem = o;
    _convidando = false;
  }
}

/// Recado curto na tela inicial, com "Agora não".
class RecadoDaLoja extends StatelessWidget {
  final VoidCallback aoMudar;
  const RecadoDaLoja({super.key, required this.aoMudar});

  @override
  Widget build(BuildContext context) {
    final nova = Loja.versaoNova;
    if (nova == null && !Loja.convite) return const SizedBox.shrink();
    final sobreVersao = nova != null;
    return Container(
      key: const Key('recado_loja'),
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 4))],
      ),
      child: Column(children: [
        Text(sobreVersao ? '✨ ${tr('loja_nova', {'v': nova})}' : '⭐ ${tr('loja_gostando')}', textAlign: TextAlign.center, style: fonte(18)),
        Text(tr(sobreVersao ? 'loja_nova_sub' : 'loja_gostando_sub'),
            textAlign: TextAlign.center, style: fonte(14, w: FontWeight.w400, color: Cores.ink2)),
        const SizedBox(height: 8),
        Row(spacing: 10, children: [
          Expanded(
            child: _botao('recado_depois', tr('loja_agora_nao'), Colors.white, Cores.lilac, Cores.ink, () {
              sobreVersao ? Loja.depois() : Loja.semConvite();
              aoMudar();
            }),
          ),
          Expanded(
            child: _botao('recado_sim', tr(sobreVersao ? 'loja_atualizar' : 'loja_avaliar'), Cores.pink, Cores.pinkDark, Colors.white, () async {
              await (sobreVersao ? Loja.atualizar(context) : Loja.avaliar(context));
              aoMudar();
            }),
          ),
        ]),
      ]),
    );
  }

  Widget _botao(String k, String t, Color cor, Color sombra, Color letra, VoidCallback f) => BotaoFofo(
        key: Key(k),
        raio: 18,
        cor: cor,
        sombra: sombra,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        onTap: f,
        child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: fonte(17, color: letra)))),
      );
}
