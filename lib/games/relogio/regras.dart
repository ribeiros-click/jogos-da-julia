import 'dart:math';

import '../../i18n.dart';

/// De quanto em quanto o ponteiro grande anda; 60 quer dizer que ele fica parado.
enum NivelRelogio {
  cheias(60),
  meias(30),
  cinco(5);

  final int passo;
  const NivelRelogio(this.passo);
}

const viagensPorPartida = 6;

/// A volta do relógio, em minutos. As horas são guardadas de 0 a 719.
const volta = 720;

List<int> novasHoras(NivelRelogio nivel, Random r) {
  final horas = [for (var h = 0; h < 12; h++) h]..shuffle(r);
  final minutos = switch (nivel) {
    NivelRelogio.cheias => List.filled(viagensPorPartida, 0),
    NivelRelogio.meias => [0, 0, 30, 30, 30, 30]..shuffle(r),
    NivelRelogio.cinco => [for (var m = 5; m < 60; m += 5) m]..shuffle(r),
  };
  return [for (var i = 0; i < viagensPorPartida; i++) horas[i] * 60 + minutos[i]];
}

int estrelasRelogio(int dePrimeira) => dePrimeira >= viagensPorPartida ? 3 : (dePrimeira >= 4 ? 2 : 1);

/// "7:05", como num relógio digital.
String digital(int t) => '${t ~/ 60 == 0 ? 12 : t ~/ 60}:${'${t % 60}'.padLeft(2, '0')}';

const _horas = {
  Idioma.pt: ['doze', 'uma', 'duas', 'três', 'quatro', 'cinco', 'seis', 'sete', 'oito', 'nove', 'dez', 'onze'],
  Idioma.en: ['twelve', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven'],
  Idioma.es: ['las doce', 'la una', 'las dos', 'las tres', 'las cuatro', 'las cinco', 'las seis', 'las siete', 'las ocho', 'las nueve', 'las diez', 'las once'],
  Idioma.it: ['le dodici', "l'una", 'le due', 'le tre', 'le quattro', 'le cinque', 'le sei', 'le sette', 'le otto', 'le nove', 'le dieci', 'le undici'],
  Idioma.zh: ['十二点', '一点', '两点', '三点', '四点', '五点', '六点', '七点', '八点', '九点', '十点', '十一点'],
};

/// De 5 em 5 minutos, a partir do 5.
const _minutos = {
  Idioma.pt: ['cinco', 'dez', 'quinze', 'vinte', 'vinte e cinco', 'meia', 'trinta e cinco', 'quarenta', 'quarenta e cinco', 'cinquenta', 'cinquenta e cinco'],
  Idioma.en: ['oh five', 'ten', 'fifteen', 'twenty', 'twenty-five', '', 'thirty-five', 'forty', 'forty-five', 'fifty', 'fifty-five'],
  Idioma.es: ['cinco', 'diez', 'cuarto', 'veinte', 'veinticinco', 'media', 'treinta y cinco', 'cuarenta', 'cuarenta y cinco', 'cincuenta', 'cincuenta y cinco'],
  Idioma.it: ['cinque', 'dieci', 'un quarto', 'venti', 'venticinque', 'mezza', 'trentacinque', 'quaranta', 'quarantacinque', 'cinquanta', 'cinquantacinque'],
  Idioma.zh: ['零五分', '十分', '十五分', '二十分', '二十五分', '半', '三十五分', '四十分', '四十五分', '五十分', '五十五分'],
};

/// A hora do jeito que a gente fala: "sete e meia".
String porExtenso(int t) {
  final h = _horas[idioma]![t ~/ 60], m = t % 60;
  if (m == 0) {
    return switch (idioma) {
      Idioma.pt => '$h ${t ~/ 60 == 1 ? 'hora' : 'horas'}',
      Idioma.en => "$h o'clock",
      Idioma.es => '$h en punto',
      Idioma.it => '$h in punto',
      Idioma.zh => h,
    };
  }
  final x = _minutos[idioma]![m ~/ 5 - 1];
  return switch (idioma) {
    Idioma.pt => '$h e $x',
    Idioma.en => m == 30 ? 'half past $h' : '$h $x',
    Idioma.es => '$h y $x',
    Idioma.it => '$h e $x',
    Idioma.zh => '$h$x',
  };
}
