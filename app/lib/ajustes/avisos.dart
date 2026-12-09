import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../datos/proveedores.dart';
import '../l10n/app_localizations.dart';
import 'plan_avisos.dart';
import 'servicios.dart';

/// Clave del plan de avisos (JSON de [PlanAvisos]).
const clavePlanAvisos = 'avisos';

/// Clave del recordatorio único de versiones anteriores (`HH:MM`).
const claveRecordatorioAntiguo = 'aviso';

/// Plan de avisos guardado y programado en el sistema.
class AvisosControlador extends AsyncNotifier<PlanAvisos> {
  @override
  Future<PlanAvisos> build() => _leer();

  Future<PlanAvisos> _leer() async {
    final ajustes = ref.read(repositorioAjustesProvider);
    return PlanAvisos.leer(
      await ajustes.leer(clavePlanAvisos),
      recordatorioAntiguo: await ajustes.leer(claveRecordatorioAntiguo),
    );
  }

  /// Aplica un plan: pide permiso si hace falta, reprograma y guarda.
  ///
  /// Args:
  ///   plan: plan nuevo.
  ///
  /// Returns:
  ///   false si hace falta permiso de notificaciones y no se da; en ese caso
  ///   no se guarda nada.
  Future<bool> aplicar(PlanAvisos plan) async {
    final textos = lookupTextos(const Locale('es'));
    final diarios = plan.diarios(
      textoComida: (textos.avisoComidaTitulo, textos.avisoComidaCuerpo),
      textoCena: (textos.avisoCenaTitulo, textos.avisoCenaCuerpo),
      cuerpoConNombre: textos.avisoConNombreCuerpo,
    );
    final avisos = ref.read(avisosProvider);
    if (diarios.isNotEmpty && !await avisos.pedirPermiso()) return false;
    await avisos.cancelarTodos();
    for (final d in diarios) {
      await avisos.programar(d);
    }
    final ajustes = ref.read(repositorioAjustesProvider);
    await ajustes.escribir(clavePlanAvisos, plan.aJson());
    await ajustes.escribir(claveRecordatorioAntiguo, '');
    state = AsyncData(plan);
    return true;
  }

  /// Vuelve a leer el plan guardado y lo programa (tras restaurar o borrar).
  ///
  /// Sin permiso de notificaciones se apagan los avisos (conservando horas
  /// y nombres), para no mostrar activado algo que no va a sonar.
  Future<void> recargar() async {
    final plan = await _leer();
    if (!await aplicar(plan)) {
      await aplicar(plan.copiar(automaticos: false, conNombreActivos: false));
    }
  }
}

/// Proveedor del plan de avisos.
final planAvisosProvider = AsyncNotifierProvider<AvisosControlador, PlanAvisos>(
  AvisosControlador.new,
);
