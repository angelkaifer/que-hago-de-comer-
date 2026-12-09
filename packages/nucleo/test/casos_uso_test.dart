import 'package:nucleo/nucleo.dart';
import 'package:test/test.dart';

import 'fakes.dart';

void main() {
  late MemoriaComensales comensales;
  late MemoriaRecetas recetas;
  late MemoriaGustos gustos;
  late MemoriaComidas comidas;
  late RelojFijo reloj;

  setUp(() async {
    comensales = MemoriaComensales();
    recetas = MemoriaRecetas();
    gustos = MemoriaGustos();
    comidas = MemoriaComidas();
    reloj = RelojFijo(DateTime(2026, 12, 11, 13));
    await comensales.guardar(Comensal(id: 0, nombre: 'Carmen'));
    await comensales.guardar(
      Comensal(
        id: 0,
        nombre: 'Lucía',
        alergenos: {Alergeno.frutosCascara},
        dietas: const [Dieta(tipo: TipoDieta.vegetariana)],
      ),
    );
  });

  group('PedirPropuestas', () {
    PedirPropuestas caso() => PedirPropuestas(
      reloj: reloj,
      comensales: comensales,
      recetas: recetas,
      gustos: gustos,
      comidas: comidas,
    );

    test('usa la hora para el momento y el historial reciente', () async {
      await recetas.guardar(receta(0, grupo: GrupoPlato.legumbre, cena: false));
      await recetas.guardar(
        receta(0, grupo: GrupoPlato.verdura, dietas: {TipoDieta.vegetariana}),
      );
      await recetas.guardar(
        receta(0, grupo: GrupoPlato.pasta, dietas: {TipoDieta.vegetariana}),
      );
      await comidas.guardar(
        Comida(
          dia: Dia(2026, 12, 10),
          momento: Momento.cena,
          recetaId: 2,
          comensales: const {1, 2},
        ),
      );
      await gustos.fijarPorReceta(1, 3, GustoReceta.leGusta);

      final soloCarmen = await caso()(presentes: {1});
      expect(soloCarmen.propuestas.map((p) => p.receta.id), [3, 1, 2]);

      final ambas = await caso()(presentes: {1, 2});
      expect(ambas.propuestas.map((p) => p.receta.id), [3, 2]);

      reloj.valor = DateTime(2026, 12, 11, 21);
      final cena = await caso()(presentes: {1});
      expect(cena.propuestas.map((p) => p.receta.id), isNot(contains(1)));
    });

    test('exige presentes que existan', () async {
      expect(() => caso()(presentes: {}), throwsA(isA<ErrorDominio>()));
      expect(() => caso()(presentes: {9}), throwsA(isA<ErrorDominio>()));
    });

    test('respeta los días especiales guardados', () async {
      await comensales.guardar(
        Comensal(
          id: 1,
          nombre: 'Carmen',
          dietas: const [
            Dieta(
              tipo: TipoDieta.sinCerdo,
              flexibilidad: Flexibilidad.flexible,
            ),
          ],
        ),
      );
      await recetas.guardar(receta(0, grupo: GrupoPlato.carne));
      expect((await caso()(presentes: {1})).propuestas, isEmpty);
      await comidas.guardarDiaEspecial(
        DiaEspecial(dia: Dia(2026, 12, 11), motivo: 'Cumpleaños'),
      );
      expect((await caso()(presentes: {1})).propuestas, hasLength(1));
    });
  });

  group('RegistrarComida', () {
    RegistrarComida caso() => RegistrarComida(
      comensales: comensales,
      recetas: recetas,
      comidas: comidas,
    );

    test('apunta y permite cambiar el mismo día', () async {
      await recetas.guardar(receta(0, dietas: {TipoDieta.vegetariana}));
      await recetas.guardar(receta(0, dietas: {TipoDieta.vegetariana}));
      final hoy = Dia(2026, 12, 11);
      final antes = await caso()(
        dia: hoy,
        momento: Momento.comida,
        recetaId: 1,
        presentes: {1, 2},
      );
      expect(antes, isNull);
      final previa = await caso()(
        dia: hoy,
        momento: Momento.comida,
        recetaId: 2,
        presentes: {1, 2},
      );
      expect(previa!.recetaId, 1);
      expect(comidas.datos.single.recetaId, 2);
      expect((await comidas.en(hoy, Momento.comida))!.comensales, {1, 2});
      expect(await comidas.ultimaVezPorReceta(), {2: hoy});

      final deshacer = DeshacerComida(comidas);
      await deshacer(hoy, Momento.comida, previa);
      expect(comidas.datos.single.recetaId, 1);
      await deshacer(hoy, Momento.comida, null);
      expect(comidas.datos, isEmpty);
    });

    test('con dieta estricta solo cambia a recetas que la cumplan', () async {
      await recetas.guardar(receta(0, grupo: GrupoPlato.carne));
      expect(
        () => caso()(
          dia: Dia(2026, 12, 11),
          momento: Momento.comida,
          recetaId: 1,
          presentes: {2},
        ),
        throwsA(
          isA<ErrorDominio>().having(
            (e) => e.mensaje,
            'mensaje',
            contains('vegetariana'),
          ),
        ),
      );
      await caso()(
        dia: Dia(2026, 12, 11),
        momento: Momento.comida,
        recetaId: 1,
        presentes: {1},
      );
    });

    test('nunca apunta algo inseguro para un alérgico', () async {
      await recetas.guardar(
        receta(
          0,
          alergenos: {Alergeno.frutosCascara},
          dietas: {TipoDieta.vegetariana},
        ),
      );
      await recetas.guardar(
        receta(0, revisados: false, dietas: {TipoDieta.vegetariana}),
      );
      final hoy = Dia(2026, 12, 11);
      for (final id in [1, 2, 99]) {
        expect(
          () => caso()(
            dia: hoy,
            momento: Momento.cena,
            recetaId: id,
            presentes: {2},
          ),
          throwsA(isA<ErrorDominio>()),
        );
      }
      expect(
        () => caso()(
          dia: hoy,
          momento: Momento.cena,
          recetaId: 1,
          presentes: {7},
        ),
        throwsA(isA<ErrorDominio>()),
      );
    });
  });

  group('Guardar y valorar', () {
    test('GuardarReceta enlaza ingredientes con el catálogo', () async {
      recetas.catalogo.add(IngredienteBase(id: 1, nombre: 'cebolla'));
      final guardada = await GuardarReceta(recetas)(
        receta(
          0,
          ingredientes: [
            LineaIngrediente(texto: '2 cebollas'),
            LineaIngrediente(texto: 'Un poco de comino'),
          ],
        ),
      );
      expect(guardada.id, 1);
      expect(guardada.ingredientes.map((l) => l.baseId), [1, null]);
      expect(guardada.bases, {1});
      expect(await recetas.porUrl('x'), isNull);
    });

    test('GuardarComensal y Valorar delegan en los repositorios', () async {
      final nuevo = await GuardarComensal(comensales)(
        Comensal(id: 0, nombre: 'Pablo'),
      );
      expect(nuevo.id, 3);
      final valorar = Valorar(gustos);
      await valorar.receta(3, 1, GustoReceta.noLeGusta);
      await valorar.ingrediente(3, 1, GustoIngrediente.noLoCome);
      expect(gustos.recetas[(3, 1)], GustoReceta.noLeGusta);
      expect(gustos.ingredientes[(3, 1)], GustoIngrediente.noLoCome);
      await valorar.receta(3, 1, null);
      await valorar.ingrediente(3, 1, null);
      expect(gustos.recetas, isEmpty);
      expect(gustos.ingredientes, isEmpty);
      final archivado = nuevo.copiar(activo: false);
      await comensales.guardar(archivado);
      expect((await comensales.todos()).map((c) => c.nombre), [
        'Carmen',
        'Lucía',
      ]);
    });
  });
}
