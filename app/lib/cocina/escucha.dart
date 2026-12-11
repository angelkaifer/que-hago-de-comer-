import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Resultado de escuchar una orden.
enum FalloEscucha {
  /// No hay permiso de micrófono.
  sinPermiso,

  /// El móvil no reconoce voz en español sin conexión.
  noDisponible,

  /// No se ha oído nada.
  silencio,
}

/// Escucha una frase corta con el reconocimiento de voz del propio móvil.
abstract interface class Escucha {
  /// Escucha una sola frase.
  ///
  /// Returns:
  ///   El texto oído, o el motivo por el que no se pudo.
  Future<(String?, FalloEscucha?)> escuchar();

  /// Deja de escuchar.
  Future<void> parar();
}

/// Implementación con speech_to_text, solo en el dispositivo.
///
/// Se pide reconocimiento sin conexión: la voz no sale del móvil. Si el
/// móvil no tiene el idioma español descargado, se avisa en lugar de usar
/// un servicio en la nube.
class EscuchaDispositivo implements Escucha {
  final _stt = SpeechToText();
  bool? _listo;
  String? _error;

  @override
  Future<(String?, FalloEscucha?)> escuchar() async {
    try {
      _listo ??= await _stt.initialize(onError: (e) => _error = e.errorMsg);
      _error = null;
      if (_listo != true) return (null, FalloEscucha.sinPermiso);
      final hecho = Completer<String?>();
      await _stt.listen(
        onResult: (r) {
          if (r.finalResult && !hecho.isCompleted) {
            hecho.complete(r.recognizedWords);
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: 'es_ES',
          onDevice: true,
          partialResults: false,
          listenFor: const Duration(seconds: 6),
          pauseFor: const Duration(seconds: 2),
          cancelOnError: true,
        ),
      );
      final texto = await hecho.future.timeout(
        const Duration(seconds: 8),
        onTimeout: () => null,
      );
      if (texto == null || texto.trim().isEmpty) {
        final e = _error ?? '';
        final noHay =
            e.contains('language') ||
            e.contains('network') ||
            e.contains('server');
        return (
          null,
          noHay ? FalloEscucha.noDisponible : FalloEscucha.silencio,
        );
      }
      return (texto, null);
    } on Object {
      return (null, FalloEscucha.noDisponible);
    }
  }

  @override
  Future<void> parar() async {
    try {
      await _stt.stop();
    } on Object {
      // Nada que parar.
    }
  }
}

/// Reconocimiento de voz; las pruebas lo sustituyen.
final escuchaProvider = Provider<Escucha>((ref) => EscuchaDispositivo());
