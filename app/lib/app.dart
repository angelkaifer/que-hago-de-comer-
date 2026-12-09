import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'ajustes/preferencia_tema.dart';
import 'l10n/app_localizations.dart';
import 'rutas.dart';
import 'tema/tema.dart';

/// Raíz de la interfaz: tema, idioma y navegación.
class App extends ConsumerStatefulWidget {
  /// Crea la app.
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  late final GoRouter _rutas = crearRutas();

  @override
  void dispose() {
    _rutas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preferencia = ref.watch(preferenciaTemaProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => Textos.of(context).appTitulo,
      theme: temaClaro,
      darkTheme: temaOscuro,
      themeMode: preferencia.modo,
      locale: const Locale('es'),
      supportedLocales: Textos.supportedLocales,
      localizationsDelegates: const [
        Textos.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _rutas,
    );
  }
}
