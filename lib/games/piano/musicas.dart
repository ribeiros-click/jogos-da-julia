import 'dart:math';

const totalTeclas = 8; // dó ré mi fá sol lá si dó
const metaNotas = 12; // a melodia mais longa do "Repita"

/// Músicas de domínio público, com as notas de 0 (dó) a 7 (dó de cima).
const musicas = <String, List<int>>{
  'brilha': [
    0, 0, 4, 4, 5, 5, 4, 3, 3, 2, 2, 1, 1, 0, //
    4, 4, 3, 3, 2, 2, 1, 4, 4, 3, 3, 2, 2, 1, //
    0, 0, 4, 4, 5, 5, 4, 3, 3, 2, 2, 1, 1, 0,
  ],
  'alegria': [
    2, 2, 3, 4, 4, 3, 2, 1, 0, 0, 1, 2, 2, 1, 1, //
    2, 2, 3, 4, 4, 3, 2, 1, 0, 0, 1, 2, 1, 0, 0,
  ],
  // O sol grave do final ("din, den, don") virou o sol de cima, que cabe nas teclas.
  'jacques': [
    0, 1, 2, 0, 0, 1, 2, 0, 2, 3, 4, 2, 3, 4, //
    4, 5, 4, 3, 2, 0, 4, 5, 4, 3, 2, 0, 0, 4, 0, 0, 4, 0,
  ],
  'jingle': [
    2, 2, 2, 2, 2, 2, 2, 4, 0, 1, 2, 3, 3, 3, 3, 3, 2, 2, 2, 2, 1, 1, 2, 1, 4, //
    2, 2, 2, 2, 2, 2, 2, 4, 0, 1, 2, 3, 3, 3, 3, 3, 2, 2, 2, 4, 4, 3, 1, 0,
  ],
};

/// Próxima nota de uma melodia inventada: anda perto da anterior, para soar
/// bonito, e nunca repete a mesma três vezes.
int proximaNota(List<int> melodia, Random rng) {
  if (melodia.isEmpty) return const [0, 2, 4][rng.nextInt(3)];
  final u = melodia.last;
  final repetiu = melodia.length > 1 && melodia[melodia.length - 2] == u;
  final op = [
    for (var d = -2; d <= 2; d++)
      if (u + d >= 0 && u + d < totalTeclas && !(d == 0 && repetiu)) u + d,
  ];
  return op[rng.nextInt(op.length)];
}

/// Estrelas do "Repita", pela maior melodia repetida.
int estrelasMelodia(int notas) => notas >= metaNotas ? 3 : notas >= 8 ? 2 : notas >= 5 ? 1 : 0;

/// Estrelas da música, pelos toques fora do caminho.
int estrelasMusica(int erros) => erros <= 2 ? 3 : erros <= 8 ? 2 : 1;
