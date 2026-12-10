import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../comun/cargando.dart';
import '../despensa/compras.dart';
import '../despensa/textos_compras.dart';
import '../l10n/app_localizations.dart';

/// Lista de la compra por secciones del súper.
///
/// Se marca en la tienda; al terminar, lo comprado entra en la despensa.
class ListaCompraPantalla extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const ListaCompraPantalla({super.key});

  @override
  ConsumerState<ListaCompraPantalla> createState() =>
      _ListaCompraPantallaState();
}

class _ListaCompraPantallaState extends ConsumerState<ListaCompraPantalla> {
  final _texto = TextEditingController();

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
    await anadirALista(ref, texto.split(RegExp(r'[,\n]')));
  }

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(textos.listaCompra)),
      body: Cargando(
        valor: ref.watch(listaCompraProvider),
        datos: (lista) {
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
                  onDismissed: (_) => borrarDeLista(ref, a),
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: a.comprado,
                    title: Text(
                      a.texto,
                      style: a.comprado
                          ? const TextStyle(
                              decoration: TextDecoration.lineThrough,
                            )
                          : null,
                    ),
                    onChanged: (_) => alternarComprado(ref, a),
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
