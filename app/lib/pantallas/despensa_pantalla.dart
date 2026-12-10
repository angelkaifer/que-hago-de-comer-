import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../comun/cargando.dart';
import '../comun/reloj.dart';
import '../datos/consultas.dart';
import '../datos/proveedores.dart';
import '../despensa/compras.dart';
import '../despensa/textos_compras.dart';
import '../importar/lector_entradas.dart';
import '../l10n/app_localizations.dart';

/// Lo que probablemente hay en casa.
///
/// No se escanea la cocina: se dice una vez qué hay siempre y luego bastan
/// gestos de un segundo (apuntar la compra, leer el ticket, contestar una
/// pregunta). Lo cocinado se descuenta solo.
class DespensaPantalla extends ConsumerWidget {
  /// Crea la pantalla.
  const DespensaPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Textos.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(textos.navDespensa)),
      body: Cargando(
        valor: ref.watch(despensaProvider),
        datos: (estado) => _Contenido(estado: estado),
      ),
    );
  }
}

class _Contenido extends ConsumerWidget {
  const _Contenido({required this.estado});

  final EstadoDespensaHoy estado;

  Dia _hoy(WidgetRef ref) => Dia.de(ref.read(relojProvider).ahora());

  void _avisar(BuildContext context, String texto) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(texto)));

  Future<void> _apuntar(
    BuildContext context,
    WidgetRef ref,
    String texto, {
    bool ticket = false,
  }) async {
    final textos = Textos.of(context);
    final vistos = await ref
        .read(gestionarDespensaProvider)
        .apuntarCompra(texto, _hoy(ref), ticket: ticket);
    ref.invalidate(despensaProvider);
    if (!context.mounted) return;
    _avisar(
      context,
      vistos.isEmpty
          ? textos.compraNada
          : textos.compraApuntada(vistos.map((b) => b.nombre).join(', ')),
    );
  }

  Future<void> _compra(BuildContext context, WidgetRef ref) async {
    final texto = await showDialog<String>(
      context: context,
      builder: (context) => const _DialogoCompra(),
    );
    if (texto == null || texto.trim().isEmpty || !context.mounted) return;
    await _apuntar(context, ref, texto);
  }

  Future<void> _ticket(BuildContext context, WidgetRef ref) async {
    final textos = Textos.of(context);
    final foto = await ImagePicker().pickImage(source: ImageSource.camera);
    if (foto == null || !context.mounted) return;
    _avisar(context, textos.ticketLeyendo);
    try {
      final documento = await ref.read(lectorEntradasProvider).fotos([
        foto.path,
      ]);
      if (!context.mounted) return;
      await context.push(
        '/despensa/ticket',
        extra: documento.lineas.map((l) => l.texto).join('\n'),
      );
    } on ErrorDominio catch (e) {
      if (context.mounted) _avisar(context, e.mensaje);
    }
  }

  Future<void> _estropeado(
    BuildContext context,
    WidgetRef ref,
    IngredienteBase base,
  ) async {
    final textos = Textos.of(context);
    final merma = await seEstropeo(ref, base);
    if (!context.mounted) return;
    _avisar(
      context,
      merma == null
          ? textos.estropeadoSinPrecio(base.nombre)
          : textos.estropeado(base.nombre, euros(merma.importe)),
    );
  }

  Future<void> _cambiar(
    WidgetRef ref,
    IngredienteBase base,
    EstadoDespensa? estado,
  ) async {
    final caso = ref.read(gestionarDespensaProvider);
    if (estado == null) {
      await caso.olvidar(base.id);
    } else {
      await caso.marcar([base.id], estado, _hoy(ref));
    }
    ref.invalidate(despensaProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    final recetas = ref.watch(recetasProvider).value ?? const <Receta>[];
    final preguntaId = estado.probable.pregunta(recetas);
    final pregunta = preguntaId == null ? null : estado.catalogo[preguntaId];
    final seguras = estado.con(Certeza.segura);
    final dudosas = estado.con(Certeza.dudosa);
    final faltan = estado.con(Certeza.falta);
    Widget seccion(String titulo, List<IngredienteBase> lista) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Text(titulo, style: tema.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final b in lista)
              _Articulo(
                base: b,
                siempre:
                    estado.probable.articulo(b.id)?.estado ==
                    EstadoDespensa.siempre,
                cambiar: (e) => _cambiar(ref, b, e),
                estropeado: () => _estropeado(context, ref, b),
              ),
          ],
        ),
      ],
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (estado.vacia)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    textos.despensaEmpezarTitulo,
                    style: tema.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(textos.despensaEmpezarDetalle),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => context.push('/despensa/siempre'),
                    child: Text(textos.despensaSiempre),
                  ),
                ],
              ),
            ),
          ),
        if (pregunta case final base?)
          Card(
            color: tema.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    textos.despensaPregunta(base.nombre),
                    style: tema.textTheme.titleMedium,
                  ),
                  Text(textos.despensaPreguntaPorQue),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () async {
                          await ref
                              .read(gestionarDespensaProvider)
                              .responder(base.id, hay: false, hoy: _hoy(ref));
                          ref.invalidate(despensaProvider);
                        },
                        child: Text(textos.no),
                      ),
                      FilledButton.tonal(
                        onPressed: () async {
                          await ref
                              .read(gestionarDespensaProvider)
                              .responder(base.id, hay: true, hoy: _hoy(ref));
                          ref.invalidate(despensaProvider);
                        },
                        child: Text(textos.si),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _compra(context, ref),
                icon: const Icon(Icons.shopping_basket_outlined),
                label: Text(textos.apuntarCompra),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _ticket(context, ref),
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(textos.leerTicket),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push('/despensa/lista'),
                icon: const Icon(Icons.checklist),
                label: Text(textos.listaCompra),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push('/despensa/gasto'),
                icon: const Icon(Icons.euro),
                label: Text(textos.gastoTitulo),
              ),
            ),
          ],
        ),
        if (seguras.isNotEmpty) seccion(textos.despensaHay, seguras),
        if (dudosas.isNotEmpty) seccion(textos.despensaQuiza, dudosas),
        if (faltan.isNotEmpty) seccion(textos.despensaFalta, faltan),
        if (!estado.vacia) ...[
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: () => context.push('/despensa/siempre'),
            icon: const Icon(Icons.edit_outlined),
            label: Text(textos.despensaSiempreEditar(estado.siempre.length)),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          textos.despensaComoFunciona,
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Valor del menú para «Se estropeó».
const _estropeado = 99;

/// Un ingrediente de la despensa; al pulsarlo se cambia su estado.
class _Articulo extends StatelessWidget {
  const _Articulo({
    required this.base,
    required this.siempre,
    required this.cambiar,
    required this.estropeado,
  });

  final IngredienteBase base;
  final bool siempre;
  final void Function(EstadoDespensa?) cambiar;
  final VoidCallback estropeado;

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    // «Olvidar» no tiene estado: se usa la lista de estados más un hueco.
    return PopupMenuButton<int>(
      tooltip: base.nombre,
      onSelected: (i) => i == _estropeado
          ? estropeado()
          : cambiar(
              i < EstadoDespensa.values.length
                  ? EstadoDespensa.values[i]
                  : null,
            ),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: EstadoDespensa.tengo.index,
          child: Text(textos.hay),
        ),
        PopupMenuItem(
          value: EstadoDespensa.noTengo.index,
          child: Text(textos.seAcabo),
        ),
        PopupMenuItem(
          value: EstadoDespensa.siempre.index,
          child: Text(textos.siempreHay),
        ),
        PopupMenuItem(value: _estropeado, child: Text(textos.seEstropeo)),
        PopupMenuItem(
          value: EstadoDespensa.values.length,
          child: Text(textos.olvidar),
        ),
      ],
      child: Chip(
        avatar: siempre ? const Icon(Icons.push_pin_outlined, size: 16) : null,
        label: Text(base.nombre),
      ),
    );
  }
}

