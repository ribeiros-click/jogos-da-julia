import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/configuracoes.dart';
import 'package:jogos_da_julia/conforto.dart';
import 'package:jogos_da_julia/familia/copia.dart';
import 'package:jogos_da_julia/familia/diario.dart';
import 'package:jogos_da_julia/familia/pais.dart';
import 'package:jogos_da_julia/familia/perfis.dart';
import 'package:jogos_da_julia/familia/quem_joga.dart';
import 'package:jogos_da_julia/games/atelie/pecas.dart';
import 'package:jogos_da_julia/games/tabuada.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/main.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:jogos_da_julia/sobre.dart' show versaoApp;
import 'package:jogos_da_julia/voz.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VozFalsa implements MotorVoz {
  final falas = <(String, String)>[];
  Set<String> tenho = {'pt-BR', 'en-US'};
  @override
  Future<bool> tem(String l) async => tenho.contains(l);
  @override
  Future<void> falar(String l, String t) async => falas.add((l, t));
  @override
  Future<void> parar() async {}
}

/// Dados como a 1.10 deixava no celular.
const antigos = <String, Object>{
  'idioma': 'pt', 'som': true, 'estatisticas': false, 'estrelas': 57, 'estrelas_vida': 180, 'nivel_visto': 3, //
  'figurinhas': ['memoria_0', 'esp_app'], 'cont_forca_palavra': 7, 'lab_1': 3, 'jardim_2': 2, 'corrida_moedas': 40,
  'pint_done_gato': true, 'moda_livre': '{"p":"luna"}', 'quarto_itens': ['tapete'], 'jogador_0': 'Papito', 'placares': '[]',
};

