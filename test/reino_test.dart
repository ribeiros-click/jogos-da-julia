import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/familia/copia.dart';
import 'package:jogos_da_julia/games/reino/fases.dart';
import 'package:jogos_da_julia/games/reino/mapa.dart';
import 'package:jogos_da_julia/games/reino/regras.dart';
import 'package:jogos_da_julia/games/reino/reino.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _dt = 1 / 120;

/// Uma pista reta com o que o teste precisar em cima.
Fase _pista({List<Piso> mais = const [], List<Bicho> bichos = const [], List<Perigo> perigos = const [], List<Offset> molas = const [], List<Vento> ventos = const [], int numero = 1, bool agua = false, double buraco = 0, Jeito jeito = Jeito.passeio, List<Offset> alvos = const []}) => Fase(
      numero: numero,
      largura: 3000,
      inicio: const Offset(100, 300),
      bandeira: 2000,
      mastro: 2800,
      gatinho: const Offset(2500, 100),
      pisos: [
        if (buraco == 0) const Piso(TipoPiso.chao, -200, 300, 3400, h: 700) else ...[const Piso(TipoPiso.chao, -200, 300, 500, h: 700), Piso(TipoPiso.chao, 300 + buraco, 300, 2900 - buraco, h: 700)],
        ...mais,
      ],
      vagalumes: const [],
      lanternas: const [Offset(2100, 50), Offset(2200, 50), Offset(2300, 50)],
      molas: molas,
      bichos: bichos,
      perigos: perigos,
      ventos: ventos,
      agua: agua,
      jeito: jeito,
      alvos: alvos,
    );

List<Aviso> _segundos(Partida p, Controles c, double s) {
  final tudo = <Aviso>[];
  for (var i = 0; i < s / _dt; i++) {
    p.passo(c, _dt);
    tudo.addAll(p.avisos);
    p.avisos.clear();
  }
  return tudo;
}

