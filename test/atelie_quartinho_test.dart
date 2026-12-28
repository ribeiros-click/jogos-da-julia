import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/games/atelie/atelie.dart';
import 'package:jogos_da_julia/games/atelie/pecas.dart' as moda;
import 'package:jogos_da_julia/games/atelie/pecas.dart' show Atelie, Desafio, Estampa, Gaveta, Look, Peca, Personagem, Vestida, desafios;
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/quartinho/itens.dart';
import 'package:jogos_da_julia/quartinho/quartinho.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> comecar([Map<String, Object> dados = const {}]) async {
  SharedPreferences.setMockInitialValues({'idioma': 'pt', ...dados});
  await Store.init();
  I18n.atual.value = Idioma.pt;
}

Future<void> abrir(WidgetTester t, Widget tela) async {
  t.view.physicalSize = const Size(393, 780);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: tela));
  await t.pump(const Duration(seconds: 1));
}

Future<void> tocar(WidgetTester t, String chave) async {
  final f = find.byKey(Key(chave));
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(comecar);

  test('o guarda-roupa segue o escopo', () {
    expect(Personagem.values.length, 3);
    expect(Peca.values.length, inInclusiveRange(38, 46));
    expect(moda.coresRoupa.length, 12);
    expect(Estampa.values.length - 1, 5); // sem contar o liso
    expect(desafios.length, 10);
    expect({for (final g in Gaveta.values) ...g.pecas}, Peca.values.toSet());
    for (final p in Peca.values) {
      expect(p.corInicial, inInclusiveRange(0, 11));
    }
  });

  test('todo desafio pede um ou dois itens que cabem juntos', () {
    for (final Desafio d in desafios) {
      expect(d.pede.length, inInclusiveRange(1, 2), reason: d.id);
      expect(d.cumprido(Look.inicial.tirar(moda.Lugar.sapato)), isFalse, reason: d.id);
      var l = Look.inicial;
      for (final op in d.pede) {
        l = l.vestir(Vestida(op.first, op.first.corInicial));
      }
      expect(d.cumprido(l), isTrue, reason: d.id);
    }
  });

  test('vestido troca com blusa e saia; salvar e ler dá o mesmo look', () {
    final v = Look.inicial.vestir(const Vestida(Peca.longo, 5, Estampa.estrelas));
    expect(v.roupa.keys, isNot(contains(moda.Lugar.blusa)));
    expect(v.roupa.keys, isNot(contains(moda.Lugar.baixo)));
    expect(v.vestir(const Vestida(Peca.calca, 1)).usa(Peca.longo), isFalse);
    expect(jsonEncode(Look.ler(jsonDecode(jsonEncode(v.toJson())))!.toJson()), jsonEncode(v.toJson()));
  });

  test('álbum: guarda até o limite, apaga e aguenta dados estragados', () async {
    for (var i = 0; i < Atelie.maximo; i++) {
      expect(Atelie.guardar(Look.inicial), isTrue);
    }
    expect(Atelie.guardar(Look.inicial), isFalse);
    Atelie.excluir(0);
    expect(Atelie.looks().length, Atelie.maximo - 1);
    for (final ruim in ['x', '{}', '[1,{"q":"nada","r":[]}]', '[{"q":"luna","r":[["sumiu",1,"liso"],["tenis",99,"liso"]]}]']) {
      await comecar({'moda_looks': ruim, 'moda_quarto': ruim});
      expect(Atelie.looks().every((l) => l.roupa.isEmpty), isTrue, reason: ruim);
      Atelie.doQuarto();
    }
  });

  testWidgets('desafio: avisa o que falta, cumpre, ganha 3 uma vez só', (t) async {
    await abrir(t, const AtelieDeModa());
    Future<void> desafio() async {
      await t.ensureVisible(find.text('Passeio na chuva'));
      await t.pump(const Duration(milliseconds: 500));
      await t.tap(find.text('Passeio na chuva'));
      await t.pump(const Duration(seconds: 1));
    }

    Future<void> vestir() async {
      await tocar(t, 'moda_gaveta_extras');
      await tocar(t, 'moda_guardaChuva');
      await tocar(t, 'moda_gaveta_sapatos');
      await tocar(t, 'moda_galocha');
      await tocar(t, 'moda_pronto');
      await t.pump(const Duration(seconds: 2));
    }

    await t.tap(find.text('Desafios'));
    await t.pump(const Duration(seconds: 1));
    await desafio();
    await tocar(t, 'moda_pronto');
    expect(find.text('Ainda falta: Guarda-chuva'), findsOneWidget);
    expect(Store.estrelas.value, 0);
    await vestir();
    final bonus = Recompensas.missoes().any((m) => m.def.jogo == 'moda') ? 2 : 0;
    expect(Store.estrelas.value, 3 + bonus);
    expect(Recompensas.progresso('moda'), 1);
    await t.tap(find.text('Outro desafio'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    if (find.byKey(const Key('oba')).evaluate().isNotEmpty) {
      await t.tap(find.byKey(const Key('oba')));
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
    }
    await desafio();
    await vestir();
    expect(Store.estrelas.value, 3 + bonus);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('livre: veste, pinta, desfaz, guarda e leva ao quartinho', (t) async {
    await abrir(t, const AtelieDeModa());
    AtelieDeModaState st() => t.state(find.byType(AtelieDeModa));
    await t.tap(find.text('Criar livre'));
    await t.pump(const Duration(seconds: 1));
    await tocar(t, 'moda_cor_1');
    expect(find.text('Toque numa roupa primeiro 👗'), findsOneWidget);
    await tocar(t, 'moda_rodado');
    await tocar(t, 'moda_cor_1');
    await tocar(t, 'moda_estampa_xadrez');
    final v = st().look.roupa[moda.Lugar.vestido]!;
    expect((v.peca, v.cor, v.estampa), (Peca.rodado, 1, Estampa.xadrez));
    await tocar(t, 'moda_desfazer');
    expect(st().look.roupa[moda.Lugar.vestido]!.estampa, Estampa.liso);
    await tocar(t, 'moda_rodado'); // escolhe de novo
    await tocar(t, 'moda_rodado'); // e tira
    expect(st().look.usa(Peca.rodado), isFalse);
    await tocar(t, 'moda_quem_sofi');
    await tocar(t, 'moda_guardar');
    expect(Atelie.looks().single.quem, Personagem.sofi);
    await t.binding.handlePopRoute();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Meus looks'));
    await t.pump(const Duration(seconds: 1));
    await tocar(t, 'moda_look_0');
    await tocar(t, 'look_quarto');
    expect(Atelie.doQuarto().quem, Personagem.sofi);
    await tocar(t, 'moda_look_0');
    await tocar(t, 'look_apagar');
    await tocar(t, 'apagar_sim');
    expect(Atelie.looks(), isEmpty);
    expect(Atelie.doQuarto().quem, Personagem.sofi); // continua vestida no quarto
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  test('itens do quarto seguem o escopo', () {
    final pagos = Item.values.where((i) => i.preco > 0);
    expect(pagos.length, inInclusiveRange(28, 36));
    for (final i in pagos) {
      expect(i.preco, inInclusiveRange(10, 80), reason: i.name);
      expect(i.nivel, inInclusiveRange(1, 10), reason: i.name);
      if (i.solto) expect(Quarto.prender(i.inicio, i.tam, i.lugar), i.inicio, reason: i.name);
    }
    expect(pagos.where((i) => i.nivel == 1 && i.preco <= 15).length, greaterThanOrEqualTo(4));
  });

  test('comprar gasta estrelas, não baixa o nível e fica salvo', () async {
    await comecar({'estrelas': 50, 'estrelas_vida': 50});
    final nivel = Recompensas.nivel;
    final q = Quarto.ler();
    expect(q.comprar(Item.camaPrincesa, nivel), Compra.semNivel);
    expect(q.comprar(Item.urso, nivel), Compra.feita);
    expect(q.comprar(Item.urso, nivel), Compra.jaTem);
    expect(Store.estrelas.value, 35);
    expect(q.comprar(Item.mesa, nivel), Compra.semEstrelas);
    expect(Recompensas.nivel, nivel);
    await Store.init(); // reabre o app
    expect((Store.estrelas.value, Store.vida), (35, 50));
    final r = Quarto.ler();
    expect(r.meus, contains(Item.urso));
    expect(r.emUso(Item.urso), isTrue);
    r.guardar(Item.urso);
    expect(Quarto.ler().emUso(Item.urso), isFalse);
    expect(Quarto.ler().meus, contains(Item.urso));
  });

  test('quem vem de uma versão antiga, sem o total da vida, não perde nível', () async {
    await comecar({'estrelas': 130});
    Quarto.ler().comprar(Item.urso, Recompensas.nivel);
    await Store.init();
    expect(Store.vida, 130);
  });

  test('quarto estragado abre no início sem perder o que foi comprado', () async {
    for (final ruim in ['x', '[]', '{"i":3}', '{"i":{"urso":[1]},"papel":"sumiu","piso":7,"ela":null}', '{"i":{"urso":[9999,-50,true]}}']) {
      await comecar({'quarto': ruim, 'quarto_itens': ['urso', 'sumiu']});
      final q = Quarto.ler();
      expect(q.meus, contains(Item.urso), reason: ruim);
      expect((q.papel, q.piso), (Item.papelRosa, Item.pisoMadeira), reason: ruim);
      for (final i in q.ordem) {
        final a = q.area(i);
        expect(a.left >= 0 && a.right <= quartoL && a.bottom <= quartoA, isTrue, reason: '$ruim $i');
      }
    }
  });

  testWidgets('quarto: compra, arrasta, vira, guarda e troca a parede', (t) async {
    await comecar({'estrelas': 60});
    await abrir(t, const Scaffold(body: TelaQuarto()));
    TelaQuartoState st() => t.state(find.byType(TelaQuarto));
    await tocar(t, 'quarto_aba_enfeites');
    await tocar(t, 'item_urso');
    expect(find.text('Trocar por 15 ⭐?'), findsOneWidget);
    await t.tap(find.text('Não'));
    await t.pump(const Duration(seconds: 1));
    expect(Store.estrelas.value, 60);
    await tocar(t, 'item_urso');
    await tocar(t, 'comprar_sim');
    await t.pump(const Duration(seconds: 1));
    expect(Store.estrelas.value, 45);
    if (find.byKey(const Key('oba')).evaluate().isNotEmpty) await tocar(t, 'oba');
    await t.pump(const Duration(seconds: 1));

    final palco = t.getRect(find.byKey(const Key('quarto_palco')));
    final k = palco.width / quartoL;
    final antes = st().quarto.postos[Item.urso]!.pe;
    await t.dragFrom(palco.topLeft + st().quarto.area(Item.urso).center * k, const Offset(-90, -400));
    await t.pump();
    final depois = Quarto.ler().postos[Item.urso]!.pe;
    expect(depois.dx, lessThan(antes.dx - 40));
    expect(depois.dy, chao + 16); // não sobe pela parede
    await tocar(t, 'quarto_virar');
    expect(Quarto.ler().postos[Item.urso]!.virado, isTrue);
    await tocar(t, 'quarto_guardar');
    expect(Quarto.ler().emUso(Item.urso), isFalse);
    await tocar(t, 'item_urso'); // já é dela: volta sem pagar
    expect(Store.estrelas.value, 45);
    expect(Quarto.ler().emUso(Item.urso), isTrue);
    await tocar(t, 'quarto_aba_cores');
    await tocar(t, 'item_papelListras');
    await tocar(t, 'comprar_sim');
    expect(Quarto.ler().papel, Item.papelListras);
    expect(Store.estrelas.value, 35);
    await tocar(t, 'item_papelCeu');
    expect(find.textContaining('abre no nível 5'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });
}
