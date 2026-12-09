import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../ajustes/preferencia_tema.dart';
import '../l10n/app_localizations.dart';

/// Ajustes de la app. Por ahora, la apariencia.
class AjustesPantalla extends ConsumerWidget {
  /// Crea la pantalla de ajustes.
  const AjustesPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Textos.of(context);
    final preferencia = ref.watch(preferenciaTemaProvider);
    return Scaffold(
      appBar: AppBar(title: Text(textos.ajustes)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              textos.apariencia,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          RadioGroup<PreferenciaTema>(
            groupValue: preferencia,
            onChanged: (valor) {
              if (valor != null) {
                unawaited(
                  ref.read(preferenciaTemaProvider.notifier).elegir(valor),
                );
              }
            },
            child: Column(
              children: [
                RadioListTile(
                  value: PreferenciaTema.sistema,
                  title: Text(textos.temaSistema),
                  subtitle: Text(textos.temaSistemaDetalle),
                ),
                RadioListTile(
                  value: PreferenciaTema.oscuro,
                  title: Text(textos.temaOscuro),
                ),
                RadioListTile(
                  value: PreferenciaTema.claro,
                  title: Text(textos.temaClaro),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
