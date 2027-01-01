import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../conforto.dart';
import '../../i18n.dart';
import 'desenho.dart';
import 'palco.dart';
import 'regras.dart';

enum _Bola { mao, voando, buscando, voltando }

/// Buscar a bola: jogar três vezes, com um empurrão do dedo ou um toque.
class BuscarBola extends StatefulWidget {
  final Bichinhos b;
  final VoidCallback onFim;
  const BuscarBola(this.b, this.onFim, {super.key});
  @override
  State<BuscarBola> createState() => _BuscarBolaState();
}

class _BuscarBolaState extends PalcoState<BuscarBola> {
  _Bola _fase = _Bola.mao;
  double _t = 0, _alvo = 0, _x = 0; // em cabeças, a partir do meio
  double _limite = 1;
  int _vezes = 0;
  Offset _puxou = Offset.zero;

  void _jogar(double lado) {
    if (_fase != _Bola.mao || _vezes >= 3) return;
    Sfx.jump();
    _alvo = (lado.abs() < .25 ? (Random().nextBool() ? 1.0 : -1.0) : lado.clamp(-1.0, 1.0)) * _limite;
    _t = 0;
    _fase = _Bola.voando;
  }

  @override
  void passo(double dt) {
    _t += dt;
    switch (_fase) {
      case _Bola.voando when _t > .8:
        _fase = _Bola.buscando;
      case _Bola.buscando || _Bola.voltando:
        final vai = _fase == _Bola.buscando ? _alvo : 0.0, d = vai - _x, p = 3.2 * dt;
        if (d.abs() > p) {
          _x += p * d.sign;
        } else {
          _x = vai;
          Sfx.pop();
          if (_fase == _Bola.buscando) {
            _fase = _Bola.voltando;
          } else {
            _fase = _Bola.mao;
            _vezes++;
            brilhar('❤️', n: 3);
            Conforto.acerto();
            if (_vezes == 3) Future<void>.delayed(const Duration(milliseconds: 1100), () => mounted ? widget.onFim() : null);
          }
        }
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    final corre = _fase == _Bola.buscando || _fase == _Bola.voltando;
    final pose = corre
        ? Pose(x: _x, alto: .22 * sin(tempo * 14).abs(), giro: .1 * (_fase == _Bola.buscando ? _alvo.sign : -_alvo.sign), esquerdo: .8 + .6 * sin(tempo * 14), direito: .8 - .6 * sin(tempo * 14))
        : _vezes == 3
            ? poseFeliz(tempo)
            : parado;
    return Column(children: [
      Recado(tr(_vezes == 3 ? 'bic_que_legal' : 'bic_bola_dica')),
      Expanded(
        child: GestureDetector(
          key: const Key('bic_bola'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _jogar(0),
          onPanStart: (_) => _puxou = Offset.zero,
          onPanUpdate: (d) => _puxou += d.delta,
          onPanEnd: (_) => _jogar(_puxou.dx / 120),
          child: palco(widget.b, pose, quintal: true, frente: (c, s) {
            final (pe, e) = lugarDoFilhote(s);
            _limite = max(.5, s.width / 2 / e - .8);
            final mao = Offset(s.width / 2, s.height * .95);
            final o = switch (_fase) {
              _Bola.mao => mao,
              _Bola.voando => () {
                  final t = min(1.0, _t / .8);
                  return Offset.lerp(mao, pe + Offset(_alvo, -.2) * e, t)! - Offset(0, sin(pi * t) * e * 2.6);
                }(),
              _Bola.buscando => pe + Offset(_alvo, -.2) * e,
              _Bola.voltando => pe + Offset(_x, -1.15 - .22 * sin(tempo * 14).abs()) * e,
            };
            if (_vezes < 3 || _fase != _Bola.mao) emoji(c, '🎾', o, e * .55);
          }),
        ),
      ),
      _Contagem('🎾', _vezes, 3),
    ]);
  }
}

/// Esconde-esconde: achar o filhote três vezes; uma orelhinha dá a dica.
class EscondeEsconde extends StatefulWidget {
  final Bichinhos b;
  final VoidCallback onFim;
  const EscondeEsconde(this.b, this.onFim, {super.key});
  @override
  State<EscondeEsconde> createState() => EscondeEscondeState();
}

class EscondeEscondeState extends PalcoState<EscondeEsconde> {
  static const _lugares = ['📦', '🪴', '🧺', '🎁', '🛋️', '🚪'];
  @visibleForTesting
  int onde = Random().nextInt(6);
  int _achou = 0;
  double? _apareceu;
  (int, double) _vazio = (-1, -9);

  void _procurar(int i) {
    if (_apareceu != null) return;
    if (i != onde) {
      Sfx.pop();
      _vazio = (i, tempo);
      return;
    }
    Sfx.coin();
    Conforto.acerto();
    _achou++;
    _apareceu = tempo;
  }

  @override
  void passo(double dt) {
    if (_apareceu == null || tempo - _apareceu! < 1.3) return;
    if (_achou == 3) {
      if (_apareceu != double.infinity) widget.onFim();
      _apareceu = double.infinity;
      return;
    }
    _apareceu = null;
    onde = (onde + 1 + Random().nextInt(5)) % 6;
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Recado(_apareceu != null ? tr('bic_achou', {'b': widget.b.filhote!.nome}) : tr('bic_esconde_dica', {'b': widget.b.filhote!.nome})),
        Expanded(
          child: LayoutBuilder(builder: (_, b) {
            final colunas = b.maxWidth > b.maxHeight ? 3 : 2, linhas = 6 ~/ colunas;
            return Column(children: [
              for (var l = 0; l < linhas; l++)
                Expanded(
                  child: Row(children: [for (var k = 0; k < colunas; k++) Expanded(child: _canto(l * colunas + k))]),
                ),
            ]);
          }),
        ),
        _Contagem('👀', _achou, 3),
      ]);

  Widget _canto(int i) => Semantics(
        button: true,
        label: '${i + 1}',
        child: GestureDetector(
          key: Key('bic_canto_$i'),
          onTap: () => _procurar(i),
          child: Container(
            margin: const EdgeInsets.all(5),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: const Color(0xFFFFF6E3), borderRadius: BorderRadius.circular(24)),
            child: CustomPaint(size: Size.infinite, painter: _Canto(_lugares[i], widget.b, i == onde, _apareceu == null ? null : tempo - _apareceu!, tempo, i == _vazio.$1 ? tempo - _vazio.$2 : 9)),
          ),
        ),
      );
}