/// Diálogo para escribir o dictar la compra.
class _DialogoCompra extends StatefulWidget {
  const _DialogoCompra();

  @override
  State<_DialogoCompra> createState() => _DialogoCompraState();
}

class _DialogoCompraState extends State<_DialogoCompra> {
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    return AlertDialog(
      title: Text(textos.apuntarCompra),
      content: TextField(
        controller: _texto,
        autofocus: true,
        minLines: 2,
        maxLines: 5,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: textos.compraEjemplo,
          helperText: textos.compraDictar,
          helperMaxLines: 2,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(textos.cancelar),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _texto.text),
          child: Text(textos.apuntar),
        ),
      ],
    );
  }
}

/// Elegir lo que siempre hay en casa.
///
/// No se da nada por supuesto: cada casa marca lo suyo. Los básicos se
/// muestran primero solo como sugerencia.
class DespensaSiemprePantalla extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const DespensaSiemprePantalla({super.key});

  @override
  ConsumerState<DespensaSiemprePantalla> createState() => _SiempreState();
}

class _SiempreState extends ConsumerState<DespensaSiemprePantalla> {
  Set<int>? _marcados;
  String _filtro = '';

  Future<void> _guardar() async {
    await ref
        .read(gestionarDespensaProvider)
        .fijarSiempre(_marcados ?? {}, Dia.de(ref.read(relojProvider).ahora()));
    ref.invalidate(despensaProvider);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    final estado = ref.watch(despensaProvider).value;
    final catalogo = ref.watch(ingredientesBaseProvider).value;
    if (estado == null || catalogo == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final marcados = _marcados ??= {for (final b in estado.siempre) b.id};
    final filtro = normalizar(_filtro);
    final visibles =
        [
          for (final b in catalogo)
            if (filtro.isEmpty || b.nombre.contains(filtro)) b,
        ]..sort((a, b) {
          final basico = (b.basico ? 1 : 0) - (a.basico ? 1 : 0);
          return basico != 0 ? basico : a.nombre.compareTo(b.nombre);
        });
    return Scaffold(
      appBar: AppBar(
        title: Text(textos.despensaSiempre),
        actions: [TextButton(onPressed: _guardar, child: Text(textos.guardar))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(textos.despensaSiempreDetalle),
          const SizedBox(height: 12),
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: textos.buscarIngrediente,
            ),
            onChanged: (v) => setState(() => _filtro = v),
          ),
          const SizedBox(height: 12),
          Text(
            textos.despensaMarcados(marcados.length),
            style: tema.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final b in visibles)
                FilterChip(
                  label: Text(b.nombre),
                  selected: marcados.contains(b.id),
                  onSelected: (si) => setState(
                    () => si ? marcados.add(b.id) : marcados.remove(b.id),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
