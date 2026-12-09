import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../datos/proveedores.dart';
import 'servicios.dart';

/// Clave del ajuste del recordatorio (`HH:MM`; sin valor si está apagado).
const claveAviso = 'aviso';

/// Hora del recordatorio diario, o null si está apagado.
class RecordatorioControlador extends AsyncNotifier<TimeOfDay?> {
  @override
  Future<TimeOfDay?> build() async {
    final valor = await ref.read(repositorioAjustesProvider).leer(claveAviso);
    final partes = valor?.split(':');
    if (partes == null || partes.length != 2) return null;
    final hora = int.tryParse(partes[0]);
    final minuto = int.tryParse(partes[1]);
    return hora == null || minuto == null
        ? null
        : TimeOfDay(hour: hora, minute: minuto);
  }

  /// Programa el aviso diario y lo recuerda.
  ///
  /// Args:
  ///   hora: hora elegida.
  ///   titulo: título del aviso.
  ///   cuerpo: texto del aviso.
  ///
  /// Returns:
  ///   false si no hay permiso de notificaciones (no se guarda nada).
  Future<bool> activar(TimeOfDay hora, String titulo, String cuerpo) async {
    final ok = await ref
        .read(avisosProvider)
        .programarDiario(hora.hour, hora.minute, titulo, cuerpo);
    if (!ok) return false;
    final texto =
        '${hora.hour.toString().padLeft(2, '0')}:'
        '${hora.minute.toString().padLeft(2, '0')}';
    await ref.read(repositorioAjustesProvider).escribir(claveAviso, texto);
    state = AsyncData(hora);
    return true;
  }

  /// Quita el aviso diario.
  Future<void> desactivar() async {
    await ref.read(avisosProvider).cancelar();
    await ref.read(repositorioAjustesProvider).escribir(claveAviso, '');
    state = const AsyncData(null);
  }
}

/// Proveedor del recordatorio diario.
final recordatorioProvider =
    AsyncNotifierProvider<RecordatorioControlador, TimeOfDay?>(
      RecordatorioControlador.new,
    );
