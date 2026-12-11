import 'package:datos/datos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';
import 'package:que_hago_de_comer/cocina/voz.dart';

import 'ayudantes.dart';

class _VozFalsa implements Voz {
  final leidos = <String>[];

  @override
  Future<void> leer(String texto) async => leidos.add(texto);

  @override
  Future<void> callar() async {}
}

void main() {
  final hoy = DateTime(2026, 12, 11, 13);

  Future<void> abrirLentejas(WidgetTester tester) async {
    await tocar(tester, find.text('Recetario'));
    await tester.enterText(find.byType(TextField), 'lentejas estofadas');
    await asentar(tester);
    await tocar(tester, find.text('Lentejas estofadas'));
  }

  testWidgets('la ficha muestra lo esencial y los pasos con temporizador', (
    tester,
  ) async {
    await abrir(tester, hoy, comensales: familia);
    await abrirLentejas(tester);

    expect(find.text('55 min'), findsOneWidget);
    expect(find.text('Contiene apio'), findsOneWidget);
    await buscar(tester, find.text('Hoy coméis 2'));
    expect(find.text('Hoy coméis 2'), findsOneWidget);

    await buscar(tester, find.text('lentejas pardinas'));
    await tocar(tester, find.text('lentejas pardinas'));
    final tachado = tester.widget<Text>(find.text('lentejas pardinas'));
    expect(tachado.style?.decoration, TextDecoration.lineThrough);

    await verPasos(tester);
    await buscar(tester, find.text('30 min'));
    expect(find.text('30 min'), findsOneWidget);
    expect(find.text('200 g de lentejas'), findsOneWidget);
  });

  testWidgets('modo cocina: pasos, voz, temporizador, sobras y apunte', (
    tester,
  ) async {
    final voz = _VozFalsa();
    final db = await abrir(
      tester,
      hoy,
      comensales: familia,
      extra: [vozProvider.overrideWithValue(voz)],
    );
    await abrirLentejas(tester);
    await tocar(tester, find.text('Empezar a cocinar'));

    // Lucía es alérgica al gluten: primero, el paso de higiene.
    expect(find.text('PASO 1 DE 9'), findsOneWidget);
    expect(find.textContaining('Hay alergia a gluten'), findsOneWidget);
    expect(find.textContaining('No reutilices aceite'), findsOneWidget);
    await tocar(tester, find.text('Siguiente'));
    expect(find.text('Anterior'), findsOneWidget);
    await tocar(tester, find.byTooltip('Leer el paso en voz alta'));
    expect(voz.leidos.single, startsWith('Paso 2 de 9. Lava las lentejas'));
    expect(find.text('En este paso'), findsOneWidget);
    expect(find.text('200 g de lentejas'), findsOneWidget);

    for (var i = 0; i < 6; i++) {
      await tocar(tester, find.text('Siguiente'));
    }
    expect(find.text('30:00'), findsOneWidget);
    await tocar(tester, find.text('Iniciar'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining(RegExp(r'^29:5\d$')), findsOneWidget);
    expect(find.text('Pausar'), findsOneWidget);

    await tocar(tester, find.text('Anterior'));
    final chip = find.textContaining('Paso 8: 29:5');
    expect(chip, findsOneWidget);
    await tocar(tester, chip);
    expect(find.text('PASO 8 DE 9'), findsOneWidget);

    await tester.pump(const Duration(minutes: 30));
    expect(find.text('¡Tiempo! Paso 8'), findsOneWidget);
    expect(find.text('Iniciar'), findsOneWidget);

    await tocar(tester, find.text('Siguiente'));

    await tocar(tester, find.text('Terminar'));
    expect(find.text('¡Listo! Buen provecho'), findsOneWidget);
    // Recién cocinado no se pide opinión: solo si ha sobrado.
    expect(find.text('Le gusta'), findsNothing);
    expect(find.text('¿Ha sobrado de la olla?'), findsOneWidget);
    await tocar(tester, find.widgetWithText(ChoiceChip, '1 o 2 raciones'));
    await tocar(tester, find.text('Guardar'));
    await esperarA(tester, find.textContaining('Guardado en la nevera'));
    expect(
      find.text('Guardado en la nevera: hasta el lunes 14.'),
      findsOneWidget,
    );
    await tocar(tester, find.text('Apuntar como comida de hoy'));
    await esperarA(tester, find.text('Apuntada como comida de hoy'));
    expect(find.text('Apuntada como comida de hoy'), findsOneWidget);

    final (restos, comida, queTal) = (await tester.runAsync(
      () async => (
        await RepositorioRestosSql(db).todos(),
        await RepositorioComidasSql(db).en(Dia.de(hoy), Momento.comida),
        await RepositorioAjustesSql(db).leer('que_tal'),
      ),
    ))!;
    expect(restos.single.raciones, 1.5);
    expect(restos.single.caducaEl, Dia(2026, 12, 14));
    expect(comida, isNotNull);
    expect(queTal, contains('2026-12-11T14:00'));
  });

  testWidgets('sin nadie marcado, pregunta quién come antes de apuntar', (
    tester,
  ) async {
    final db = await abrir(tester, hoy, comensales: familia);
    await tocar(tester, find.widgetWithText(FilterChip, 'Carmen'));
    await tocar(tester, find.widgetWithText(FilterChip, 'Lucía'));
    await abrirLentejas(tester);

    await tocar(tester, find.text('Apuntar como comida de hoy'));
    expect(find.text('¿Quién come?'), findsWidgets);
    await tocar(tester, find.text('Listo'));
    await esperarA(tester, find.text('Deshacer'));
    final comida = await tester.runAsync(
      () => RepositorioComidasSql(db).en(Dia.de(hoy), Momento.comida),
    );
    expect(comida!.comensales, hasLength(2));
  });

  testWidgets('sin comensales registrados lo dice y ofrece añadir', (
    tester,
  ) async {
    await abrir(tester, hoy);
    await abrirLentejas(tester);
    await tocar(tester, find.text('Apuntar como comida de hoy'));
    expect(
      find.textContaining('No hay comensales registrados por el momento'),
      findsOneWidget,
    );
    expect(find.text('Añadir comensal'), findsOneWidget);
  });

  testWidgets('se apunta desde la ficha y se deshace', (tester) async {
    final db = await abrir(tester, hoy, comensales: familia);
    await abrirLentejas(tester);

    await tocar(tester, find.text('Apuntar como comida de hoy'));
    await esperarA(tester, find.text('Deshacer'));
    expect(find.text('Apuntada como comida de hoy'), findsOneWidget);

    await tocar(tester, find.text('Deshacer'));
    await esperarA(tester, find.text('Apuntar como comida de hoy'));
    expect(
      await tester.runAsync(
        () => RepositorioComidasSql(db).en(Dia.de(hoy), Momento.comida),
      ),
      isNull,
    );
  });
}
