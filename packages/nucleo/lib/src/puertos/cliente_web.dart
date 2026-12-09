/// Descarga páginas web; la app lo implementa con HTTP.
abstract interface class ClienteWeb {
  /// Descarga el HTML de una página.
  ///
  /// Args:
  ///   url: dirección http o https.
  ///
  /// Returns:
  ///   El cuerpo de la respuesta como texto.
  ///
  /// Throws:
  ///   Exception: si no hay conexión o la respuesta no es correcta.
  Future<String> descargar(Uri url);
}