class _Canto extends CustomPainter {
  /// Altura em que cada esconderijo já tapa o que está atrás, e a do topo do desenho.
  static const _bordas = {'📦': (1.9, 2.4), '🪴': (1.55, 1.95), '🧺': (1.4, 2.0), '🎁': (1.7, 2.3), '🛋️': (1.35, 1.55), '🚪': (2.3, 2.5)};
  final String lugar;
  final Bichinhos b;
  final bool aqui;
  final double? achado;
  final double tempo, vazio;
  _Canto(this.lugar, this.b, this.aqui, this.achado, this.tempo, this.vazio);

  @override
  void paint(Canvas c, Size s) {
    final e = s.shortestSide / 4.6, chao = Offset(s.width / 2, s.height * .9);
    c.drawOval(Rect.fromCenter(center: chao, width: e * 4, height: e * .7), Paint()..color = const Color(0xFFF3DFB6));
    final treme = vazio < .5 ? sin(vazio * 50) * 5 * (1 - vazio * 2) : 0.0;
    final especie = b.filhote!.especie;
    if (aqui && achado == null) {
      // só existe da borda do esconderijo para cima; de vez em quando as orelhas sobem
      final (tapa, topo) = _bordas[lugar]!;
      final borda = chao.dy - e * tapa;
      final altura = switch (especie) { Especie.coelho => 3.5, Especie.coruja => 3.35, _ => 3.15 };
      c.save();
      c.clipRect(Rect.fromLTRB(0, 0, s.width, borda));
      c.translate(chao.dx, borda + e * (altura * .92 - (topo - tapa + .6) * max(0, sin(tempo * 1.7))));
      c.scale(e * .92);
      desenharFilhote(c, especie);
      c.restore();
    }
    emoji(c, lugar, chao + Offset(treme, -e * 1.15), e * 2.5);
    if (aqui && achado != null) {
      c.save();
      c.translate(chao.dx, chao.dy + e * .1 - e * .5 * sin(min(1.0, achado! * 2.5) * pi));
      c.scale(e * .92);
      desenharFilhote(c, especie, usando: b.usando.values.where((x) => x.onde != Onde.cama), pose: Pose(esquerdo: 2.3, direito: 2.3, cabeca: .1 * sin(tempo * 10)));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Canto o) => true;
}

/// Bolhas de sabão: estourar doze.
class BolhasDeSabao extends StatefulWidget {
  final Bichinhos b;
  final VoidCallback onFim;
  const BolhasDeSabao(this.b, this.onFim, {super.key});
  @override
  State<BolhasDeSabao> createState() => BolhasDeSabaoState();
}

class BolhasDeSabaoState extends PalcoState<BolhasDeSabao> {
  static const _total = 12;
  final _sorte = Random();

