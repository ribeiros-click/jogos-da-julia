import '../../common.dart';
import 'motor_nativo.dart' if (dart.library.js_interop) 'motor_web.dart';
import 'musicas.dart';

/// Quem faz o som de cada nota. O tocador comum do app demora uns 100 ms no
/// iPhone, demais para um piano; por isso cada plataforma tem o seu.
abstract class MotorNotas {
  Future<void> carregar(List<String> arquivos);
  void tocar(int n);
  void fechar();
}

/// As notas ficam carregadas antes do toque, para o som sair na hora.
class SomPiano {
  final MotorNotas _motor = criarMotor();
  bool _pronto = false, _fechado = false;

  Future<void> carregar() async {
    try {
      await _motor.carregar([for (var n = 0; n < totalTeclas; n++) 'assets/sounds/nota_$n.wav']);
      _pronto = true;
    } catch (_) {} // sem som, as cores bastam para jogar
    if (_fechado) _motor.fechar();
  }

  void tocar(int n) {
    if (Store.som && _pronto && !_fechado) _motor.tocar(n);
  }

  void fechar() {
    _fechado = true;
    if (_pronto) _motor.fechar();
  }
}
