/// Opinión de un comensal sobre una receta. Sin opinión cuenta como indiferente.
enum GustoReceta {
  /// Le gusta.
  leGusta,

  /// No le gusta.
  noLeGusta,
}

/// Opinión opcional de un comensal sobre un ingrediente.
enum GustoIngrediente {
  /// Le gusta.
  leGusta,

  /// No le gusta: resta puntos.
  noLeGusta,

  /// No lo come: la receta se descarta si come esa persona.
  noLoCome,
}
