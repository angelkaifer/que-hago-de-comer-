import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Tema elegido por el usuario en Ajustes.
enum PreferenciaTema {
  /// Sigue el tema claro u oscuro del sistema (valor por defecto).
  sistema,

  /// Siempre oscuro.
  oscuro,

  /// Siempre claro.
  claro;

  /// Modo de tema de Flutter que corresponde a la preferencia.
  ThemeMode get modo => switch (this) {
    PreferenciaTema.sistema => ThemeMode.system,
    PreferenciaTema.oscuro => ThemeMode.dark,
    PreferenciaTema.claro => ThemeMode.light,
  };
}

/// Guarda la preferencia de tema mientras la app está abierta.
///
/// La persistencia en la base de datos llega con la tabla `ajustes`.
class PreferenciaTemaControlador extends Notifier<PreferenciaTema> {
  @override
  PreferenciaTema build() => PreferenciaTema.sistema;

  /// Cambia el tema de la app.
  ///
  /// Args:
  ///   preferencia: nuevo tema elegido.
  void elegir(PreferenciaTema preferencia) => state = preferencia;
}

/// Proveedor de la preferencia de tema.
final preferenciaTemaProvider =
    NotifierProvider<PreferenciaTemaControlador, PreferenciaTema>(
      PreferenciaTemaControlador.new,
    );
