import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../conforto.dart';
import '../../i18n.dart';
import 'desenho.dart';
import 'palco.dart';
import 'regras.dart';

/// Comer: três comidas, tocando nelas ou levando até a boca.
class HoraDeComer extends StatefulWidget {
  final Bichinhos b;
  final VoidCallback onFim;
  const HoraDeComer(this.b, this.onFim, {super.key});
  @override
  State<HoraDeComer> createState() => _HoraDeComerState();
}

class _HoraDeComerState extends PalcoState<HoraDeComer> {
  late final String _preferida = widget.b.filhote!.especie.gosta;
  late final List<String> _bandeja =
      shuffled([_preferida, ...shuffled([for (final c in comidas) if (c != _preferida) c]).take(3)]);
  int _comeu = 0;
  (String, double)? _mordendo; // comida e quando começou
  double _feliz = -9;

  void _dar(String c) {
    if (_mordendo != null || _comeu >= 3) return;
    Sfx.pop();
    setState(() => _mordendo = (c, tempo));
  }

  @override
  void passo(double dt) {
    final m = _mordendo;
    if (m == null || tempo - m.$2 < 1.1) return;
    _mordendo = null;
    _comeu++;
    if (m.$1 == _preferida) {
      Sfx.coin();
      brilhar('❤️');
      _feliz = tempo;
    } else {
      Sfx.ok();
    }
    if (_comeu == 3) Future<void>.delayed(const Duration(milliseconds: 900), () => mounted ? widget.onFim() : null);
  }

  @override
  Widget build(BuildContext context) {
    final m = _mordendo, t = m == null ? 0.0 : (tempo - m.$2) / 1.1;
    final pose = tempo - _feliz < .9
        ? poseFeliz(tempo)
        : m == null
            ? parado
            : Pose(cabeca: .1 * sin(t * 25), esquerdo: .9, direito: .9, altura: 1 + .03 * sin(t * 25));
    return Column(children: [
      Recado(tempo - _feliz < 1.6 ? tr('bic_adorou') : tr('bic_comer_dica', {'n': max(0, 3 - _comeu)})),
      Expanded(
        child: DragTarget<String>(
          onAcceptWithDetails: (d) => _dar(d.data),
          builder: (_, _, _) => palco(widget.b, pose, frente: (c, s) {
            if (m == null) return;
            final boca = rostoDoFilhote(s) + Offset(0, lugarDoFilhote(s).$2 * .75), vem = (t / .3).clamp(0.0, 1.0);
            emoji(c, m.$1, Offset.lerp(Offset(s.width / 2, s.height * 1.05), boca, vem)!, lugarDoFilhote(s).$2 * .8 * (1 - max(0, t - .3)));
          }),
        ),
      ),
      const SizedBox(height: 12),
      Row(spacing: 10, children: [
        for (final c in _bandeja)
          Expanded(
            child: Draggable<String>(
              data: c,
              feedback: Material(color: Colors.transparent, child: Text(c, style: const TextStyle(fontSize: 54))),
              child: BotaoFofo(
                key: Key('comida_$c'),
                somAoTocar: false,
                padding: const EdgeInsets.symmetric(vertical: 8),
                onTap: () => _dar(c),
                child: Center(child: FittedBox(child: Text(c, style: const TextStyle(fontSize: 38)))),
              ),
            ),
          ),
      ]),
    ]);
  }
}

/// Banho: esfregar até encher de espuma e depois enxaguar.
class HoraDoBanho extends StatefulWidget {
  final Bichinhos b;
  final VoidCallback onFim;
  const HoraDoBanho(this.b, this.onFim, {super.key});
  @override
  State<HoraDoBanho> createState() => _HoraDoBanhoState();
}

class _HoraDoBanhoState extends PalcoState<HoraDoBanho> {
  static const _quanta = 42;
  final List<(Offset, double)> _espuma = []; // em cabeças, a partir do pé
  final _sorte = Random();
  bool _enxaguar = false, _fim = false;
  Offset? _dedo;

