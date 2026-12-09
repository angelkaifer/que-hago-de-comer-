import 'package:material_ui/material_ui.dart';

import '../comun/estado_vacio.dart';

/// Sección de primer nivel que aún no tiene contenido.
class SeccionVaciaPantalla extends StatelessWidget {
  /// Crea la sección con su título y su mensaje de estado vacío.
  const SeccionVaciaPantalla({
    required this.titulo,
    required this.icono,
    required this.texto,
    super.key,
  });

  /// Título de la barra superior.
  final String titulo;

  /// Icono del estado vacío.
  final IconData icono;

  /// Texto del estado vacío.
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: EstadoVacio(icono: icono, texto: texto),
    );
  }
}
