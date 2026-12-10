// Fotos del recetario inicial.
//
// Las fotos viven en la app como assets (`app/assets/recetas/<clave>.jpg`) y
// sus créditos en `app/assets/recetas/creditos.json`. Este conjunto dice qué
// recetas tienen foto; lo genera `tool/fotos_catalogo.py` junto con las
// imágenes, para que nunca apunte a un fichero que no existe.

import 'package:nucleo/nucleo.dart';

/// Claves de las recetas de serie que tienen foto.
const clavesConFoto = <String>{};

/// Clave de una receta para su foto: título sin tildes, en minúsculas y con
/// guiones («Lentejas estofadas» → `lentejas-estofadas`).
///
/// Args:
///   titulo: título de la receta.
///
/// Returns:
///   La clave.
String claveFoto(String titulo) =>
    normalizar(titulo)
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');

/// Referencia a la foto de una receta de serie, o null si no tiene.
///
/// Args:
///   titulo: título de la receta.
///
/// Returns:
///   `asset:assets/recetas/<clave>.jpg` o null.
String? fotoSemilla(String titulo) {
  final clave = claveFoto(titulo);
  return clavesConFoto.contains(clave)
      ? 'asset:assets/recetas/$clave.jpg'
      : null;
}
