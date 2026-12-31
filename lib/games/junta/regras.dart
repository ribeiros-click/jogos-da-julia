import 'dart:convert';
import 'dart:math';

import '../blocos/regras.dart' show Sorteio;

/// Do menor para o maior. Dois iguais viram o próximo.
const raios = [.42, .6, .78, .96, 1.18, 1.42, 1.68, 1.98, 2.28, 2.62, 3.0];
const baleia = 10, soltaveis = 5;
const pontosDe = [1, 3, 6, 10, 15, 21, 28, 36, 45, 55, 66];
const pontosDasBaleias = 100;

enum Modo { calmo, normal, dia, disputa }

class Bicho {
  final int tipo;
  double x, y, ang, r, vx = 0, vy = 0, giro = 0;
  double idade = 0, acima = 0; // segundos de vida e acima da linha
  double _ax = 0, _ay = 0, _aa = 0; // de onde saiu neste passo
  bool _foi = false;
  Bicho(this.tipo, this.x, this.y, {this.ang = 0, double? r}) : r = r ?? raios[tipo];
  double get inteiro => raios[tipo];
}

/// Dois bichos que viraram [tipo]; null é a festa das duas baleias.
class Uniao {
  final double x, y;
  final int? tipo;
  final int pontos, cadeia;
  const Uniao(this.x, this.y, this.tipo, this.pontos, this.cadeia);
}

class _Toque {
  final Bicho a;
  final Bicho? b; // null é a parede ou o chão
  final double nx, ny, batida;
  _Toque(this.a, this.b, this.nx, this.ny, this.batida);
}

/// A caixa, os bichos que rolam e os pontos. Sem tela, para dar para testar.
///
/// O tempo anda em passinhos fixos: a mesma partida dá o mesmo resultado em
/// celulares lentos e rápidos.
class JuntaBichinhos {
  static const passo = 1 / 480, _gravidade = 30.0, _atrito = .35, _pulo = .2, espera = .5;

  final Modo modo;
  final int semente;
  final List<Bicho> bichos = [];
  final List<Uniao> unioes = []; // a tela lê e esvazia
  int pontos = 0, soltos = 0, maior = 0, sacudidas = 3, trocas = 3;
  double _sobra = 0, _desde = 1, _ultima = -9, _tempo = 0;
  int _cadeia = 0;
  bool encheu = false;

  JuntaBichinhos(this.modo, this.semente);

  double get largura => modo == Modo.calmo ? 11.5 : 10;
  double get altura => modo == Modo.calmo ? 14 : 12.5;

  /// Na disputa cada um solta a mesma quantidade, na mesma ordem.
  int? get limite => modo == Modo.disputa ? 40 : null;
  int? get faltam => limite == null ? null : limite! - soltos;

  bool get acabou => encheu || (faltam == 0 && _desde > 3 && _tempo - _ultima > 1.5);
  bool get podeSoltar => !encheu && _desde >= espera && faltam != 0;

  int _sorteado(int k) => Sorteio(semente * 97 + k * 7919).ate(k < 3 ? 2 : soltaveis);
  int _naFila(int k) => _trocados[k] ?? _sorteado(k);
  final Map<int, int> _trocados = {};

  int get atual => _naFila(soltos);
  int get proximo => _naFila(soltos + 1);

  /// Uma estrela na raposa, duas no panda e três no leão; na caixa maior, um bicho a mais.
  int get estrelas => (maior - (modo == Modo.calmo ? 6 : 5)).clamp(0, 3);

  double prender(double x, int tipo) => x.clamp(raios[tipo], largura - raios[tipo]).toDouble();

  bool soltar(double x) {
    if (!podeSoltar) return false;
    final t = atual;
    // um tiquinho de lado, para não ficarem equilibrados um em cima do outro
    final lado = (Sorteio(semente + soltos * 31).ate(21) - 10) / 1000;
    bichos.add(Bicho(t, prender(x + lado, t), -raios[t] - .3));
    maior = max(maior, t);
    soltos++;
    _desde = 0;
    return true;
  }

  bool trocar() {
    if (trocas == 0 || encheu || faltam == 0 || faltam == 1 || atual == proximo) return false;
    final a = atual, b = proximo;
    _trocados[soltos] = b;
    _trocados[soltos + 1] = a;
    trocas--;
    return true;
  }

