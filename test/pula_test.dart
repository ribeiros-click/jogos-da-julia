import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/games/pula_estrela.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt'});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  Future<(PulaEstrelaState, Rect)> abrir(WidgetTester t, [Size tela = const Size(393, 852)]) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: PulaEstrela()));
    await t.pump(const Duration(seconds: 1));
    final s = t.state<PulaEstrelaState>(find.byType(PulaEstrela));
    s.comecar();
    await t.pump();
    return (s, t.getRect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter.runtimeType.toString() == '_CeuPainter')));
  }

  Future<void> passar(WidgetTester t, int quadros) async {
    for (var i = 0; i < quadros; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('vai para o lado do dedo em relação à estrelinha, não à tela', (t) async {
    final (s, r) = await abrir(t);
    s.x = r.width - 30;
    var g = await t.startGesture(Offset(r.left + r.width - 110, r.center.dy)); // metade direita, à esquerda dela
    await passar(t, 12);
    expect(s.x, lessThan(r.width - 45));
    await g.up();
    s.x = 30;
    g = await t.startGesture(Offset(r.left + 110, r.center.dy));
    await passar(t, 12);
    expect(s.x, greaterThan(45));
    await g.up();
  });

  testWidgets('arrastar um pouco já muda o lado, e ela para embaixo do dedo', (t) async {
    final (s, r) = await abrir(t);
    s.x = 250;
    final g = await t.startGesture(Offset(r.left + 330, r.center.dy));
    await passar(t, 30);
    expect(s.x, closeTo(330, 8));
    await g.moveTo(Offset(r.left + 230, r.center.dy)); // ainda na metade direita
    await passar(t, 30);
    expect(s.x, closeTo(230, 8));
    await g.up();
    final parou = s.x;
    await passar(t, 10);
    expect(s.x, closeTo(parou, 12));
  });

  testWidgets('na borda ela fica, não aparece do outro lado', (t) async {
    final (s, r) = await abrir(t);
    await t.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    for (var i = 0; i < 60; i++) {
      final antes = s.x;
      await t.pump(const Duration(milliseconds: 16));
      expect(s.x, greaterThanOrEqualTo(antes - .01));
    }
    expect(s.x, closeTo(r.width, 24));
    await t.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
  });

  testWidgets('com dois dedos vale o último, e soltar devolve ao primeiro', (t) async {
    final (s, r) = await abrir(t);
    s.x = 200;
    final a = await t.startGesture(Offset(r.left + 60, r.center.dy), pointer: 11);
    final b = await t.startGesture(Offset(r.left + 330, r.center.dy), pointer: 12);
    await passar(t, 12);
    expect(s.x, greaterThan(215));
    await b.up();
    await passar(t, 60);
    expect(s.x, closeTo(60, 10));
    await a.up();
  });

  testWidgets('dá para subir alto só seguindo o dedo, no celular e no tablet', (t) async {
    for (final tela in const [Size(375, 667), Size(1024, 1366)]) {
      await t.pumpWidget(const SizedBox());
      final alturas = <int>[];
      for (var vez = 0; vez < 6; vez++) {
        final (s, r) = await abrir(t, tela);
        final g = await t.startGesture(r.center);
        for (var i = 0; i < 2500 && s.jogando && s.altura < 200; i++) {
          final alvo = s.proximaNuvem();
          if (alvo != null) await g.moveTo(Offset(r.left + alvo, r.center.dy));
          await t.pump(const Duration(milliseconds: 16));
        }
        alturas.add(s.altura);
        await g.up();
        await t.pumpWidget(const SizedBox());
      }
      expect(alturas.where((a) => a >= 200).length, greaterThanOrEqualTo(4), reason: '$tela $alturas');
    }
  });
}
