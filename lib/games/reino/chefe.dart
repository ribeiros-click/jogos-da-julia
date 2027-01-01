import 'dart:math';
import 'dart:ui';

import 'regras.dart' show Arena;

/// O que os chefes jogam: bolas, pedras, gotas e ondinhas no chão.
class Tiro {
  double x, y, vx, vy;
  final double g, raio;
  Tiro(this.x, this.y, this.vx, this.vy, {this.g = 0, this.raio = 11});
  Rect get corpo => Rect.fromCircle(center: Offset(x, y), radius: raio - 2);
  Tiro copia() => Tiro(x, y, vx, vy, g: g, raio: raio);
}

enum Gesto { espera, prepara, rola, cava, flutua, pula, mergulha, tonto, levou, feliz }

/// Os seis chefes. Cada um ataca do seu jeito e depois fica tonto: é a hora de pular na cabeça.
class Chefe {
  final int mundo;
  final Arena a;
  double x, y, t = 0;
  int lado = -1, vida, ciclo = 0, _feitos = 0;
  Gesto gesto = Gesto.espera;
  double _deX = 0, _ateX = 0;
  List<Tiro> tiros = [];

  Chefe(this.mundo, this.a)
      : x = a.ate - 70,
        y = a.chao,
        vida = vidaCheia(mundo);

  static int vidaCheia(int mundo) => mundo == 5 ? 5 : 3;

  Chefe copia() => Chefe(mundo, a)
    ..x = x
    ..y = y
    ..t = t
    ..lado = lado
    ..vida = vida
    ..ciclo = ciclo
    .._feitos = _feitos
    ..gesto = gesto
    .._deX = _deX
    .._ateX = _ateX
    ..tiros = [for (final q in tiros) q.copia()];

  bool get tonto => gesto == Gesto.tonto;

  /// Debaixo da terra, contente ou acabando de levar um pulo: ninguém se machuca.
  bool get intocavel => gesto == Gesto.cava || gesto == Gesto.levou || gesto == Gesto.feliz || gesto == Gesto.espera;
  double get meia => 32;
  double get altura => gesto == Gesto.rola ? 58 : 62;
  Rect get corpo => Rect.fromLTRB(x - meia, y - altura, x + meia, y);

  /// Mais rápido a cada pulo que leva.
  double get pressa => 1 + (vidaCheia(mundo) - vida) * .16;

  void _vai(Gesto g) {
    gesto = g;
    t = 0;
    _feitos = 0;
    _deX = x;
  }

  void levar() {
    vida--;
    tiros.clear();
    _vai(vida == 0 ? Gesto.feliz : Gesto.levou);
  }

  /// A Nuvem Ranzinza usa os golpes dos outros, um de cada vez.
  Gesto get _golpe => switch (mundo) {
        0 => Gesto.rola,
        1 => Gesto.cava,
        2 => Gesto.flutua,
        3 => Gesto.pula,
        4 => Gesto.mergulha,
        _ => const [Gesto.flutua, Gesto.pula, Gesto.mergulha][ciclo % 3],
      };

  /// Um instante do chefe. Devolve true quando ele bate no chão ou na parede.
  bool passo(double dt, double px) {
    t += dt;
    for (final q in tiros) {
      q
        ..x += q.vx * dt
        ..y += q.vy * dt
        ..vy += q.g * dt;
    }
    tiros.removeWhere((q) => q.y > a.chao + 6 || q.x < a.de - 20 || q.x > a.ate + 20);
    final esq = a.de + 50, dir = a.ate - 50, voo = a.chao - 165;
    double perto(double v) => v.clamp(esq, dir);
    switch (gesto) {
      case Gesto.espera:
        if (t > .9) _vai(Gesto.prepara);
      case Gesto.prepara:
        lado = px < x ? -1 : 1;
        if (t > .75 / pressa) _vai(_golpe);
      case Gesto.rola:
        x += lado * 235 * pressa * dt;
        if (x <= esq || x >= dir) {
          x = perto(x);
          _vai(Gesto.tonto);
          return true;
        }
      case Gesto.cava:
        // a terra mexe onde ele vai sair; no fim do tempo ele já não muda de lugar
        if (t < 1.0 / pressa) x += (perto(px) - x) * min(1, dt * 5);
        if (t > 1.55 / pressa) {
          if (vida < 3) {
            for (final v in const [-1, 1]) {
              tiros.add(Tiro(x + v * 20, a.chao - 50, v * 120, -330, g: 800));
            }
          }
          _vai(Gesto.tonto);
          return true;
        }
      case Gesto.flutua:
        y = max(voo, a.chao - 62 - t * 320) + sin(t * 4) * 6;
        x = perto(_deX + (px - _deX) * min(1, t / 2.4) + sin(t * 1.7) * 70);
        final vez = 1.0 + _feitos * .62 / pressa;
        if (_feitos < 3 + (mundo == 5 ? 1 : 0) && t > vez) {
          _feitos++;
          mundo == 5 ? tiros.add(Tiro(x, y, 0, 40, g: 420)) : tiros.add(Tiro(x, y - 20, (px - x).clamp(-190, 190) * .9, -120, g: 620));
        }
        if (t > 1.3 + 4 * .62 / pressa) {
          _vai(Gesto.tonto);
          return true;
        }
      case Gesto.pula:
        const dura = .95;
        final k = (t * pressa / dura).clamp(0.0, 1.0);
        if (t <= dt * 1.5) _ateX = perto(x + (px - x).clamp(-190, 190));
        x = _deX + (_ateX - _deX) * k;
        y = a.chao - 150 * 4 * k * (1 - k);
        if (k >= 1) {
          y = a.chao;
          for (final v in const [-1, 1]) {
            tiros.add(Tiro(x + v * 34, a.chao - 10, v * 165, 0, raio: 12));
          }
          final n = _feitos + 1;
          _vai(n >= 3 ? Gesto.tonto : Gesto.pula);
          if (n < 3) _feitos = n;
          return true;
        }
      case Gesto.mergulha:
        if (t < 1.25) {
          final k = min(1.0, t / .8);
          y = a.chao - 165 * k;
          x += (perto(px + (px < (esq + dir) / 2 ? 150 : -150)) - x) * min(1, dt * 3);
          _ateX = perto(2 * px - x);
          _deX = x;
        } else {
          final k = ((t - 1.25) * 1.25 * pressa).clamp(0.0, 1.0);
          x = _deX + (_ateX - _deX) * k;
          y = a.chao - 165 * pow(1 - 2 * k, 2);
          lado = _ateX < _deX ? -1 : 1;
          if (k >= .98) {
            // cansou: pousa no chão
            _vai(Gesto.tonto);
            return true;
          }
        }
      case Gesto.tonto:
        y += (a.chao - y) * min(1, dt * 11);
        if (t > 2.3 - vidaPerdida * .12) {
          ciclo++;
          _vai(Gesto.prepara);
        }
      case Gesto.levou:
        y += (a.chao - y) * min(1, dt * 11);
        if (t > 1) {
          ciclo++;
          _vai(Gesto.prepara);
        }
      case Gesto.feliz:
    }
    return false;
  }

  int get vidaPerdida => vidaCheia(mundo) - vida;
}
