import 'package:flutter/services.dart';

import 'voz.dart' show MotorVoz;

/// A voz do celular: AppDelegate.swift no iPhone, MainActivity.kt no Android.
class VozDoAparelho implements MotorVoz {
  static const _canal = MethodChannel('jogosdajulia/voz');

  @override
  Future<bool> tem(String lingua) async => await _canal.invokeMethod<bool>('tem', {'lingua': lingua}) ?? false;
  @override
  Future<void> falar(String lingua, String texto) => _canal.invokeMethod('falar', {'lingua': lingua, 'texto': texto});
  @override
  Future<void> parar() => _canal.invokeMethod('parar');
}
