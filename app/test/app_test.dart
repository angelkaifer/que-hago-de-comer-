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
///
/// [comensales] se dan de alta antes de pintar la app.
Future<BaseDatos> _abrir(
  WidgetTester tester,
  DateTime ahora, {
  BaseDatos? base,
  List<Comensal> comensales = const [],
}) async {
  final db = base ?? BaseDatos(NativeDatabase.memory());
  final dependencias = (await tester.runAsync(() async {
    final repo = RepositorioComensalesSql(db);
    for (final c in comensales) {
      await repo.guardar(c);
    }
    return prepararArranque(db);
  }))!;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...dependencias,
        relojProvider.overrideWithValue(_RelojFijo(ahora)),
      ],
      child: const App(),
    ),
  );
  await _asentar(tester);
  addTearDown(() => tester.runAsync(db.close));
  return db;
}

/// Deja que terminen las consultas a la base y se repinte la pantalla.
Future<void> _asentar(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }
}

Future<void> _tocar(WidgetTester tester, Finder objetivo) async {
  if (objetivo.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      objetivo,
      200,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tester.ensureVisible(objetivo);
  await tester.pumpAndSettle();
  await tester.tap(objetivo);
  await _asentar(tester);
}

final _familia = [
  Comensal(id: 0, nombre: 'Carmen'),
  Comensal(id: 0, nombre: 'Lucía', alergenos: {Alergeno.gluten}),
];

Momento _momentoSeleccionado(WidgetTester tester) => tester
    .widget<SegmentedButton<Momento>>(find.byType(SegmentedButton<Momento>))
    .selected
    .single;

void main() {
  testWidgets(
    'Hoy muestra la fecha en español y la comida antes de las 17:00',
    (tester) async {
      await _abrir(
        tester,
        DateTime(2026, 12, 11, 13, 30),
        comensales: _familia,
      );

      expect(find.text('Viernes, 11 de diciembre'), findsOneWidget);
      expect(find.text('¿Qué hago de comer?'), findsOneWidget);
      expect(_momentoSeleccionado(tester), Momento.comida);
    },
  );

  testWidgets('desde las 17:00 propone la cena', (tester) async {
    await _abrir(tester, DateTime(2026, 12, 11, 20, 0), comensales: _familia);

    expect(_momentoSeleccionado(tester), Momento.cena);
  });

  testWidgets('sin comensales invita a empezar y la bienvenida los crea', (
    tester,
  ) async {
    await _abrir(tester, DateTime(2026, 12, 11, 13));
    expect(find.byType(SegmentedButton<Momento>), findsNothing);

    await _tocar(tester, find.text('Empezar'));
    expect(find.text('¿Para quién cocinas?'), findsOneWidget);
    for (final nombre in ['Carmen', 'Lucía']) {
      await tester.enterText(find.byType(TextField), nombre);
      await _tocar(tester, find.text('Añadir'));
    }
    await _tocar(tester, find.text('Siguiente'));
    await _tocar(tester, find.widgetWithText(FilterChip, 'Gluten').last);
    await _tocar(tester, find.text('Listo'));

    expect(find.widgetWithText(FilterChip, 'Carmen'), findsOneWidget);
    expect(find.textContaining('Lucía: alergia a gluten'), findsOneWidget);
  });

  testWidgets('propone tres platos, apunta uno y se puede deshacer', (
    tester,
  ) async {
    await _abrir(tester, DateTime(2026, 12, 11, 13), comensales: _familia);

    await _tocar(tester, find.text('Dame tres ideas'));
    expect(find.text('Para la comida de hoy'), findsOneWidget);
    expect(find.text('Carmen y Lucía'), findsOneWidget);
    expect(find.text('Hacemos esta'), findsNWidgets(3));

    final primera = tester
        .widget<Text>(
          find
              .descendant(
                of: find.byType(Card).first,
                matching: find.byType(Text),
              )
              .first,
        )
        .data!;
    await _tocar(tester, find.text('Otras tres'));
    expect(find.text(primera), findsNothing);

    await _tocar(tester, find.text('Hacemos esta').first);
    expect(find.text('Apuntada como comida de hoy'), findsOneWidget);
    expect(find.text('Ingredientes'), findsOneWidget);

    await _tocar(tester, find.text('Deshacer'));
    expect(find.text('Dame tres ideas'), findsOneWidget);
    expect(find.text('Esta semana'), findsNothing);
  });

  testWidgets('lo apuntado aparece en «Esta semana»', (tester) async {
    await _abrir(tester, DateTime(2026, 12, 11, 13), comensales: _familia);

    await _tocar(tester, find.text('Dame tres ideas'));
    await _tocar(tester, find.text('Hacemos esta').first);
    await _tocar(tester, find.byType(BackButton));

    expect(find.text('Esta semana'), findsOneWidget);
    expect(find.text('Hoy, comida'), findsOneWidget);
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

    await _abrir(tester, DateTime(2026, 12, 11, 13), comensales: _familia);

    expect(tester.takeException(), isNull);
  });
}
