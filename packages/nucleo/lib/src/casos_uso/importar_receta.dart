import '../dominio/error_dominio.dart';
import '../dominio/receta.dart';
import '../importacion/html.dart';
import '../importacion/lector_schema_org.dart';
import '../puertos/cliente_web.dart';
import '../puertos/repositorios.dart';
import 'leer_documento.dart';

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
  ///
  /// Args:
  ///   receta: borrador con id 0 y alérgenos sin revisar.
  ///   foto: URL de la foto de la receta, si la página la declara.
  const Borrador(this.receta, {this.foto});

  /// Borrador con id 0 y alérgenos sin revisar.
  final Receta receta;

  /// URL de la foto, si la hay.
  final String? foto;
}

/// La página trae varias recetas (por ejemplo, un menú o un recopilatorio).
final class Varias extends Importacion {
  /// Crea el resultado.
  ///
  /// Args:
  ///   recetas: recetas encontradas, para revisar en lote.
  const Varias(this.recetas);

  /// Recetas encontradas.
  final List<RecetaEncontrada> recetas;
}

/// Importa recetas desde un enlace.
///
/// Primero busca los datos estructurados (schema.org Recipe), que es lo que
/// publican la mayoría de webs de recetas. Si no los hay, lee el texto de la
/// página con el mismo lector que los PDF y las fotos.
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
  ///   [YaImportada] si el enlace ya existe, un [Borrador] si la página trae
  ///   una receta, o [Varias] si trae más de una.
  ///
  /// Throws:
  ///   ErrorDominio: si no hay enlace, no se puede descargar o la página no
  ///   tiene ninguna receta.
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
    final foto = fotoDePagina(html);
    final receta = leerRecetaSchemaOrg(html, url);
    if (receta != null) return Borrador(receta, foto: foto);
    final encontradas = await LeerDocumento(recetas)(
      documentoDeHtml(html, origen: url.toString()),
      url: url.toString(),
    );
    return switch (encontradas) {
      [] => throw const ErrorDominio(
        'No encuentro ninguna receta en esta página. '
        'Puedes copiar el texto y pegarlo en «Importar».',
      ),
      [final unica] => Borrador(unica.receta, foto: foto),
      _ => Varias(encontradas),
    };
  }
}
