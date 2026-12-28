import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'i18n.dart';

/// Quem fala de verdade. Trocado nos testes.
abstract class MotorVoz {
  Future<bool> tem(String lingua);
  Future<void> falar(String lingua, String texto);
  Future<void> parar();
}

/// Lê as instruções em voz alta, no idioma de quem está jogando.
class Voz {
  static const linguas = {
    Idioma.pt: 'pt-BR',
    Idioma.en: 'en-US',
    Idioma.es: 'es-ES',
    Idioma.it: 'it-IT',
    Idioma.zh: 'zh-CN',
  };

  static MotorVoz? _motor;

  /// O aparelho tem voz no idioma atual? Sem ela, o botão nem aparece.
  static final pronta = ValueNotifier<bool>(false);

  static Future<void> iniciar(MotorVoz motor) async {
    _motor = motor;
    I18n.atual
      ..removeListener(_conferir)
      ..addListener(_conferir);
    await _conferir();
  }

  static Future<void> _conferir() async {
    final i = idioma;
    var tem = false;
    try {
      tem = await _motor!.tem(linguas[i]!).timeout(const Duration(seconds: 5));
    } catch (_) {} // sem voz no aparelho: segue sem o botão
    if (i == idioma) pronta.value = tem;
  }

  /// Ler sozinha, sem ela precisar tocar no botão.
  static bool get automatica => Store.prefs.getBool('voz') ?? false;
  static set automatica(bool v) => Store.prefs.setBool('voz', v);

  static Future<void> falar(String texto) async {
    final limpo = paraOuvir(texto);
    if (!pronta.value || limpo.isEmpty) return;
    try {
      await _motor!.falar(linguas[idioma]!, limpo);
    } catch (_) {}
  }

  static void lerSozinha(String? texto) {
    if (texto != null && automatica && Store.som) falar(texto);
  }

  static Future<void> parar() async {
    try {
      await _motor?.parar();
    } catch (_) {}
  }

  static final _desenhos = RegExp(r'[\u{1F000}-\u{1FAFF}\u{2190}-\u{21FF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}\u{200D}]', unicode: true);

  /// Troca o que é só para os olhos por palavras.
  static String paraOuvir(String s) => s
      .replaceAllMapped(RegExp(r'(\d+) ?⭐|⭐ ?(\d+)'), (m) => tr('voz_estrelas', {'n': m[1] ?? m[2]}))
      .replaceAllMapped(RegExp(r'(\d+) × (\d+)'), (m) => tr('voz_vezes', {'a': m[1], 'b': m[2]}))
      .replaceAll(_desenhos, '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Botão que lê [texto]. Some quando o aparelho não tem voz no idioma.
class BotaoVoz extends StatelessWidget {
  final String texto;
  final double tamanho;
  const BotaoVoz(this.texto, {super.key, this.tamanho = 24});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: Voz.pronta,
        builder: (_, tem, _) => !tem
            ? const SizedBox.shrink()
            : BotaoFofo(
                nome: tr('voz_ouvir'),
                raio: 99,
                cor: Cores.purpleDark,
                sombra: const Color(0xFF4A3DA8),
                padding: const EdgeInsets.all(8),
                somAoTocar: false,
                onTap: () => Voz.falar(texto),
                child: Icon(Icons.record_voice_over_rounded, color: Colors.white, size: tamanho),
              ),
      );
}
