import 'package:drift/drift.dart';
import 'package:nucleo/nucleo.dart';

import 'tablas.dart';

part 'base_datos.g.dart';

/// Base de datos SQLite de la app.
///
/// Recibe el ejecutor desde fuera (fichero en el móvil o memoria en pruebas),
/// así este paquete no depende de Flutter.
@DriftDatabase(
  tables: [
    Comensales,
    ComensalAlergenos,
    Dietas,
    DiasEspeciales,
    Recetas,
    RecetaAlergenos,
    RecetaDietas,
    IngredientesBase,
    Ingredientes,
    Pasos,
    GustosReceta,
    GustosIngrediente,
    Restos,
    Sobras,
    Gastos,
    TicketAprendido,
    ListaCompra,
    Comidas,
    ComidaComensales,
    Ajustes,
    Etiquetas,
    RecetaEtiquetas,
    Despensa,
  ],
)
class BaseDatos extends _$BaseDatos {
  /// Abre la base sobre un ejecutor de drift.
  BaseDatos(super.e);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX idx_comidas_fecha ON comidas (fecha)',
      );
      await customStatement(
        'CREATE INDEX idx_ingredientes_base ON ingredientes (base_id)',
      );
    },
    onUpgrade: (m, desde, hasta) async {
      if (desde < 2) {
        // Ficha de receta (nota, foto, temporada, versiones), etiquetas y
        // despensa.
        await m.addColumn(recetas, recetas.nota);
        await m.addColumn(recetas, recetas.foto);
        await m.addColumn(recetas, recetas.temporada);
        await m.addColumn(recetas, recetas.versionDe);
        await m.createTable(etiquetas);
        await m.createTable(recetaEtiquetas);
        await m.createTable(despensa);
      }
      if (desde < 3) {
        // Facetas del plato: estilo, técnica y formato.
        await m.addColumn(recetas, recetas.estilo);
        await m.addColumn(recetas, recetas.tecnica);
        await m.addColumn(recetas, recetas.formato);
      }
      if (desde < 4) {
        // Recetas por nivel: guion por fases y nivel de quien cocina.
        await m.addColumn(recetas, recetas.guion);
        await m.addColumn(comensales, comensales.nivelCocina);
      }
      if (desde < 5) {
        // Restos: lo que sobra, con su plazo, y respuestas a «¿ha sobrado?».
        await m.createTable(restos);
        await m.createTable(sobras);
      }
      if (desde < 6) {
        // Compras: gasto por partida, correcciones de tickets y lista.
        await m.createTable(gastos);
        await m.createTable(ticketAprendido);
        await m.createTable(listaCompra);
      }
    },
    beforeOpen: (detalles) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
