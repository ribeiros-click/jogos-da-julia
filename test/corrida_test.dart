import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/games/corrida/fases.dart';
import 'package:jogos_da_julia/games/corrida/jogo_corrida.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'vibrar': false});
    await Store.init();
  });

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

  test('sempre sobra uma faixa livre, e os perigos entram aos poucos', () {
    expect(fasesCorrida.first.eventos.whereType<Tropeco>(), isEmpty);
    for (final f in fasesCorrida) {
      final abelhas = f.eventos.whereType<Tropeco>().where((e) => e.abelha);
      if (f.numero <= 10) expect(abelhas, isEmpty);
      for (final p in f.eventos.whereType<Tropeco>()) {
        for (final e in f.eventos.where((e) => !identical(e, p) && (e.z - p.z).abs() < 1)) {
          final x = switch (e) { Moeda m => m.x, Ima i => i.x, _ => 9.0 };
          expect(x, isNot(9.0), reason: 'fase ${f.numero}: ${e.runtimeType} em cima do tropeço');
          expect((x - p.x).abs(), greaterThanOrEqualTo(.5), reason: 'fase ${f.numero}');
        }
      }
    }
    expect(fasesCorrida.skip(10).expand((f) => f.eventos).whereType<Tropeco>().any((e) => e.abelha), isTrue);
    expect([Tropeco.perde(0), Tropeco.perde(3), Tropeco.perde(100)], [0, 1, 15]);
  });

  test('há portais em que os dois lados são bons e é preciso fazer a conta', () {
    final contas = fasesCorrida
        .skip(5)
        .expand((f) => f.eventos)
        .whereType<Portais>()
        .where((p) => !p.movel && {p.esq.tipo, p.dir!.tipo}.containsAll([TipoOp.vezes, TipoOp.soma]) && p.esq.n + p.dir!.n > 4);
    expect(contas.length, greaterThan(20));
  });

  CorridaGame jogo(FaseCorrida f) => CorridaGame(fase: f, fruta: frutas.first, frutasNoComeco: 20, dica: '', onFim: (_) {});

  FaseCorrida so(List<Evento> e) => FaseCorrida(1, mundosCorrida.first, 30, e, 20);

  void correr(CorridaGame g, double s) {
    for (var t = 0.0; t < s; t += 1 / 60) {
      g.update(1 / 60);
    }
  }

  test('poça derruba frutas, moeda entra no bolso e o ímã puxa', () {
    final g = jogo(so(const [Tropeco(6, 0), Moeda(8, 0), Moeda(9, .5)]));
    correr(g, 2.5);
    expect([g.cesta, g.moedas], [17, 1]);
    final h = jogo(so(const [Ima(5, 0), Moeda(9, .5), Fruteira(10, -.5, 3)]));
    correr(h, 2.8);
    expect([h.cesta, h.moedas, h.ima > 0], [23, 1, true]);
  });

  test('três bichinhos seguidos sem tropeçar dão moedas', () {
    final g = jogo(so([for (var i = 0; i < 3; i++) Bicho(8.0 + i * 5, mundosCorrida.first.bichos.first, 0, 2)]));
    correr(g, 5);
    expect([g.seguidas, g.moedas, g.cesta], [3, 3, 14]);
  });
}
