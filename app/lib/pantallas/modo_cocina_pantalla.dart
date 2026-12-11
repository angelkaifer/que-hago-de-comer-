import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../cocina/apuntar.dart';
import '../cocina/formato.dart';
import '../cocina/pantalla_encendida.dart';
import '../cocina/quien_come.dart';
import '../cocina/voz.dart';
import '../comun/cargando.dart';
import '../comun/reloj.dart';
import '../datos/consultas.dart';
import '../datos/proveedores.dart';
import '../hoy/peticion.dart';
import '../l10n/app_localizations.dart';
import '../recetas/nivel.dart';
import '../recetas/paso_guiado_vista.dart';
import '../restos/restos.dart';
import '../restos/restos_vistas.dart';
import '../tema/paleta.dart';
import '../tema/tema.dart';

/// Datos con los que se abre el modo cocina.
@immutable
class DatosCocina {
  /// Crea los datos.
  ///
  /// Args:
  ///   raciones: raciones elegidas en la ficha.
  ///   yaApuntada: la receta ya está apuntada como comida de hoy.
  ///   nivel: nivel de detalle de los pasos.
  const DatosCocina({
    required this.raciones,
    this.yaApuntada = false,
    this.nivel = NivelCocina.normal,
  });

  /// Nivel de detalle de los pasos.
  final NivelCocina nivel;

  /// Raciones elegidas en la ficha.
  final int raciones;

  /// Si ya está apuntada, al terminar no se ofrece apuntarla.
  final bool yaApuntada;
}

/// Modo cocina: un paso por pantalla, letra grande y tema oscuro.
///
/// Mantiene la pantalla encendida, ofrece temporizador cuando el paso
/// menciona un tiempo y lee el paso en voz alta. Al terminar pide opinión y
/// permite apuntar la comida; en ese caso devuelve el apunte a la ficha.
class ModoCocinaPantalla extends ConsumerStatefulWidget {
  /// Crea el modo cocina.
  ///
  /// Args:
  ///   id: receta a cocinar.
  ///   datos: raciones y si ya está apuntada.
  const ModoCocinaPantalla({required this.id, required this.datos, super.key});

  /// Receta.
  final int id;

  /// Raciones y estado del apunte.
  final DatosCocina datos;

  @override
  ConsumerState<ModoCocinaPantalla> createState() => _ModoCocinaEstado();
}

class _ModoCocinaEstado extends ConsumerState<ModoCocinaPantalla> {
  int _paso = 0;
  bool _terminado = false;

  /// Paso del temporizador en uso (solo hay uno a la vez).
  int? _pasoReloj;
  Duration _restante = Duration.zero;
  bool _enMarcha = false;
  bool _cumplido = false;
  Timer? _tic;
  late final Voz _voz;

  @override
  void initState() {
    super.initState();
    _voz = ref.read(vozProvider);
    unawaited(PantallaEncendida.pedir());
  }

  @override
  void dispose() {
    _tic?.cancel();
    unawaited(_voz.callar());
    unawaited(PantallaEncendida.soltar());
    super.dispose();
  }

  void _alternarReloj(int paso, Duration total) {
    setState(() {
      _cumplido = false;
      if (_pasoReloj != paso) {
        _pasoReloj = paso;
        _restante = total;
        _enMarcha = true;
      } else if (_restante == Duration.zero) {
        _restante = total;
        _enMarcha = true;
      } else {
        _enMarcha = !_enMarcha;
      }
    });
    _tic?.cancel();
    if (_enMarcha) {
      _tic = Timer.periodic(const Duration(seconds: 1), (_) => _segundo());
    }
  }

  void _segundo() {
    if (!mounted) return;
    final quedan = _restante - const Duration(seconds: 1);
    if (quedan > Duration.zero) {
      setState(() => _restante = quedan);
      return;
    }
    _tic?.cancel();
    setState(() {
      _restante = Duration.zero;
      _enMarcha = false;
      _cumplido = true;
    });
    unawaited(HapticFeedback.vibrate());
    unawaited(SystemSound.play(SystemSoundType.alert));
  }

  void _ir(int paso) {
    unawaited(_voz.callar());
    setState(() => _paso = paso);
  }

