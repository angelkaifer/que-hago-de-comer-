import 'package:datos/datos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';
import 'package:que_hago_de_comer/datos/proveedores.dart';
import 'package:que_hago_de_comer/importar/cliente_web_http.dart';

import 'ayudantes.dart';

/// Página de ejemplo escrita para estas pruebas.
const _pagina = '''
<html><head><script type="application/ld+json">
{"@context":"https://schema.org","@type":"Recipe","name":"Pollo al limón de prueba",
 "totalTime":"PT40M","recipeYield":"3",
 "recipeIngredient":["1 pollo","2 limones"],
 "recipeInstructions":[{"@type":"HowToStep","text":"Asa el pollo con limón."}]}
</script></head><body></body></html>''';

class _WebFija implements ClienteWeb {
  @override
  Future<String> descargar(Uri url) async => _pagina;
}

void main() {
  group('ClienteWebHttp', () {
    test('descarga con agente genérico y rechaza lo que no es web', () async {
      late http.Request pedida;
      final cliente = ClienteWebHttp(
        cliente: MockClient((r) async {
          pedida = r;
          return http.Response.bytes('<p>ñ</p>'.codeUnits, 200);
        }),
      );
      expect(
        await cliente.descargar(Uri.parse('https://a.example/r')),
        isNotEmpty,
      );
      expect(pedida.headers['User-Agent'], ClienteWebHttp.agente);
      await expectLater(
        cliente.descargar(Uri.parse('file:///etc/passwd')),
        throwsFormatException,
      );
    });

    test('falla con códigos de error y páginas enormes', () async {
      final error = ClienteWebHttp(
        cliente: MockClient((r) async => http.Response('', 404)),
      );
      await expectLater(
        error.descargar(Uri.parse('https://a.example/x')),
        throwsA(isA<http.ClientException>()),
      );
      final enorme = ClienteWebHttp(
        maximoBytes: 10,
        cliente: MockClient((r) async => http.Response('x' * 11, 200)),
      );
      await expectLater(
        enorme.descargar(Uri.parse('https://a.example/x')),
        throwsA(isA<http.ClientException>()),
      );
    });
  });

  testWidgets('importa por enlace, se revisa y se guarda', (tester) async {
    final db = await abrir(
      tester,
      DateTime(2026, 12, 11, 13),
      comensales: familia,
      extra: [clienteWebProvider.overrideWithValue(_WebFija())],
    );
    await tocar(tester, find.text('Recetario'));
    await tocar(tester, find.byTooltip('Importar receta'));
    await tester.enterText(
      find.byType(TextField),
      'Mira https://recetas.example.org/pollo',
    );
    await tocar(tester, find.text('Importar'));

    expect(find.text('Nueva receta'), findsOneWidget);
    expect(find.textContaining('Revisa los alérgenos'), findsOneWidget);
    expect(find.text('Pollo al limón de prueba'), findsOneWidget);
    await tocar(tester, find.text('Guardar'));
    await verPasos(tester);
    expect(find.text('Asa el pollo con limón.'), findsOneWidget);

    final guardada = (await tester.runAsync(
      () =>
          RepositorioRecetasSql(db).porUrl('https://recetas.example.org/pollo'),
    ))!;
    expect(guardada.origen, OrigenReceta.importada);
    expect(guardada.grupo, GrupoPlato.carne);
    expect(guardada.alergenosRevisados, isTrue);

    await tocar(tester, find.byType(BackButton));
    await tocar(tester, find.byTooltip('Importar receta'));
    await tester.enterText(
      find.byType(TextField),
      'https://recetas.example.org/pollo',
    );
    await tocar(tester, find.text('Importar'));
    expect(find.text('Ya tenías esta receta.'), findsOneWidget);
  });
}
