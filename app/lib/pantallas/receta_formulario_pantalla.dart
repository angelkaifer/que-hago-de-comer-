import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../comun/cargando.dart';
import '../datos/consultas.dart';
import '../datos/proveedores.dart';
import '../l10n/app_localizations.dart';

/// Alta o edición de una receta.
///
/// Guardar marca los alérgenos como revisados: quien guarda ha visto la lista.
class RecetaFormularioPantalla extends ConsumerWidget {
  /// Crea el formulario.
  ///
  /// Args:
  ///   id: receta a editar, o null para una nueva.
  ///   borrador: datos iniciales de una receta nueva (p. ej. importada).
  ///   devolver: en vez de guardar, cierra la pantalla devolviendo la
  ///     receta corregida (revisión de una importación en lote).
  const RecetaFormularioPantalla({
    this.id,
    this.borrador,
    this.devolver = false,
    super.key,
  });

  /// Receta a editar.
  final int? id;

  /// Receta sin guardar con la que rellenar el formulario.
  final Receta? borrador;

  /// Devuelve la receta en lugar de guardarla.
  final bool devolver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Textos.of(context);
    final titulo = id == null ? textos.nuevaReceta : textos.editarReceta;
    if (id == null) {
      return _Formulario(titulo: titulo, inicial: borrador, devolver: devolver);
    }
    return Cargando(
      valor: ref.watch(recetaProvider(id!)),
      datos: (receta) => _Formulario(titulo: titulo, inicial: receta),
    );
  }
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({
    required this.titulo,
    this.inicial,
    this.devolver = false,
  });

  final String titulo;
  final Receta? inicial;
  final bool devolver;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  final _clave = GlobalKey<FormState>();
  late final _titulo = TextEditingController(text: widget.inicial?.titulo);
  late final _minutos = TextEditingController(
    text: '${widget.inicial?.minutos ?? 30}',
  );
  late final _raciones = TextEditingController(
    text: '${widget.inicial?.raciones ?? 4}',
  );
  late final _ingredientes = TextEditingController(
    text: widget.inicial?.ingredientes.map((l) => l.texto).join('\n'),
  );
  late final _pasos = TextEditingController(
    text: widget.inicial?.pasos.join('\n'),
  );
  late GrupoPlato _grupo = widget.inicial?.grupo ?? GrupoPlato.otro;
  late bool _comida = widget.inicial?.aptaComida ?? true;
  late bool _cena = widget.inicial?.aptaCena ?? true;
  late final Set<Alergeno> _alergenos = {...?widget.inicial?.alergenos};
  late final Set<TipoDieta> _dietas = {...?widget.inicial?.dietasQueCumple};
  String? _error;

  @override
  void dispose() {
    for (final c in [_titulo, _minutos, _raciones, _ingredientes, _pasos]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _lineas(TextEditingController c) => c.text
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();

  String? _obligatorio(String? valor, Textos textos) =>
      (valor ?? '').trim().isEmpty ? textos.campoObligatorio : null;

  String? _positivo(String? valor, Textos textos) =>
      (int.tryParse(valor ?? '') ?? 0) > 0 ? null : textos.numeroPositivo;

  Future<void> _guardar() async {
    if (!_clave.currentState!.validate()) return;
    final base = widget.inicial;
    try {
      final receta = Receta(
        id: base?.id ?? 0,
        titulo: _titulo.text,
        grupo: _grupo,
        minutos: int.parse(_minutos.text),
        raciones: int.parse(_raciones.text),
        aptaComida: _comida,
        aptaCena: _cena,
        origen: base?.origen ?? OrigenReceta.propia,
        urlOrigen: base?.urlOrigen,
        alergenos: _alergenos,
        dietasQueCumple: _dietas,
        ingredientes: [
          for (final l in _lineas(_ingredientes)) LineaIngrediente(texto: l),
        ],
        pasos: _lineas(_pasos),
      );
      if (widget.devolver) {
        context.pop(receta);
        return;
      }
      final guardada = await ref.read(guardarRecetaProvider).call(receta);
      ref
        ..invalidate(recetasProvider)
        ..invalidate(recetaProvider(guardada.id));
      if (!mounted) return;
      if (base == null || base.id == 0) {
        context.pushReplacement('/receta/${guardada.id}');
      } else {
        context.pop();
      }
    } on ErrorDominio catch (e) {
      setState(() => _error = e.mensaje);
    }
  }

  Widget _chips<T>(
    Iterable<T> valores,
    Set<T> marcados,
    String Function(T) etiqueta,
  ) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final v in valores)
        FilterChip(
          label: Text(etiqueta(v)),
          selected: marcados.contains(v),
          onSelected: (si) =>
              setState(() => si ? marcados.add(v) : marcados.remove(v)),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titulo),
        actions: [TextButton(onPressed: _guardar, child: Text(textos.guardar))],
      ),
      body: Form(
        key: _clave,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: tema.colorScheme.error),
                ),
              ),
            if (widget.inicial?.alergenosRevisados == false)
              Card(
                color: tema.colorScheme.tertiaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(textos.revisaAlergenos),
                ),
              ),
            TextFormField(
              controller: _titulo,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: textos.titulo),
              validator: (v) => _obligatorio(v, textos),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<GrupoPlato>(
              initialValue: _grupo,
              decoration: InputDecoration(labelText: textos.grupo),
              items: [
                for (final g in GrupoPlato.values)
                  DropdownMenuItem(value: g, child: Text(g.etiqueta)),
              ],
              onChanged: (g) => setState(() => _grupo = g ?? _grupo),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _minutos,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: textos.minutosCampo),
                    validator: (v) => _positivo(v, textos),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _raciones,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: textos.racionesCampo,
                    ),
                    validator: (v) => _positivo(v, textos),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(textos.sirveParaComida),
              value: _comida,
              onChanged: (v) => setState(() => _comida = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(textos.sirveParaCena),
              value: _cena,
              onChanged: (v) => setState(() => _cena = v),
            ),
            TituloBloque(textos.alergenosCampo),
            _chips(Alergeno.values, _alergenos, (a) => a.etiqueta),
            TituloBloque(textos.dietasQueCumple),
            _chips(TipoDieta.values, _dietas, (d) => d.etiqueta),
            const SizedBox(height: 16),
            TextFormField(
              controller: _ingredientes,
              minLines: 4,
              maxLines: null,
              decoration: InputDecoration(labelText: textos.ingredientesCampo),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _pasos,
              minLines: 4,
              maxLines: null,
              decoration: InputDecoration(labelText: textos.pasosCampo),
            ),
          ],
        ),
      ),
    );
  }
}
