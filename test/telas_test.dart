import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/games/atelie/atelie.dart';
import 'package:jogos_da_julia/games/labirinto/labirinto.dart';
import 'package:jogos_da_julia/games/piano/musicas.dart';
import 'package:jogos_da_julia/games/piano/piano.dart';
import 'package:jogos_da_julia/games/pizzaria/pizzaria.dart';
import 'package:jogos_da_julia/games/placar.dart';
import 'package:jogos_da_julia/games/quatro/quatro.dart';
import 'package:jogos_da_julia/games/relogio/relogio.dart';
import 'package:jogos_da_julia/games/velha/velha.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/main.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:jogos_da_julia/recompensas/telas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> abrir(WidgetTester t, Widget tela) async {
  t.view.physicalSize = const Size(375, 667); // iPhone SE
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: tela));
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(seconds: 1));
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt'});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  String pontos(WidgetTester t, int i) => t.widget<Text>(find.byKey(Key('pontos_$i'))).data!;

  testWidgets('contador soma, tira, não fica negativo, salva e zera', (t) async {
    await abrir(t, const Placar());
    expect(find.textContaining('Papai Zé'), findsOneWidget);
    expect(find.textContaining('Filhinha Julia'), findsOneWidget);
    await t.tap(find.byKey(const Key('menos_0')));
    await t.pump();
    expect(pontos(t, 0), '0');
    for (var n = 0; n < 3; n++) {
      await t.tap(find.byKey(const Key('mais_1')));
      await t.pump();
    }
    await t.tap(find.byKey(const Key('menos_1')));
    await t.pump();
    expect([pontos(t, 0), pontos(t, 1)], ['0', '2']);
    expect(find.text('👑 Filhinha Julia'), findsOneWidget);

    await t.pumpWidget(const SizedBox());
    await abrir(t, const Placar());
    expect(pontos(t, 1), '2');

    await t.tap(find.byKey(const Key('zerar')));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextButton, 'Zerar'));
    await t.pumpAndSettle();
    expect(pontos(t, 1), '0');
  });

  testWidgets('nome trocado fica salvo; vazio volta ao original', (t) async {
    await abrir(t, const Placar());
    Future<void> trocar(String de, String para) async {
      await t.tap(find.textContaining(de));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), para);
      await t.tap(find.text('Salvar'));
      await t.pumpAndSettle();
    }

    await trocar('Papai Zé', 'Vovó');
    expect(find.textContaining('Vovó'), findsOneWidget);
    await trocar('Vovó', ' ');
    expect(find.textContaining('Papai Zé'), findsOneWidget);
  });

  testWidgets('jogos com nome ficam salvos, reabrem e podem ser excluídos', (t) async {
    await Store.prefs.setInt('placar_0', 4); // placar da versão 1.4.0
    await abrir(t, const Placar());
    expect(pontos(t, 0), '4');
    Future<void> tocar(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    Future<void> escrever(String nome) async {
      await t.enterText(find.byType(TextField), nome);
      await tocar(find.text('Salvar'));
    }

    await tocar(find.byKey(const Key('nome_jogo')));
    await escrever('Em casa');
    expect(find.text('📍 Em casa'), findsOneWidget);

    await tocar(find.byKey(const Key('novo_jogo')));
    await escrever('No restaurante');
    expect([pontos(t, 0), pontos(t, 1)], ['0', '0']);
    await tocar(find.textContaining('Papai Zé'));
    await escrever('Vovó');
    await tocar(find.byKey(const Key('mais_1')));

    // Fecha o app e volta: o último jogo continua na tela.
    await t.pumpWidget(const SizedBox());
    await abrir(t, const Placar());
    expect(find.text('📍 No restaurante'), findsOneWidget);
    expect(pontos(t, 1), '1');

    await tocar(find.byKey(const Key('jogos_salvos')));
    expect(find.textContaining('Vovó 0 × 1 Filhinha Julia'), findsOneWidget);
    await tocar(find.text('Em casa'));
    expect(pontos(t, 0), '4');
    expect(find.textContaining('Papai Zé'), findsOneWidget); // cada jogo guarda seus nomes

    // Exclui o jogo que está na tela: o outro assume.
    await tocar(find.byKey(const Key('jogos_salvos')));
    await tocar(find.byIcon(Icons.delete_outline_rounded).first);
    await tocar(find.widgetWithText(TextButton, 'Excluir'));
    await tocar(find.text('Voltar'));
    expect(find.text('📍 No restaurante'), findsOneWidget);
    expect(find.textContaining('Vovó'), findsOneWidget);

    // Excluir o último deixa um placar vazio.
    await tocar(find.byKey(const Key('jogos_salvos')));
    await tocar(find.byIcon(Icons.delete_outline_rounded));
    await tocar(find.widgetWithText(TextButton, 'Excluir'));
    await tocar(find.text('Voltar'));
    expect(find.text('📍 Jogo sem nome'), findsOneWidget);
    expect(pontos(t, 1), '0');
  });

  testWidgets('dois jogadores: X fecha a linha, ganha e o placar soma', (t) async {
    await abrir(t, const JogoDaVelha());
    await t.tap(find.text('Dois jogadores'));
    await t.pump();
    for (final i in [0, 3, 0, 1, 4, 2]) {
      await t.tap(find.byKey(Key('casa_$i'))); // o segundo toque na casa 0 é ignorado
      await t.pump(const Duration(milliseconds: 350));
    }
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Filhinha Julia ganhou! 🎉'), findsOneWidget);
    expect(find.text('Filhinha Julia 1 × 0 Papai Zé'), findsOneWidget);
    expect(Store.estrelas.value, 1);
    await t.tap(find.text('Jogar de novo'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Vez de: Papai Zé'), findsOneWidget);
  });

  testWidgets('computador responde sozinho e sair no meio não quebra', (t) async {
    await abrir(t, const JogoDaVelha());
    await t.ensureVisible(find.text('Difícil'));
    await t.tap(find.text('Difícil'));
    await t.pump();
    await t.tap(find.byKey(const Key('casa_4')));
    await t.pump();
    expect(find.text('Vez de: Computador'), findsOneWidget);
    await t.tap(find.byKey(const Key('casa_0'))); // não é a vez dela
    await t.pump(const Duration(milliseconds: 750));
    expect(find.text('Vez de: Você'), findsOneWidget);
    await t.tap(find.byKey(const Key('casa_1')));
    await t.pump(const Duration(milliseconds: 750));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('quatro em linha: as fichas empilham, ela ganha e o placar soma', (t) async {
    await abrir(t, const QuatroEmLinha());
    await t.tap(find.text('Dois jogadores'));
    await t.pump();
    for (final c in [0, 1, 0, 1, 0, 1, 0]) {
      await t.tap(find.byKey(Key('coluna_$c')));
      await t.pump(const Duration(milliseconds: 500));
    }
    await t.tap(find.byKey(const Key('coluna_5'))); // acabou: não vale
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Filhinha Julia ganhou! 🎉'), findsOneWidget);
    expect(find.text('Filhinha Julia 1 × 0 Papai Zé'), findsOneWidget);
    expect(Store.estrelas.value, 1);
    expect(Recompensas.progresso('quatro'), 1);
    await t.tap(find.text('Jogar de novo'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Vez de: Papai Zé'), findsOneWidget);
  });

  testWidgets('quatro em linha: computador responde e sair no meio não quebra', (t) async {
    await abrir(t, const QuatroEmLinha());
    await t.tap(find.text('Difícil'));
    await t.pump();
    await t.tap(find.byKey(const Key('coluna_3')));
    await t.pump();
    expect(find.text('Vez de: Computador'), findsOneWidget);
    await t.tap(find.byKey(const Key('coluna_3')));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Vez de: Você'), findsOneWidget);
    await t.tap(find.byKey(const Key('coluna_0')));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  Set<int> acesas(WidgetTester t) => {
        for (var n = 0; n < totalTeclas; n++)
          if (t
                  .widget<AnimatedContainer>(
                      find.descendant(of: find.byKey(Key('tecla_$n')), matching: find.byType(AnimatedContainer)))
                  .margin ==
              const EdgeInsets.fromLTRB(2, 8, 2, 0))
            n,
      };

  /// Assiste à demonstração e devolve as notas mostradas.
  Future<List<int>> assistir(WidgetTester t, int total) async {
    final vistas = <int>[];
    var antes = <int>{};
    for (var k = 0; k < 400 && vistas.length < total; k++) {
      await t.pump(const Duration(milliseconds: 40));
      final agora = acesas(t);
      vistas.addAll(agora.difference(antes));
      antes = agora;
    }
    await t.pump(const Duration(milliseconds: 600));
    return vistas;
  }

  Future<void> tecla(WidgetTester t, int n) async {
    await t.tap(find.byKey(Key('tecla_$n')));
    await t.pump(const Duration(milliseconds: 350));
  }

  testWidgets('pianinho: repete até 12 notas e ganha 3 estrelas', (t) async {
    await abrir(t, const Pianinho());
    await t.tap(find.text('Repita a melodia'));
    await t.pump();
    for (var n = 2; n <= metaNotas; n++) {
      await tecla(t, 0); // tocar durante a demonstração não conta
      final m = await assistir(t, n);
      expect(m.length, n);
      expect(find.text('Repita as $n notas'), findsOneWidget);
      for (final x in m) {
        await tecla(t, x);
      }
    }
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Maior melodia: 12 notas'), findsOneWidget);
    expect(Store.estrelas.value, greaterThanOrEqualTo(3));
    expect(Store.prefs.getInt('piano_recorde'), 12);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('pianinho: o primeiro erro repete a melodia, o segundo termina', (t) async {
    await abrir(t, const Pianinho());
    await t.tap(find.text('Repita a melodia'));
    await t.pump();
    final m = await assistir(t, 2);
    final errada = (m.first + 1) % totalTeclas;
    await tecla(t, errada);
    expect(find.text('Quase! Ouça de novo'), findsOneWidget);
    expect(await assistir(t, 2), m);
    await tecla(t, errada);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Quase! 🎵'), findsOneWidget);
    expect(Store.estrelas.value, 0);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('pianinho: música inteira conta; livre e som desligado funcionam', (t) async {
    await Store.prefs.setBool('som', false);
    Store.som = false;
    await abrir(t, const Pianinho());
    await t.tap(find.text('Toque a música'));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Ode à Alegria'));
    await t.pump();
    await tecla(t, 7); // fora do caminho: não avança
    for (final n in musicas['alegria']!) {
      await tecla(t, n);
    }
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Muito bem! ⭐'), findsOneWidget);
    expect(Store.estrelas.value, 3);
    expect(Recompensas.progresso('piano'), 1);
    await t.tap(find.text('Voltar'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    if (find.byKey(const Key('oba')).evaluate().isNotEmpty) {
      await t.tap(find.byKey(const Key('oba')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
    }
    await t.binding.handlePopRoute(); // músicas -> menu
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Tocar livre'));
    await t.pump();
    expect(find.byKey(const Key('ligar_som')), findsOneWidget);
    for (var n = 0; n < totalTeclas; n++) {
      await tecla(t, n);
    }
    await t.tap(find.byKey(const Key('ligar_som')));
    await t.pump();
    expect(Store.som, isTrue);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('partidas e pianinho cabem em tela pequena, em todos os idiomas', (t) async {
    Store.som = false; // com o aviso de som, que ocupa mais espaço
    for (final tamanho in const [Size(320, 568), Size(1024, 1366)]) {
      for (final i in Idioma.values) {
        I18n.atual.value = i;
        for (final (tela, botoes) in [
          (const QuatroEmLinha(), ['velha_dupla']),
          (const Pianinho(), ['piano_repita']),
          (const Pianinho(), ['piano_livre']),
          (const Pianinho(), ['piano_musicas', 'musica_brilha']),
          (const PizzariaDaJulia(), ['pizza_aprendiz']),
          (const PizzariaDaJulia(), ['pizza_chef']),
          (const RelogioDaCoruja(), ['rel_cheias']),
          (const RelogioDaCoruja(), ['rel_cinco']),
          (const AtelieDeModa(), ['moda_livre']),
          (const AtelieDeModa(), ['moda_desafios', 'moda_d_chuva']),
          (const AtelieDeModa(), ['moda_looks']),
        ]) {
          await t.pumpWidget(const SizedBox());
          await abrir(t, tela);
          t.view.physicalSize = tamanho;
          await t.pump();
          for (final b in botoes) {
            await t.ensureVisible(find.text(tr(b)));
            await t.tap(find.text(tr(b)));
            await t.pump(const Duration(seconds: 1));
          }
          expect(t.takeException(), isNull, reason: '${i.name} $tamanho $botoes');
        }
      }
    }
    Store.som = true;
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('telas cabem em todos os idiomas', (t) async {
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      for (final tela in [const Placar(), const JogoDaVelha(), const QuatroEmLinha(), const Pianinho(), const LabirintoDoGatinho(), const PizzariaDaJulia(), const RelogioDaCoruja(), const AtelieDeModa()]) {
        await t.pumpWidget(const SizedBox());
        await abrir(t, tela);
        expect(t.takeException(), isNull, reason: i.name);
      }
    }
  });

  testWidgets('contador abre pela barra de cima, que cabe em tela estreita', (t) async {
    Store.estrelas.value = 12345;
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: Inicio()));
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    expect(jogos.map((j) => j.id), isNot(contains('placar')));
    await t.tap(find.byKey(const Key('abrir_placar')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(Placar), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  Future<void> abrirInicio(WidgetTester t, Size tela) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: Inicio()));
    for (var i = 0; i < 3; i++) {
      await t.pump(const Duration(seconds: 1));
    }
  }

  testWidgets('início, missões e álbum cabem em todos os idiomas e telas', (t) async {
    for (final tela in const [Size(320, 568), Size(375, 667), Size(440, 956), Size(1024, 1366)]) {
      for (final i in Idioma.values) {
        I18n.atual.value = i;
        final onde = '${i.name} $tela';
        await abrirInicio(t, tela);
        expect(t.takeException(), isNull, reason: onde);
        await t.tap(find.byKey(const Key('aba_quarto')));
        await t.pump(const Duration(seconds: 1));
        await t.tap(find.byKey(const Key('quarto_palco')));
        await t.pump(const Duration(seconds: 1));
        expect(t.takeException(), isNull, reason: '$onde quarto');
        for (final aba in ['aba_missoes', 'aba_album']) {
          await t.tap(find.byKey(Key(aba)));
          await t.pump(const Duration(seconds: 1));
          await t.drag(find.byType(ListView), const Offset(0, -3000));
          await t.pump(const Duration(seconds: 1));
          expect(t.takeException(), isNull, reason: '$onde $aba');
        }
      }
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('voltar sai do álbum para os jogos; figurinha vazia explica', (t) async {
    await abrirInicio(t, const Size(375, 667));
    await t.tap(find.byKey(const Key('aba_album')));
    await t.pump();
    await t.tap(find.byKey(const Key('fig_memoria_0')));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Termine o jogo da memória 1x (0/1)'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pump();
    expect(find.byType(TelaAlbum), findsNothing);
    expect(find.byKey(const Key('jogo_memoria')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('novidades aparecem uma vez no início, em todos os idiomas', (t) async {
    for (final i in Idioma.values) {
      SharedPreferences.setMockInitialValues({
        'idioma': i.name,
        'estrelas': 600,
        'pula_recorde': 999,
        for (var n = 1; n <= 20; n++) 'jardim_$n': 3,
        for (var n = 1; n <= 15; n++) 'corrida_$n': 3,
      });
      await Store.init();
      for (final m in Recompensas.missoes()) {
        Recompensas.registrar(m.def.evento, m.def.meta);
      }
      await abrirInicio(t, const Size(320, 568));
      expect(t.takeException(), isNull, reason: i.name);
      expect(find.text(tr('subiu_nivel')), findsOneWidget);
      await t.tap(find.byKey(const Key('oba')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('oba')), findsNothing);
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });
}
