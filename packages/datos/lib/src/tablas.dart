import 'package:drift/drift.dart';
import 'package:nucleo/nucleo.dart';

/// Personas para las que se cocina.
@DataClassName('FilaComensal')
class Comensales extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nombre => text().withLength(min: 1, max: 60)();
  BoolColumn get activo => boolean().withDefault(const Constant(true))();
  TextColumn get creadoEn => text()();
}

/// Alergias de cada comensal.
class ComensalAlergenos extends Table {
  IntColumn get comensalId =>
      integer().references(Comensales, #id, onDelete: KeyAction.cascade)();
  TextColumn get alergeno => textEnum<Alergeno>()();

  @override
  Set<Column<Object>> get primaryKey => {comensalId, alergeno};
}

/// Dietas que sigue cada comensal.
@DataClassName('FilaDieta')
class Dietas extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get comensalId =>
      integer().references(Comensales, #id, onDelete: KeyAction.cascade)();
  TextColumn get tipo => textEnum<TipoDieta>()();
  TextColumn get flexibilidad => textEnum<Flexibilidad>()();
  BoolColumn get libreFinesSemana =>
      boolean().withDefault(const Constant(false))();

  /// Para programar la dieta con fechas (versión 1.1).
  TextColumn get desde => text().nullable()();
  TextColumn get hasta => text().nullable()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {comensalId, tipo},
  ];
}

/// Días en que las dietas flexibles se relajan.
@DataClassName('FilaDiaEspecial')
class DiasEspeciales extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get fecha => text()();

  /// Comida, cena o null para todo el día.
  TextColumn get momento => textEnum<Momento>().nullable()();
  TextColumn get motivo => text().nullable()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {fecha, momento},
  ];
}

/// Platos que se pueden proponer.
@DataClassName('FilaReceta')
class Recetas extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get titulo => text().withLength(min: 1, max: 120)();
  TextColumn get grupo => textEnum<GrupoPlato>()();
  BoolColumn get aptaComida => boolean()();
  BoolColumn get aptaCena => boolean()();
  IntColumn get minutos => integer()();
  IntColumn get raciones => integer()();
  TextColumn get origen => textEnum<OrigenReceta>()();
  TextColumn get urlOrigen => text().nullable().unique()();
  BoolColumn get alergenosRevisados => boolean()();
  BoolColumn get archivada => boolean().withDefault(const Constant(false))();
  TextColumn get creadaEn => text()();
  TextColumn get actualizadaEn => text()();

  @override
  List<String> get customConstraints => [
    'CHECK (apta_comida OR apta_cena)',
    'CHECK (minutos > 0)',
    'CHECK (raciones > 0)',
  ];
}

/// Alérgenos de cada receta.
class RecetaAlergenos extends Table {
  IntColumn get recetaId =>
      integer().references(Recetas, #id, onDelete: KeyAction.cascade)();
  TextColumn get alergeno => textEnum<Alergeno>()();

  @override
  Set<Column<Object>> get primaryKey => {recetaId, alergeno};
}

/// Dietas que cumple cada receta.
class RecetaDietas extends Table {
  IntColumn get recetaId =>
      integer().references(Recetas, #id, onDelete: KeyAction.cascade)();
  TextColumn get tipo => textEnum<TipoDieta>()();

  @override
  Set<Column<Object>> get primaryKey => {recetaId, tipo};
}

/// Catálogo de ingredientes con nombre único.
@DataClassName('FilaIngredienteBase')
class IngredientesBase extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nombre => text().unique()();

  /// Sinónimos separados por comas.
  TextColumn get sinonimos => text().withDefault(const Constant(''))();
  BoolColumn get basico => boolean().withDefault(const Constant(false))();
}

/// Líneas de ingredientes de cada receta.
@DataClassName('FilaIngrediente')
class Ingredientes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get recetaId =>
      integer().references(Recetas, #id, onDelete: KeyAction.cascade)();
  IntColumn get orden => integer()();
  TextColumn get texto => text()();
  IntColumn get baseId => integer().nullable().references(
    IngredientesBase,
    #id,
    onDelete: KeyAction.setNull,
  )();
}

/// Pasos de cada receta.
@DataClassName('FilaPaso')
class Pasos extends Table {
  IntColumn get recetaId =>
      integer().references(Recetas, #id, onDelete: KeyAction.cascade)();
  IntColumn get orden => integer()();
  TextColumn get texto => text()();

  @override
  Set<Column<Object>> get primaryKey => {recetaId, orden};
}

/// Gusto de cada comensal por cada receta.
class GustosReceta extends Table {
  IntColumn get comensalId =>
      integer().references(Comensales, #id, onDelete: KeyAction.cascade)();
  IntColumn get recetaId =>
      integer().references(Recetas, #id, onDelete: KeyAction.cascade)();
  TextColumn get valor => textEnum<GustoReceta>()();

  @override
  Set<Column<Object>> get primaryKey => {comensalId, recetaId};
}

/// Gusto opcional de cada comensal por cada ingrediente.
class GustosIngrediente extends Table {
  IntColumn get comensalId =>
      integer().references(Comensales, #id, onDelete: KeyAction.cascade)();
  IntColumn get baseId => integer().references(
    IngredientesBase,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get valor => textEnum<GustoIngrediente>()();

  @override
  Set<Column<Object>> get primaryKey => {comensalId, baseId};
}

/// Historial: qué se comió cada día y momento.
@DataClassName('FilaComida')
class Comidas extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get fecha => text()();
  TextColumn get momento => textEnum<Momento>()();
  IntColumn get recetaId =>
      integer().references(Recetas, #id, onDelete: KeyAction.restrict)();
  TextColumn get registradaEn => text()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {fecha, momento},
  ];
}

/// Quién comió cada comida.
class ComidaComensales extends Table {
  IntColumn get comidaId =>
      integer().references(Comidas, #id, onDelete: KeyAction.cascade)();
  IntColumn get comensalId =>
      integer().references(Comensales, #id, onDelete: KeyAction.restrict)();

  @override
  Set<Column<Object>> get primaryKey => {comidaId, comensalId};
}

/// Preferencias de la app, clave-valor.
class Ajustes extends Table {
  TextColumn get clave => text()();
  TextColumn get valor => text()();

  @override
  Set<Column<Object>> get primaryKey => {clave};
}
