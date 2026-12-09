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
    Comidas,
    ComidaComensales,
    Ajustes,
  ],
)
class BaseDatos extends _$BaseDatos {
  /// Abre la base sobre un ejecutor de drift.
  BaseDatos(super.e);

  @override
  int get schemaVersion => 1;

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
    beforeOpen: (detalles) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
