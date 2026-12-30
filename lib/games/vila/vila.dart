import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../estatisticas.dart';
import '../../conforto.dart';
import '../../i18n.dart';
import '../../recompensas/recompensas.dart';
import 'regras.dart';

/// Vila da Julia: construir, mudar de lugar e atender os pedidos.
class VilaDaJulia extends StatefulWidget {
  const VilaDaJulia({super.key});
  @override
  State<VilaDaJulia> createState() => VilaDaJuliaState();
}

class VilaDaJuliaState extends State<VilaDaJulia> {
  final vila = Vila.deTexto(Store.prefs.getString('vila'));
  String? escolhida; // o que vai construir
  int? pegou; // casa do que vai mudar de lugar
  int _qual = 0;
  String? _aviso;
  final _gente = <String, int>{}; // morador -> casa onde está passeando
  late final Timer _passeio;

  Pedido get pedido => vila.abertos[_qual % vila.abertos.length];

  @override
  void initState() {
    super.initState();
    _andar();
    _passeio = Timer.periodic(const Duration(milliseconds: 2200), (_) => mounted ? setState(_andar) : null);
  }

  @override
  void dispose() {
    _passeio.cancel();
    super.dispose();
  }

  /// Cada casa traz um morador, que passeia pelos lugares livres e caminhos.
  void _andar() {
    bool livre(int c) => vila.grade[c].isEmpty || vila.grade[c] == 'caminho';
    final quantos = min(8, vila.grade.where((g) => g.startsWith('casa_')).length);
    const bichos = ['🐰', '🐻', '🐱', '🦊', '🐼', '🐷', '🐸', '🐵'];
    _gente.removeWhere((b, c) => bichos.indexOf(b) >= quantos || !livre(c));
    for (final b in bichos.take(quantos)) {
      final aqui = _gente[b];
      final vao = [
        for (var c = 0; c < vila.grade.length; c++)
          if (livre(c) && !_gente.containsValue(c) && (aqui == null || Vila.distancia(aqui, c) == 1 && (aqui % colunasVila == c % colunasVila || aqui ~/ colunasVila == c ~/ colunasVila))) c,
      ];
      if (vao.isEmpty || aqui != null && (Conforto.calmo || rng.nextInt(3) == 0)) continue;
      final trilha = vao.where((c) => vila.grade[c] == 'caminho').toList();
      _gente[b] = pick(trilha.isEmpty ? vao : trilha);
    }
  }

  void _salvar() => Store.prefs.setString('vila', vila.texto);

  void _tocar(int c) {
    final id = escolhida, de = pegou;
    setState(() {
      _aviso = null;
      if (id != null) {
        if (vila.grade[c].isNotEmpty) {
          Sfx.bad();
          _aviso = tr('vil_ocupado');
        } else if (vila.construir(c, id)) {
          Sfx.ok();
          if (!construcao(id).enfeite) escolhida = null; // enfeite vai de vários
          _andar();
        } else {
          Sfx.bad();
          _aviso = tr('vil_pouco', {'n': construcao(id).preco - vila.moedas});
        }
      } else if (de != null && vila.grade[c].isEmpty) {
        vila.mudar(de, c);
        Sfx.pop();
        pegou = null;
        _andar();
      } else {
        Sfx.tap();
        pegou = vila.grade[c].isEmpty || de == c ? null : c;
      }
    });
    _salvar();
  }

  void _escolher(String id) {
    Sfx.tap();
    setState(() {
      escolhida = escolhida == id ? null : id;
      pegou = null;
      final falta = construcao(id).preco - vila.moedas;
      _aviso = escolhida != null && falta > 0 ? tr('vil_pouco', {'n': falta}) : null;
    });
  }

  void _devolver() {
    Sfx.coin();
    setState(() {
      vila.devolver(pegou!);
      pegou = null;
    });
    _salvar();
  }

  void _entregar([int? resposta]) {
    final p = pedido, ganhaEstrela = vila.feitos.length < pedidos.length;
    if (!vila.entregar(p, resposta)) {
      Sfx.bad();
      setState(() => _aviso = tr('vil_quase'));
      return;
    }
    Sfx.win();
    setState(() {
      _qual = 0;
      _aviso = tr('vil_obrigado', {'n': p.premio});
    });
    _salvar();
    if (ganhaEstrela) Store.addEstrelas(1);
    Recompensas.registrar('vila_pedido');
    Estatisticas.faseConcluida();
  }

