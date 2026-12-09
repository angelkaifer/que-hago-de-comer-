import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../datos/proveedores.dart';
import '../l10n/app_localizations.dart';

/// Importa una receta desde un enlace pegado o compartido.
class ImportarPantalla extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  ///
  /// Args:
  ///   texto: texto compartido con el enlace; si llega, se importa al abrir.
  const ImportarPantalla({this.texto, super.key});

  /// Texto inicial.
  final String? texto;

  @override
  ConsumerState<ImportarPantalla> createState() => _ImportarState();
}

class _ImportarState extends ConsumerState<ImportarPantalla> {
  late final _enlace = TextEditingController(text: widget.texto);
  bool _cargando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if ((widget.texto ?? '').isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _importar());
    }
  }

  @override
  void dispose() {
    _enlace.dispose();
    super.dispose();
  }

  Future<void> _importar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final resultado = await ref
          .read(importarRecetaProvider)
          .call(_enlace.text);
      if (!mounted) return;
      switch (resultado) {
        case YaImportada(:final receta):
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(Textos.of(context).yaImportada)),
          );
          context.pushReplacement('/receta/${receta.id}');
        case Borrador(:final receta):
          context.pushReplacement('/recetario/nueva', extra: receta);
      }
    } on ErrorDominio catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(textos.importarTitulo)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(textos.importarDetalle),
          const SizedBox(height: 8),
          Text(
            textos.importarAndroid,
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _enlace,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: textos.enlace,
              prefixIcon: const Icon(Icons.link),
              errorText: _error,
              errorMaxLines: 4,
            ),
            onSubmitted: (_) => _importar(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _cargando ? null : _importar,
            child: _cargando
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(textos.importar),
          ),
        ],
      ),
    );
  }
}
