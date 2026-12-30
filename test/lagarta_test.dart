import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/games/lagarta/lagarta.dart';
import 'package:jogos_da_julia/games/lagarta/regras.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'missoes_fixas.dart';

/// Direção do próximo passo: a fruta mais perto, sem se fechar num canto.
/// [folga] é o espaço que ela exige além do próprio corpo.
int? caminho(JogoLagarta j, [int folga = 4, int giro = 0]) {
  (int fruta, int espaco) olhar(int c) {
    final ocupado = {...j.pedras, ...j.corpo.sublist(0, j.corpo.length - 1)}, vistos = {c: 0}, fila = [c];
    var fruta = 999;
    while (fila.isNotEmpty) {
      final x = fila.removeAt(0);
      if (j.frutas.containsKey(x) && fruta == 999) fruta = vistos[x]!;
      for (var d = 0; d < 4; d++) {
        final v = j.vizinha(x, d);
        if (v == null || ocupado.contains(v) || vistos.containsKey(v)) continue;
        vistos[v] = vistos[x]! + 1;
        fila.add(v);
      }
    }
    return (fruta, vistos.length);
  }

  final corpo = {...j.pedras, ...j.corpo.sublist(0, j.corpo.length - 1)};
  int? melhor;
  var nota = 1 << 30;
  for (var k = 0; k < 4; k++) {
    final d = (k + giro) % 4, v = j.vizinha(j.corpo.first, d);
    if (v == null || corpo.contains(v) || v == j.corpo[1]) continue;
    final (fruta, espaco) = olhar(v);
    final n = fruta + (espaco < j.corpo.length + folga ? 10000 - espaco : 0);
    if (n < nota) (nota, melhor) = (n, d);
  }
  return melhor;
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt', 'missoes': missoesFixas()});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  test('as 30 fases terminam, e todas dão para fazer sem esbarrar', () {
    for (var n = 1; n <= fasesLagarta; n++) {
      var melhor = 0;
      for (var t = 0; t < 280 && melhor < 3; t++) {
        final j = JogoLagarta(n);
        for (var p = 0; !j.acabou && p < 1500 && j.esbarroes == 0; p++) {
          final d = caminho(j, t ~/ 4 - 30, t % 4);
          if (d != null) j.virar(d);
          j.andar();
        }
        if (j.estrelas > melhor) melhor = j.estrelas;
      }
      expect(melhor, 3, reason: 'fase $n');
    }
  });

  test('esbarrar para, e sem saída ela encolhe e segue', () {
    final j = JogoLagarta(1);
    expect(j.andar(), Passo.parada);
    expect(j.virar(2), isFalse); // para trás não
    expect(j.virar(0), isTrue);
    j.frutas.clear();
    var ultimo = Passo.andou;
    for (var i = 0; i < 12 && !j.parada; i++) {
      ultimo = j.andar();
    }
    expect([ultimo, j.esbarroes, j.corpo.first ~/ largura], [Passo.esbarrou, 1, 0]);
    expect(j.virar(1), isTrue);
    // presa no canto pelo próprio corpo
    j
      ..corpo = [0, 1, 10, 9, 18, 19, 20]
      ..direcao = 3;
    expect(j.andar(), Passo.enrolou);
    expect(j.corpo.length, 3);
    expect([0, 1, 2, 3].any((d) => j.virar(d)), isTrue);
  });

  Future<LagartaComilonaState> abrir(WidgetTester t, Size tela, {bool livre = false}) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: LagartaComilona()));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text(tr(livre ? 'blo_livre' : 'doc_fases')));
    await t.pump(const Duration(milliseconds: 500));
    if (!livre) {
      await t.tap(find.byKey(const Key('lagarta_fase_1')));
      await t.pump(const Duration(milliseconds: 100));
    }
    return t.state(find.byType(LagartaComilona));
  }

  testWidgets('deslizar vira, e a fase inteira acaba em borboleta', (t) async {
    final s = await abrir(t, const Size(375, 667)), j = s.jogo!;
    await t.pump(const Duration(seconds: 2));
    expect(j.corpo.first, 5 * largura + 4); // só anda depois do primeiro gesto
    await t.drag(find.byKey(const Key('lag_area')), const Offset(60, 0));
    await t.pump(const Duration(milliseconds: 50));
    expect([j.direcao, j.parada], [1, false]);
    for (var i = 0; i < 20000 && !j.acabou; i++) {
      final d = caminho(j);
      if (d != null) s.virar(d);
      await t.pump(const Duration(milliseconds: 40));
    }
    expect(j.venceu, isTrue);
    expect(Store.prefs.getInt('lagarta_1'), greaterThan(0));
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Virou borboleta! 🦋'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('cabe em telas pequenas e grandes, em todos os idiomas', (t) async {
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      for (final tela in const [Size(320, 568), Size(393, 852), Size(1024, 1366), Size(852, 393)]) {
        await t.pumpWidget(const SizedBox());
        await abrir(t, tela, livre: true);
        expect(t.takeException(), isNull, reason: '${i.name} $tela');
      }
    }
    I18n.atual.value = Idioma.pt;
    await t.pumpWidget(const SizedBox());
  });
}
