import 'package:flutter_test/flutter_test.dart';
import 'package:jogos_da_julia/common.dart';

void main() {
  test('remove acentos para comparar letras da forca', () {
    expect(semAcento('MAÇÃ'), 'MACA');
    expect(semAcento('PÊSSEGO'), 'PESSEGO');
    expect(semAcento('JACARÉ'), 'JACARE');
  });
}
