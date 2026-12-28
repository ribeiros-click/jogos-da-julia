import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/services.dart';

import 'common.dart' show Store;

/// Ajustes de cada criança para jogar com mais conforto.
class Conforto {
  /// Menos movimento. Enquanto ninguém escolhe, vale o que está no celular.
  static bool get calmo => Store.prefs.getBool('calmo') ?? _celularCalmo;
  static set calmo(bool v) => Store.prefs.setBool('calmo', v);

  static bool get _celularCalmo {
    final a = PlatformDispatcher.instance.accessibilityFeatures;
    return a.disableAnimations || a.reduceMotion;
  }

  static bool get vibrar => Store.prefs.getBool('vibrar') ?? true;
  static set vibrar(bool v) => Store.prefs.setBool('vibrar', v);

  static void acerto() {
    if (vibrar) HapticFeedback.lightImpact();
  }

  static void vitoria() {
    if (vibrar) HapticFeedback.mediumImpact();
  }
}
