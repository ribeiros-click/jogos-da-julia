import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'voz.dart' show MotorVoz;

/// A voz do navegador.
class VozDoAparelho implements MotorVoz {
  web.SpeechSynthesisVoice? _voz(String lingua) {
    final l = lingua.toLowerCase(), curta = l.split('-').first;
    final vozes = web.window.speechSynthesis.getVoices().toDart;
    String cod(web.SpeechSynthesisVoice v) => v.lang.toLowerCase().replaceAll('_', '-');
    return vozes.where((v) => cod(v) == l).firstOrNull ?? vozes.where((v) => cod(v).split('-').first == curta).firstOrNull;
  }

  @override
  Future<bool> tem(String lingua) async {
    // o navegador carrega a lista de vozes aos poucos
    for (var i = 0; i < 8 && web.window.speechSynthesis.getVoices().toDart.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    return _voz(lingua) != null;
  }

  @override
  Future<void> falar(String lingua, String texto) async {
    final f = web.SpeechSynthesisUtterance(texto)
      ..lang = lingua
      ..rate = .9
      ..voice = _voz(lingua);
    web.window.speechSynthesis
      ..cancel()
      ..speak(f);
  }

  @override
  Future<void> parar() async => web.window.speechSynthesis.cancel();
}
