# ¿Qué hago de comer?

App móvil para Android e iOS que propone qué cocinar hoy según quién come: sus alergias, dietas y gustos, y lo que se comió los días anteriores para no repetir.

- **Sin cuentas ni servidor.** Todos los datos se guardan en el móvil.
- **Tres propuestas con su motivo**, para la comida o para la cena.
- **Recetario propio**: recetas iniciales, recetas tuyas y recetas importadas desde un enlace.

## Arquitectura

Monorepo con [workspace de Dart](https://dart.dev/tools/pub/workspaces):

| Paquete | Contiene | Depende de |
|---|---|---|
| `packages/nucleo` | Entidades, reglas de propuesta, casos de uso y puertos. Dart puro. | Nada externo |
| `app` | Interfaz Flutter, rutas, tema, textos e integración con el sistema | `nucleo` |

El núcleo no depende de Flutter, de la base de datos, de la red ni del reloj del sistema; una prueba lo vigila. Las decisiones de diseño están en [`docs/adr`](docs/adr).

## Desarrollo

Requisitos: Flutter 3.50.2 (Dart 3.14).

```bash
flutter pub get                       # dependencias de todo el workspace
dart format .                         # formato
flutter analyze --fatal-infos         # análisis estricto
(cd packages/nucleo && dart test)     # pruebas del núcleo
(cd app && flutter test)              # pruebas de la app
(cd app && flutter run)               # ejecutar en un emulador o móvil
```

## Licencia

[EUPL-1.2](LICENSE).

### Datos de terceros

El vocabulario de alimentos en otros idiomas
(`packages/nucleo/lib/src/importacion/vocabulario_alimentos.dart`) deriva de la
taxonomía de ingredientes de [Open Food Facts](https://world.openfoodfacts.org)
y se publica bajo la [Open Database License (ODbL) 1.0](https://opendatacommons.org/licenses/odbl/1-0/).
Se regenera con `python3 tool/vocabulario_off.py ingredients.txt`.
