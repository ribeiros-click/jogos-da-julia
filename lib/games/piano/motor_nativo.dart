import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'som.dart';

MotorNotas criarMotor() => defaultTargetPlatform == TargetPlatform.iOS ? _MotorIOS() : _MotorAndroid();

/// Conversa com a classe NotasPiano, em ios/Runner/AppDelegate.swift.
class _MotorIOS implements MotorNotas {
  static const _canal = MethodChannel('jogosdajulia/notas');

  @override
  Future<void> carregar(List<String> arquivos) => _canal.invokeMethod('carregar', arquivos);
  @override
  void tocar(int n) => _canal.invokeMethod('tocar', n).catchError((_) {});
  @override
  void fechar() => _canal.invokeMethod('fechar').catchError((_) {});
}

/// No Android o modo lowLatency usa o SoundPool, feito para sons curtos.
/// Cada tecla tem dois tocadores: um toca enquanto o outro volta ao começo.
class _MotorAndroid implements MotorNotas {
  final _pares = <List<AudioPlayer>>[];
  final _vez = <int>[];

  @override
  Future<void> carregar(List<String> arquivos) async {
    for (final a in arquivos) {
      final par = [AudioPlayer(), AudioPlayer()];
      _pares.add(par);
      _vez.add(0);
      for (final p in par) {
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setSource(AssetSource(a.replaceFirst('assets/', '')));
      }
    }
  }

  @override
  void tocar(int n) {
    final i = _vez[n];
    _vez[n] = 1 - i;
    _pares[n][i].resume().catchError((_) {});
    _pares[n][1 - i].stop().catchError((_) {});
  }

  @override
  void fechar() {
    for (final p in _pares.expand((p) => p)) {
      p.dispose().catchError((_) {});
    }
    _pares.clear();
  }
}