  bool sacudir() {
    if (sacudidas == 0 || encheu || bichos.isEmpty) return false;
    final s = Sorteio(semente + soltos * 13 + sacudidas);
    for (final b in bichos) {
      b.vx += (s.ate(200) - 100) / 11;
      b.vy -= 4 + s.ate(70) / 10;
      b.giro += (s.ate(200) - 100) / 25;
    }
    sacudidas--;
    return true;
  }

  /// O quanto falta de tempo para acabar: 0 tranquilo, 1 acabou.
  double get perigo => bichos.fold(0.0, (m, b) => max(m, b.acima / _paciencia)).clamp(0, 1).toDouble();
  double get _paciencia => modo == Modo.calmo ? 3.5 : 2.5;

  void andar(double dt) {
    _sobra += min(dt, .05);
    while (_sobra >= passo && !acabou) {
      _sobra -= passo;
      _umPasso();
    }
  }

  void _umPasso() {
    const h = passo;
    _tempo += h;
    _desde += h;
    final toques = <_Toque>[], juntar = <(Bicho, Bicho)>[];
    for (final b in bichos) {
      b.idade += h;
      if (b.r < b.inteiro) b.r = min(b.inteiro, b.r + b.inteiro * 2.2 * h); // cresce aos poucos
      b.vy += _gravidade * h;
      b
        .._ax = b.x
        .._ay = b.y
        .._aa = b.ang
        ..x += b.vx * h
        ..y += b.vy * h
        ..ang += b.giro * h;
    }
    for (var i = 0; i < bichos.length; i++) {
      final a = bichos[i];
      for (var k = i + 1; k < bichos.length; k++) {
        final b = bichos[k];
        final dx = b.x - a.x, dy = b.y - a.y, soma = a.r + b.r;
        if (dx.abs() > soma + .03 || dy.abs() > soma + .03) continue;
        final d2 = dx * dx + dy * dy;
        if (d2 >= (soma + .02) * (soma + .02)) continue;
        if (a.tipo == b.tipo) juntar.add((a, b));
        final d = sqrt(d2);
        if (d >= soma) continue;
        d < 1e-6 ? _empurrar(a, b, 0, 1, soma, toques) : _empurrar(a, b, dx / d, dy / d, soma - d, toques);
      }
    }
    for (final a in bichos) {
      if (a.y + a.r > altura) _empurrar(a, null, 0, 1, a.y + a.r - altura, toques);
      if (a.x - a.r < 0) _empurrar(a, null, -1, 0, a.r - a.x, toques);
      if (a.x + a.r > largura) _empurrar(a, null, 1, 0, a.x + a.r - largura, toques);
    }
    for (final b in bichos) {
      b
        ..vx = (b.x - b._ax) / h * (1 - .3 * h)
        ..vy = (b.y - b._ay) / h * (1 - .1 * h)
        ..giro = (b.ang - b._aa) / h * (1 - 1.2 * h);
    }
    for (final t in toques) {
      if (t.batida < 3) continue;
      final a = t.a, b = t.b, wa = 1 / a.inteiro, wb = b == null ? 0.0 : 1 / b.inteiro;
      final vn = ((b?.vx ?? 0) - a.vx) * t.nx + ((b?.vy ?? 0) - a.vy) * t.ny;
      final f = max(0.0, t.batida * _pulo - vn) / (wa + wb);
      a
        ..vx -= t.nx * f * wa
        ..vy -= t.ny * f * wa;
      b
        ?..vx += t.nx * f * wb
        ..vy += t.ny * f * wb;
    }
    juntar.forEach(_juntar);
    bichos.removeWhere((b) => b._foi);
    for (final b in bichos) {
      b.acima = b.idade > 1 && b.y - b.r < 0 ? b.acima + h : 0;
      if (b.acima > _paciencia) encheu = true;
    }
  }

