import 'package:flutter_test/flutter_test.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/statuts.dart';

void main() {
  test('formatDistance', () {
    expect(formatDistance(800), '800 m');
    expect(formatDistance(1400), '1,4 km');
  });

  test('formatChrono', () => expect(formatChrono(125), '02:05'));

  test('pluriel', () {
    expect(pluriel(1, 'envoi'), '1 envoi');
    expect(pluriel(2, 'envoi'), '2 envois');
  });

  test('Statuts.lire tolère les variantes', () {
    expect(Statuts.lire('en_cours'), StatutVue.enCours);
    expect(Statuts.lire('En cours'), StatutVue.enCours);
    expect(Statuts.lire('résolu'), StatutVue.resolu);
    expect(Statuts.lire('nouveau'), StatutVue.nouveau);
  });
}
