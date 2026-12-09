import 'package:datos/datos.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';
import 'package:que_hago_de_comer/ajustes/preferencia_tema.dart';
import 'package:que_hago_de_comer/app.dart';
import 'package:que_hago_de_comer/arranque.dart';
import 'package:que_hago_de_comer/comun/reloj.dart';

class _RelojFijo implements Reloj {
  const _RelojFijo(this._ahora);

  final DateTime _ahora;

  @override
  DateTime ahora() => _ahora;
}

/// Abre la app sobre una base en memoria ya sembrada.
Future<BaseDatos> _abrir(
  WidgetTester tester,
  DateTime ahora, {
  BaseDatos? base,
}) async {
  final db = base ?? BaseDatos(NativeDatabase.memory());
  final dependencias = (await tester.runAsync(() => prepararArranque(db)))!;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...dependencias,
        relojProvider.overrideWithValue(_RelojFijo(ahora)),
      ],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() => tester.runAsync(db.close));
  return db;
}

Momento _momentoSeleccionado(WidgetTester tester) => tester
    .widget<SegmentedButton<Momento>>(find.byType(SegmentedButton<Momento>))
    .selected
    .single;

void main() {
  testWidgets(
    'Hoy muestra la fecha en español y la comida antes de las 17:00',
    (tester) async {
      await _abrir(tester, DateTime(2026, 12, 11, 13, 30));

      expect(find.text('Viernes, 11 de diciembre'), findsOneWidget);
      expect(find.text('¿Qué hago de comer?'), findsOneWidget);
      expect(_momentoSeleccionado(tester), Momento.comida);
    },
  );

  testWidgets('desde las 17:00 propone la cena', (tester) async {
    await _abrir(tester, DateTime(2026, 12, 11, 20, 0));

    expect(_momentoSeleccionado(tester), Momento.cena);
  });

  testWidgets('la barra inferior lleva a cada sección', (tester) async {
    await _abrir(tester, DateTime(2026, 12, 11, 13));

    await tester.tap(find.text('Recetario'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Aquí estarán tus recetas'), findsOneWidget);

    await tester.tap(find.text('Comensales'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Añade a las personas'), findsOneWidget);

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lo que vayáis comiendo'), findsOneWidget);
  });

  testWidgets('el tema sigue al sistema y se puede fijar en oscuro o claro', (
    tester,
  ) async {
    await _abrir(tester, DateTime(2026, 12, 11, 13));
    ThemeMode modo() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;

    expect(modo(), ThemeMode.system);

    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();
    expect(modo(), ThemeMode.dark);

    await tester.tap(find.text('Claro'));
    await tester.pumpAndSettle();
    expect(modo(), ThemeMode.light);
  });

  testWidgets('el tema elegido se recuerda al volver a abrir', (tester) async {
    final db = BaseDatos(NativeDatabase.memory());
    await tester.runAsync(
      () => RepositorioAjustesSql(db).escribir(claveTema, 'oscuro'),
    );
    await _abrir(tester, DateTime(2026, 12, 11, 13), base: db);

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets('Hoy no se desborda con letra al 200 % en un móvil pequeño', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _abrir(tester, DateTime(2026, 12, 11, 13));

    expect(tester.takeException(), isNull);
  });
}