  /// Lugar de 0 a 1 e tamanho.
  @visibleForTesting
  final List<(Offset, double)> bolhas = [];
  final List<(Offset, double, double)> _estouros = [];
  double _proxima = 0, _pulo = -9;
  int _n = 0;

  @override
  void passo(double dt) {
    for (var i = 0; i < bolhas.length; i++) {
      final (o, r) = bolhas[i];
      bolhas[i] = (Offset(o.dx + sin(tempo * 1.5 + r * 90) * dt * .03, o.dy - dt * .13), r);
    }
    bolhas.removeWhere((b) => b.$1.dy < -.1);
    _estouros.removeWhere((x) => tempo - x.$3 > .35);
    if (_n < _total && bolhas.length < 6 && tempo > _proxima) {
      _proxima = tempo + .45;
      bolhas.add((Offset(.1 + _sorte.nextDouble() * .8, 1.05), .07 + _sorte.nextDouble() * .04));
    }
  }

  void _tocar(Offset o, Size s) {
    if (_n >= _total) return;
    for (var i = bolhas.length - 1; i >= 0; i--) {
      final (b, r) = bolhas[i];
      final c = Offset(b.dx * s.width, b.dy * s.height);
      if ((c - o).distance > r * s.shortestSide + 14) continue;
      bolhas.removeAt(i);
      _estouros.add((c, r * s.shortestSide, tempo));
      _n++;
      _pulo = tempo;
      Sfx.pop();
      if (_n == _total) {
        Sfx.coin();
        Conforto.acerto();
        brilhar('🫧');
        Future<void>.delayed(const Duration(milliseconds: 1100), () => mounted ? widget.onFim() : null);
      }
      return;
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Recado(tr(_n >= _total ? 'bic_que_legal' : 'bic_bolhas_dica')),
        Expanded(
          child: LayoutBuilder(builder: (_, b) {
            final s = b.biggest;
            return GestureDetector(
              key: const Key('bic_bolhas'),
              onTapDown: (d) => _tocar(d.localPosition, s),
              onPanUpdate: (d) => _tocar(d.localPosition, s),
              child: palco(widget.b, tempo - _pulo < .5 || _n >= _total ? poseFeliz(tempo) : parado, quintal: true, frente: (c, s) {
                for (final (o, r) in bolhas) {
                  final m = Offset(o.dx * s.width, o.dy * s.height), q = r * s.shortestSide;
                  c.drawCircle(m, q, Paint()..color = const Color(0x55FFFFFF));
                  c.drawCircle(
                      m,
                      q,
                      Paint()
                        ..style = PaintingStyle.stroke
                        ..strokeWidth = 3
                        ..shader = const SweepGradient(colors: [Color(0xFFFF9CC8), Color(0xFF9BE0FF), Color(0xFFFFE08A), Color(0xFFB3A8FB), Color(0xFFFF9CC8)]).createShader(Rect.fromCircle(center: m, radius: q)));
                  c.drawCircle(m - Offset(q * .35, q * .35), q * .17, Paint()..color = Colors.white);
                }
                for (final (m, r, q) in _estouros) {
                  final t = (tempo - q) / .35;
                  for (var i = 0; i < 8; i++) {
                    c.drawCircle(m + Offset.fromDirection(i * pi / 4, r * (1 + t * .6)), 4 * (1 - t), Paint()..color = Colors.white);
                  }
                }
              }),
            );
          }),
        ),
        _Contagem('🫧', _n, _total),
      ]);
}

class _Contagem extends StatelessWidget {
  final String icone;
  final int n, de;
  const _Contagem(this.icone, this.n, this.de);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text('$icone $n/$de', key: const Key('bic_conta'), style: fonte(22)),
      );
}
