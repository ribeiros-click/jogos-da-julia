import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';
import 'package:jogos_da_julia/familia/copia.dart';
import 'package:jogos_da_julia/games/vila/regras.dart';
import 'package:jogos_da_julia/games/vila/vila.dart';
import 'package:jogos_da_julia/i18n.dart';
import 'package:jogos_da_julia/recompensas/recompensas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'missoes_fixas.dart';

String real(String id) => id == 'casa' ? 'casa_azul' : id;

/// Atende um pedido construindo só o necessário.
bool atender(Vila v, Pedido p) {
  if (p.conta) return v.entregar(p, p.resposta);
  final livres = [for (var i = 0; i < v.grade.length; i++) if (v.grade[i].isEmpty) i];
  if (p.tipo == TipoPedido.quantos || p.tipo == TipoPedido.ter) {
    for (final c in livres) {
      if (v.atendido(p)) break;
      if (!v.construir(c, real(p.a))) return false;
    }
  } else if (!v.atendido(p)) {
    bool eh(String g) => p.b == 'casa' ? g.startsWith('casa_') : g == p.b;
    bool vaga(int c) => livres.any((l) => l != c && Vila.distancia(l, c) == 1);
    final tem = [for (var i = 0; i < v.grade.length; i++) if (eh(v.grade[i])) i];
    // sem vaga ao lado, põe outro num canto com espaço
    if (tem.isEmpty || p.tipo == TipoPedido.perto && !tem.any(vaga)) v.construir(livres.lastWhere(vaga), real(p.b));
    for (final c in livres) {
      if (v.grade[c].isNotEmpty) continue;
      final antes = v.moedas;
      if (!v.construir(c, real(p.a))) return false;
      if (v.atendido(p)) break;
      v.devolver(c);
      expect(v.moedas, antes);
    }
  }
  return v.entregar(p);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'idioma': 'pt', 'missoes': missoesFixas()});
    await Store.init();
    I18n.atual.value = Idioma.pt;
  });

  test('24 construções e 40 pedidos, e o dinheiro sempre chega', () {
    expect(construcoes.where((c) => !c.enfeite).length, 24);
    expect(pedidos.length, 40);
    final v = Vila();
    for (final (i, p) in pedidos.indexed) {
      expect(v.abertos.first, p);
      expect(atender(v, p), isTrue, reason: 'pedido ${i + 1}: ${p.texto} com ${v.moedas} moedas');
    }
    expect(v.grade.where((g) => g.isEmpty).length, greaterThan(3));
    // depois dos 40, as contas continuam
    for (var i = 0; i < 80; i++) {
      final p = v.abertos.single;
      expect(p.conta && p.resposta > 0 && p.opcoes.toSet().length == 3 && p.opcoes.every((o) => o > 0), isTrue);
      expect(v.entregar(p, p.resposta + 1), isFalse);
      expect(v.entregar(p, p.resposta), isTrue);
    }
  });

  test('as contas dos pedidos usam os preços de verdade', () {
    for (final p in pedidos.where((p) => p.conta)) {
      expect(p.opcoes, contains(p.resposta));
      expect(p.opcoes.toSet().length, 3);
      if (p.tipo == TipoPedido.falta || p.tipo == TipoPedido.soma) expect(p.n, construcao(p.a).preco);
      if (p.tipo == TipoPedido.soma) expect(p.m, construcao(p.b).preco);
      if (p.tipo == TipoPedido.divide) expect(p.n % p.m, 0);
    }
  });

  test('perto, longe e devolver', () {
    final v = Vila()..moedas = 999;
    v.construir(0, 'casa_rosa');
    v.construir(2, 'lago');
    const perto = Pedido('🐰', TipoPedido.perto, 'casa', b: 'lago'), longe = Pedido('🐰', TipoPedido.longe, 'casa', b: 'lago');
    expect([v.atendido(perto), v.atendido(longe)], [false, false]);
    expect(v.mudar(0, 8), isTrue); // na diagonal também é perto
    expect(v.atendido(perto), isTrue);
    expect(v.mudar(8, 2), isFalse);
    v.mudar(8, 6);
    expect(v.atendido(longe), isTrue);
    v.devolver(6);
    v.devolver(2);
    expect(v.moedas, 999);
  });

  test('a vila volta igual e dados estragados viram uma vila nova', () {
    final v = Vila();
    atender(v, pedidos[0]);
    final w = Vila.deTexto(v.texto);
    expect([w.grade, w.moedas, w.feitos], [v.grade, v.moedas, v.feitos]);
    for (final x in [null, '', '[]', '{"m":-1}', v.texto.replaceFirst('casa_azul', 'foguete'), v.texto.replaceFirst('"f":[0]', '"f":[99]')]) {
      expect(Vila.deTexto(x).moedas, moedasIniciais);
      expect(Vila.deTexto(x).feitos, isEmpty);
    }
    expect(Copia.aceita('vila', v.texto), isTrue);
  });

  Future<VilaDaJuliaState> abrir(WidgetTester t, Size tela) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: VilaDaJulia()));
    await t.pump(const Duration(seconds: 1));
    return t.state(find.byType(VilaDaJulia));
  }

  testWidgets('construir, entregar, mudar, devolver e continuar depois', (t) async {
    var s = await abrir(t, const Size(375, 667));
    Future<void> toque(String k) async {
      await t.tap(find.byKey(Key(k)));
      await t.pump(const Duration(milliseconds: 100));
    }

    await toque('vil_loja_casa_azul');
    await toque('vil_10');
    expect([s.vila.grade[10], s.vila.moedas], ['casa_azul', 90]);
    await toque('vil_entregar');
    expect([s.vila.moedas, Store.estrelas.value, s.vila.feitos], [140, 1, {0}]);
    await toque('vil_10');
    await toque('vil_20');
    expect([s.vila.grade[10], s.vila.grade[20]], ['', 'casa_azul']);
    await toque('vil_20');
    await toque('vil_devolver');
    expect(s.vila.moedas, 170);
    await toque('vil_outro');
    expect(s.pedido, pedidos[2]);
    await toque('vil_outro');
    expect(s.pedido, pedidos[3]);
    await toque('vil_r_17');
    expect(find.text('Quase! Conte de novo.'), findsOneWidget);
    await toque('vil_r_15');
    expect(s.vila.feitos, {0, 3});
    expect(Recompensas.progresso('vila'), 2);
    await t.pumpWidget(const SizedBox());
    s = await abrir(t, const Size(375, 667));
    expect([s.vila.moedas, s.vila.feitos], [195, {0, 3}]);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('cabe em telas pequenas e grandes, em todos os idiomas e pedidos', (t) async {
    for (final i in Idioma.values) {
      I18n.atual.value = i;
      for (final tela in const [Size(320, 568), Size(393, 852), Size(1024, 1366), Size(852, 393)]) {
        for (final feitos in [0, 3, 12, 25]) {
          await t.pumpWidget(const SizedBox());
          final v = Vila()..feitos.addAll([for (var k = 0; k < feitos; k++) k]);
          Store.prefs.setString('vila', v.texto);
          await abrir(t, tela);
          expect(t.takeException(), isNull, reason: '${i.name} $tela $feitos');
        }
      }
    }
    I18n.atual.value = Idioma.pt;
    await t.pumpWidget(const SizedBox());
  });
}
