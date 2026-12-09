import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../ajustes/variedad.dart';
import '../comun/reloj.dart';
import '../comun/textos_dominio.dart';
import '../datos/consultas.dart';
import '../datos/proveedores.dart';
import '../hoy/apunte.dart';
import '../hoy/peticion.dart';
import '../l10n/app_localizations.dart';

/// Tres propuestas explicadas para el momento elegido en Hoy.
class PropuestasPantalla extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const PropuestasPantalla({super.key});

  @override
  ConsumerState<PropuestasPantalla> createState() => _PropuestasState();
}

class _PropuestasState extends ConsumerState<PropuestasPantalla> {
  final Set<int> _mostradas = {};
  late Future<ResultadoPropuestas> _resultado;
  late Momento _momento;
  late Set<int> _presentes;
  late List<Comensal> _comensales;
  int? _minutos;
  bool _preparado = false;

  @override
  void initState() {
    super.initState();
    _resultado = _pedir();
  }

  Future<ResultadoPropuestas> _pedir() async {
    if (!_preparado) {
      final peticion = ref.read(peticionProvider);
      _comensales = await ref.read(comensalesProvider.future);
      await ref.read(variedadProvider.future);
      _momento = peticion.momentoEn(ref.read(relojProvider).ahora());
      _presentes = ref.read(presentesProvider);
      _minutos = peticion.minutos;
      _preparado = true;
    }
    return ref
        .read(pedirPropuestasProvider)
        .call(
          presentes: _presentes,
          momento: _momento,
          minutosMaximos: _minutos,
          yaMostradas: _mostradas,
        );
  }

  void _otrasTres(List<Propuesta> actuales) => setState(() {
    _mostradas.addAll(actuales.map((p) => p.receta.id));
    _resultado = _pedir();
  });

  Future<void> _elegir(Receta receta) async {
    final dia = Dia.de(ref.read(relojProvider).ahora());
    try {
      final previa = await ref
          .read(registrarComidaProvider)
          .call(
            dia: dia,
            momento: _momento,
            recetaId: receta.id,
            presentes: _presentes,
          );
      ref.invalidate(historialProvider);
      if (!mounted) return;
      context.pushReplacement(
        '/receta/${receta.id}',
        extra: Apunte(dia: dia, momento: _momento, previa: previa),
      );
    } on ErrorDominio catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.mensaje)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: FutureBuilder(
        future: _resultado,
        builder: (context, snap) {
          if (snap.hasError) {
            final error = snap.error;
            return Center(
              child: Text(error is ErrorDominio ? error.mensaje : '$error'),
            );
          }
          final resultado = snap.data;
          if (resultado == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final nombres = [
            for (final c in _comensales)
              if (_presentes.contains(c.id)) c.nombre,
          ];
          final subtitulo = [
            unirLista(nombres, textos.y),
            if (_minutos != null) textos.minutos(_minutos!),
          ].join(' · ');
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              Semantics(
                header: true,
                child: Text(
                  _momento == Momento.comida
                      ? textos.paraLaComidaDeHoy
                      : textos.paraLaCenaDeHoy,
                  style: tema.textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitulo,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              if (resultado.propuestas.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    textos.sinPropuestas,
                    textAlign: TextAlign.center,
                  ),
                ),
              for (final p in resultado.propuestas)
                _Tarjeta(
                  propuesta: p,
                  alElegir: () => _elegir(p.receta),
                  alVer: () => context.push('/receta/${p.receta.id}'),
                ),
              const SizedBox(height: 8),
              if (resultado.propuestas.isNotEmpty)
                OutlinedButton(
                  onPressed: () => _otrasTres(resultado.propuestas),
                  child: Text(textos.otrasTres),
                ),
              TextButton(
                onPressed: () => context.go('/recetario'),
                child: Text(textos.prefieroRecetario),
              ),
              if (resultado.descartes.isNotEmpty)
                _Descartes(descartes: resultado.descartes),
            ],
          );
        },
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    required this.propuesta,
    required this.alElegir,
    required this.alVer,
  });

  final Propuesta propuesta;
  final VoidCallback alElegir;
  final VoidCallback alVer;

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    final receta = propuesta.receta;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(receta.titulo, style: tema.textTheme.titleMedium),
                ),
                const SizedBox(width: 8),
                Text(textos.minutos(receta.minutos)),
              ],
            ),
            if (propuesta.motivos.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                propuesta.motivos.map((m) => textoMotivo(textos, m)).join(' '),
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: alElegir,
                  child: Text(textos.hacemosEsta),
                ),
                TextButton(onPressed: alVer, child: Text(textos.verReceta)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Qué se ha descartado y por qué (HU-12).
class _Descartes extends StatelessWidget {
  const _Descartes({required this.descartes});

  final Map<Filtro, int> descartes;

  static String etiqueta(Textos textos, Filtro filtro) => switch (filtro) {
    Filtro.alergeno => textos.filtroAlergeno,
    Filtro.dieta => textos.filtroDieta,
    Filtro.ingredienteRechazado => textos.filtroIngrediente,
    Filtro.alergenosSinRevisar => textos.filtroSinRevisar,
    Filtro.tiempo => textos.filtroTiempo,
    Filtro.yaComidaHoy => textos.filtroYaHoy,
    Filtro.yaMostrada => textos.filtroMostrada,
  };

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final total = descartes.values.fold(0, (a, b) => a + b);
    final orden = descartes.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(textos.descartes(total)),
      children: [
        for (final MapEntry(key: filtro, value: n) in orden)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(etiqueta(textos, filtro)),
            trailing: Text('$n'),
          ),
      ],
    );
  }
}