void main() {
  group('regras', () {
    test('segurar o botão pula mais alto do que um toque', () {
      double topo(double segura) {
        final p = Partida(_pista()), c = Controles()..pulo = true;
        var alto = 300.0;
        for (var i = 0; i < 200; i++) {
          if (i * _dt > segura) c.pulo = false;
          p.passo(c, _dt);
          alto = min(alto, p.y);
        }
        return 300 - alto;
      }

      expect(topo(1), closeTo(Pulo.altura, 4));
      expect(topo(.05), lessThan(Pulo.altura * .55));
    });

    test('pular em cima deixa o bicho contente; espinhudo machuca', () {
      for (final (tipo, bom) in [(TipoBicho.resmungo, true), (TipoBicho.saltitao, true), (TipoBicho.zumzum, true), (TipoBicho.espinhudo, false)]) {
        final p = Partida(_pista(bichos: [Bicho(tipo, 100, 100, 300)]))..y = 180..noChao = false;
        final a = _segundos(p, Controles(), .6);
        expect(a.contains(Aviso.feliz), bom, reason: '$tipo');
        expect(a.contains(Aviso.tocou), !bom, reason: '$tipo');
      }
    });

    test('a folha treme, cai e volta', () {
      final p = Partida(_pista(mais: const [Piso(TipoPiso.cai, 60, 200, 80)]))..y = 190..noChao = false;
      _segundos(p, Controles(), .3);
      expect(p.y, 200);
      _segundos(p, Controles(), 1.5);
      expect(p.y, 300);
      _segundos(p, Controles(), 2.5);
      expect(p.desvio(1), Offset.zero);
    });

    test('a plataforma carrega a Julia', () {
      final p = Partida(_pista(mais: const [Piso(TipoPiso.carona, 60, 200, 90, dx: 400)]))..y = 195..noChao = false;
      _segundos(p, Controles(), 2);
      expect(p.y, 200);
      expect(p.x, greaterThan(300));
    });

    test('a caixa abre por baixo uma vez só e dá o poder', () {
      final p = Partida(_pista(mais: const [Piso(TipoPiso.caixa, 80, 162, 40, h: 40, dentro: Poder.asas)])), c = Controles()..pulo = true;
      expect(_segundos(p, c, .5), containsAll([Aviso.caixa, Aviso.poder]));
      expect(p.poder, Poder.asas);
      c.pulo = false;
      _segundos(p, c, .5);
      c.pulo = true;
      expect(_segundos(p, c, .5), isNot(contains(Aviso.caixa)));
    });

    test('as asas dão mais um pulo no ar, e só um', () {
      final p = Partida(_pista())..poder = Poder.asas, c = Controles();
      var n = 0;
      for (var i = 0; i < 4; i++) {
        c.pulo = true;
        n += _segundos(p, c, .12).where((a) => a == Aviso.asas).length;
        c.pulo = false;
        _segundos(p, c, .05);
      }
      expect(n, 1);
    });

    test('o guarda-chuva desce devagar', () {
      double cai(Poder? q) {
        final p = Partida(_pista())..poder = q..y = 0..noChao = false;
        _segundos(p, Controles()..pulo = true, .8);
        return p.y;
      }

      expect(cai(Poder.guarda), lessThan(cai(null) - 80));
    });

    test('o poder vai embora antes do coração, e na estrela nada encosta', () {
      const espinho = [Perigo(TipoPerigo.espinhos, 60, 300, 80)];
      final p = Partida(_pista(perigos: espinho), calmo: false)..poder = Poder.bolha;
      _segundos(p, Controles(), .1);
      expect((p.poder, p.coracoes), (null, 3));
      final q = Partida(_pista(perigos: espinho), calmo: false)..estrela = 8;
      expect(_segundos(q, Controles(), 1), isNot(contains(Aviso.tocou)));
    });

    test('três toques na Aventura voltam para a bandeira; no Calmo não se perde nada', () {
      for (final calmo in [true, false]) {
        final p = Partida(_pista(), calmo: calmo)..x = 2050;
        _segundos(p, Controles(), .1);
        p.x = 2400;
        for (var i = 0; i < 3; i++) {
          p.protegida = 0;
          p.machucar(2390);
        }
        expect(p.emBolha, !calmo);
        _segundos(p, Controles(), 2);
        expect(p.x, calmo ? greaterThan(2300) : closeTo(2000, 2));
        expect(p.coracoes, 3);
      }
    });

    test('cair no buraco traz de volta para o chão firme', () {
      final p = Partida(_pista(buraco: 300)), c = Controles()..direita = true;
      expect(_segundos(p, c, 2), contains(Aviso.bolha));
      c.soltar();
      _segundos(p, c, 2);
      expect(p.noChao, isTrue);
      expect(p.x, lessThan(300));
    });

    test('no gelo ela escorrega, na água ela nada e o vento empurra', () {
      double freia(int numero) {
        final p = Partida(_pista(numero: numero)), c = Controles()..direita = true;
        _segundos(p, c, 1);
        final x = p.x;
        c.soltar();
        _segundos(p, c, 1);
        return p.x - x;
      }

      expect(freia(28), greaterThan(freia(1) * 3));
      final n = Partida(_pista(agua: true)), c = Controles();
      for (var i = 0; i < 6; i++) {
        c.pulo = i.isEven;
        _segundos(n, c, .15);
      }
      expect(n.y, lessThan(230));
      final v = Partida(_pista(ventos: const [Vento(0, 900, 60)]));
      _segundos(v, Controles(), 1);
      expect(v.x, greaterThan(112));
    });
  });

  group('brincadeiras', () {
    test('no skate e no avião ela vai sozinha', () {
      for (final j in [Jeito.skate, Jeito.voo]) {
        final p = Partida(_pista(jeito: j)), c = Controles();
        _segundos(p, c, 2);
        expect(p.x, 100, reason: 'espera o primeiro toque');
        _segundos(p, c..pulo = true, .1);
        _segundos(p, c..pulo = false, 2);
        expect(p.x, greaterThan(350), reason: '$j');
      }
    });

    test('no skate, depois de cair, dá para recomeçar e passar o buraco', () {
      final p = Partida(_pista(jeito: Jeito.skate, buraco: 148)), c = Controles()..pulo = true;
      _segundos(p, c, .1);
      c.pulo = false;
      expect(_segundos(p, c, 1.6), contains(Aviso.bolha));
      _segundos(p, c, 2);
      expect((p.parada, p.emBolha), (true, false));
      _segundos(p, c..pulo = true, .1);
      c.pulo = false;
      while (p.x < 270) {
        p.passo(c, _dt);
      }
      c.pulo = true;
      expect(_segundos(p, c, 1.2), isNot(contains(Aviso.bolha)));
      expect(p.x, greaterThan(460));
    });

    test('na lua o pulo é bem mais alto', () {
      final p = Partida(_pista(jeito: Jeito.lua)), c = Controles()..pulo = true;
      var alto = 300.0;
      for (var i = 0; i < 240; i++) {
        p.passo(c, _dt);
        alto = min(alto, p.y);
      }
      expect(300 - alto, closeTo(210, 6));
    });

    test('a lanterna do resgate só acende com todos os gatinhos', () {
      final p = Partida(_pista(jeito: Jeito.resgate, alvos: const [Offset(150, 300)]))..x = 2790, c = Controles()..direita = true;
      expect(_segundos(p, c, .5), contains(Aviso.falta));
      expect((p.fim, p.faltam), (false, 2));
      c.soltar();
      p
        ..x = 150
        ..vx = 0;
      expect(_segundos(p, c, .1), contains(Aviso.resgatou));
      p
        ..comGatinho = true
        ..x = 2810;
      _segundos(p, c, .1);
      expect(p.fim, isTrue);
    });

    test('na festa, a lanterna espera os bichos que dão para pisar', () {
      final p = Partida(_pista(jeito: Jeito.festa, bichos: const [Bicho(TipoBicho.resmungo, 600, 600, 300), Bicho(TipoBicho.espinhudo, 900, 900, 300)]));
      expect(p.faltam, 1);
      p.felizes[0] = Offset.zero;
      expect(p.faltam, 0);
    });

    test('a bola alcança quem fica parada, mas não quem corre', () {
      final a = Partida(_pista(jeito: Jeito.fuga), calmo: false);
      expect(_segundos(a, Controles(), 6), isNot(contains(Aviso.tocou)), reason: 'ainda lendo a dica');
      a.x = 400;
      expect(_segundos(a, Controles(), 6), contains(Aviso.tocou));
      final b = Partida(_pista(jeito: Jeito.fuga), calmo: false);
      expect(_segundos(b, Controles()..direita = true, 6), isNot(contains(Aviso.tocou)));
    });
  });

  group('fases', () {
    test('são 54, sempre iguais, com 3 lanternas e um gatinho separados', () {
      expect(receitas.length, totalReino);
      for (var n = 1; n <= totalReino; n++) {
        final f = faseDoReino(n), onde = [...f.lanternas, f.gatinho];
        expect(f.lanternas.length, 3);
        for (var i = 0; i < 4; i++) {
          for (var j = i + 1; j < 4; j++) {
            expect((onde[i] - onde[j]).distance, greaterThan(60), reason: 'fase $n');
          }
        }
        expect(f.sob(f.bandeira, 0), isNotNull, reason: 'fase $n');
        expect(f.arena != null, n % fasesPorMundo == 0);
      }
    });

    test('em cada mundo, nove brincadeiras diferentes', () {
      for (var m = 0; m < 6; m++) {
        expect({for (var n = m * 9 + 1; n <= m * 9 + 9; n++) faseDoReino(n).jeito}.length, 9, reason: 'mundo ${m + 1}');
      }
    });

    test('fica mais difícil de um mundo para o outro', () {
      int obstaculos(int m) => [for (var n = m * 9 + 1; n <= m * 9 + 9; n++) faseDoReino(n).bichos.length + faseDoReino(n).perigos.length].fold(0, (a, b) => a + b);
      expect(obstaculos(5), greaterThan(obstaculos(0) * 1.3));
    });
  });

  group('tela', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'idioma': 'pt', 'vibrar': false});
      await Store.init();
      I18n.atual.value = Idioma.pt;
    });

    Future<ReinoDasLanternasState> abrir(WidgetTester t, Size tela) async {
      t.view.physicalSize = tela;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const MaterialApp(home: ReinoDasLanternas()));
      await t.pump(const Duration(milliseconds: 100));
      return t.state(find.byType(ReinoDasLanternas));
    }

    testWidgets('do mapa para a fase, jogar com os dedos, pausar e voltar', (t) async {
      final s = await abrir(t, const Size(844, 390));
      await t.tap(find.byKey(const Key('reino_fase_2'))); // ainda fechada
      await t.pump();
      expect(s.noMapa, isTrue);
      await t.tap(find.byKey(const Key('reino_aventura')));
      await t.tap(find.byKey(const Key('reino_fase_1')));
      await t.pump();
      expect((s.noMapa, s.partida.calmo), (false, false));
      final anda = await t.startGesture(const Offset(170, 330)), pula = await t.startGesture(const Offset(700, 200));
      expect((s.controles.direita, s.controles.pulo, s.controles.esquerda), (true, true, false));
      await anda.moveTo(const Offset(40, 330));
      expect(s.controles.esquerda, isTrue);
      await anda.up();
      await pula.up();
      expect(s.controles.pulo, isFalse);
      await t.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      expect(s.controles.direita, isTrue);
      await t.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
      await t.tap(find.byKey(const Key('reino_pausa')));
      await t.pump();
      expect(s.pausado, isTrue);
      await t.tap(find.byKey(const Key('reino_continuar')));
      await t.pump();
      expect(s.pausado, isFalse);
      s.irAoMapa();
      await t.pump();
      expect(find.byKey(const Key('reino_mapa')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('chegar guarda estrelas, abre a próxima e junta o que faltava', (t) async {
      final s = await abrir(t, const Size(844, 390)), antes = Store.estrelas.value;
      s.comecar(1);
      s.partida.lanternas.addAll([0, 1]);
      s.partida.x = s.partida.fase.mastro + 2;
      for (var i = 0; i < 100; i++) {
        await t.pump(const Duration(milliseconds: 20));
      }
      expect((SaveReino.valor(1), SaveReino.estrelas(1)), (19, 1));
      expect(SaveReino.liberada(2), isTrue);
      expect(Store.estrelas.value, antes + 1);
      expect(Recompensas.progresso('reino'), 1);
      // na segunda vez só faltavam uma lanterna e o gatinho
      await t.tap(find.byKey(const Key('reino_de_novo')));
      s.partida
        ..lanternas.add(2)
        ..comGatinho = true;
      expect(SaveReino.guardar(s.partida), 2);
      expect(SaveReino.estrelas(1), 3);
      expect(Copia.aceita('reino_54', 31), isTrue);
      expect(Copia.aceita('reino_calmo', false), isTrue);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('cabe em todas as telas e idiomas, e desenha os seis mundos', (t) async {
      for (final tela in const [Size(390, 844), Size(667, 375), Size(1024, 768), Size(1920, 1080)]) {
        for (final i in Idioma.values) {
          I18n.atual.value = i;
          final s = await abrir(t, tela);
          expect(t.takeException(), isNull, reason: '$tela $i');
          for (final n in tela.width == 1024 ? [9, 18, 24, 36, 45, 54, 2, 4, 5, 6, 7, 8, 19] : [1]) {
            s.comecar(n);
            await t.pump(const Duration(milliseconds: 30));
            s.partida.x = s.partida.fase.largura - 400;
            await t.pump(const Duration(milliseconds: 30));
            await t.pump(const Duration(milliseconds: 30));
            expect(t.takeException(), isNull, reason: '$tela $i $n');
          }
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          await t.pump();
          expect(s.pausado, isTrue);
          expect(t.takeException(), isNull, reason: 'painel $tela $i');
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await t.pumpWidget(const SizedBox());
        }
      }
      I18n.atual.value = Idioma.pt;
    });
  });
}
