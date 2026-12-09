import '../dominio/error_dominio.dart';
import '../dominio/receta.dart';
import '../importacion/lector_schema_org.dart';
import '../puertos/cliente_web.dart';
import '../puertos/repositorios.dart';

/// Resultado de importar: receta ya guardada o borrador para revisar.
sealed class Importacion {
  const Importacion();
}

/// La dirección ya estaba importada.
final class YaImportada extends Importacion {
  /// Crea el resultado.
  const YaImportada(this.receta);

  /// Receta guardada con esa dirección.
  final Receta receta;
}

/// Receta leída de la página, sin guardar.
final class Borrador extends Importacion {
  /// Crea el resultado.
  const Borrador(this.receta);

  /// Borrador con id 0 y alérgenos sin revisar.
  final Receta receta;
}

/// Importa una receta desde un enlace (schema.org Recipe).
class ImportarReceta {
  /// Crea el caso de uso.
  const ImportarReceta({required this.web, required this.recetas});

  /// Descarga de páginas.
  final ClienteWeb web;

  /// Recetas, para no duplicar enlaces.
  final RepositorioRecetas recetas;

  /// Extrae la primera dirección http(s) de un texto compartido.
  ///
  /// Args:
  ///   texto: texto libre («Mira esta receta https://…»).
  ///
  /// Returns:
  ///   La dirección, o null si no hay ninguna.
  static Uri? enlaceEn(String texto) {
    final m = RegExp(r'https?://[^\s<>"]+').firstMatch(texto);
    return m == null ? null : Uri.tryParse(m.group(0)!);
  }

  /// Importa la receta del enlace que haya en [texto].
  ///
  /// Args:
  ///   texto: enlace o texto que lo contiene.
  ///
  /// Returns:
  ///   [YaImportada] si el enlace ya existe, o un [Borrador] para revisar.
  ///
  /// Throws:
  ///   ErrorDominio: si no hay enlace, no se puede descargar o la página no
  ///   declara ninguna receta.
  Future<Importacion> call(String texto) async {
    final url = enlaceEn(texto);
    if (url == null) throw const ErrorDominio('No encuentro ningún enlace.');
    final existente = await recetas.porUrl(url.toString());
    if (existente != null) return YaImportada(existente);
    final String html;
    try {
      html = await web.descargar(url);
    } on Exception {
      throw const ErrorDominio(
        'No he podido abrir la página. Revisa la conexión y el enlace.',
      );
    }
    final receta = leerRecetaSchemaOrg(html, url);
    if (receta == null) {
      throw const ErrorDominio(
        'Esta página no trae la receta en un formato que pueda leer. '
        'Puedes copiarla a mano en «Nueva receta».',
      );
    }
    return Borrador(receta);
  }
}
