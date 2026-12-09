import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../comun/cargando.dart';
import '../datos/consultas.dart';
import '../l10n/app_localizations.dart';

/// Recetario: buscar, filtrar por tipo de plato y añadir recetas.
class RecetarioPantalla extends ConsumerStatefulWidget {
  /// Crea el recetario.
  const RecetarioPantalla({super.key});

  @override
  ConsumerState<RecetarioPantalla> createState() => _RecetarioState();
}

class _RecetarioState extends ConsumerState<RecetarioPantalla> {
  String _texto = '';
  GrupoPlato? _grupo;
  int? _minutos;
  Momento? _momento;

  bool _encaja(Receta r) =>
      (_grupo == null || r.grupo == _grupo) &&
      (_minutos == null || r.minutos <= _minutos!) &&
      (_momento == null || r.sirvePara(_momento!)) &&
      normalizar(r.titulo).contains(normalizar(_texto));

  Widget _fila<T>(
    List<T?> valores,
    T? elegido,
    String Function(T?) etiqueta,
    ValueChanged<T?> elegir,
  ) => SizedBox(
    height: 48,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        for (final v in valores)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(etiqueta(v)),
              selected: elegido == v,
              onSelected: (_) => setState(() => elegir(v)),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(textos.navRecetario),
        actions: [
          IconButton(
            tooltip: textos.importarTitulo,
            onPressed: () => context.push('/importar'),
            icon: const Icon(Icons.link),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/recetario/nueva'),
        icon: const Icon(Icons.add),
        label: Text(textos.nuevaReceta),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: textos.buscarReceta,
              ),
              onChanged: (t) => setState(() => _texto = t),
            ),
          ),
          _fila<GrupoPlato>(
            [null, ...GrupoPlato.values],
            _grupo,
            (g) => g?.etiqueta ?? textos.todos,
            (g) => _grupo = g,
          ),
          _fila<int>(
            [null, 20, 40, 60],
            _minutos,
            (m) => m == null ? textos.cualquierTiempo : textos.hastaMinutos(m),
            (m) => _minutos = m,
          ),
          _fila<Momento>(
            [null, ...Momento.values],
            _momento,
            (m) => switch (m) {
              null => textos.cualquierMomento,
              Momento.comida => textos.momentoComida,
              Momento.cena => textos.momentoCena,
            },
            (m) => _momento = m,
          ),
          Expanded(
            child: Cargando(
              valor: ref.watch(recetasProvider),
              datos: (recetas) {
                final visibles = recetas.where(_encaja).toList();
                if (visibles.isEmpty) {
                  return Center(child: Text(textos.sinResultados));
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: visibles.length,
                  itemBuilder: (context, i) {
                    final r = visibles[i];
                    return ListTile(
                      title: Text(r.titulo),
                      subtitle: Text(
                        '${r.grupo.etiqueta} · ${textos.minutos(r.minutos)}',
                      ),
                      onTap: () => context.push('/receta/${r.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