void main() {
  Future<SharedPreferences> iniciar(Map<String, Object> dados) async {
    SharedPreferences.setMockInitialValues(dados);
    await Store.init();
    I18n.atual.value = Idioma.pt;
    return SharedPreferences.getInstance();
  }

  setUp(() => iniciar({'idioma': 'pt'}));
  tearDown(() => Voz.pronta.value = false);

  Future<void> passar(WidgetTester t, [int n = 3]) async {
    for (var i = 0; i < n; i++) {
      await t.pump(const Duration(milliseconds: 700));
    }
  }

  void tela(WidgetTester t, Size s) {
    t.view.physicalSize = s;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  Future<void> fechar(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  }

  group('perfis', () {
    test('quem vem da 1.10 vira a Julia sem mudar nenhum dado', () async {
      final p = await iniciar(antigos);
      expect(Perfis.lista.single.nome, 'Julia');
      expect(Perfis.perguntar, isFalse);
      expect((Store.estrelas.value, Store.vida), (57, 180));
      expect(Recompensas.tem('memoria_0'), isTrue);
      for (final e in antigos.entries) {
        expect(p.get(e.key), e.value, reason: e.key);
      }
    });

    test('cada criança tem os seus dados; o som é do aparelho', () async {
      final p = await iniciar(antigos);
      final bia = Perfis.criar('  Bia ', Personagem.maya);
      Store.trocar(bia.id);
      expect((Perfis.atual.nome, Store.estrelas.value), ('Bia', 0));
      Store.addEstrelas(5);
      Store.prefs.setInt('lab_1', 1);
      Store.setSom(false);
      expect(p.getInt('p2/lab_1'), 1);
      Store.trocar(1);
      expect((Store.estrelas.value, Store.prefs.getInt('lab_1'), Store.som), (57, 3, false));
      expect(Store.prefs.getKeys().where((k) => k.startsWith('p2/')), isEmpty);
      await Store.init();
      expect(Perfis.perguntar, isTrue);
      expect(Perfis.lista.map((x) => x.nome), ['Julia', 'Bia']);
    });

    test('apagar leva só o que é dela, e o número não volta para outra', () async {
      final p = await iniciar(antigos);
      final bia = Perfis.criar('Bia', Personagem.maya);
      Perfis.dadosDe(bia.id).setInt('estrelas', 9);
      expect(await Perfis.apagar(1), isTrue);
      expect(p.get('estrelas'), isNull);
      expect(p.get('som'), true);
      expect(Perfis.dadosDe(bia.id).getInt('estrelas'), 9);
      expect(await Perfis.apagar(bia.id), isFalse); // sempre sobra uma
      expect(Perfis.criar('bia', Personagem.sofi).nome, 'bia 2');
    });

    test('no máximo seis, e lista estragada não perde a Julia', () async {
      for (var i = 0; i < 5; i++) {
        Perfis.criar('C$i', Personagem.luna);
      }
      expect(Perfis.cheio, isTrue);
      await iniciar({...antigos, 'perfis': '{quebrado'});
      expect((Perfis.lista.single.id, Store.estrelas.value), (1, 57));
    });
  });

  group('cópia', () {
    test('leva tudo para um aparelho novo e volta igual', () async {
      await iniciar(antigos);
      Diario.conta(7, 8, true);
      final bia = Perfis.criar('Bia', Personagem.sofi);
      Perfis.dadosDe(bia.id).setInt('estrelas', 12);
      final julia = {for (final k in Perfis.dadosDe(1).getKeys()) k: Perfis.dadosDe(1).get(k)};
      final arquivo = Copia.gerar();
      expect(jsonDecode(arquivo)['criancas'][0]['dados'].keys, isNot(contains('som')));

      await iniciar({'idioma': 'pt'});
      expect(await Copia.trazer(Copia.ler(arquivo)), 2);
      expect(Perfis.lista.map((x) => (x.nome, x.rosto)), [('Julia', Personagem.luna), ('Bia', Personagem.sofi)]);
      final d = Perfis.dadosDe(1);
      expect({for (final k in julia.keys) k: d.get(k)}, julia);
      expect(Store.estrelas.value, 57);
      expect(Store.prefs.getString('jogador_0'), 'Papito');
    });

    test('em aparelho com jogo salvo, entra como outra criança e nada some', () async {
      await iniciar(antigos);
      final c = Copia.ler(Copia.gerar());
      Store.addEstrelas(3);
      await Copia.trazer(c);
      expect(Perfis.lista.map((x) => x.nome), ['Julia', 'Julia 2']);
      expect(Perfis.dadosDe(1).getInt('estrelas'), 60);
      expect(Perfis.dadosDe(2).getInt('estrelas'), 57);
      for (var i = 0; i < 4; i++) {
        Perfis.criar('C$i', Personagem.luna);
      }
      expect((Copia.cabem, await Copia.trazer(c)), (0, 0));
    });

    test('recusa arquivo mexido, de outro app ou de versão nova, e ignora chave estranha', () async {
      await iniciar(antigos);
      final bom = Copia.gerar();
      for (final ruim in [bom.replaceFirst('57', '99999'), '{}', '[]', 'oi', bom.substring(0, 80)]) {
        expect(() => Copia.ler(ruim), throwsA(ErroCopia.estragada));
      }
      expect(() => Copia.ler(bom.replaceFirst('"versao":1', '"versao":2')), throwsA(ErroCopia.maisNova));
      for (final (k, v) in [('estrelas', 'x'), ('estrelas', -1), ('perfis', '[]'), ('p2/estrelas', 1), ('som', true), ('nova', 1)]) {
        expect(Copia.aceita(k, v), isFalse, reason: k);
      }
    });

    test('toda chave que o app usa cabe na cópia', () {
      for (final MapEntry(:key, :value) in antigos.entries) {
        if (const {'som', 'estatisticas', 'jogador_0', 'placares'}.contains(key)) continue;
        expect(Copia.aceita(key, value), isTrue, reason: key);
      }
    });
  });

  group('diário', () {
    test('sabe, quase e treinar seguem as últimas respostas', () {
      Diario.conta(7, 8, false);
      expect(Diario.tabuada(Store.prefs)[(7, 8)], Dominio.treinar);
      Diario.conta(7, 8, true);
      expect(Diario.tabuada(Store.prefs)[(7, 8)], Dominio.quase);
      Diario.conta(7, 8, true);
      expect(Diario.tabuada(Store.prefs)[(7, 8)], Dominio.sabe);
      Diario.conta(6, 7, false);
      Diario.conta(2, 3, true);
      expect(Diario.paraTreinar(Store.prefs), [(6, 7), (2, 3)]);
    });

    test('a semana soma minutos, jogos e palavras, e esquece o que passou', () {
      final hoje = DateTime(2026, 12, 28, 15);
      Recompensas.agora = () => hoje.subtract(const Duration(days: 8));
      addTearDown(() => Recompensas.agora = DateTime.now);
      Diario.tempo('forca', 6000);
      Diario.palavra('GATO');
      Recompensas.agora = () => hoje;
      Diario.tempo('tabuada', 200);
      Diario.tempo('memoria', 100);
      Diario.palavra('BOLO');
      Diario.palavra('BOLO');
      expect(Diario.minutosPorDia(Store.prefs), [0, 0, 0, 0, 0, 0, 5]);
      expect(Diario.preferidos(Store.prefs), ['tabuada', 'memoria']);
      expect(Diario.palavrasDaSemana(Store.prefs), {'BOLO'});
    });

    testWidgets('a Tabuada conta só a primeira resposta de cada conta', (t) async {
      await Store.prefs.setBool('tabuada_rapida', true);
      tela(t, const Size(375, 667));
      await t.pumpWidget(const MaterialApp(home: Tabuada()));
      await passar(t);
      await t.tap(find.text('2').first);
      await t.pump();
      final s = t.state(find.byType(Tabuada)) as dynamic;
      final a = s.a, b = s.b;
      s.perderVida();
      s.perderVida();
      expect(jsonDecode(Store.prefs.getString('ap_tabuada')!), {'${a}x$b': '0'});
      await fechar(t);
    });
  });

  group('voz e conforto', () {
    test('fala só onde há voz, sem desenhos e com × por extenso', () async {
      final v = VozFalsa();
      await Voz.iniciar(v);
      await Voz.falar('🍕 7 × 8 dá 3 ⭐!');
      expect(v.falas.single, ('pt-BR', '7 vezes 8 dá 3 estrelas!'));
      I18n.atual.value = Idioma.zh;
      await Future<void>.delayed(Duration.zero);
      expect(Voz.pronta.value, isFalse);
      await Voz.falar('你好');
      expect(v.falas.length, 1);
    });

    testWidgets('lê sozinha só para quem prefere ouvir, e o botão some sem voz', (t) async {
      tela(t, const Size(375, 667));
      final v = VozFalsa();
      await Voz.iniciar(v);
      await t.pumpWidget(const MaterialApp(home: Tabuada()));
      await passar(t);
      expect(v.falas, isEmpty);
      await t.tap(find.byType(BotaoVoz));
      await t.pump();
      expect(v.falas.single.$2, tr('como_tabuada'));
      await fechar(t);
      Voz.automatica = true;
      v.falas.clear();
      await t.pumpWidget(const MaterialApp(home: Tabuada()));
      await passar(t);
      expect(v.falas.single.$2, tr('como_tabuada'));
      await t.tap(find.text('2').first);
      await passar(t, 2);
      expect(v.falas.last.$2, contains(' vezes '));
      Voz.pronta.value = false;
      await t.pump();
      expect(find.descendant(of: find.byType(BotaoVoz), matching: find.byType(Icon)), findsNothing);
      await fechar(t);
    });

    testWidgets('menos movimento segue o celular até alguém escolher', (t) async {
      expect(Conforto.calmo, isFalse);
      Conforto.calmo = true;
      tela(t, const Size(393, 852));
      await t.pumpWidget(const MaterialApp(home: Inicio()));
      await t.pump();
      expect(find.byType(Enfeites), findsNothing);
      await t.pumpAndSettle(); // nada fica se mexendo
      await fechar(t);
    });
  });

  group('telas', () {
    testWidgets('cria outra criança pela tela inicial e passa a vez', (t) async {
      tela(t, const Size(393, 852));
      await iniciar({...antigos, 'nivel_visto': 99});
      await Voz.iniciar(VozFalsa());
      Recompensas.pegarNovidades(); // sem a janela de prêmios na frente
      await t.pumpWidget(const JogosDaJulia());
      await passar(t);
      await t.tap(find.byKey(const Key('trocar_crianca')));
      await passar(t);
      await t.tap(find.byKey(const Key('nova_crianca')));
      await passar(t);
      await t.tap(find.byKey(const Key('crianca_pronta')), warnIfMissed: false);
      expect(Perfis.lista.length, 1); // sem nome não cria
      await t.enterText(find.byKey(const Key('nome_crianca')), 'Bia');
      await t.tap(find.byKey(const Key('rosto_sofi')));
      await t.ensureVisible(find.byKey(const Key('prefere_ouvir')));
      await t.tap(find.byKey(const Key('prefere_ouvir')));
      await t.pump();
      await t.tap(find.byKey(const Key('crianca_pronta')));
      await passar(t);
      expect((Perfis.atual.nome, Perfis.atual.rosto, Voz.automatica), ('Bia', Personagem.sofi, true));
      expect(find.textContaining('Bia!'), findsOneWidget);
      await fechar(t);
      await Store.init();
      await t.pumpWidget(const JogosDaJulia());
      await passar(t);
      await t.tap(find.byKey(const Key('crianca_1')));
      await passar(t);
      expect(Store.estrelas.value, 57);
      expect(find.byType(Inicio), findsOneWidget);
      await fechar(t);
    });

    testWidgets('traz a cópia pelo Espaço dos pais depois de conferir', (t) async {
      tela(t, const Size(375, 667));
      await iniciar(antigos);
      final arquivo = Copia.gerar();
      final antesEscolher = Copia.escolher, antesEntregar = Copia.entregar;
      addTearDown(() {
        Copia.escolher = antesEscolher;
        Copia.entregar = antesEntregar;
      });
      String? saiu;
      Copia.entregar = (x, _) async => saiu = x;
      Copia.escolher = () async => arquivo;
      await t.pumpWidget(const MaterialApp(home: EspacoDosPais()));
      await passar(t);
      Future<void> tocar(String k) async {
        await t.scrollUntilVisible(find.byKey(Key(k)), 200, scrollable: find.byType(Scrollable).first);
        await t.ensureVisible(find.byKey(Key(k)));
        await passar(t, 2);
        await t.tap(find.byKey(Key(k)));
        await passar(t, 2);
      }

      await tocar('copia_guardar');
      expect(saiu, arquivo);
      await tocar('copia_trazer');
      expect(find.text('Julia · ⭐ 57'), findsOneWidget);
      expect(Perfis.lista.length, 1);
      await t.tap(find.byKey(const Key('confirmar')));
      await passar(t);
      expect(Perfis.lista.length, 2);
      await fechar(t);
    });

    testWidgets('todos os jogos cabem com o botão de voz, em tela pequena', (t) async {
      await Voz.iniciar(VozFalsa()..tenho = Voz.linguas.values.toSet());
      tela(t, const Size(320, 568));
      for (final i in Idioma.values) {
        I18n.atual.value = i;
        await t.pump();
        for (final j in jogos) {
          await t.pumpWidget(const SizedBox());
          await t.pumpWidget(MaterialApp(home: j.tela()));
          await passar(t);
          expect(find.byType(BotaoVoz), findsOneWidget, reason: j.id);
          expect(t.takeException(), isNull, reason: '${j.id} ${i.name}');
        }
      }
      await fechar(t);
    });

    testWidgets('telas da família cabem nos 5 idiomas', (t) async {
      await iniciar(antigos);
      for (var i = 0; i < 5; i++) {
        Perfis.criar('Maria Eduarda $i', Personagem.values[i % 3]);
      }
      Diario.conta(7, 8, false);
      Diario.tempo('quatro', 900);
      Diario.tempo('corrida', 800);
      Diario.tempo('caca', 700);
      await Voz.iniciar(VozFalsa()..tenho = Voz.linguas.values.toSet());
      Store.prefs.setBool('inicio_lista', true); // o mapa, que não rola, está em mapa_test
      for (final s in const [Size(320, 568), Size(1024, 1366)]) {
        tela(t, s);
        for (final i in Idioma.values) {
          I18n.atual.value = i;
          for (final w in const [QuemJoga(), QuemJoga(aoAbrir: true), EditarCrianca(), EspacoDosPais(), Configuracoes(), Inicio()]) {
            await t.pumpWidget(const SizedBox());
            await t.pumpWidget(MaterialApp(home: w));
            await passar(t);
            if (w is Configuracoes) expect(find.textContaining(versaoApp), findsOneWidget);
            for (var k = 0; k < 6; k++) {
              await t.drag(find.byType(Scrollable).first, const Offset(0, -350), warnIfMissed: false);
              await t.pump(const Duration(milliseconds: 300));
            }
            expect(t.takeException(), isNull, reason: '${w.runtimeType} ${i.name} $s');
          }
        }
      }
      await fechar(t);
    });
  });
}
