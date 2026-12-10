import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nucleo/nucleo.dart';

import '../comun/reloj.dart';
import '../datos/consultas.dart';
import '../datos/proveedores.dart';
import '../hoy/apunte.dart';
import '../hoy/peticion.dart';

/// Apunta una receta como la comida o cena de ahora con quienes comen hoy.
///
/// El momento y los presentes son los de la pantalla Hoy (o, por defecto,
/// los de la hora y la última vez).
///
/// Args:
///   ref: acceso a los proveedores.
///   recetaId: receta a apuntar.
///   cocinado: se ha cocinado ahora; si es un resto, no toca la despensa.
///
/// Returns:
///   El apunte, con lo necesario para deshacerlo.
///
/// Throws:
///   ErrorDominio: si no se puede registrar (p. ej. por una dieta estricta).
Future<Apunte> apuntarHoy(
  WidgetRef ref,
  int recetaId, {
  bool cocinado = true,
}) async {
  await ref.read(comensalesProvider.future);
  await ref.read(historialProvider(30).future);
  final ahora = ref.read(relojProvider).ahora();
  final dia = Dia.de(ahora);
  final momento = ref.read(peticionProvider).momentoEn(ahora);
  final previa = await ref
      .read(registrarComidaProvider)
      .call(
        dia: dia,
        momento: momento,
        recetaId: recetaId,
        presentes: ref.read(presentesProvider),
      );
  // Lo cocinado ya no está seguro en la despensa: «quizá queda algo».
  if (cocinado) {
    await ref.read(gestionarDespensaProvider).cocinada(recetaId, dia);
  }
  ref
    ..invalidate(historialProvider)
    ..invalidate(despensaProvider);
  return Apunte(dia: dia, momento: momento, previa: previa);
}
