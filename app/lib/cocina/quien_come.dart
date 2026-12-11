import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../datos/consultas.dart';
import '../hoy/peticion.dart';
import '../l10n/app_localizations.dart';

/// Se asegura de que se sabe quién come antes de apuntar una comida.
///
/// Si en Hoy no hay nadie marcado, pregunta en una hoja con la familia para
/// elegir; si no hay comensales registrados, lo dice y ofrece añadir uno.
///
/// Args:
///   context: contexto de la pantalla.
///   ref: acceso a los proveedores.
///
/// Returns:
///   true si ya hay alguien marcado y se puede apuntar.
Future<bool> asegurarQuienCome(BuildContext context, WidgetRef ref) async {
  if (ref.read(presentesProvider).isNotEmpty) return true;
  final familia = await ref.read(comensalesProvider.future);
  if (!context.mounted) return false;
  if (familia.isEmpty) {
    final textos = Textos.of(context);
    final anadir = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                textos.sinComensalesRegistrados,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.person_add_alt),
                label: Text(textos.anadirComensal),
              ),
            ],
          ),
        ),
      ),
    );
    if ((anadir ?? false) && context.mounted) {
      await context.push('/comensales/nuevo');
    }
    return false;
  }
  final elegidos = await showModalBottomSheet<Set<int>>(
    context: context,
    builder: (context) => _ElegirQuienCome(familia: familia),
  );
  if (elegidos == null || elegidos.isEmpty) return false;
  final control = ref.read(peticionProvider.notifier);
  for (final id in elegidos) {
    control.alternar(id, ref.read(presentesProvider));
  }
  return ref.read(presentesProvider).isNotEmpty;
}

class _ElegirQuienCome extends StatefulWidget {
  const _ElegirQuienCome({required this.familia});

  final List<Comensal> familia;

  @override
  State<_ElegirQuienCome> createState() => _ElegirQuienComeState();
}

class _ElegirQuienComeState extends State<_ElegirQuienCome> {
  late final Set<int> _marcados = {for (final c in widget.familia) c.id};

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              textos.quienCome,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in widget.familia)
                  FilterChip(
                    label: Text(c.nombre),
                    selected: _marcados.contains(c.id),
                    onSelected: (si) => setState(
                      () => si ? _marcados.add(c.id) : _marcados.remove(c.id),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _marcados.isEmpty
                  ? null
                  : () => Navigator.pop(context, _marcados),
              child: Text(textos.listo),
            ),
          ],
        ),
      ),
    );
  }
}
