import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nucleo/nucleo.dart';

import '../comun/reloj.dart';
import 'proveedores.dart';

/// Comensales activos, en orden de alta.
final comensalesProvider = FutureProvider<List<Comensal>>(
  (ref) => ref.watch(repositorioComensalesProvider).todos(),
);

/// Una receta por id; null si no existe.
final recetaProvider = FutureProvider.family<Receta?, int>(
  (ref, id) => ref.watch(repositorioRecetasProvider).porId(id),
);

/// Comida apuntada en el historial, con el título de su receta.
typedef ComidaConTitulo = ({Comida comida, String titulo});

/// Comidas de los últimos siete días, de la más reciente a la más antigua.
final semanaProvider = FutureProvider<List<ComidaConTitulo>>((ref) async {
  final hoy = Dia.de(ref.watch(relojProvider).ahora());
  final comidas = await ref
      .watch(repositorioComidasProvider)
      .entre(hoy.sumar(-6), hoy);
  final recetas = ref.watch(repositorioRecetasProvider);
  final resultado = <ComidaConTitulo>[];
  for (final c in comidas.reversed) {
    final receta = await recetas.porId(c.recetaId);
    resultado.add((comida: c, titulo: receta?.titulo ?? '—'));
  }
  return resultado;
});

/// Vuelve a leer lo que depende del historial tras apuntar o deshacer.
///
/// Args:
///   ref: referencia de Riverpod del widget o proveedor que cambió datos.
void refrescarHistorial(WidgetRef ref) => ref.invalidate(semanaProvider);
