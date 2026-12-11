import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Un temporizador con nombre del modo cocina.
@immutable
class Temporizador {
  /// Crea un temporizador.
  ///
  /// Args:
  ///   id: identificador (el paso del guion o un número libre).
  ///   nombre: para qué es («Lentejas»).
  ///   total: duración completa.
  ///   restante: lo que falta.
  ///   enMarcha: si está contando.
  const Temporizador({
    required this.id,
    required this.nombre,
    required this.total,
    required this.restante,
    this.enMarcha = true,
  });

  /// Identificador.
  final int id;

  /// Para qué es.
  final String nombre;

  /// Duración completa.
  final Duration total;

  /// Lo que falta.
  final Duration restante;

  /// Si está contando.
  final bool enMarcha;

  /// Si ya ha llegado a cero.
  bool get cumplido => restante <= Duration.zero;

  /// Copia con cambios.
  Temporizador copiar({Duration? restante, bool? enMarcha}) => Temporizador(
    id: id,
    nombre: nombre,
    total: total,
    restante: restante ?? this.restante,
    enMarcha: enMarcha ?? this.enMarcha,
  );
}

/// Varios temporizadores a la vez, que siguen contando al cambiar de paso.
///
/// No usa relojes propios: la pantalla llama a [tic] cada segundo, así las
/// pruebas controlan el tiempo.
class Temporizadores extends Notifier<List<Temporizador>> {
  @override
  List<Temporizador> build() => const [];

  /// Temporizadores actuales, para leerlos fuera de la interfaz.
  List<Temporizador> get lista => state;

  /// Pone en marcha, pausa o reanuda el temporizador de un id.
  ///
  /// Si no existe o ya terminó, empieza de nuevo con [total].
  ///
  /// Args:
  ///   id: identificador.
  ///   nombre: para qué es.
  ///   total: duración.
  ///
  /// Returns:
  ///   El temporizador tal como queda.
  Temporizador alternar(int id, String nombre, Duration total) {
    final actual = state.where((t) => t.id == id).firstOrNull;
    final nuevo = actual == null || actual.cumplido
        ? Temporizador(id: id, nombre: nombre, total: total, restante: total)
        : actual.copiar(enMarcha: !actual.enMarcha);
    state = [
      for (final t in state)
        if (t.id != id) t,
      nuevo,
    ];
    return nuevo;
  }

  /// Pausa todos los que cuentan o, si ninguno cuenta, reanuda los parados.
  void pausarTodos() {
    final alguno = state.any((t) => t.enMarcha && !t.cumplido);
    state = [
      for (final t in state) t.cumplido ? t : t.copiar(enMarcha: !alguno),
    ];
  }

  /// Quita un temporizador.
  ///
  /// Args:
  ///   id: identificador.
  void quitar(int id) => state = [
    for (final t in state)
      if (t.id != id) t,
  ];

  /// Avanza un segundo los que cuentan.
  ///
  /// Returns:
  ///   Los que acaban de llegar a cero en este segundo.
  List<Temporizador> tic() {
    final cumplidos = <Temporizador>[];
    state = [
      for (final t in state)
        if (t.enMarcha && !t.cumplido)
          () {
            final n = t.copiar(
              restante: t.restante - const Duration(seconds: 1),
            );
            if (n.cumplido) cumplidos.add(n);
            return n.cumplido ? n.copiar(enMarcha: false) : n;
          }()
        else
          t,
    ];
    return cumplidos;
  }
}

/// Temporizadores de la sesión de cocina en curso.
final temporizadoresProvider =
    NotifierProvider.autoDispose<Temporizadores, List<Temporizador>>(
      Temporizadores.new,
    );