  /// Cobre todo o caminho do dedo, mesmo quando ele anda depressa.
  void _passar(Offset o, Size s) {
    final de = _dedo ?? o, n = max(1, ((o - de).distance / 14).ceil());
    for (var i = 1; i <= n; i++) {
      _esfregar(Offset.lerp(de, o, i / n)!, s);
    }
  }

  void _esfregar(Offset o, Size s) {
    if (_fim) return;
    final (pe, e) = lugarDoFilhote(s);
    final q = (o - pe) / e;
    _dedo = o;
    if (!_enxaguar) {
      if (q.dx.abs() > 1.2 || q.dy > .1 || q.dy < -3.2) return;
      if (_espuma.any((b) => (b.$1 - q).distance < .22)) return;
      _espuma.add((q, .2 + _sorte.nextDouble() * .16));
      if (_espuma.length % 5 == 0) Sfx.pop();
      if (_espuma.length >= _quanta) {
        _enxaguar = true;
        Sfx.ok();
      }
    } else {
      final antes = _espuma.length;
      _espuma.removeWhere((b) => (b.$1.dx - q.dx).abs() < .45 && b.$1.dy > q.dy - .3);
      if (_espuma.length < antes) Sfx.pop();
      if (_espuma.isEmpty) {
        _fim = true;
        _dedo = null;
        Sfx.coin();
        brilhar('✨');
        Future<void>.delayed(const Duration(milliseconds: 1300), () => mounted ? widget.onFim() : null);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Recado(tr(_fim ? 'bic_cheiroso' : (_enxaguar ? 'bic_enxaguar' : 'bic_esfregar'))),
        Expanded(
          child: LayoutBuilder(builder: (_, b) {
            final s = b.biggest;
            return GestureDetector(
              key: const Key('bic_banho'),
              onPanStart: (d) => _passar(d.localPosition, s),
              onPanUpdate: (d) => _passar(d.localPosition, s),
              onPanEnd: (_) => _dedo = null,
              onTapDown: (d) => _passar(d.localPosition, s),
              onTapUp: (_) => _dedo = null,
              child: palco(widget.b, _fim ? poseFeliz(tempo) : Pose(esquerdo: .5, direito: .5, cabeca: .06 * sin(tempo * 3), olhos: _espuma.length > 14 ? 0 : 1), frente: (c, s) {
                final (pe, e) = lugarDoFilhote(s);
                for (final (o, r) in _espuma) {
                  c.drawCircle(pe + o * e + const Offset(0, 2), r * e, Paint()..color = const Color(0xFFCDE8F7));
                  c.drawCircle(pe + o * e, r * e, Paint()..color = Colors.white);
                  c.drawCircle(pe + (o - Offset(r * .3, r * .3)) * e, r * e * .22, Paint()..color = const Color(0xFFD5F0FF));
                }
                final d = _dedo;
                if (d == null) return;
                if (_enxaguar) {
                  final agua = Paint()
                    ..color = const Color(0xCC5DB7EE)
                    ..strokeWidth = 4
                    ..strokeCap = StrokeCap.round;
                  for (var i = -2; i <= 2; i++) {
                    for (var k = 0; k < 6; k++) {
                      final y = ((tempo * 2.2 + k / 6 + i * .13) % 1) * e * 2.4;
                      c.drawLine(d + Offset(i * e * .18, y + e * .3), d + Offset(i * e * .18, y + e * .3 + 9), agua);
                    }
                  }
                  emoji(c, '🚿', d, e * .9);
                } else {
                  emoji(c, '🧽', d, e * .8);
                }
              }),
            );
          }),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: LinearProgressIndicator(
            value: _fim ? 1 : (_enxaguar ? .5 + .5 * (1 - _espuma.length / _quanta) : .5 * _espuma.length / _quanta),
            minHeight: 16,
            color: const Color(0xFF5DB7EE),
            backgroundColor: Colors.white,
          ),
        ),
      ]);
}

/// Dormir: apagar a luz e fazer carinho até ele pegar no sono.
class HoraDeDormir extends StatefulWidget {
  final Bichinhos b;
  final VoidCallback onFim;
  const HoraDeDormir(this.b, this.onFim, {super.key});
  @override
  State<HoraDeDormir> createState() => _HoraDeDormirState();
}

class _HoraDeDormirState extends PalcoState<HoraDeDormir> {
  bool _apagou = false, _carinho = false;
  double _noite = 0, _sono = 0, _dormindo = 0;
  bool _acordou = false;

