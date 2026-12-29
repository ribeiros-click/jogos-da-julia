// Versão 2.1: Tabuada calma, Horta, Forca com ajudas, Caça-Palavras em três
// tamanhos e Relógio da Coruja.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/familia/copia.dart';
import 'package:jogos_da_julia/familia/diario.dart';
import 'package:jogos_da_julia/games/caca_palavras.dart';
import 'package:jogos_da_julia/games/forca.dart';
import 'package:jogos_da_julia/games/horta.dart';
import 'package:jogos_da_julia/games/relogio/regras.dart';
import 'package:jogos_da_julia/games/relogio/relogio.dart';
import 'package:jogos_da_julia/games/tabuada.dart';
import 'package:jogos_da_julia/games/tabuada_calma.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/palavras.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const telas = [Size(320, 568), Size(375, 667), Size(1024, 1366)];

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt'});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  Future<void> abrir(WidgetTester t, Widget tela, [Size s = const Size(375, 667)]) async {
    t.view.physicalSize = s;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(MaterialApp(home: tela));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> fechar(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  }

  Future<void> tocar(WidgetTester t, Finder f, [int ms = 50]) async {
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    await t.pump();
    await t.pump(Duration(milliseconds: ms));
  }

  group('tabuada calma', () {
    test('contas da partida: a tabuada inteira ou dez diferentes, com as que ela errou', () {
      expect(contasDaPartida(7).toSet(), {for (var b = 1; b <= 10; b++) (7, b)});
      Diario.conta(6, 7, false);
      for (var k = 0; k < 50; k++) {
        final c = contasDaPartida(0);
        expect(c.toSet().length, 10);
        expect(c, contains((6, 7)));
      }
      for (var a = 2; a <= 10; a++) {
        for (var b = 1; b <= 10; b++) {
          final o = opcoesDaConta(a, b);
          expect(o.toSet().length, 4);
          expect(o, contains(a * b));
          expect(o.every((x) => x > 0), isTrue);
        }
      }
    });

    testWidgets('é o padrão; errar explica com frutas e a conta volta', (t) async {
      await abrir(t, const Tabuada());
      await tocar(t, find.text('Tabuada do 7'));
      await t.pump(const Duration(minutes: 1)); // sem pressa: nada foge
      final s = t.state<TabuadaCalmaState>(find.byType(TabuadaCalma));
      final errada = s.fila.first;
      Future<void> responder(bool certo) async {
        final i = s.opcoes.indexWhere((o) => (o.$2 == s.a * s.b) == certo);
        await tocar(t, find.byKey(Key('fruta_$i')), 1100);
      }

      await responder(false);
      expect(s.explicando, isTrue);
      expect(find.text('7 fileiras de ${errada.$2}'), findsOneWidget);
      expect(find.text('7 × ${errada.$2} = ${7 * errada.$2}'), findsOneWidget);
      expect(Diario.tabuada(Store.prefs)[errada], Dominio.treinar);
      await tocar(t, find.byKey(const Key('entendi')));
      expect(s.fila.indexOf(errada), 3);
      for (var n = 0; n < 10; n++) {
        await responder(true);
      }
      expect(Diario.tabuada(Store.prefs)[errada], Dominio.quase);
      expect(Recompensas.progresso('tabuada'), 10);
      await t.pump(const Duration(seconds: 1));
      expect(find.text('De primeira: 9 de 10'), findsOneWidget);
      await fechar(t);
    });

    testWidgets('explicação e horta cabem em telas pequenas nos 5 idiomas', (t) async {
      Diario.conta(9, 9, true);
      Diario.conta(9, 9, true);
      Diario.conta(9, 8, false);
      expect(Horta.floridas, 1);
      for (final tela in telas) {
        for (final i in Idioma.values) {
          I18n.atual.value = i;
          await abrir(t, const Tabuada(), tela);
          expect(t.takeException(), isNull, reason: 'menu ${i.name} $tela');
          await tocar(t, find.byKey(const Key('abrir_horta')), 600);
          await t.pump(const Duration(seconds: 1));
          expect(t.takeException(), isNull, reason: 'horta ${i.name} $tela');
          await t.scrollUntilVisible(find.byKey(const Key('canteiro_10')), 200, scrollable: find.byType(Scrollable).last);
          await tocar(t, find.byKey(const Key('canteiro_10')), 600);
          await t.pump(const Duration(seconds: 1));
          final s = t.state<TabuadaCalmaState>(find.byType(TabuadaCalma));
          expect(s.a, 10);
          s.tocar(s.opcoes.indexWhere((o) => o.$2 != s.a * s.b));
          await t.pump(const Duration(milliseconds: 800));
          expect(find.byKey(const Key('entendi')), findsOneWidget);
          expect(t.takeException(), isNull, reason: 'explicação ${i.name} $tela');
        }
      }
      await fechar(t);
    });
  });

  group('forca', () {
    testWidgets('nenhuma palavra se repete até acabarem todas', (t) async {
      await abrir(t, const Forca());
      await tocar(t, find.text('Frutas'));
      final s = t.state(find.byType(Forca)) as dynamic;
      final total = temasForca['frutas']!.length, vistas = <String>{s.original as String};
      for (var n = 1; n < total; n++) {
        s.jogar('frutas');
        vistas.add(s.original as String);
      }
      expect(vistas.length, total);
      final ultima = s.original;
      s.jogar('frutas');
      expect(s.original, isNot(ultima));
      await fechar(t);
    });

    testWidgets('desenho e letra ajudam uma vez, e a palavra fica numa linha só', (t) async {
      for (final tela in telas) {
        for (final i in Idioma.values) {
          I18n.atual.value = i;
          await abrir(t, const Forca(), tela);
          await tocar(t, find.text(tr('escola')));
          final s = t.state(find.byType(Forca)) as dynamic;
          await tocar(t, find.byKey(const Key('ajuda_desenho')));
          expect(find.text(s.desenho as String), findsOneWidget);
          await tocar(t, find.byKey(const Key('ajuda_letra')));
          expect((s.tentadas as Set).length, 1);
          expect(s.erros, 0);
          await tocar(t, find.byKey(const Key('ajuda_letra')));
          expect((s.tentadas as Set).length, 1);
          expect(t.getSize(find.byKey(const Key('palavra'))).height, lessThanOrEqualTo(44));
          expect(t.takeException(), isNull, reason: '${i.name} $tela');
        }
      }
      await fechar(t);
    });
  });

  testWidgets('caça-palavras: três tamanhos com todas as palavras, acentos e dica', (t) async {
    for (final tela in telas) {
      for (final i in Idioma.values) {
        I18n.atual.value = i;
        for (final tam in TamanhoCaca.values) {
          await Store.prefs.setInt('caca_tamanho', tam.index);
          await abrir(t, const CacaPalavras(), tela);
          await tocar(t, find.text(tr('animais')));
          final s = t.state(find.byType(CacaPalavras)) as dynamic;
          for (var k = 0; k < 20; k++) {
            s.jogar(pick(temasCaca.keys.toList()));
            expect((s.palavras as List).length, tam.palavras, reason: '${i.name} $tam');
            expect((s.grade as List).length, tam.lado);
          }
          await t.pump(const Duration(milliseconds: 400));
          await tocar(t, find.byKey(const Key('dica')), 300);
          expect(s.erros, pesoDaDica);
          expect(t.takeException(), isNull, reason: '${i.name} $tela $tam');
        }
      }
    }
    I18n.atual.value = Idioma.pt;
    expect(temasCaca['animais'], contains('LEÃO'));
    await fechar(t);
  });

  group('relógio', () {
    test('horas de cada nível e o jeito de falar', () {
      final r = Random(4);
      for (final n in NivelRelogio.values) {
        for (var k = 0; k < 200; k++) {
          final h = novasHoras(n, r);
          expect(h.map((t) => t ~/ 60).toSet().length, viagensPorPartida);
          expect(h.every((t) => t >= 0 && t < volta && t % n.passo == 0), isTrue);
        }
      }
      expect([0, 65, 450].map(digital), ['12:00', '1:05', '7:30']);
      expect([60, 180, 450, 145].map(porExtenso), ['uma hora', 'três horas', 'sete e meia', 'duas e vinte e cinco']);
      I18n.atual.value = Idioma.en;
      expect([180, 450, 65].map(porExtenso), ["three o'clock", 'half past seven', 'one oh five']);
      I18n.atual.value = Idioma.es;
      expect([60, 75].map(porExtenso), ['la una en punto', 'la una y cuarto']);
      I18n.atual.value = Idioma.it;
      expect([90].map(porExtenso), ["l'una e mezza"]);
      I18n.atual.value = Idioma.zh;
      expect([120, 125, 150].map(porExtenso), ['两点', '两点零五分', '两点半']);
    });

    Offset ponto(WidgetTester t, double giro, [double raio = .3]) {
      final r = t.getRect(find.byKey(const Key('relogio')));
      return r.center + Offset(sin(giro * 2 * pi), -cos(giro * 2 * pi)) * r.width * raio;
    }

    testWidgets('girar o ponteiro grande leva o pequeno junto', (t) async {
      await abrir(t, const RelogioDaCoruja());
      await tocar(t, find.text('De 5 em 5 minutos'));
      final s = t.state<RelogioDaCorujaState>(find.byType(RelogioDaCoruja));
      s.agora = 5 * 60;
      await t.pump();
      final g = await t.startGesture(ponto(t, 0));
      for (var k = 1; k <= 14; k++) {
        await g.moveTo(ponto(t, k / 12)); // uma volta e mais dez minutos
        await t.pump();
      }
      await g.up();
      expect(digital(s.agora), '6:10');
      await t.tapAt(ponto(t, 2 / 12)); // para trás do 12 volta a hora
      final v = await t.startGesture(ponto(t, 2 / 12));
      for (var k = 1; k >= -1; k--) {
        await v.moveTo(ponto(t, k / 12));
        await t.pump();
      }
      await v.up();
      expect(digital(s.agora), '5:55');
      await fechar(t);
    });

    testWidgets('levar o ponteiro pequeno até o clarinho acerta a hora', (t) async {
      await abrir(t, const RelogioDaCoruja());
      await tocar(t, find.text('Meias horas'));
      final s = t.state<RelogioDaCorujaState>(find.byType(RelogioDaCoruja));
      s.horas[0] = 11 * 60 + 30;
      s.agora = 2 * 60;
      await tocar(t, find.byKey(const Key('pronto')));
      expect(s.errou, isTrue);
      final g = await t.startGesture(ponto(t, 2 / 12, .2));
      for (final h in [1.0, 0.0, -.3, -.5]) {
        await g.moveTo(ponto(t, h / 12, .2));
        await t.pump();
      }
      await g.up();
      expect(digital(s.agora), '11:00');
      await tocar(t, find.byKey(const Key('minuto_mais')));
      expect(s.agora, s.alvo);
      await fechar(t);
    });

    testWidgets('errar mostra a hora certa; seis viagens guardam as estrelas do nível', (t) async {
      await abrir(t, const RelogioDaCoruja());
      await tocar(t, find.text('Meias horas'));
      final s = t.state<RelogioDaCorujaState>(find.byType(RelogioDaCoruja));
      await tocar(t, find.byKey(const Key('pronto')));
      expect(find.byKey(const Key('ajuda')), findsOneWidget);
      expect(Diario.relogio(Store.prefs)['meias'], Dominio.treinar);
      for (var n = 0; n < viagensPorPartida; n++) {
        while (s.agora ~/ 60 != s.alvo ~/ 60) {
          await t.tap(find.byKey(const Key('hora_mais')));
          await t.pump();
        }
        if (s.agora != s.alvo) await t.tap(find.byKey(const Key('minuto_mais')));
        await t.pump();
        await t.tap(find.byKey(const Key('pronto')));
        await t.pump();
        await t.tap(find.byKey(const Key('pronto'))); // toque repetido não conta de novo
        await t.pump(const Duration(milliseconds: 1600));
      }
      await t.pump(const Duration(seconds: 1));
      expect(find.text('De primeira: 5 de 6'), findsOneWidget);
      expect(RelogioDaCorujaState.melhor(NivelRelogio.meias), 2);
      expect(Recompensas.progresso('relogio'), 6);
      await fechar(t);
    });

    testWidgets('erro e chegada cabem nos 5 idiomas, com o relógio grande', (t) async {
      for (final tela in telas) {
        for (final i in Idioma.values) {
          I18n.atual.value = i;
          await abrir(t, const RelogioDaCoruja(), tela);
          await tocar(t, find.text(tr('rel_cinco')));
          expect(t.getSize(find.byKey(const Key('relogio'))).width, greaterThan(190), reason: '$tela');
          final s = t.state<RelogioDaCorujaState>(find.byType(RelogioDaCoruja));
          await tocar(t, find.byKey(const Key('pronto')));
          expect(t.takeException(), isNull, reason: 'erro ${i.name} $tela');
          s.agora = s.alvo;
          await tocar(t, find.byKey(const Key('pronto')), 500);
          expect(s.chegou, isTrue);
          expect(t.takeException(), isNull, reason: 'chegada ${i.name} $tela');
        }
      }
      await fechar(t);
    });
  });

  test('a cópia de segurança leva os dados novos', () {
    for (final (k, v) in <(String, Object)>[
      ('tabuada_rapida', true), ('caca_tamanho', 2), ('forca_vistas', ['pt:casa:SOFÁ']), ('pizza_n_chef', 3), //
      ('pizza_iguais', ['fr_2_4']), ('pizza_rever', ['fr_3_8']), ('relogio_n_cinco', 2), ('ap_relogio', '{}'),
    ]) {
      expect(Copia.aceita(k, v), isTrue, reason: k);
    }
  });
}
