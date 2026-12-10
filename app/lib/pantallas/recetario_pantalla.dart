import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nucleo/nucleo.dart';

import '../comun/cargando.dart';
import '../comun/reloj.dart';
import '../comun/textos_dominio.dart';
import '../datos/consultas.dart';
import '../l10n/app_localizations.dart';
import '../recetas/fotos.dart';
import '../tema/paleta.dart';

/// Recetario: buscar por nombre o ingredientes, filtros rápidos pensados
/// para la familia (aptas, gustan, hace tiempo, rápidas, con lo que hay),
/// orden y tarjetas con lo que importa al elegir.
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
  final Set<FiltroRecetario> _filtros = {};
  OrdenRecetario _orden = OrdenRecetario.alfabetico;

  /// Términos de búsqueda por ingredientes: «calabacín, huevo» o
  /// «calabacín y huevo».
  List<String> get _terminos => _texto
      .split(RegExp(r',|\by\b|\bcon\b'))
      .map((t) => t.trim())
      .where((t) => t.isNotEmpty)
      .toList();

  bool _encaja(Receta r, Set<int> porIngredientes) =>
      (_grupo == null || r.grupo == _grupo) &&
      (_minutos == null || r.minutos <= _minutos!) &&
      (_momento == null || r.sirvePara(_momento!)) &&
      (normalizar(r.titulo).contains(normalizar(_texto.trim())) ||
          porIngredientes.contains(r.id));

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
    final hoy = Dia.de(ref.watch(relojProvider).ahora());
    final conDespensa = ref.watch(despensaProvider).value?.vacia == false;
    final catalogo = ref.watch(ingredientesBaseProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text(textos.navRecetario),
        actions: [
          PopupMenuButton<OrdenRecetario>(
            tooltip: textos.ordenar,
            icon: const Icon(Icons.sort),
            initialValue: _orden,
            onSelected: (o) => setState(() => _orden = o),
            itemBuilder: (context) => [
              for (final o in OrdenRecetario.values)
                if (o != OrdenRecetario.conLoQueHay || conDespensa)
                  PopupMenuItem(value: o, child: Text(o.etiqueta)),
            ],
          ),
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
      body: Cargando(
        valor: ref.watch(fichasRecetarioProvider),
        datos: (fichas) {
          final porIngredientes = {
            for (final r in conIngredientes(
              [for (final f in fichas) f.receta],
              _terminos,
              catalogo,
            ))
              r.id,
          };
          final visibles = filtrarRecetario(
            [
              for (final f in fichas)
                if (_encaja(f.receta, porIngredientes)) f,
            ],
            filtros: _filtros,
            orden: _orden,
            hoy: hoy,
          );
          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: textos.buscarRecetaIngredientes,
                  ),
                  onChanged: (t) => setState(() => _texto = t),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final f in FiltroRecetario.values)
                      if (f != FiltroRecetario.conLoQueHay || conDespensa)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(f.etiqueta),
                            selected: _filtros.contains(f),
                            onSelected: (si) => setState(
                              () => si ? _filtros.add(f) : _filtros.remove(f),
                            ),
                          ),
                        ),
                  ],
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
                (m) =>
                    m == null ? textos.cualquierTiempo : textos.hastaMinutos(m),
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
              if (visibles.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(child: Text(textos.sinResultados)),
                )
              else
                for (final f in visibles) _Tarjeta(ficha: f, hoy: hoy),
            ],
          );
        },
      ),
    );
  }
}

/// Tarjeta de una receta: foto, cuándo se hizo, a quién gusta, quién no
/// puede comerla y qué falta en casa.
class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.ficha, required this.hoy});

  final FichaRecetario ficha;
  final Dia hoy;

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    final colores = Paleta.de(context);
    final r = ficha.receta;
    final dias = ficha.diasDesde(hoy);
    final cuando = switch (dias) {
      null => textos.nuncaHecha,
      0 => textos.hoyHecha,
      final n => textos.haceDias(n),
    };
    final secundario = tema.textTheme.bodySmall?.copyWith(
      color: colores.textoSecundario,
    );
    return InkWell(
      onTap: () => context.push('/receta/${r.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: r.foto == null
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        color: colores.fondo,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.restaurant_menu,
                        color: colores.textoSecundario,
                      ),
                    )
                  : FotoReceta(r.foto, alto: 64, radio: 12),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.titulo, style: tema.textTheme.titleMedium),
                  Text(
                    '${r.grupo.etiqueta} · ${textos.minutos(r.minutos)} · $cuando',
                    style: secundario,
                  ),
                  if (ficha.gustan.isNotEmpty)
                    Text(
                      '♥ ${textos.gustaA(ficha.gustan.join(', '))}',
                      style: secundario?.copyWith(color: colores.positivo),
                    ),
                  if (ficha.noGustan.isNotEmpty)
                    Text(
                      textos.noGustaA(ficha.noGustan.join(', ')),
                      style: secundario,
                    ),
                  for (final MapEntry(key: nombre, value: alergenos)
                      in ficha.choques.entries)
                    _Aviso(
                      textos.noApta(nombre, listaAlergenos(textos, alergenos)),
                    ),
                  for (final nombre in ficha.dietasRotas)
                    _Aviso(textos.noApta(nombre, textos.dietaNoCumple)),
                  if (ficha.cobertura != null)
                    Text(
                      ficha.faltan.isEmpty
                          ? textos.tienesTodo
                          : textos.teFalta(ficha.faltan.join(', ')),
                      style: secundario,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final colores = Paleta.de(context);
    return Row(
      children: [
        Icon(Icons.warning_amber_rounded, size: 14, color: colores.aviso),
        const SizedBox(width: 4),
        Flexible(
          child: Text(texto, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }
}
