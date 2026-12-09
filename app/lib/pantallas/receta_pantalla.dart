import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../comun/cargando.dart';
import '../comun/textos_dominio.dart';
import '../datos/consultas.dart';
import '../datos/proveedores.dart';
import '../hoy/apunte.dart';
import '../hoy/peticion.dart';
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
    ref.invalidate(historialProvider);
    if (context.mounted) context.pop();
  }

  Future<void> _archivar(BuildContext context, WidgetRef ref) async {
    final receta = await ref.read(recetaProvider(id).future);
    if (receta == null) return;
    await ref
        .read(repositorioRecetasProvider)
        .guardar(receta.copiar(archivada: true));
    ref
      ..invalidate(recetasProvider)
      ..invalidate(recetaProvider(id));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(Textos.of(context).recetaArchivada)));
    context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Textos.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: textos.editarReceta,
            onPressed: () => context.push('/receta/$id/editar'),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: textos.archivar,
            onPressed: () => _archivar(context, ref),
            icon: const Icon(Icons.archive_outlined),
          ),
        ],
      ),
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

class _Ficha extends ConsumerStatefulWidget {
  const _Ficha({required this.receta});

  final Receta receta;

  @override
  ConsumerState<_Ficha> createState() => _FichaState();
}

class _FichaState extends ConsumerState<_Ficha> {
  int? _raciones;

  @override
  void initState() {
    super.initState();
    unawaited(_pantallaEncendida(true));
  }

  @override
  void dispose() {
    unawaited(_pantallaEncendida(false));
    super.dispose();
  }

  /// La pantalla no se apaga mientras se cocina (HU-08).
  static Future<void> _pantallaEncendida(bool encendida) async {
    try {
      await WakelockPlus.toggle(enable: encendida);
    } on Object {
      // Sin soporte en la plataforma (p. ej. pruebas): no es imprescindible.
    }
  }

  @override
  Widget build(BuildContext context) {
    final receta = widget.receta;
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    final comen = ref.watch(presentesProvider).length;
    final raciones = _raciones ?? (comen == 0 ? receta.raciones : comen);
    final factor = raciones / receta.raciones;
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
        Row(
          children: [
            Expanded(child: Text(textos.racionesPara)),
            IconButton(
              tooltip: textos.menosRaciones,
              onPressed: raciones > 1
                  ? () => setState(() => _raciones = raciones - 1)
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text(textos.raciones(raciones)),
            IconButton(
              tooltip: textos.masRaciones,
              onPressed: raciones < 99
                  ? () => setState(() => _raciones = raciones + 1)
                  : null,
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
        for (final l in receta.ingredientes)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text('•  ${escalarIngrediente(l.texto, factor)}'),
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
        _Gustos(recetaId: receta.id),
      ],
    );
  }
}

/// Opinión de cada comensal activo sobre la receta.
class _Gustos extends ConsumerWidget {
  const _Gustos({required this.recetaId});

  final int recetaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Textos.of(context);
    final comensales = ref.watch(comensalesProvider).value ?? const [];
    final gustos = ref.watch(gustosRecetaProvider).value ?? const {};
    if (comensales.isEmpty) return const SizedBox.shrink();
    Future<void> fijar(int comensalId, GustoReceta? gusto) async {
      await ref.read(valorarProvider).receta(comensalId, recetaId, gusto);
      ref.invalidate(gustosRecetaProvider);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TituloBloque(textos.queOsParece),
        for (final c in comensales)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(width: 96, child: Text(c.nombre)),
                for (final (gusto, etiqueta) in [
                  (GustoReceta.leGusta, textos.leGusta),
                  (GustoReceta.noLeGusta, textos.noLeGusta),
                ])
                  ChoiceChip(
                    label: Text(etiqueta),
                    selected: gustos[(c.id, recetaId)] == gusto,
                    onSelected: (si) => fijar(c.id, si ? gusto : null),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
