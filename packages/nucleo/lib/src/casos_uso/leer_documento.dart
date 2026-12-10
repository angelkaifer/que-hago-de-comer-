import 'package:meta/meta.dart';

import '../dominio/ingrediente.dart';
import '../dominio/receta.dart';
import '../importacion/documento.dart';
import '../importacion/lector_recetas.dart';
import '../puertos/repositorios.dart';

/// Una receta encontrada al importar, lista para revisar y guardar.
@immutable
class RecetaEncontrada {
  /// Crea una receta encontrada.
  ///
  /// Args:
  ///   receta: la receta con el formato de la app (id 0).
  ///   leida: lo leído, con confianza y dudas; null si venía de una web con
  ///     datos estructurados.
  ///   parecida: una receta que ya está en el recetario y se le parece.
  ///   foto: referencia a la foto candidata (URL o ruta de la fuente).
  const RecetaEncontrada({
    required this.receta,
    this.leida,
    this.parecida,
    this.foto,
  });

  /// La receta.
  final Receta receta;

  /// Lo leído, si se leyó de texto.
  final RecetaLeida? leida;

  /// Receta parecida que ya existe.
  final Receta? parecida;

  /// Foto candidata.
  final String? foto;

  /// Confianza de la lectura (1 si venía estructurada).
  double get confianza => leida?.confianza ?? 1;

  /// Aspectos que conviene revisar.
  List<String> get dudas => [
    ...?leida?.dudas,
    if (parecida != null) 'Ya tienes «${parecida!.titulo}»',
  ];

  /// Se puede guardar sin revisar.
  bool get segura => confianza >= confianzaAlta && dudas.isEmpty;
}

/// Busca recetas en un documento y las prepara para guardar.
///
/// Enlaza los ingredientes con el catálogo, sugiere tipo, alérgenos y
/// dietas, y avisa si alguna ya está en el recetario.
class LeerDocumento {
  /// Crea el caso de uso.
  ///
  /// Args:
  ///   recetas: repositorio, para el catálogo y los duplicados.
  const LeerDocumento(this.recetas);

  /// Repositorio de recetas.
  final RepositorioRecetas recetas;

  /// Lee el documento.
  ///
  /// Args:
  ///   documento: lo leído de un PDF, una foto, una web o un texto.
  ///   url: enlace de origen, si lo hay.
  ///
  /// Returns:
  ///   Las recetas encontradas, en el orden del documento.
  Future<List<RecetaEncontrada>> call(
    Documento documento, {
    String? url,
  }) async {
    final catalogo = await recetas.ingredientesBase();
    final existentes = await recetas.todas(conArchivadas: true);
    final lectura = leerRecetas(documento, catalogo: catalogo);
    return [
      for (final leida in lectura.recetas)
        _encontrada(leida.aReceta(catalogo, url: url), existentes, leida),
    ];
  }

  /// Prepara una receta que ya viene estructurada (schema.org).
  ///
  /// Args:
  ///   receta: receta leída de la página.
  ///   foto: URL de la foto, si la hay.
  ///
  /// Returns:
  ///   La receta encontrada, con la parecida si existe.
  Future<RecetaEncontrada> estructurada(Receta receta, {String? foto}) async {
    final existentes = await recetas.todas(conArchivadas: true);
    return _encontrada(receta, existentes, null, foto: foto);
  }

  RecetaEncontrada _encontrada(
    Receta receta,
    List<Receta> existentes,
    RecetaLeida? leida, {
    String? foto,
  }) => RecetaEncontrada(
    receta: receta,
    leida: leida,
    parecida: recetaParecida(receta, existentes),
    foto: foto ?? leida?.foto,
  );
}

/// Busca en el recetario una receta que parezca la misma.
///
/// Dos recetas se parecen si su título normalizado coincide, o si comparten
/// casi todas las palabras del título y la mayoría de ingredientes base.
///
/// Args:
///   receta: receta nueva.
///   existentes: recetas guardadas.
///
/// Returns:
///   La más parecida, o null.
Receta? recetaParecida(Receta receta, Iterable<Receta> existentes) {
  Set<String> palabras(String t) =>
      normalizar(t)
          .replaceAll(RegExp(r'[^a-zñ0-9 ]'), ' ')
          .split(' ')
          .where((p) => p.length > 2)
          .toSet();
  Set<int> bases(Receta r) =>
      r.ingredientes.map((l) => l.baseId).nonNulls.toSet();
  double jaccard<T>(Set<T> a, Set<T> b) =>
      a.isEmpty && b.isEmpty ? 0 : a.intersection(b).length / a.union(b).length;
  final titulo = palabras(receta.titulo);
  final suyas = bases(receta);
  Receta? mejor;
  var puntos = 0.0;
  for (final r in existentes) {
    if (normalizar(r.titulo) == normalizar(receta.titulo)) return r;
    final t = jaccard(titulo, palabras(r.titulo));
    final i = jaccard(suyas, bases(r));
    final p = t >= 0.6 && i >= 0.6 ? t + i : 0.0;
    if (p > puntos) {
      puntos = p;
      mejor = r;
    }
  }
  return mejor;
}