  /// Afasta [a] de [b] (ou da parede). (nx, ny) aponta de [a] para o outro.
  void _empurrar(Bicho a, Bicho? b, double nx, double ny, double dentro, List<_Toque> toques) {
    // o peso cresce devagar com o tamanho, para o pequeno não ser esmagado
    final wa = 1 / a.inteiro, wb = b == null ? 0.0 : 1 / b.inteiro, w = wa + wb;
    final chegou = (a.x - a._ax - (b == null ? 0 : b.x - b._ax)) * nx + (a.y - a._ay - (b == null ? 0 : b.y - b._ay)) * ny;
    // desfaz a chegada e tira a sobra devagar: ninguém é arremessado
    final f = min(dentro, max(0.0, chegou) + .004) / w;
    a
      ..x -= nx * f * wa
      ..y -= ny * f * wa;
    b
      ?..x += nx * f * wb
      ..y += ny * f * wb;
    // atrito: faz rolar em vez de escorregar
    final tx = -ny, ty = nx;
    var rel = (a.x - a._ax) * tx + (a.y - a._ay) * ty + (a.ang - a._aa) * a.r;
    if (b != null) rel -= (b.x - b._ax) * tx + (b.y - b._ay) * ty - (b.ang - b._aa) * b.r;
    final g = (-rel / (3 * w)).clamp(-_atrito * f, _atrito * f);
    a
      ..x += tx * g * wa
      ..y += ty * g * wa
      ..ang += 2 * g * wa / a.r;
    b
      ?..x -= tx * g * wb
      ..y -= ty * g * wb
      ..ang += 2 * g * wb / b.r;
    toques.add(_Toque(a, b, nx, ny, chegou / passo));
  }

  void _juntar((Bicho, Bicho) par) {
    final (a, b) = par;
    if (a._foi || b._foi) return;
    a._foi = b._foi = true;
    _cadeia = _tempo - _ultima < .9 ? _cadeia + 1 : 1;
    _ultima = _tempo;
    final x = (a.x + b.x) / 2, y = (a.y + b.y) / 2, festa = a.tipo == baleia;
    final novo = festa ? null : a.tipo + 1;
    final p = (festa ? pontosDasBaleias : pontosDe[novo!]) + (_cadeia - 1) * 5;
    pontos += p;
    unioes.add(Uniao(x, y, novo, p, _cadeia));
    if (novo == null) return;
    maior = max(maior, novo);
    bichos.add(Bicho(novo, prender(x, novo), y, ang: (a.ang + b.ang) / 2, r: a.r)
      ..vx = (a.vx + b.vx) / 2
      ..vy = (a.vy + b.vy) / 2
      ..idade = .5);
  }

  // ----- guardar para continuar depois -----

  String get texto => jsonEncode({
        'm': modo.name,
        's': semente,
        'p': pontos,
        'n': soltos,
        'g': maior,
        'q': sacudidas,
        't': trocas,
        'f': [atual, proximo],
        'b': [for (final b in bichos) [b.tipo, _c(b.x), _c(b.y), _c(b.ang)]],
      });

  static double _c(double v) => (v * 1000).round() / 1000;

  static JuntaBichinhos? deTexto(String? s) {
    try {
      final d = jsonDecode(s ?? '') as Map<String, dynamic>;
      int n(String k, int ate) => (d[k] as int).clamp(0, ate);
      final j = JuntaBichinhos(Modo.values.byName(d['m'] as String), d['s'] as int)
        ..pontos = n('p', 1 << 40)
        ..soltos = n('n', 1 << 30)
        ..maior = n('g', baleia)
        ..sacudidas = n('q', 3)
        ..trocas = n('t', 3);
      final f = d['f'] as List;
      for (var i = 0; i < 2; i++) {
        j._trocados[j.soltos + i] = (f[i] as int).clamp(0, soltaveis - 1);
      }
      for (final b in (d['b'] as List).take(200)) {
        final l = b as List, t = l[0] as int;
        if (t < 0 || t > baleia) return null;
        final x = (l[1] as num).toDouble(), y = (l[2] as num).toDouble();
        if (!x.isFinite || !y.isFinite) return null;
        j.bichos.add(Bicho(t, j.prender(x, t), min(y, j.altura - raios[t]), ang: (l[3] as num).toDouble()));
      }
      return j;
    } catch (_) {
      return null; // nada guardado ou dados estragados
    }
  }
}
