import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/familia/copia.dart';
import 'package:jogos_da_julia/games/borboletas/borboletas.dart';
import 'package:jogos_da_julia/games/borboletas/regras.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'missoes_fixas.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt', 'missoes': missoesFixas()});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  Jardim jardim(String d) => Jardim(FaseBorboletas(1, d));

  test('só sai com o caminho livre, e esbarrar tira estrela', () {
    final j = jardim('>.^ ... ...');
    expect(j.soltar(j.em[0]!), isFalse);
    expect([j.esbarroes, j.estrelas, j.em.length], [1, 2, 2]);
    expect(j.soltar(j.em[2]!), isTrue);
    expect(j.soltar(j.em[0]!), isTrue);
    expect(j.acabou, isTrue);
    j.desfazer();
    expect([j.em.length, j.esbarroes], [1, 1]); // desfazer não apaga o esbarrão
  });

  test('a flor vira a borboleta e um caminho sem fim não solta', () {
    final j = jardim('>3. ... ...');
    final v = j.voo(j.em[0]!);
    expect([v.casas, v.saida, v.livre], [[1, 4, 7], 2, true]);
    final k = jardim('>.3 ... 1.4');
    expect(k.voo(k.em[0]!).livre, isTrue); // 3 desce, 4 volta, 1 sobe e sai por cima
    final volta = jardim('.... >2.3 .... .1.4');
    expect(volta.voo(volta.em[4]!).livre, isFalse);
  });

  test('quem dorme acorda quando uma vizinha sai', () {
    final j = jardim('^e. ... ...');
    expect(j.soltar(j.em[1]!), isFalse);
    expect(j.esbarroes, 0); // tocar em quem dorme não é esbarrão
    j.soltar(j.em[0]!);
    expect(j.em[1]!.dorme, isFalse);
    expect(j.soltar(j.em[1]!), isTrue);
  });

  test('o vento empurra a fileira uma vez, se houver lugar', () {
    final j = jardim('v>. ... ...|0>');
    expect(j.soprar(0), isTrue);
    expect(j.em.keys.toSet(), {1, 2});
    expect(j.soprar(0), isFalse);
    j.desfazer();
    expect([j.em.keys.toSet(), j.podeSoprar(0)], [{0, 1}, true]);
    expect(jardim('v.> ... ...|0>').soprar(0), isFalse);
  });

  test('as 90 fases são bem formadas e a solução esvazia o jardim sem esbarrar', () {
    expect(fasesBorboletas.length, 90);
    expect(fasesBorboletas.map((f) => f.casas).toSet().length, 90);
    for (final f in fasesBorboletas) {
      final onde = 'fase ${f.numero}', j = Jardim(f);
      expect(f.casas.length, f.lado * f.lado, reason: onde);
      expect(f.lado, inInclusiveRange(4, 7), reason: onde);
      for (final passo in j.solucao()!) {
        passo is int ? expect(j.soprar(passo), isTrue, reason: onde) : expect(j.soltar(j.em[(passo as Borboleta).casa]!), isTrue, reason: onde);
      }
      expect([j.acabou, j.estrelas], [true, 3], reason: onde);
      // cada trecho traz a novidade que promete
      final trecho = (f.numero - 1) ~/ fasesPorJardim;
      expect(f.casas.contains(RegExp('[1-4]')), trecho > 0, reason: onde);
      expect(f.casas.contains(RegExp('[nesw]')), trecho > 1, reason: onde);
      expect(f.ventos.isNotEmpty, trecho > 2, reason: onde);
      expect(f.casas.contains('#'), trecho > 3, reason: onde);
      if (trecho > 2) {
        final sem = Jardim(f)..ventosUsados = {for (var i = 0; i < f.ventos.length; i++) i};
        expect(sem.solucao(), isNull, reason: '$onde precisa do vento');
      }
    }
  });

  test('a pedra para a borboleta e segura o vento', () {
    final j = jardim('>.# ... ...|0>');
    expect(j.soltar(j.em[0]!), isFalse);
    expect(j.soprar(0), isTrue); // anda até encostar na pedra
    expect(jardim('.># ... ...|0>').soprar(0), isFalse);
  });

  test('nos jardins com pedra cada vento faz falta, e dá para se enganar', () {
    for (final f in fasesBorboletas.skip(60)) {
      for (var i = 0; i < f.ventos.length; i++) {
        expect((Jardim(f)..ventosUsados = {i}).solucao(), isNull, reason: 'fase ${f.numero}, vento $i');
      }
      var presas = 0;
      for (var s = 0; s < 40; s++) {
        final r = Random(s), j = Jardim(f);
        while (!j.acabou) {
          final livres = j.em.values.where(j.podeSair).toList(), ventos = [for (var i = 0; i < f.ventos.length; i++) if (j.podeSoprar(i)) i];
          if (livres.isEmpty && ventos.isEmpty) break;
          final n = r.nextInt(livres.length + ventos.length);
          n < livres.length ? j.soltar(livres[n]) : j.soprar(ventos[n - livres.length]);
        }
        if (!j.acabou) presas++;
      }
      expect(presas, greaterThan(5), reason: 'fase ${f.numero}');
    }
  });

  test('sem vento, qualquer ordem possível termina', () {
    for (final f in fasesBorboletas.take(45)) {
      final j = Jardim(f);
      while (!j.acabou) {
        final b = shuffled(j.em.values).where(j.podeSair);
        expect(b, isNotEmpty, reason: 'fase ${f.numero}');
        j.soltar(b.first);
        expect(j.solucao(), isNotNull);
      }
    }
  });

  Future<SoltaAsBorboletasState> abrir(WidgetTester t, Size tela, int fase) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (var n = 1; n < fase; n++) {
      Store.prefs.setInt('borboletas_$n', 1);
    }
    await t.pumpWidget(const MaterialApp(home: SoltaAsBorboletas()));
    await t.pump(const Duration(seconds: 1));
    final no = find.byKey(Key('borboletas_fase_$fase'));
    expect(t.getRect(no).bottom, lessThan(tela.height), reason: 'o mapa abre na fase dela');
    await t.tap(no);
    await t.pump(const Duration(seconds: 1));
    return t.state(find.byType(SoltaAsBorboletas));
  }

  testWidgets('uma fase inteira com toques, vento e resultado', (t) async {
    final s = await abrir(t, const Size(375, 667), 46), j = s.jogo!;
    for (final passo in j.solucao()!) {
      await t.tap(find.byKey(Key(passo is int ? 'bor_vento_$passo' : 'bor_${(passo as Borboleta).casa}')));
      await t.pump(const Duration(milliseconds: 50));
      await t.pump(const Duration(milliseconds: 300)); // as outras seguem voando
    }
    expect(j.acabou, isTrue);
    expect(Store.prefs.getInt('borboletas_46'), 3);
    expect(Recompensas.progresso('borboletas'), 46);
    Recompensas.pegarNovidades(); // as figurinhas de 46 fases abririam outra janela
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Todas voaram! 🦋'), findsOneWidget);
    await t.tap(find.text('Próxima fase'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(s.jogo!.fase.numero, 47);
  });

  testWidgets('esbarrar avisa, a dica mostra uma que sai', (t) async {
    final s = await abrir(t, const Size(393, 852), 1), j = s.jogo!;
    final presa = j.em.values.firstWhere((b) => !j.podeSair(b));
    await t.tap(find.byKey(Key('bor_${presa.casa}')));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('O caminho está ocupado. Solte outra antes.'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    expect(j.em.length, 5);
    await t.tap(find.byKey(const Key('bor_dica')));
    await t.pump();
    expect(find.byWidgetPredicate((w) => w is Container && w.decoration is BoxDecoration && (w.decoration! as BoxDecoration).color == const Color(0xFFFFF3C4)), findsOneWidget);
  });

  testWidgets('cabe em telas pequenas e grandes, em todos os idiomas', (t) async {
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      for (final tela in const [Size(320, 568), Size(393, 852), Size(1024, 1366), Size(852, 393)]) {
        await t.pumpWidget(const SizedBox());
        await abrir(t, tela, 90);
        expect(t.takeException(), isNull, reason: '${i.name} $tela');
      }
    }
    I18n.atual.value = Idioma.pt;
  });

  test('a cópia de segurança leva as fases', () {
    expect(Copia.aceita('borboletas_60', 3), isTrue);
    expect(Copia.aceita('borboletas_60', 'x'), isFalse);
  });
}
