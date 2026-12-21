import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/games/corrida/fases.dart';

void main() {
  test('portais somam, tiram e multiplicam sem ficar negativo', () {
    expect(const Op(TipoOp.soma, 5).aplicar(3), 8);
    expect(const Op(TipoOp.menos, 5).aplicar(3), 0);
    expect(const Op(TipoOp.vezes, 2).aplicar(7), 14);
    expect(const Op(TipoOp.menos, 2).rotulo, '-2');
    expect(const Op(TipoOp.vezes, 3).rotulo, 'x3');
  });

  test('fases sempre iguais, em ordem e possíveis de ganhar', () {
    expect(fasesCorrida.length, totalFases);
    for (final f in fasesCorrida) {
      final de = gerarFase(f.numero);
      expect(de.eventos.length, f.eventos.length, reason: 'fase ${f.numero} muda a cada vez');
      expect(f.melhor, greaterThanOrEqualTo(3), reason: 'fase ${f.numero}');
      expect(f.meta3, greaterThan(f.meta2), reason: 'fase ${f.numero}');
      expect(f.eventos.whereType<Bicho>().length, greaterThanOrEqualTo(4), reason: 'fase ${f.numero}');
      var z = 0.0;
      for (final e in f.eventos) {
        expect(e.z, greaterThanOrEqualTo(z));
        z = e.z;
      }
      expect(f.comprimento, greaterThan(z));
      expect(f.mundo, mundosCorrida[(f.numero - 1) ~/ fasesPorMundo]);
      expect(f.estrelas(f.melhor), 3);
      expect(f.estrelas(0), 1);
    }
  });
}