  @override
  void passo(double dt) {
    _noite = (_noite + (_apagou && !_acordou ? dt : -dt) * (Conforto.calmo ? 9 : 1.4)).clamp(0, 1);
    if (_acordou || !_apagou) return;
    if (_sono < 1) {
      if (_carinho) _sono = min(1, _sono + dt / 2.6);
      return;
    }
    _dormindo += dt;
    if (_dormindo > 3) {
      _acordou = true;
      Sfx.coin();
      brilhar('☀️', n: 3);
      Future<void>.delayed(const Duration(milliseconds: 1500), () => mounted ? widget.onFim() : null);
    }
  }

  void _mao(bool v) {
    if (v && !_apagou) return;
    _carinho = v;
  }

  @override
  Widget build(BuildContext context) {
    final dorme = _sono >= 1 && !_acordou;
    final pose = _acordou
        ? poseFeliz(tempo)
        : dorme
            ? Pose(giro: pi / 2 * min(1, _dormindo * 2), alto: -.15 * min(1, _dormindo * 2), altura: 1 + .02 * sin(tempo * 2), olhos: 0)
            : Pose(cabeca: .2 * _sono + .05 * sin(tempo), olhos: _sono > .5 || (_apagou && tempo % 2 < .3) ? 0 : 1, esquerdo: .1, direito: .1);
    return Column(children: [
      Recado(tr(_acordou ? 'bic_bom_dia' : (dorme ? 'bic_dormindo' : (_apagou ? 'bic_ninar' : 'bic_apagar')))),
      Expanded(
        child: Listener(
          key: const Key('bic_ninar'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => _mao(true),
          onPointerUp: (_) => _mao(false),
          onPointerCancel: (_) => _mao(false),
          child: palco(widget.b, pose, noite: _noite, frente: (c, s) {
            final (pe, e) = lugarDoFilhote(s);
            if (_noite > .5) {
              for (final (x, y) in const [(.4, .1), (.55, .2), (.7, .08), (.86, .18), (.93, .34)]) {
                emoji(c, '⭐', Offset(s.width * x, s.height * y), e * .22, opaco: .5 + .3 * sin(tempo * 2 + x * 9));
              }
            }
            if (_carinho && _sono < 1) emoji(c, '🤚', rostoDoFilhote(s) + Offset(sin(tempo * 6) * e * .4, -e * .9), e * .7);
            if (dorme) {
              for (var i = 0; i < 3; i++) {
                final t = (tempo * .5 + i / 3) % 1;
                emoji(c, '💤', pe + Offset(1.0 + t * .6, -1.2 - t * 1.6) * e, e * (.25 + t * .3), opaco: 1 - t);
              }
            }
          }),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 64,
        child: _apagou
            ? Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: LinearProgressIndicator(value: _sono, minHeight: 16, color: Cores.purple, backgroundColor: Colors.white),
                ),
              )
            : BotaoFofo(
                key: const Key('bic_luz'),
                cor: Cores.purple,
                sombra: Cores.purpleDark,
                onTap: () => setState(() => _apagou = true),
                child: Center(child: FittedBox(child: Text('💡 ${tr('bic_luz')}', style: fonte(20, color: Colors.white)))),
              ),
      ),
    ]);
  }
}
