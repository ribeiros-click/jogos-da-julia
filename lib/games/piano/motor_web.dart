import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import 'som.dart';

MotorNotas criarMotor() => _MotorWeb();

/// Uma única saída de áudio do navegador para todas as teclas.
class _MotorWeb implements MotorNotas {
  final _ctx = web.AudioContext();
  final _notas = <web.AudioBuffer>[];

  @override
  Future<void> carregar(List<String> arquivos) async {
    for (final a in arquivos) {
      final d = await rootBundle.load(a);
      final bytes = Uint8List.fromList(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
      _notas.add(await _ctx.decodeAudioData(bytes.buffer.toJS).toDart);
    }
  }

  @override
  void tocar(int n) {
    if (_ctx.state != 'running') _ctx.resume(); // o navegador só libera depois de um toque
    _ctx.createBufferSource()
      ..buffer = _notas[n]
      ..connect(_ctx.destination)
      ..start();
  }

  @override
  void fechar() => _ctx.close();
}
