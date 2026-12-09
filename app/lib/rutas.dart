import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'pantallas/ajustes_pantalla.dart';
import 'pantallas/hoy_pantalla.dart';
import 'pantallas/marco_principal.dart';
import 'pantallas/seccion_vacia_pantalla.dart';

/// Crea el enrutador de la app.
///
/// Las cuatro secciones de la barra inferior conservan su propia pila de
/// navegación; Ajustes se abre encima de todas.
///
/// Returns:
///   Enrutador listo para `MaterialApp.router`.
GoRouter crearRutas() => GoRouter(
  initialLocation: '/hoy',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navegacion) =>
          MarcoPrincipal(navegacion: navegacion),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/hoy',
              builder: (context, state) => const HoyPantalla(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/recetario',
              builder: (context, state) => SeccionVaciaPantalla(
                titulo: Textos.of(context).navRecetario,
                icono: Icons.menu_book_outlined,
                texto: Textos.of(context).recetarioVacio,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/comensales',
              builder: (context, state) => SeccionVaciaPantalla(
                titulo: Textos.of(context).navComensales,
                icono: Icons.people_outline,
                texto: Textos.of(context).comensalesVacio,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/historial',
              builder: (context, state) => SeccionVaciaPantalla(
                titulo: Textos.of(context).navHistorial,
                icono: Icons.history,
                texto: Textos.of(context).historialVacio,
              ),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/ajustes',
      builder: (context, state) => const AjustesPantalla(),
    ),
  ],
);
