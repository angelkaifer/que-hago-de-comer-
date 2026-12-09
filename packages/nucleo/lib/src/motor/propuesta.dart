import 'package:meta/meta.dart';

import '../dominio/receta.dart';

/// Razón que explica una propuesta (R5).
sealed class Motivo {
  const Motivo();
}

/// A alguien que come le gusta el plato.
final class LeGusta extends Motivo {
  /// Crea el motivo.
  const LeGusta(this.nombres);

  /// Nombres de quienes lo disfrutan.
  final List<String> nombres;
}

/// Hace tiempo que no se cocina.
final class HaceTiempo extends Motivo {
  /// Crea el motivo.
  const HaceTiempo(this.dias);

  /// Días desde la última vez.
  final int dias;
}

/// Nunca se ha cocinado.
final class NuncaHecha extends Motivo {
  /// Crea el motivo.
  const NuncaHecha();
}

/// Cambia de grupo respecto a los últimos días.
final class VariaGrupo extends Motivo {
  /// Crea el motivo.
  const VariaGrupo();
}

/// Receta propuesta con su puntuación y sus motivos.
@immutable
class Propuesta {
  /// Crea una propuesta.
  const Propuesta({
    required this.receta,
    required this.puntuacion,
    required this.motivos,
  });

  /// Receta propuesta.
  final Receta receta;

  /// Suma de pesos (R3).
  final double puntuacion;

  /// Motivos en orden de importancia, como mucho dos.
  final List<Motivo> motivos;
}

/// Filtros duros (R2) que pueden descartar una receta.
enum Filtro {
  /// Contiene un alérgeno de alguien que come.
  alergeno,

  /// No cumple una dieta que filtra ese día.
  dieta,

  /// Lleva un ingrediente que alguien no come.
  ingredienteRechazado,

  /// Alérgenos sin revisar y alguien que come tiene alergias.
  alergenosSinRevisar,

  /// Tarda más del tiempo disponible.
  tiempo,

  /// Ya se comió ese día.
  yaComidaHoy,

  /// Ya se mostró en esta sesión.
  yaMostrada,
}

/// Resultado del motor: propuestas y por qué se descartó el resto.
@immutable
class ResultadoPropuestas {
  /// Crea el resultado.
  const ResultadoPropuestas({
    required this.propuestas,
    required this.descartes,
  });

  /// Hasta tres propuestas de grupos distintos.
  final List<Propuesta> propuestas;

  /// Recetas descartadas por cada filtro (cuenta el primero que aplica).
  final Map<Filtro, int> descartes;

  /// Filtro que más recetas descartó, para explicar un resultado vacío.
  Filtro? get filtroPrincipal => descartes.isEmpty
      ? null
      : (descartes.entries.toList()..sort((a, b) => b.value - a.value))
            .first
            .key;
}
