import 'package:nucleo/nucleo.dart';

import '../base_datos.dart';
import '../repositorios.dart';
import 'ingredientes.dart';
import 'recetas.dart';

/// Versión del recetario inicial; súbela al cambiar la semilla.
const versionSemilla = 1;

const _claveVersion = 'version_semilla';

/// Siembra el catálogo de ingredientes y el recetario inicial una sola vez.
///
/// Si la base ya tiene la versión actual de la semilla no hace nada, así se
/// puede llamar en cada arranque.
///
/// Args:
///   db: base de datos abierta.
///   marca: marca de tiempo para `creada_en`; por defecto, la hora UTC actual.
///
/// Returns:
///   true si sembró; false si ya estaba sembrada.
Future<bool> sembrar(BaseDatos db, [MarcaTiempo? marca]) async {
  final actual = await (db.select(
    db.ajustes,
  )..where((a) => a.clave.equals(_claveVersion))).getSingleOrNull();
  if (actual != null) return false;
  final recetas = marca == null
      ? RepositorioRecetasSql(db)
      : RepositorioRecetasSql(db, marca);
  await db.transaction(() async {
    for (final (nombre, sinonimos, basico) in ingredientesSemilla) {
      await recetas.guardarIngredienteBase(
        IngredienteBase(
          id: 0,
          nombre: nombre,
          sinonimos: sinonimos,
          basico: basico,
        ),
      );
    }
    final catalogo = await recetas.ingredientesBase();
    for (final s in recetasSemilla) {
      await recetas.guardar(recetaDeSemilla(s, catalogo));
    }
    await db
        .into(db.ajustes)
        .insert(
          AjustesCompanion.insert(
            clave: _claveVersion,
            valor: '$versionSemilla',
          ),
        );
  });
  return true;
}

/// Convierte una receta de la semilla en una receta del dominio.
///
/// Las dietas se deducen de los alérgenos y de si lleva carne o cerdo.
///
/// Args:
///   s: receta de la semilla.
///   catalogo: ingredientes base para enlazar las líneas.
///
/// Returns:
///   La receta, con id 0 y origen semilla.
///
/// Throws:
///   ArgumentError: si un grupo, alérgeno o momento no existe.
Receta recetaDeSemilla(SemillaReceta s, List<IngredienteBase> catalogo) {
  final alergenos = {for (final a in s.alergenos) Alergeno.values.byName(a)};
  if (!const {'cc', 'c', 'n'}.contains(s.momentos)) {
    throw ArgumentError.value(s.momentos, 'momentos');
  }
  if (!const {'', 'carne', 'cerdo'}.contains(s.carne)) {
    throw ArgumentError.value(s.carne, 'carne');
  }
  return Receta(
    id: 0,
    titulo: s.titulo,
    grupo: GrupoPlato.values.byName(s.grupo),
    minutos: s.minutos,
    raciones: s.raciones,
    aptaComida: s.momentos != 'n',
    aptaCena: s.momentos != 'c',
    origen: OrigenReceta.semilla,
    alergenos: alergenos,
    dietasQueCumple: dietasDeducidas(alergenos, s.carne),
    ingredientes: [
      for (final texto in s.ingredientes)
        LineaIngrediente(
          texto: texto,
          baseId: reconocerIngrediente(texto, catalogo),
        ),
    ],
    pasos: s.pasos,
  );
}

/// Deduce las dietas que cumple una receta.
///
/// Args:
///   alergenos: alérgenos de la receta.
///   carne: `''` sin carne, `carne` sin cerdo o `cerdo`.
///
/// Returns:
///   Las dietas cumplidas.
Set<TipoDieta> dietasDeducidas(Set<Alergeno> alergenos, String carne) {
  const animalesMar = {
    Alergeno.pescado,
    Alergeno.crustaceos,
    Alergeno.moluscos,
  };
  final vegetariana =
      carne.isEmpty && alergenos.intersection(animalesMar).isEmpty;
  return {
    if (vegetariana) TipoDieta.vegetariana,
    if (vegetariana &&
        !alergenos.contains(Alergeno.huevo) &&
        !alergenos.contains(Alergeno.lacteos))
      TipoDieta.vegana,
    if (carne != 'cerdo') TipoDieta.sinCerdo,
    if (!alergenos.contains(Alergeno.gluten)) TipoDieta.sinGluten,
    if (!alergenos.contains(Alergeno.lacteos)) TipoDieta.sinLactosa,
  };
}
