import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:nucleo/nucleo.dart';

/// Descarga páginas por HTTP con límites de tiempo y tamaño.
class ClienteWebHttp implements ClienteWeb {
  /// Crea el cliente.
  ///
  /// Args:
  ///   cliente: cliente HTTP (inyectable en pruebas).
  ///   espera: tiempo máximo de la descarga.
  ///   maximoBytes: tamaño máximo aceptado.
  ClienteWebHttp({
    http.Client? cliente,
    this.espera = const Duration(seconds: 15),
    this.maximoBytes = 3 * 1024 * 1024,
  }) : _cliente = cliente ?? http.Client();

  final http.Client _cliente;

  /// Tiempo máximo de la descarga.
  final Duration espera;

  /// Tamaño máximo aceptado, en bytes.
  final int maximoBytes;

  /// Identificación genérica, sin datos del usuario.
  static const agente = 'QueHagoDeComer/1.0 (lector de recetas)';

  @override
  Future<String> descargar(Uri url) async {
    if (!const {'http', 'https'}.contains(url.scheme)) {
      throw const FormatException('Solo se admiten enlaces http o https.');
    }
    final respuesta = await _cliente
        .get(url, headers: {'User-Agent': agente, 'Accept': 'text/html'})
        .timeout(espera);
    if (respuesta.statusCode != 200) {
      throw http.ClientException('HTTP ${respuesta.statusCode}', url);
    }
    if (respuesta.bodyBytes.length > maximoBytes) {
      throw http.ClientException('Página demasiado grande', url);
    }
    return utf8.decode(respuesta.bodyBytes, allowMalformed: true);
  }
}
