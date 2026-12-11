import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../comun/cargando.dart';
import '../despensa/compras.dart';
import '../despensa/textos_compras.dart';
import '../l10n/app_localizations.dart';

/// Lista de la compra por secciones del súper.
///
/// Se marca en la tienda: tocar o deslizar a la derecha mete el artículo en
/// el carro; deslizar a la izquierda lo descarta (con «Deshacer»). Una
/// pulsación larga abre la selección para terminar la compra o borrar
/// varios a la vez. Al terminar, lo comprado entra en la despensa.
class ListaCompraPantalla extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const ListaCompraPantalla({super.key});

  @override
  ConsumerState<ListaCompraPantalla> createState() =>
      _ListaCompraPantallaState();
}

class _ListaCompraPantallaState extends ConsumerState<ListaCompraPantalla> {
  final _texto = TextEditingController();

  /// Ids elegidos en el modo selección (vacío = sin selección).
  final _elegidos = <int>{};

  /// Ids descartados que deben salir del árbol ya, antes de que la base
  /// de datos responda (lo exige Dismissible).
  final _ocultos = <int>{};

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _avisar(String texto) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));

  Future<void> _anadir() async {
    final texto = _texto.text;
    if (texto.trim().isEmpty) return;
    _texto.clear();
    await anadirALista(ref, [texto]);
  }

  void _alternarEleccion(ArticuloLista a) => setState(
    () =>
        _elegidos.contains(a.id) ? _elegidos.remove(a.id) : _elegidos.add(a.id),
  );

  Future<void> _descartar(List<ArticuloLista> articulos) async {
    final textos = Textos.of(context);
    final mensajero = ScaffoldMessenger.of(context);
    await borrarVariosDeLista(ref, articulos);
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(textos.borradosDeLista(articulos.length)),
          action: SnackBarAction(
            label: textos.deshacer,
            onPressed: () => recuperarEnLista(ref, articulos),
          ),
        ),
      );
  }

  Future<void> _borrarElegidos(List<ArticuloLista> elegidos) async {
    final textos = Textos.of(context);
    if (elegidos.length > 1) {
      final si = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(textos.confirmarBorrarLista(elegidos.length)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(textos.cancelar),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(textos.borrar),
            ),
          ],
        ),
      );
      if (si != true) return;
    }
    setState(_elegidos.clear);
    await _descartar(elegidos);
  }

  Future<void> _terminarElegidos(List<ArticuloLista> elegidos) async {
    final textos = Textos.of(context);
    if (elegidos.length > 1) {
      final si = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(textos.confirmarTerminarLista(elegidos.length)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(textos.cancelar),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(textos.terminarCompra),
            ),
          ],
        ),
      );
      if (si != true) return;
    }
    setState(_elegidos.clear);
    final n = await terminarCompraDe(ref, elegidos);
    _avisar(textos.compraTerminada(n));
  }

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    final lista = ref.watch(listaCompraProvider).value ?? const [];
    final elegidos = [
      for (final a in lista)
        if (_elegidos.contains(a.id)) a,
    ];
    final eligiendo = elegidos.isNotEmpty;
    return Scaffold(
      appBar: eligiendo
          ? AppBar(
              leading: IconButton(
                tooltip: textos.cancelar,
                onPressed: () => setState(_elegidos.clear),
                icon: const Icon(Icons.close),
              ),
              title: Text(textos.elegidosN(elegidos.length)),
              actions: [
                IconButton(
                  tooltip: textos.terminarCompra,
                  onPressed: () => _terminarElegidos(elegidos),
                  icon: const Icon(Icons.shopping_cart_checkout),
                ),
                IconButton(
                  tooltip: textos.borrarDeLaLista,
                  onPressed: () => _borrarElegidos(elegidos),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            )
          : AppBar(title: Text(textos.listaCompra)),
      body: Cargando(
        valor: ref.watch(listaCompraProvider),
        datos: (todos) {
          final lista = [
            for (final a in todos)
              if (!_ocultos.contains(a.id)) a,
          ];
          final hayComprados = lista.any((a) => a.comprado);
          CategoriaGasto? seccion;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              TextField(
                controller: _texto,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: textos.listaAnadirAyuda,
                  suffixIcon: IconButton(
                    tooltip: textos.anadir,
                    onPressed: _anadir,
                    icon: const Icon(Icons.add),
                  ),
                ),
                onSubmitted: (_) => _anadir(),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () async {
                    final n = await anadirLoQueFalta(ref);
                    _avisar(textos.anadidosALista(n));
                  },
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: Text(textos.anadirLoQueSeAcabo),
                ),
              ),
              if (lista.isNotEmpty)
                Text(
                  textos.listaAyudaGestos,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
              if (lista.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Text(textos.listaVacia, textAlign: TextAlign.center),
                ),
              for (final a in lista) ...[
                if (!a.comprado && a.seccion != seccion)
                  Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 4),
                    child: Text(
                      nombreCategoria(textos, seccion = a.seccion),
                      style: tema.textTheme.titleSmall?.copyWith(
                        color: tema.colorScheme.primary,
                      ),
                    ),
                  ),
                Dismissible(
                  key: ValueKey(a.id),
                  background: _Fondo(
                    color: tema.colorScheme.primaryContainer,
                    icono: Icons.shopping_cart_outlined,
                    texto: a.comprado ? textos.sacarDelCarro : textos.alCarro,
                    alineacion: Alignment.centerLeft,
                  ),
                  secondaryBackground: _Fondo(
                    color: tema.colorScheme.errorContainer,
                    icono: Icons.delete_outline,
                    texto: textos.descartar,
                    alineacion: Alignment.centerRight,
                  ),
                  confirmDismiss: (direccion) async {
                    if (direccion == DismissDirection.startToEnd) {
                      await alternarComprado(ref, a);
                      return false;
                    }
                    return true;
                  },
                  onDismissed: (_) {
                    setState(() => _ocultos.add(a.id));
                    unawaited(_descartar([a]));
                  },
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    selected: _elegidos.contains(a.id),
                    leading: eligiendo
                        ? Icon(
                            _elegidos.contains(a.id)
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                          )
                        : Checkbox(
                            value: a.comprado,
                            onChanged: (_) => alternarComprado(ref, a),
                          ),
                    title: Text(
                      a.texto,
                      style: a.comprado
                          ? const TextStyle(
                              decoration: TextDecoration.lineThrough,
                            )
                          : null,
                    ),
                    onTap: eligiendo
                        ? () => _alternarEleccion(a)
                        : () => alternarComprado(ref, a),
                    onLongPress: () => _alternarEleccion(a),
                  ),
                ),
              ],
              if (hayComprados) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final n = await terminarCompra(ref);
                    _avisar(textos.compraTerminada(n));
                  },
                  child: Text(textos.terminarCompra),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Fondo que se ve al deslizar un artículo.
class _Fondo extends StatelessWidget {
  const _Fondo({
    required this.color,
    required this.icono,
    required this.texto,
    required this.alineacion,
  });

  final Color color;
  final IconData icono;
  final String texto;
  final Alignment alineacion;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: color,
    child: Align(
      alignment: alineacion,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Icon(icono), const SizedBox(width: 8), Text(texto)],
        ),
      ),
    ),
  );
}
