import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../ajustes/avisos.dart';
import '../ajustes/modo_sencillo.dart';
import '../ajustes/preferencia_tema.dart';
import '../ajustes/servicios.dart';
import '../ajustes/tu_cocina.dart';
import '../ajustes/variedad.dart';
import '../comun/cargando.dart';
import '../comun/reloj.dart';
import '../datos/consultas.dart';
import '../datos/proveedores.dart';
import '../l10n/app_localizations.dart';
import '../recetas/fotos.dart';
import 'avisos_seccion.dart';

/// Ajustes: apariencia, avisos, variedad, copia de datos y licencia.
class AjustesPantalla extends ConsumerWidget {
  /// Crea la pantalla de ajustes.
  const AjustesPantalla({super.key});

  void _avisar(BuildContext context, String texto) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(texto)));

  Future<bool> _confirmar(
    BuildContext context,
    String pregunta,
    String accion,
  ) async {
    final textos = Textos.of(context);
    final si = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(pregunta),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(textos.cancelar),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(accion),
          ),
        ],
      ),
    );
    return si ?? false;
  }

  Future<void> _exportar(WidgetRef ref) async {
    final ahora = ref.read(relojProvider).ahora();
    final fotos = await ref.read(almacenFotosProvider).exportar();
    final json = await ref
        .read(copiaDatosProvider)
        .exportar(ahora, fotos: fotos);
    await ref
        .read(archivosProvider)
        .compartir('que-hago-de-comer-${Dia.de(ahora).iso}.json', json);
  }

  Future<void> _restaurar(BuildContext context, WidgetRef ref) async {
    final textos = Textos.of(context);
    final json = await ref.read(archivosProvider).elegir();
    if (json == null || !context.mounted) return;
    if (!await _confirmar(
      context,
      textos.restaurarConfirmar,
      textos.confirmar,
    )) {
      return;
    }
    try {
      final fotos = await ref.read(copiaDatosProvider).restaurar(json);
      await ref.read(almacenFotosProvider).restaurar(fotos);
    } on ErrorDominio catch (e) {
      if (context.mounted) _avisar(context, e.mensaje);
      return;
    }
    await _trasCambiarTodo(ref);
    if (context.mounted) _avisar(context, textos.copiaRestaurada);
  }

  Future<void> _borrar(BuildContext context, WidgetRef ref) async {
    final textos = Textos.of(context);
    if (!await _confirmar(context, textos.borrarConfirmar, textos.borrar)) {
      return;
    }
    await ref.read(copiaDatosProvider).borrarTodo();
    await _trasCambiarTodo(ref);
    if (context.mounted) _avisar(context, textos.datosBorrados);
  }

  /// Relee datos, tema y avisos tras sustituirlos.
  Future<void> _trasCambiarTodo(WidgetRef ref) async {
    refrescarTodo(ref);
    ref.invalidate(variedadProvider);
    final tema = await ref.read(repositorioAjustesProvider).leer(claveTema);
    await ref
        .read(preferenciaTemaProvider.notifier)
        .elegir(PreferenciaTema.desde(tema));
    await ref.read(planAvisosProvider.notifier).recargar();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Textos.of(context);
    final preferencia = ref.watch(preferenciaTemaProvider);
    return Scaffold(
      appBar: AppBar(title: Text(textos.ajustes)),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          TituloBloque(textos.apariencia),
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
                  contentPadding: EdgeInsets.zero,
                  value: PreferenciaTema.sistema,
                  title: Text(textos.temaSistema),
                  subtitle: Text(textos.temaSistemaDetalle),
                ),
                RadioListTile(
                  contentPadding: EdgeInsets.zero,
                  value: PreferenciaTema.oscuro,
                  title: Text(textos.temaOscuro),
                ),
                RadioListTile(
                  contentPadding: EdgeInsets.zero,
                  value: PreferenciaTema.claro,
                  title: Text(textos.temaClaro),
                ),
              ],
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(textos.modoSencillo),
            subtitle: Text(textos.modoSencilloDetalle),
            value: ref.watch(modoSencilloProvider).value ?? false,
            onChanged: (v) => unawaited(
              ref.read(modoSencilloProvider.notifier).fijar(activo: v),
            ),
          ),
          TituloBloque(textos.avisos),
          const AvisosSeccion(),
          const _Variedad(),
          const _TuCocina(),
          TituloBloque(textos.tusDatos),
          Text(textos.tusDatosDetalle),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.ios_share),
            title: Text(textos.exportarCopia),
            subtitle: Text(textos.exportarCopiaDetalle),
            onTap: () => _exportar(ref),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.settings_backup_restore),
            title: Text(textos.restaurarCopia),
            subtitle: Text(textos.restaurarCopiaDetalle),
            onTap: () => _restaurar(context, ref),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(textos.borrarDatos),
            subtitle: Text(textos.borrarDatosDetalle),
            onTap: () => _borrar(context, ref),
          ),
          TituloBloque(textos.acercaDe),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(textos.glosario),
            onTap: () => context.push('/glosario'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(textos.licencias),
            subtitle: Text(textos.licenciaApp),
            onTap: () => showLicensePage(
              context: context,
              applicationName: textos.appTitulo,
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Días antes de repetir plato y tipo de plato (HU-17).
class _Variedad extends ConsumerWidget {
  const _Variedad();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Textos.of(context);
    final v = ref.watch(variedadProvider).value;
    if (v == null) return const SizedBox.shrink();
    final control = ref.read(variedadProvider.notifier);
    Widget deslizador(String etiqueta, int valor, ValueChanged<int> cambiar) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta),
            Slider(
              value: valor.toDouble(),
              max: Pesos.rangoDias.max.toDouble(),
              divisions: Pesos.rangoDias.max,
              label: '$valor',
              semanticFormatterCallback: (_) => etiqueta,
              onChanged: (n) => cambiar(n.round()),
            ),
          ],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TituloBloque(textos.variedad),
        deslizador(
          textos.diasPlato(v.plato),
          v.plato,
          (n) => control.guardar((plato: n, grupo: v.grupo)),
        ),
        deslizador(
          textos.diasGrupo(v.grupo),
          v.grupo,
          (n) => control.guardar((plato: v.plato, grupo: n)),
        ),
        Text(
          textos.variedadEjemplo(v.plato, v.grupo),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Fuegos y horno de la cocina, para el plan de tiempos.
class _TuCocina extends ConsumerWidget {
  const _TuCocina();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Textos.of(context);
    final cocina = ref.watch(cocinaProvider).value ?? const Cocina();
    void fijar(Cocina c) =>
        unawaited(ref.read(cocinaProvider.notifier).fijar(c));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloBloque(textos.tuCocina),
        Text(textos.tuCocinaAyuda),
        const SizedBox(height: 12),
        Text(textos.fuegos, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            for (var n = 1; n <= 6; n++)
              ButtonSegment(value: n, label: Text('$n')),
          ],
          selected: {cocina.fuegos},
          onSelectionChanged: (s) =>
              fijar(Cocina(fuegos: s.single, horno: cocina.horno)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(textos.hayHorno),
          value: cocina.horno,
          onChanged: (v) => fijar(Cocina(fuegos: cocina.fuegos, horno: v)),
        ),
      ],
    );
  }
}
