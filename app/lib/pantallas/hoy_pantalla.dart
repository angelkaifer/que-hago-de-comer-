import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../comun/estado_vacio.dart';
import '../comun/reloj.dart';
import '../l10n/app_localizations.dart';

/// Pantalla principal: fecha, momento del día y propuestas.
class HoyPantalla extends ConsumerWidget {
  /// Crea la pantalla Hoy.
  const HoyPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    final ahora = ref.watch(relojProvider).ahora();
    final momento = Momento.para(ahora);
    final fecha = toBeginningOfSentenceCase(
      DateFormat("EEEE, d 'de' MMMM", 'es').format(ahora),
    );
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fecha,
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: tema.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        textos.appTitulo,
                        style: tema.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: textos.ajustes,
                  onPressed: () => context.push('/ajustes'),
                  icon: const Icon(Icons.settings_outlined),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SegmentedButton<Momento>(
              segments: [
                ButtonSegment(
                  value: Momento.comida,
                  label: Text(textos.momentoComida),
                ),
                ButtonSegment(
                  value: Momento.cena,
                  label: Text(textos.momentoCena),
                ),
              ],
              selected: {momento},
              onSelectionChanged: (_) {},
            ),
            const SizedBox(height: 48),
            EstadoVacio(icono: Icons.restaurant_menu, texto: textos.hoyVacio),
          ],
        ),
      ),
    );
  }
}
