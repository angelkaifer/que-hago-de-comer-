import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';
import 'package:path_provider/path_provider.dart';

import '../datos/proveedores.dart';
import '../importar/lector_entradas.dart';
import '../l10n/app_localizations.dart';

/// Prefijo con el que llegan los ficheros compartidos desde otra app.
const prefijoArchivo = 'archivo:';

/// Importar recetas desde un enlace, un texto pegado, un PDF, fotos o un
/// fichero. Lo que se encuentre se revisa en lote antes de guardar.
class ImportarPantalla extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  ///
  /// Args:
  ///   texto: enlace o texto compartido, o `archivo:` + rutas separadas por
  ///     saltos de línea; si llega, se lee al abrir.
  const ImportarPantalla({this.texto, super.key});

  /// Texto o ficheros compartidos.
  final String? texto;

  @override
  ConsumerState<ImportarPantalla> createState() => _ImportarState();
}

class _ImportarState extends ConsumerState<ImportarPantalla> {
  late final _entrada = TextEditingController(
    text: (widget.texto ?? '').startsWith(prefijoArchivo) ? '' : widget.texto,
  );
  bool _cargando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final texto = widget.texto ?? '';
    if (texto.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (texto.startsWith(prefijoArchivo)) {
        final rutas = texto
            .substring(prefijoArchivo.length)
            .split('\n')
            .where((r) => r.isNotEmpty)
            .toList();
        _leerFicheros(rutas);
      } else {
        _leerTexto();
      }
    });
  }

  @override
  void dispose() {
    _entrada.dispose();
    super.dispose();
  }

  /// Ejecuta una lectura mostrando el progreso y los errores.
  Future<void> _leer(
    Future<List<RecetaEncontrada>?> Function() leer, {
    String? sinRecetas,
  }) async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    final textos = Textos.of(context);
    try {
      final encontradas = await leer();
      if (!mounted || encontradas == null) return;
      if (encontradas.isEmpty) {
        setState(() => _error = sinRecetas ?? textos.importarNada);
        return;
      }
      context.pushReplacement('/importar/revisar', extra: encontradas);
    } on ErrorDominio catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _leerTexto() {
    final texto = _entrada.text.trim();
    final textos = Textos.of(context);
    if (texto.isEmpty) {
      setState(() => _error = textos.importarVacio);
      return Future.value();
    }
    return _leer(() async {
      final enlace = ImportarReceta.enlaceEn(texto);
      final leer = ref.read(leerDocumentoProvider);
      // Un enlace suelto (o con el título que añade el navegador).
      if (enlace != null && texto.length < 300) {
        final resultado = await ref.read(importarRecetaProvider).call(texto);
        switch (resultado) {
          case YaImportada(:final receta):
            if (mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(textos.yaImportada)));
              context.pushReplacement('/receta/${receta.id}');
            }
            return null;
          case Borrador(:final receta, :final foto):
            return [await leer.estructurada(receta, foto: foto)];
          case Varias(:final recetas):
            return recetas;
          case EnlaceAFichero(:final url, :final extension):
            return _leerEnlaceAFichero(url, extension);
        }
      }
      return leer(Documento.deTexto(texto, origen: 'Texto'));
    }, sinRecetas: textos.importarNadaTexto);
  }

  /// Descarga un PDF o una imagen enlazados y los lee como un fichero.
  Future<List<RecetaEncontrada>> _leerEnlaceAFichero(
    Uri url,
    String extension,
  ) async {
    final Uint8List bytes;
    try {
      bytes = await ref.read(clienteWebProvider).descargarFichero(url);
    } on ErrorDescarga catch (e) {
      throw ErrorDominio(e.mensaje);
    }
    final carpeta = await getTemporaryDirectory();
    final fichero = File('${carpeta.path}/enlace$extension');
    await fichero.writeAsBytes(bytes, flush: true);
    try {
      final documento = await ref
          .read(lectorEntradasProvider)
          .fichero(fichero.path);
      return await ref
          .read(leerDocumentoProvider)
          .call(documento, url: url.toString());
    } finally {
      if (fichero.existsSync()) await fichero.delete();
    }
  }

  Future<void> _leerFicheros(List<String> rutas) => _leer(() async {
    final lector = ref.read(lectorEntradasProvider);
    final fotos = rutas.every(
      (r) => extensionesImagen.any((e) => r.toLowerCase().endsWith(e)),
    );
    final documento = fotos && rutas.length > 1
        ? await lector.fotos(rutas)
        : await lector.fichero(rutas.single);
    return ref.read(leerDocumentoProvider).call(documento);
  });

  Future<void> _elegirFichero() async {
    final elegido = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensionesAdmitidas,
    );
    if (elegido.isEmpty) return;
    await _leerFicheros([elegido.single.xFile.path]);
  }

  Future<void> _fotos({required bool camara}) async {
    final selector = ImagePicker();
    final fotos = camara
        ? [?await selector.pickImage(source: ImageSource.camera)]
        : await selector.pickMultiImage();
    if (fotos.isNotEmpty) await _leerFicheros([for (final f in fotos) f.path]);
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
            controller: _entrada,
            minLines: 3,
            maxLines: 10,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              labelText: textos.enlace,
              alignLabelWithHint: true,
              errorText: _error,
              errorMaxLines: 4,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _cargando ? null : _leerTexto,
            child: _cargando
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Text(textos.importarLeyendo),
                    ],
                  )
                : Text(textos.importar),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _cargando ? null : _elegirFichero,
                icon: const Icon(Icons.description_outlined),
                label: Text(textos.importarFichero),
              ),
              OutlinedButton.icon(
                onPressed: _cargando ? null : () => _fotos(camara: true),
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(textos.importarCamara),
              ),
              OutlinedButton.icon(
                onPressed: _cargando ? null : () => _fotos(camara: false),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(textos.importarGaleria),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