  @override
  Widget build(BuildContext context) => TelaJogo(
        titulo: '🏡 ${tr('vila')}',
        fala: '${tr('como_vila')} ${pedido.texto}',
        child: LayoutBuilder(builder: (_, box) {
          final mapa = Center(child: AspectRatio(aspectRatio: colunasVila / linhasVila, child: _mapa()));
          if (box.maxWidth > box.maxHeight) {
            return Row(spacing: 14, children: [
              Expanded(child: mapa),
              Expanded(child: SingleChildScrollView(child: Column(children: [_pedido(), const SizedBox(height: 10), _loja()]))),
            ]);
          }
          return Column(children: [_pedido(), const SizedBox(height: 10), Expanded(child: mapa), const SizedBox(height: 10), _loja()]);
        }),
      );

  Widget _pedido() {
    final p = pedido, pronto = vila.atendido(p);
    return Container(
      key: const Key('vil_pedido'),
      constraints: const BoxConstraints(minHeight: 92),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Cores.lilac, offset: Offset(0, 4))],
      ),
      child: Row(children: [
        Text(p.bicho, style: const TextStyle(fontSize: 34)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(p.texto, key: const Key('vil_texto'), style: fonte(16).copyWith(height: 1.15)),
            const SizedBox(height: 5),
            if (p.conta)
              Row(spacing: 6, children: [
                for (final o in p.opcoes)
                  Expanded(
                    child: BotaoFofo(
                      key: Key('vil_r_$o'),
                      cor: Cores.gold,
                      sombra: Cores.goldDark,
                      raio: 14,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      somAoTocar: false,
                      onTap: () => _entregar(o),
                      child: Center(child: Text('$o', style: fonte(18))),
                    ),
                  ),
              ])
            else
              Text(tr('vil_rende', {'n': p.premio}), style: fonte(13, w: FontWeight.w500, color: Cores.ink2)),
          ]),
        ),
        const SizedBox(width: 6),
        if (pronto)
          BotaoFofo(
            key: const Key('vil_entregar'),
            cor: const Color(0xFF2F9E5B),
            sombra: const Color(0xFF1F6B45),
            raio: 16,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            somAoTocar: false,
            onTap: _entregar,
            child: Text(tr('vil_entregar'), style: fonte(15, color: Colors.white)),
          )
        else if (vila.abertos.length > 1)
          IconButton(
            key: const Key('vil_outro'),
            tooltip: tr('vil_outro'),
            onPressed: () => setState(() {
              _qual = (_qual + 1) % vila.abertos.length;
              _aviso = null;
            }),
            icon: const Icon(Icons.navigate_next_rounded, size: 32, color: Cores.purpleDark),
          ),
      ]),
    );
  }

  Widget _mapa() => LayoutBuilder(builder: (_, b) {
        final l = b.maxWidth / colunasVila;
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(child: CustomPaint(painter: _ChaoVila([...vila.grade], escolhida != null || pegou != null))),
          for (var c = 0; c < vila.grade.length; c++)
            Positioned(
              left: c % colunasVila * l,
              top: c ~/ colunasVila * l,
              width: l,
              height: l,
              child: Semantics(
                button: true,
                label: vila.grade[c].isEmpty ? tr('vil_vazio') : construcao(vila.grade[c]).nome,
                child: GestureDetector(
                  key: Key('vil_$c'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _tocar(c),
                  child: Container(
                    decoration: pegou == c
                        ? BoxDecoration(
                            color: const Color(0x66FFFFFF),
                            borderRadius: BorderRadius.circular(l * .2),
                            border: Border.all(color: const Color(0xFF5A4BC4), width: 3),
                          )
                        : null,
                    child: vila.grade[c].isEmpty ? null : CustomPaint(painter: DesenhoVila(vila.grade[c])),
                  ),
                ),
              ),
            ),
          for (final MapEntry(key: bicho, value: c) in _gente.entries)
            AnimatedPositioned(
              key: ValueKey(bicho),
              duration: Duration(milliseconds: Conforto.calmo ? 0 : 1500),
              left: c % colunasVila * l,
              top: c ~/ colunasVila * l,
              width: l,
              height: l,
              child: IgnorePointer(child: Center(child: Text(bicho, style: TextStyle(fontSize: l * .46)))),
            ),
        ]);
      });

  Widget _loja() => Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 38,
            child: Row(children: [
              Expanded(
                child: Text(_aviso ?? tr(pegou != null ? 'vil_mudar' : (escolhida != null ? 'vil_onde' : 'vil_construir')),
                    key: const Key('vil_aviso'), maxLines: 2, style: fonte(14, w: FontWeight.w500).copyWith(height: 1.15)),
              ),
              if (pegou != null)
                BotaoFofo(
                  key: const Key('vil_devolver'),
                  raio: 13,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  onTap: _devolver,
                  child: Text(tr('vil_devolver', {'n': construcao(vila.grade[pegou!]).preco}), style: fonte(13)),
                ),
              const SizedBox(width: 8),
              const Moeda(20),
              const SizedBox(width: 5),
              Text('${vila.moedas}', key: const Key('vil_moedas'), style: fonte(18)),
            ]),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 88,
            child: ListView.separated(
              key: const Key('vil_loja'),
              scrollDirection: Axis.horizontal,
              itemCount: construcoes.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => _item(construcoes[i]),
            ),
          ),
        ]),
      );

  Widget _item(Construcao c) {
    final sel = escolhida == c.id, da = vila.moedas >= c.preco;
    return Semantics(
      button: true,
      selected: sel,
      label: '${c.nome}, ${c.preco}',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('vil_loja_${c.id}'),
        onTap: () => _escolher(c.id),
        child: Container(
          width: 88,
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 5),
          decoration: BoxDecoration(
            color: sel ? const Color(0xFFE6DFFF) : const Color(0xFFF6F1FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: sel ? const Color(0xFF5A4BC4) : const Color(0xFFD9CDF0), width: sel ? 3 : 1.5),
          ),
          child: Opacity(
            opacity: da ? 1 : .5,
            child: Column(children: [
              Expanded(child: AspectRatio(aspectRatio: 1, child: CustomPaint(painter: DesenhoVila(c.id)))),
              FittedBox(child: Text(c.nome, style: fonte(12, w: FontWeight.w500))),
              Row(mainAxisSize: MainAxisSize.min, spacing: 3, children: [const Moeda(12), Text('${c.preco}', style: fonte(12))]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A moeda da vila, desenhada porque o emoji muda muito de um celular para outro.
class Moeda extends StatelessWidget {
  final double lado;
  const Moeda(this.lado, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: lado,
        height: lado,
        decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFFFD95A), border: Border.all(color: const Color(0xFFD99A12), width: lado * .15)),
        child: Center(child: Container(width: lado * .12, height: lado * .38, decoration: BoxDecoration(color: const Color(0xFFB87D08), borderRadius: BorderRadius.circular(lado)))),
      );
}

class _ChaoVila extends CustomPainter {
  final List<String> grade;
  final bool marcar;
  _ChaoVila(this.grade, this.marcar);

  @override
  void paint(Canvas c, Size s) {
    final l = s.width / colunasVila;
    c.drawRRect(RRect.fromRectAndRadius((Offset.zero & s).inflate(5).shift(const Offset(0, 4)), const Radius.circular(20)), Paint()..color = const Color(0xFF7DBB70));
    c.drawRRect(RRect.fromRectAndRadius((Offset.zero & s).inflate(5), const Radius.circular(20)), Paint()..color = const Color(0xFFA6DC98));
    final areia = Paint()..color = const Color(0xFFF3DFAE);
    bool trilha(int x, int y) => x >= 0 && y >= 0 && x < colunasVila && y < linhasVila && grade[y * colunasVila + x] == 'caminho';
    for (var y = 0; y < linhasVila; y++) {
      for (var x = 0; x < colunasVila; x++) {
        final r = Rect.fromLTWH(x * l, y * l, l, l);
        if (trilha(x, y)) {
          // pedaços vizinhos se emendam
          c.drawRRect(RRect.fromRectAndRadius(r.deflate(l * .16), Radius.circular(l * .2)), areia);
          if (trilha(x + 1, y)) c.drawRect(Rect.fromLTRB(r.center.dx, r.top + l * .16, r.right + l / 2, r.bottom - l * .16), areia);
          if (trilha(x, y + 1)) c.drawRect(Rect.fromLTRB(r.left + l * .16, r.center.dy, r.right - l * .16, r.bottom + l / 2), areia);
        } else if (grade[y * colunasVila + x].isEmpty) {
          c.drawRRect(RRect.fromRectAndRadius(r.deflate(l * .07), Radius.circular(l * .18)), Paint()..color = Colors.white.withValues(alpha: marcar ? .5 : .13));
        }
      }
    }
  }

  @override
  bool shouldRepaint(_ChaoVila o) => o.marcar != marcar || '${o.grade}' != '$grade';
}

class DesenhoVila extends CustomPainter {
  final String id;
  DesenhoVila(this.id);

  static final _placas = <String, TextPainter>{};
  void _emoji(Canvas c, String e, Offset o, double tam) {
    final p = _placas[e] ??= TextPainter(text: TextSpan(text: e, style: const TextStyle(fontSize: 40)), textDirection: TextDirection.ltr)..layout();
    c.save();
    c.translate(o.dx, o.dy);
    c.scale(tam / 40);
    p.paint(c, Offset(-p.width / 2, -p.height / 2));
    c.restore();
  }

  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width / 2, s.height / 2);
    c.scale(min(s.width, s.height) / 88);
    Paint p(int cor) => Paint()..color = Color(cor);
    final sombra = p(0x244A2C5A);
    switch (id) {
      case 'caminho':
        if (s.width > 0) c.drawRRect(RRect.fromLTRBR(-30, -30, 30, 30, const Radius.circular(14)), p(0xFFF3DFAE));
        c.drawCircle(const Offset(-10, -8), 4, p(0xFFE2C98C));
        c.drawCircle(const Offset(11, 9), 5, p(0xFFE2C98C));
        return;
      case 'arvore':
        c.drawOval(Rect.fromCenter(center: const Offset(0, 34), width: 44, height: 12), sombra);
        c.drawRect(const Rect.fromLTRB(-5, 8, 5, 34), p(0xFF8A5A3C));
        c.drawCircle(const Offset(0, -8), 27, p(0xFF3F9E58));
        c.drawCircle(const Offset(-8, -16), 14, p(0xFF66BF72));
        return;
      case 'flor':
        c.drawOval(Rect.fromCenter(center: const Offset(0, 14), width: 66, height: 40), p(0xFF7DBB70));
        for (final (o, e) in const [(Offset(-18, 4), '🌷'), (Offset(18, 6), '🌻'), (Offset(0, -6), '🌸')]) {
          _emoji(c, e, o, 26);
        }
        return;
      case 'lago':
        c.drawOval(Rect.fromCenter(center: const Offset(0, 4), width: 84, height: 66), p(0xFF5FB2DC));
        c.drawOval(Rect.fromCenter(center: Offset.zero, width: 80, height: 60), p(0xFF7CC9EE));
        final onda = p(0xFFFFFFFF)
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round;
        c.drawLine(const Offset(-24, -12), const Offset(-4, -12), onda);
        c.drawLine(const Offset(8, 14), const Offset(26, 14), onda);
        _emoji(c, '🦆', const Offset(6, -2), 24);
        return;
    }
    final k = construcao(id);
    c.drawOval(Rect.fromCenter(center: const Offset(0, 36), width: 84, height: 15), sombra);
    c.drawRect(const Rect.fromLTRB(-32, -6, 32, 36), p(k.parede));
    c.drawRect(const Rect.fromLTRB(14, -6, 32, 36), p(0x144A2C5A));
    if (id == 'castelo') {
      for (final x in const [-34.0, 18.0]) {
        c.drawRect(Rect.fromLTWH(x, -28, 16, 64), p(0xFFDCD2F0));
        c.drawPath(Path()..moveTo(x - 3, -28)..lineTo(x + 8, -44)..lineTo(x + 19, -28)..close(), p(k.telhado));
      }
      for (final x in const [-16.0, -4.0, 8.0]) {
        c.drawRect(Rect.fromLTWH(x, -13, 8, 8), p(k.parede));
      }
    } else {
      c.drawPath(Path()..moveTo(-42, -4)..lineTo(0, -40)..lineTo(42, -4)..close(), p(k.telhado));
      c.drawPath(Path()..moveTo(0, -40)..lineTo(42, -4)..lineTo(20, -4)..close(), p(0x224A2C5A));
    }
    c.drawRRect(RRect.fromRectAndCorners(const Rect.fromLTRB(-8, 9, 8, 36), topLeft: const Radius.circular(8), topRight: const Radius.circular(8)), p(0xFF8A5A3C));
    c.drawCircle(const Offset(4, 24), 1.8, p(0xFFFFD66B));
    for (final x in const [-27.0, 13.0]) {
      final r = RRect.fromLTRBR(x, 6, x + 14, 19, const Radius.circular(2));
      c.drawRRect(r, p(0xFFCFEEFF));
      c.drawRRect(r, p(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5);
    }
    if (k.placa.isNotEmpty) {
      c.drawCircle(const Offset(0, -17), 16, p(0xFFFFFFFF));
      _emoji(c, k.placa, const Offset(0, -17), 21);
    }
  }

  @override
  bool shouldRepaint(DesenhoVila o) => o.id != id;
}