  Future<void> _apuntar() async {
    if (!await asegurarQuienCome(context, ref)) return;
    try {
      final apunte = await apuntarHoy(ref, widget.id);
      if (mounted) context.pop(apunte);
    } on ErrorDominio catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.mensaje)));
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: temaOscuro,
    child: Builder(
      builder: (context) {
        final textos = Textos.of(context);
        final receta = ref.watch(recetaProvider(widget.id));
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: textos.salirCocina,
              icon: const Icon(Icons.close),
              onPressed: () => context.pop(),
            ),
            centerTitle: true,
            title: Text(
              [
                receta.value?.titulo ?? '',
                textos.raciones(widget.datos.raciones),
              ].join(' · '),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Paleta.oscuro.textoSecundario),
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              Tooltip(
                message: textos.pantallaEncendida,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    Icons.light_mode_outlined,
                    color: Paleta.oscuro.positivo,
                    semanticLabel: textos.pantallaEncendida,
                  ),
                ),
              ),
            ],
          ),
          body: Cargando(
            valor: receta,
            datos: (receta) => receta == null
                ? Center(child: Text(textos.recetaNoExiste))
                : SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: _terminado
                          ? _fin(context, receta)
                          : _pasoActual(context, receta),
                    ),
                  ),
          ),
        );
      },
    ),
  );

  Widget _pasoActual(BuildContext context, Receta receta) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    const c = Paleta.oscuro;
    final pasos = pasosAMostrar(
      receta,
      widget.datos.nivel,
      ref.watch(alergiasMesaProvider),
    );
    final total = pasos.length;
    final paso = pasos[_paso.clamp(0, total - 1)];
    final texto = paso.texto;
    final factor = widget.datos.raciones / receta.raciones;
    final lineas = [for (final l in receta.ingredientes) l.texto];
    final usa = cantidadesDe(paso, lineas, factor);
    final duracion = duracionDe(paso);
    final ultimo = _paso == total - 1;
    final relojAqui = _pasoReloj == _paso;
    final mostrado = relojAqui ? _restante : duracion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < total; i++)
              Expanded(
                child: Container(
                  height: 5,
                  margin: EdgeInsets.only(right: i < total - 1 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: i <= _paso ? c.acento : c.borde,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                textos.pasoDe(_paso + 1, total).toUpperCase(),
                style: tema.textTheme.labelLarge?.copyWith(
                  color: c.acento,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            if (_pasoReloj case final p? when p != _paso && _enMarcha)
              ActionChip(
                avatar: const Icon(Icons.timer_outlined, size: 16),
                label: Text(
                  textos.temporizadorOtroPaso(p + 1, reloj(_restante)),
                ),
                onPressed: () => _ir(p),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (paso.fase case final f?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      f,
                      style: tema.textTheme.titleMedium?.copyWith(
                        color: c.textoSecundario,
                      ),
                    ),
                  ),
                Text(
                  texto,
                  style: tema.textTheme.headlineSmall?.copyWith(height: 1.3),
                ),
                DetallesPaso(paso, oscuro: true),
              ],
            ),
          ),
        ),
        if (usa.isNotEmpty) ...[
          Text(
            textos.enEstePaso,
            style: tema.textTheme.bodySmall?.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final u in usa)
                Chip(
                  label: Text(u),
                  backgroundColor: c.superficie,
                  side: BorderSide.none,
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (duracion != null && mostrado != null) ...[
          Semantics(
            button: true,
            label: textos.temporizadorDe(reloj(mostrado)),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(72),
                backgroundColor: c.superficie,
                side: BorderSide(color: c.borde),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              onPressed: () => _alternarReloj(_paso, duracion),
              child: Row(
                children: [
                  Icon(Icons.timer_outlined, color: c.acento),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      liveRegion: relojAqui && _cumplido,
                      child: Text(
                        relojAqui && _cumplido
                            ? textos.tiempoCumplido(_paso + 1)
                            : reloj(mostrado),
                        style:
                            (relojAqui && _cumplido
                                    ? tema.textTheme.titleLarge
                                    : tema.textTheme.headlineMedium)
                                ?.copyWith(
                                  color: relojAqui && _cumplido
                                      ? c.acento
                                      : c.texto,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                      ),
                    ),
                  ),
                  Text(
                    relojAqui && _enMarcha ? textos.pausar : textos.iniciar,
                    style: tema.textTheme.titleMedium?.copyWith(
                      color: c.acento,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: IconButton.outlined(
                tooltip: textos.leerPaso,
                onPressed: () => _voz.leer(
                  [
                    '${textos.pasoDe(_paso + 1, total)}.',
                    texto,
                    ?paso.listoCuando,
                    ...paso.criticos,
                  ].join(' '),
                ),
                icon: const Icon(Icons.volume_up_outlined),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(64),
                ),
                onPressed: _paso == 0 ? null : () => _ir(_paso - 1),
                child: Text(textos.anterior),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(64),
                ),
                onPressed: ultimo
                    ? () {
                        setState(() => _terminado = true);
                        unawaited(
                          ref.read(queTalProvider.notifier).programar(receta),
                        );
                        unawaited(
                          ref
                              .read(anotarGestoProvider)
                              .cocinada(
                                receta.id,
                                ref.read(presentesProvider),
                                Dia.de(ref.read(relojProvider).ahora()),
                              ),
                        );
                      }
                    : () => _ir(_paso + 1),
                child: Text(ultimo ? textos.terminar : textos.siguiente),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _fin(BuildContext context, Receta receta) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    const c = Paleta.oscuro;
    final momento = ref
        .watch(peticionProvider)
        .momentoEn(ref.watch(relojProvider).ahora());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            children: [
              const SizedBox(height: 32),
              Align(
                alignment: Alignment.centerLeft,
                child: Icon(
                  Icons.check_circle_outline,
                  size: 48,
                  color: c.positivo,
                ),
              ),
              const SizedBox(height: 10),
              Semantics(
                header: true,
                child: Text(
                  textos.buenProvecho,
                  style: tema.textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${receta.titulo} · ${textos.minutos(receta.minutos)}',
                style: tema.textTheme.bodyLarge?.copyWith(
                  color: c.textoSecundario,
                ),
              ),
              const SizedBox(height: 28),
              PreguntaSobras(receta: receta),
            ],
          ),
        ),
        if (!widget.datos.yaApuntada)
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: _apuntar,
            child: Text(
              momento == Momento.comida
                  ? textos.apuntarComidaHoy
                  : textos.apuntarCenaHoy,
            ),
          ),
        TextButton(
          onPressed: () => context.pop(),
          child: Text(textos.volverReceta),
        ),
      ],
    );
  }
}
