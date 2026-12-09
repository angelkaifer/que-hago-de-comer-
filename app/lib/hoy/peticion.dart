import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nucleo/nucleo.dart';

import '../comun/reloj.dart';
import '../datos/consultas.dart';

/// Lo que se elige en Hoy antes de pedir propuestas.
@immutable
class PeticionPropuestas {
  /// Crea una petición.
  ///
  /// Args:
  ///   momento: comida o cena; null sigue la hora (corte 17:00).
  ///   presentes: quienes comen; null significa todos los activos.
  ///   minutos: tiempo disponible; null sin límite.
  const PeticionPropuestas({this.momento, this.presentes, this.minutos});

  /// Momento elegido a mano, o null.
  final Momento? momento;

  /// Comensales marcados, o null si no se ha tocado (todos).
  final Set<int>? presentes;

  /// Minutos disponibles, o null.
  final int? minutos;

  /// Momento efectivo.
  ///
  /// Args:
  ///   ahora: hora local actual.
  ///
  /// Returns:
  ///   El elegido o el que toca por la hora.
  Momento momentoEn(DateTime ahora) => momento ?? Momento.para(ahora);

  /// Presentes efectivos.
  ///
  /// Args:
  ///   activos: comensales activos.
  ///   ultimaVez: quienes comieron la última vez en este momento (HU-09).
  ///
  /// Returns:
  ///   Los marcados que siguen activos; si no se ha tocado, los de la última
  ///   vez que sigan activos o, si no hay, todos.
  Set<int> presentesEntre(List<Comensal> activos, {Set<int>? ultimaVez}) {
    final ids = {for (final c in activos) c.id};
    final anteriores = ultimaVez?.intersection(ids) ?? const <int>{};
    return presentes?.intersection(ids) ??
        (anteriores.isEmpty ? ids : anteriores);
  }
}

/// Opciones de tiempo que ofrece Hoy; null es «sin límite».
const opcionesMinutos = <int?>[20, 40, 60, null];

/// Estado de Hoy: momento, quién come y tiempo disponible.
class PeticionControlador extends Notifier<PeticionPropuestas> {
  @override
  PeticionPropuestas build() => const PeticionPropuestas();

  /// Fija el momento.
  ///
  /// Args:
  ///   momento: comida o cena.
  void elegirMomento(Momento momento) => state = PeticionPropuestas(
    momento: momento,
    presentes: state.presentes,
    minutos: state.minutos,
  );

  /// Marca o desmarca a un comensal.
  ///
  /// Args:
  ///   id: comensal.
  ///   marcados: presentes que se ven ahora en pantalla.
  void alternar(int id, Set<int> marcados) {
    final actuales = {...marcados};
    if (!actuales.remove(id)) actuales.add(id);
    state = PeticionPropuestas(
      momento: state.momento,
      presentes: actuales,
      minutos: state.minutos,
    );
  }

  /// Fija el tiempo disponible.
  ///
  /// Args:
  ///   minutos: minutos, o null sin límite.
  void elegirMinutos(int? minutos) => state = PeticionPropuestas(
    momento: state.momento,
    presentes: state.presentes,
    minutos: minutos,
  );
}

/// Proveedor de la petición en curso.
final peticionProvider =
    NotifierProvider<PeticionControlador, PeticionPropuestas>(
      PeticionControlador.new,
    );

/// Quienes comen ahora: lo marcado en Hoy o, por defecto, los de la última
/// vez en ese momento.
final presentesProvider = Provider<Set<int>>((ref) {
  final activos = ref.watch(comensalesProvider).value ?? const <Comensal>[];
  final momento = ref
      .watch(peticionProvider)
      .momentoEn(ref.watch(relojProvider).ahora());
  final ultima = (ref.watch(historialProvider(30)).value ?? const [])
      .where((c) => c.comida.momento == momento)
      .firstOrNull;
  return ref
      .watch(peticionProvider)
      .presentesEntre(activos, ultimaVez: ultima?.comida.comensales);
});
