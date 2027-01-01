import 'dart:math';
import 'dart:ui';

/// O desenho de cada truque, do começo ao fim do dedo, numa caixa de 0 a 1.
final List<List<Offset>> desenhosTruque = [
  const [Offset(.5, 1), Offset(.5, 0)], // pular
  const [Offset(.5, 0), Offset(.5, 1)], // sentar
  const [Offset(0, .5), Offset(1, .5)], // dar a pata
  [for (var i = 0; i <= 24; i++) Offset(.5 - .5 * cos(i * pi / 24), .75 - .5 * sin(i * pi / 24))], // rolar: arco
  [for (var i = 0; i <= 36; i++) Offset(.5 + .5 * sin(i * pi / 18), .5 - .5 * cos(i * pi / 18))], // girar: círculo
  [for (var i = 0; i <= 36; i++) Offset(i / 36, .5 - .22 * sin(i * pi / 9))], // acenar: onda
  const [Offset(0, 0), Offset(.25, 1), Offset(.5, 0), Offset(.75, 1), Offset(1, 0)], // dançar: zigue-zague
  const [Offset(0, 0), Offset(.5, 1), Offset(1, 0)], // deitar: V
  const [Offset(0, 1), Offset(0, 0), Offset(1, 0)], // cumprimentar: canto
  const [Offset(.5, 0), Offset(1, 1), Offset(0, 1), Offset(.5, 0)], // equilibrar: triângulo
  const [Offset(0, 0), Offset(1, 0), Offset(0, 1), Offset(1, 1)], // mágica: Z
  [
    for (var i = 0; i <= 40; i++) // beijinho: coração
      () {
        final a = i * pi / 20, s = sin(a);
        return Offset(.5 + .5 * s * s * s, .45 - (13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)) / 32);
      }(),
  ],
];

const _pontos = 32;

/// O mesmo traço com pontos a distâncias iguais.
List<Offset> _espacar(List<Offset> t) {
  var total = 0.0;
  for (var i = 1; i < t.length; i++) {
    total += (t[i] - t[i - 1]).distance;
  }
  final passo = total / (_pontos - 1), r = [t.first];
  if (total == 0) return List.filled(_pontos, t.first);
  var sobra = 0.0;
  for (var i = 1; i < t.length; i++) {
    final a = t[i - 1], d = (t[i] - a).distance;
    if (d == 0) continue;
    var x = passo - sobra;
    while (x <= d + 1e-9 && r.length < _pontos) {
      r.add(a + (t[i] - a) * (x / d));
      x += passo;
    }
    sobra = d - (x - passo);
  }
  while (r.length < _pontos) {
    r.add(t.last);
  }
  return r;
}

/// Centro no zero e o lado maior valendo 1.
List<Offset> _normalizar(List<Offset> t) {
  final p = _espacar(t);
  var c = Offset.zero;
  var a = p.first, b = p.first;
  for (final o in p) {
    c += o;
    a = Offset(min(a.dx, o.dx), min(a.dy, o.dy));
    b = Offset(max(b.dx, o.dx), max(b.dy, o.dy));
  }
  c = c / _pontos.toDouble();
  final lado = max(max(b.dx - a.dx, b.dy - a.dy), 1e-6);
  return [for (final o in p) (o - c) / lado];
}

double _media(List<Offset> a, List<Offset> b) {
  var s = 0.0;
  for (var i = 0; i < _pontos; i++) {
    s += (a[i] - b[i]).distance;
  }
  return s / _pontos;
}

final _modelos = [for (final d in desenhosTruque) _normalizar(d)];

/// Formas fechadas podem começar em qualquer ponto; menos as retas, tanto faz o sentido.
const _fechadas = {4, 9, 11}, _comSentido = {0, 1};

/// O quanto o [traco] foge do desenho do truque [i]: 0 é igual.
double diferenca(List<Offset> traco, int i) {
  final t = _normalizar(traco), m = _modelos[i];
  var melhor = _media(t, m);
  final voltas = _fechadas.contains(i) ? [for (var k = 0; k < _pontos; k += 2) k] : [0];
  for (final k in voltas) {
    final g = [for (var j = 0; j < _pontos; j++) t[(j + k) % _pontos]];
    melhor = min(melhor, _media(g, m));
    if (!_comSentido.contains(i)) melhor = min(melhor, _media(g.reversed.toList(), m));
  }
  return melhor;
}

const _tolerancia = .2;

/// Se o traço vale como o truque [i]. Criança desenha torto: a folga é grande,
/// mas outro desenho bem mais parecido não passa.
bool acertou(List<Offset> traco, int i) {
  if (_curto(traco)) return false;
  final d = diferenca(traco, i);
  if (d > _tolerancia) return false;
  for (var k = 0; k < _modelos.length; k++) {
    if (k != i && diferenca(traco, k) < d - .025) return false;
  }
  return true;
}

/// Qual dos [truques] é este traço, ou null.
int? reconhecer(List<Offset> traco, Iterable<int> truques) {
  if (_curto(traco)) return null;
  int? melhor;
  var d = _tolerancia;
  for (final i in truques) {
    final x = diferenca(traco, i);
    if (x < d) (melhor, d) = (i, x);
  }
  return melhor;
}

bool _curto(List<Offset> t) {
  if (t.length < 2) return true;
  var a = t.first, b = t.first;
  for (final o in t) {
    a = Offset(min(a.dx, o.dx), min(a.dy, o.dy));
    b = Offset(max(b.dx, o.dx), max(b.dy, o.dy));
  }
  return max(b.dx - a.dx, b.dy - a.dy) < 40;
}
