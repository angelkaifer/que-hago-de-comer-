import 'package:datos/datos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:que_hago_de_comer/ajustes/servicios.dart';

import 'ayudantes.dart';

class _ArchivosFalsos implements Archivos {
  String? nombre;
  String? compartido;
  String? paraElegir;

  @override
  Future<void> compartir(String nombre, String contenido) async {
    this.nombre = nombre;
    compartido = contenido;
  }

  @override
  Future<String?> elegir() async => paraElegir;
}

class _AvisosFalsos implements Avisos {
  _AvisosFalsos({this.permiso = true});

  final bool permiso;
  (int, int)? programado;

  @override
  Future<bool> programarDiario(
    int hora,
    int minuto,
    String titulo,
    String cuerpo,
  ) async {
    if (permiso) programado = (hora, minuto);
    return permiso;
  }

  @override
  Future<void> cancelar() async => programado = null;
}

void main() {
  final hoy = DateTime(2026, 12, 11, 13);

  Future<void> abrirAjustes(WidgetTester tester) async {
    await tocar(tester, find.byTooltip('Ajustes'));
  }

  testWidgets('exporta, borra y restaura una copia', (tester) async {
    final archivos = _ArchivosFalsos();
    final db = await abrir(
      tester,
      hoy,
      comensales: familia,
      extra: [
        archivosProvider.overrideWithValue(archivos),
        avisosProvider.overrideWithValue(_AvisosFalsos()),
      ],
    );
    await abrirAjustes(tester);

    await tocar(tester, find.text('Exportar copia'));
    expect(archivos.nombre, 'que-hago-de-comer-2026-12-11.json');
    expect(archivos.compartido, contains('Lucía'));

    await tocar(tester, find.text('Borrar todos los datos'));
    await tocar(tester, find.text('Borrar'));
    await esperarA(tester, find.text('Datos borrados.'));
    expect(find.text('Datos borrados.'), findsOneWidget);
    expect(
      await tester.runAsync(() => RepositorioComensalesSql(db).todos()),
      isEmpty,
    );

    archivos.paraElegir = archivos.compartido;
    await tocar(tester, find.text('Restaurar copia'));
    await tocar(tester, find.text('Confirmar'));
    await esperarA(tester, find.text('Copia restaurada.'));
    expect(find.text('Copia restaurada.'), findsOneWidget);
    expect(
      (await tester.runAsync(() => RepositorioComensalesSql(db).todos()))!
          .map((c) => c.nombre),
      ['Carmen', 'Lucía'],
    );

    archivos.paraElegir = '{"formato": "otra"}';
    await tocar(tester, find.text('Restaurar copia'));
    await tocar(tester, find.text('Confirmar'));
    await esperarA(tester, find.text('El fichero no es una copia de la app.'));
    expect(find.text('El fichero no es una copia de la app.'), findsOneWidget);
  });

  testWidgets('el recordatorio diario se programa y se apaga', (tester) async {
    final avisos = _AvisosFalsos();
    final db = await abrir(
      tester,
      hoy,
      extra: [avisosProvider.overrideWithValue(avisos)],
    );
    await abrirAjustes(tester);

    await tocar(tester, find.text('Recordatorio diario'));
    await tocar(tester, find.text('ACEPTAR'));
    expect(avisos.programado, (11, 0));
    expect(
      await tester.runAsync(() => RepositorioAjustesSql(db).leer('aviso')),
      '11:00',
    );

    await tocar(tester, find.text('Recordatorio diario'));
    expect(avisos.programado, isNull);
    expect(find.text('Desactivado'), findsOneWidget);
  });

  testWidgets('sin permiso de notificaciones lo explica', (tester) async {
    await abrir(
      tester,
      hoy,
      extra: [avisosProvider.overrideWithValue(_AvisosFalsos(permiso: false))],
    );
    await abrirAjustes(tester);
    await tocar(tester, find.text('Recordatorio diario'));
    await tocar(tester, find.text('ACEPTAR'));
    expect(find.textContaining('Sin permiso'), findsOneWidget);
    expect(find.text('Desactivado'), findsOneWidget);
  });

  testWidgets('muestra las licencias', (tester) async {
    await abrir(tester, hoy);
    await abrirAjustes(tester);
    await tocar(tester, find.text('Licencias'));
    expect(find.byType(LicensePage), findsOneWidget);
  });
}
