import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Marco con la barra inferior de navegación entre las cinco secciones.
class MarcoPrincipal extends StatelessWidget {
  /// Crea el marco alrededor de la rama activa.
  const MarcoPrincipal({required this.navegacion, super.key});

  /// Estado de las ramas de navegación que gestiona go_router.
  final StatefulNavigationShell navegacion;

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    return Scaffold(
      body: navegacion,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navegacion.currentIndex,
        onDestinationSelected: (indice) => navegacion.goBranch(
          indice,
          initialLocation: indice == navegacion.currentIndex,
        ),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.restaurant_outlined),
            selectedIcon: const Icon(Icons.restaurant),
            label: textos.navHoy,
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book),
            label: textos.navRecetario,
          ),
          NavigationDestination(
            icon: const Icon(Icons.kitchen_outlined),
            selectedIcon: const Icon(Icons.kitchen),
            label: textos.navDespensa,
          ),
          NavigationDestination(
            icon: const Icon(Icons.people_outline),
            selectedIcon: const Icon(Icons.people),
            label: textos.navComensales,
          ),
          NavigationDestination(
            icon: const Icon(Icons.history),
            label: textos.navHistorial,
          ),
        ],
      ),
    );
  }
}
