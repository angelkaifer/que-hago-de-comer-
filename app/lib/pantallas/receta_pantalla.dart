import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../comun/cargando.dart';
import '../comun/textos_dominio.dart';
import '../datos/consultas.dart';
import '../datos/proveedores.dart';
import '../hoy/apunte.dart';
import '../l10n/app_localizations.dart';

/// Ficha de una receta; si viene de «Hacemos esta», permite deshacer.
class RecetaPantalla extends ConsumerWidget {
  /// Crea la ficha.
  ///
  /// Args:
  ///   id: receta a mostrar.
  ///   apunte: comida recién apuntada, o null si solo se consulta.
  const RecetaPantalla({required this.id, this.apunte, super.key});

  /// Receta.
  final int id;

  /// Apunte que se puede deshacer.
  final Apunte? apunte;

  Future<void> _deshacer(BuildContext context, WidgetRef ref) async {
    final a = apunte!;
    await ref.read(deshacerComidaProvider).call(a.dia, a.momento, a.previa);
    ref.invalidate(semanaProvider);
    if (context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Textos.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: Cargando(
        valor: ref.watch(recetaProvider(id)),
        datos: (receta) => receta == null
            ? Center(child: Text(textos.recetaNoExiste))
            : _Ficha(receta: receta),
      ),
      bottomNavigationBar: apunte == null
          ? null
          : SafeArea(
              child: Material(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          apunte!.momento == Momento.comida
                              ? textos.apuntadaComida
                              : textos.apuntadaCena,
                        ),
                      ),
                      TextButton(
                        onPressed: () => _deshacer(context, ref),
                        child: Text(textos.deshacer),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _Ficha extends StatelessWidget {
  const _Ficha({required this.receta});

  final Receta receta;

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        Semantics(
          header: true,
          child: Text(receta.titulo, style: tema.textTheme.headlineSmall),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(label: Text(textos.minutos(receta.minutos))),
            Chip(label: Text(textos.raciones(receta.raciones))),
            Chip(label: Text(receta.grupo.etiqueta)),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          !receta.alergenosRevisados
              ? textos.alergenosSinRevisar
              : receta.alergenos.isEmpty
              ? textos.sinAlergenos
              : textos.alergenos(listaAlergenos(textos, receta.alergenos)),
          style: tema.textTheme.bodyMedium?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
        TituloBloque(textos.ingredientes),
        for (final l in receta.ingredientes)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text('•  ${l.texto}'),
          ),
        TituloBloque(textos.pasos),
        for (final (i, p) in receta.pasos.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 28,
                  child: Text('${i + 1}.', style: tema.textTheme.titleSmall),
                ),
                Expanded(child: Text(p)),
              ],
            ),
          ),
      ],
    );
  }
}
