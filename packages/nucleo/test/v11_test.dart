import 'package:nucleo/nucleo.dart';
import 'package:test/test.dart';

import 'fakes.dart';

void main() {
  group('escalarIngrediente', () {
    test('escala enteros, decimales y fracciones', () {
      expect(escalarIngrediente('400 g de lentejas', 0.5), '200 g de lentejas');
      expect(escalarIngrediente('1,5 kg de patatas', 2), '3 kg de patatas');
      expect(escalarIngrediente('3 huevos', 0.5), '1,5 huevos');
      expect(escalarIngrediente('1/2 vaso de vino', 2), '1 vaso de vino');
      expect(escalarIngrediente('½ cebolla', 3), '1,5 cebolla');
      expect(escalarIngrediente('2.5 l de agua', 1), '2.5 l de agua');
      expect(escalarIngrediente('8 dientes de ajo', 1.5), '12 dientes de ajo');
    });

    test('deja igual las líneas sin cantidad o con fracción inválida', () {
      expect(escalarIngrediente('Sal', 2), 'Sal');
      expect(escalarIngrediente('Aceite de oliva', 0.5), 'Aceite de oliva');
      expect(escalarIngrediente('1/0 raro', 2), '1/0 raro');
    });
  });

  group('Pesos.conDias', () {
    test('cambia solo las ventanas', () {
      final p = Pesos.porDefecto.conDias(plato: 14, grupo: 0);
      expect(p.diasPlatoReciente, 14);
      expect(p.diasGrupoRepetido, 0);
      expect(p.platoReciente, Pesos.porDefecto.platoReciente);
      expect(
        p.dietaRelajadaIncumplida,
        Pesos.porDefecto.dietaRelajadaIncumplida,
      );
    });

    test('rechaza valores fuera de rango', () {
      expect(
        () => Pesos.porDefecto.conDias(plato: 31, grupo: 2),
        throwsA(isA<ErrorDominio>()),
      );
      expect(
        () => Pesos.porDefecto.conDias(plato: 7, grupo: -1),
        throwsA(isA<ErrorDominio>()),
      );
    });
  });

  group('dietas con fechas', () {
    final lunes = Dia(2026, 12, 7);
    final domingo = Dia(2026, 12, 13);

    test('vigenteEn respeta los extremos y los abiertos', () {
      final d = Dieta(tipo: TipoDieta.vegana, desde: lunes, hasta: domingo);
      expect(d.vigenteEn(lunes), isTrue);
      expect(d.vigenteEn(domingo), isTrue);
      expect(d.vigenteEn(lunes.sumar(-1)), isFalse);
      expect(d.vigenteEn(domingo.sumar(1)), isFalse);
      expect(
        Dieta(tipo: TipoDieta.vegana, desde: lunes).vigenteEn(Dia(2030, 1, 1)),
        isTrue,
      );
      expect(Dieta(tipo: TipoDieta.vegana).vigenteEn(lunes), isTrue);
      expect(
        Dieta(tipo: TipoDieta.vegana, desde: lunes),
        isNot(Dieta(tipo: TipoDieta.vegana)),
      );
    });

    test('no puede terminar antes de empezar', () {
      expect(
        () => Dieta(tipo: TipoDieta.vegana, desde: domingo, hasta: lunes),
        throwsA(isA<ErrorDominio>()),
      );
    });

    test('fuera de fechas no filtra al proponer ni al apuntar', () async {
      final comensales = MemoriaComensales();
      final recetas = MemoriaRecetas();
      final comidas = MemoriaComidas();
      await comensales.guardar(
        Comensal(
          id: 0,
          nombre: 'Ana',
          dietas: [
            Dieta(
              tipo: TipoDieta.vegetariana,
              desde: Dia(2026, 12, 1),
              hasta: Dia(2026, 12, 10),
            ),
          ],
        ),
      );
      final carne = await recetas.guardar(receta(0, grupo: GrupoPlato.carne));
      Future<ResultadoPropuestas> pedir(DateTime ahora) => PedirPropuestas(
        reloj: RelojFijo(ahora),
        comensales: comensales,
        recetas: recetas,
        gustos: MemoriaGustos(),
        comidas: comidas,
      )(presentes: {1});
      expect((await pedir(DateTime(2026, 12, 9, 13))).propuestas, isEmpty);
      expect(
        (await pedir(DateTime(2026, 12, 11, 13))).propuestas,
        hasLength(1),
      );

      final apuntar = RegistrarComida(
        comensales: comensales,
        recetas: recetas,
        comidas: comidas,
      );
      await expectLater(
        apuntar(
          dia: Dia(2026, 12, 9),
          momento: Momento.comida,
          recetaId: carne.id,
          presentes: {1},
        ),
        throwsA(isA<ErrorDominio>()),
      );
      await apuntar(
        dia: Dia(2026, 12, 11),
        momento: Momento.comida,
        recetaId: carne.id,
        presentes: {1},
      );
    });
  });
}
