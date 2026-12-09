import 'package:meta/meta.dart';

import 'alergeno.dart';
import 'dieta.dart';
import 'error_dominio.dart';
import 'grupo_plato.dart';
import 'ingrediente.dart';
import 'momento.dart';

/// Plato que la app puede proponer.
@immutable
class Receta {
  /// Crea una receta validando sus datos.
  ///
  /// Args:
  ///   id: identificador (0 si aún no se ha guardado).
  ///   titulo: nombre del plato, no vacío.
  ///   grupo: familia del plato.
  ///   aptaComida: sirve para la comida.
  ///   aptaCena: sirve para la cena.
  ///   minutos: tiempo total, mayor que cero.
  ///   raciones: raciones, mayor que cero.
  ///   origen: semilla, propia o importada.
  ///   urlOrigen: enlace de la importación.
  ///   alergenos: alérgenos que contiene.
  ///   alergenosRevisados: alguien revisó los alérgenos a mano.
  ///   dietasQueCumple: dietas para las que es apta.
  ///   ingredientes: lista de ingredientes en orden.
  ///   pasos: pasos de la elaboración.
  ///   archivada: oculta; no se propone.
  ///
  /// Throws:
  ///   ErrorDominio: si algún dato no es válido.
  Receta({
    required this.id,
    required String titulo,
    required this.grupo,
    required this.minutos,
    required this.raciones,
    this.aptaComida = true,
    this.aptaCena = true,
    this.origen = OrigenReceta.propia,
    this.urlOrigen,
    Set<Alergeno> alergenos = const {},
    this.alergenosRevisados = true,
    Set<TipoDieta> dietasQueCumple = const {},
    List<LineaIngrediente> ingredientes = const [],
    List<String> pasos = const [],
    this.archivada = false,
  }) : titulo = textoObligatorio(titulo, 'El título'),
       alergenos = Set.unmodifiable(alergenos),
       dietasQueCumple = Set.unmodifiable(dietasQueCumple),
       ingredientes = List.unmodifiable(ingredientes),
       pasos = List.unmodifiable(
         pasos.map((p) => p.trim()).where((p) => p.isNotEmpty),
       ) {
    exigir(aptaComida || aptaCena, 'La receta debe servir para comida o cena.');
    exigir(minutos > 0, 'El tiempo debe ser mayor que cero.');
    exigir(raciones > 0, 'Las raciones deben ser más de cero.');
  }

  /// Identificador.
  final int id;

  /// Nombre del plato.
  final String titulo;

  /// Familia del plato.
  final GrupoPlato grupo;

  /// Sirve para la comida.
  final bool aptaComida;

  /// Sirve para la cena.
  final bool aptaCena;

  /// Tiempo total en minutos.
  final int minutos;

  /// Raciones.
  final int raciones;

  /// Procedencia.
  final OrigenReceta origen;

  /// Enlace de origen si se importó.
  final String? urlOrigen;

  /// Alérgenos que contiene.
  final Set<Alergeno> alergenos;

  /// Alérgenos comprobados a mano.
  final bool alergenosRevisados;

  /// Dietas para las que es apta.
  final Set<TipoDieta> dietasQueCumple;

  /// Ingredientes en orden.
  final List<LineaIngrediente> ingredientes;

  /// Pasos en orden.
  final List<String> pasos;

  /// Oculta y fuera de las propuestas.
  final bool archivada;

  /// Ingredientes base reconocidos en la receta.
  Set<int> get bases =>
      ingredientes.map((i) => i.baseId).whereType<int>().toSet();

  /// Indica si sirve para un momento.
  bool sirvePara(Momento momento) =>
      momento == Momento.comida ? aptaComida : aptaCena;

  /// Copia con cambios.
  Receta copiar({
    int? id,
    bool? alergenosRevisados,
    Set<Alergeno>? alergenos,
    bool? archivada,
  }) => Receta(
    id: id ?? this.id,
    titulo: titulo,
    grupo: grupo,
    minutos: minutos,
    raciones: raciones,
    aptaComida: aptaComida,
    aptaCena: aptaCena,
    origen: origen,
    urlOrigen: urlOrigen,
    alergenos: alergenos ?? this.alergenos,
    alergenosRevisados: alergenosRevisados ?? this.alergenosRevisados,
    dietasQueCumple: dietasQueCumple,
    ingredientes: ingredientes,
    pasos: pasos,
    archivada: archivada ?? this.archivada,
  );
}
