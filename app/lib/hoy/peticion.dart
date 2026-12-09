import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nucleo/nucleo.dart';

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
  ///
  /// Returns:
  ///   Los marcados que siguen activos, o todos si no se ha tocado.
  Set<int> presentesEntre(List<Comensal> activos) {
    final ids = {for (final c in activos) c.id};
    return presentes?.intersection(ids) ?? ids;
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
  ///   activos: comensales activos, para partir de «todos».
  void alternar(int id, List<Comensal> activos) {
    final actuales = {...state.presentesEntre(activos)};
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
