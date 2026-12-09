import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nucleo/nucleo.dart';

/// Reloj real del dispositivo, en hora local.
class RelojSistema implements Reloj {
  /// Crea el reloj del sistema.
  const RelojSistema();

  @override
  DateTime ahora() => DateTime.now();
}

/// Proveedor del reloj; las pruebas lo sustituyen por uno fijo.
final relojProvider = Provider<Reloj>((ref) => const RelojSistema());
