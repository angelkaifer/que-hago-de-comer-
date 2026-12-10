import '../aprendizaje/despensa_probable.dart';
import '../dominio/alergeno.dart';
import '../dominio/comensal.dart';
import '../dominio/dia.dart';
import '../dominio/dieta.dart';
import '../dominio/gusto.dart';
import '../dominio/ingrediente.dart';
import '../dominio/receta.dart';

/// Minutos hasta los que una receta se considera rápida.
const minutosRapida = 30;

/// Días sin hacer una receta para que cuente como «hace tiempo».
const diasHaceTiempo = 30;

/// Cobertura de despensa a partir de la cual «se puede hacer con lo que hay».
const coberturaConLoQueHay = 0.75;

/// Filtros rápidos del recetario.
enum FiltroRecetario {
  /// Sin alérgenos de nadie ni choque con dietas estrictas.
  aptasParaTodos('Aptas para todos'),

  /// Le gusta a alguien y a nadie le disgusta.
  gustanATodos('Gustan a todos'),

  /// No se ha hecho en el último mes (o nunca).
  haceTiempo('Hace tiempo'),

  /// Lista en media hora o menos.
  rapidas('Rápidas'),

  /// La despensa cubre casi todo.
  conLoQueHay('Con lo que hay');

  const FiltroRecetario(this.etiqueta);

  /// Texto para mostrar.
  final String etiqueta;
}

/// Orden del recetario.
enum OrdenRecetario {
  /// Por título.
  alfabetico('A-Z'),

  /// Las que más tiempo llevan sin hacerse primero.
  haceMasTiempo('Hace más tiempo'),

  /// Las que gustan a más gente primero.
  masGustan('Gustan más'),

  /// Las más rápidas primero.
  rapidas('Más rápidas'),

  /// Las que mejor cubre la despensa primero.
  conLoQueHay('Con lo que hay');

  const OrdenRecetario(this.etiqueta);

  /// Texto para mostrar.
  final String etiqueta;
}

/// Lo que se muestra de una receta en la tarjeta del recetario.
class FichaRecetario {
  /// Crea la ficha.
  ///
  /// Args:
  ///   receta: la receta.
  ///   gustan: quienes la marcaron como «le gusta».
  ///   noGustan: quienes la marcaron como «no le gusta».
  ///   ultimaVez: última vez que se comió, o null si nunca.
  ///   choques: comensal → alérgenos de la receta que no puede tomar.
  ///   dietasRotas: comensales con dieta estricta que la receta no cumple.
  ///   cobertura: parte de los ingredientes que probablemente hay (0..1), o
  ///     null si no se sabe nada de la despensa.
  ///   faltan: ingredientes que probablemente no hay.
  const FichaRecetario({
    required this.receta,
    this.gustan = const [],
    this.noGustan = const [],
    this.ultimaVez,
    this.choques = const {},
    this.dietasRotas = const [],
    this.cobertura,
    this.faltan = const [],
  });

  /// Receta.
  final Receta receta;

  /// Nombres de quienes la marcaron como «le gusta».
  final List<String> gustan;

  /// Nombres de quienes la marcaron como «no le gusta».
  final List<String> noGustan;

  /// Última vez que se comió.
  final Dia? ultimaVez;

  /// Alérgenos que impiden a cada comensal comerla.
  final Map<String, Set<Alergeno>> choques;

  /// Comensales cuya dieta estricta no cumple.
  final List<String> dietasRotas;

  /// Cobertura de la despensa.
  final double? cobertura;

  /// Ingredientes que probablemente faltan, por nombre.
  final List<String> faltan;

  /// Indica si la puede comer toda la familia.
  bool get aptaParaTodos =>
      choques.isEmpty && dietasRotas.isEmpty && receta.alergenosRevisados;

  /// Días desde la última vez, o null si nunca se ha hecho.
  ///
  /// Args:
  ///   hoy: día de referencia.
  ///
  /// Returns:
  ///   Los días transcurridos.
  int? diasDesde(Dia hoy) =>
      ultimaVez == null ? null : hoy.diasDesde(ultimaVez!);

  /// Indica si cumple un filtro.
  ///
  /// Args:
  ///   filtro: filtro rápido.
  ///   hoy: día de referencia.
  ///
  /// Returns:
  ///   true si la receta pasa el filtro.
  bool cumple(FiltroRecetario filtro, Dia hoy) => switch (filtro) {
    FiltroRecetario.aptasParaTodos => aptaParaTodos,
    FiltroRecetario.gustanATodos => gustan.isNotEmpty && noGustan.isEmpty,
    FiltroRecetario.haceTiempo =>
      (diasDesde(hoy) ?? diasHaceTiempo) >= diasHaceTiempo,
    FiltroRecetario.rapidas => receta.minutos <= minutosRapida,
    FiltroRecetario.conLoQueHay => (cobertura ?? 0) >= coberturaConLoQueHay,
  };
}

/// Prepara las fichas del recetario cruzando recetas, familia, gustos,
/// historial y despensa.
///
/// Args:
///   recetas: recetas visibles.
///   comensales: comensales activos.
///   gustos: gusto por (comensalId, recetaId).
///   ultimaVez: última comida por receta.
///   despensa: despensa probable, o null si no se usa.
///   catalogo: ingredientes base (para nombrar lo que falta).
///   hoy: día de referencia (dietas vigentes).
///
/// Returns:
///   Una ficha por receta, en el mismo orden.
List<FichaRecetario> fichasRecetario({
  required List<Receta> recetas,
  required List<Comensal> comensales,
  Map<(int, int), GustoReceta> gustos = const {},
  Map<int, Dia> ultimaVez = const {},
  DespensaProbable? despensa,
  Iterable<IngredienteBase> catalogo = const [],
  required Dia hoy,
}) {
  final nombres = {for (final b in catalogo) b.id: b.nombre};
  final conDespensa = despensa != null && despensa.conocidos.isNotEmpty;
  return [
    for (final r in recetas)
      FichaRecetario(
        receta: r,
        gustan: [
          for (final c in comensales)
            if (gustos[(c.id, r.id)] == GustoReceta.leGusta) c.nombre,
        ],
        noGustan: [
          for (final c in comensales)
            if (gustos[(c.id, r.id)] == GustoReceta.noLeGusta) c.nombre,
        ],
        ultimaVez: ultimaVez[r.id],
        choques: {
          for (final c in comensales)
            if (c.alergenos.intersection(r.alergenos) case final comunes
                when comunes.isNotEmpty)
              c.nombre: comunes,
        },
        dietasRotas: [
          for (final c in comensales)
            if (c.dietas.any(
              (d) =>
                  d.vigenteEn(hoy) &&
                  d.flexibilidad == Flexibilidad.estricta &&
                  !r.dietasQueCumple.contains(d.tipo),
            ))
              c.nombre,
        ],
        cobertura: conDespensa ? despensa.cobertura(r) : null,
        faltan: conDespensa
            ? [for (final b in despensa.faltan(r)) ?nombres[b]]
            : const [],
      ),
  ];
}

/// Filtra y ordena las fichas del recetario.
///
/// Args:
///   fichas: fichas preparadas con [fichasRecetario].
///   filtros: filtros rápidos activos (se combinan con «y»).
///   orden: criterio de orden.
///   hoy: día de referencia.
///
/// Returns:
///   Las fichas que pasan todos los filtros, ordenadas; a igualdad, por
///   título.
List<FichaRecetario> filtrarRecetario(
  List<FichaRecetario> fichas, {
  Set<FiltroRecetario> filtros = const {},
  OrdenRecetario orden = OrdenRecetario.alfabetico,
  required Dia hoy,
}) {
  final lista = [
    for (final f in fichas)
      if (filtros.every((filtro) => f.cumple(filtro, hoy))) f,
  ];
  int titulo(FichaRecetario a, FichaRecetario b) =>
      normalizar(a.receta.titulo).compareTo(normalizar(b.receta.titulo));
  int criterio(FichaRecetario a, FichaRecetario b) => switch (orden) {
    OrdenRecetario.alfabetico => 0,
    // Nunca hecha cuenta como la que más tiempo lleva.
    OrdenRecetario.haceMasTiempo => (b.diasDesde(hoy) ?? 1 << 30).compareTo(
      a.diasDesde(hoy) ?? 1 << 30,
    ),
    OrdenRecetario.masGustan => (b.gustan.length - b.noGustan.length).compareTo(
      a.gustan.length - a.noGustan.length,
    ),
    OrdenRecetario.rapidas => a.receta.minutos.compareTo(b.receta.minutos),
    OrdenRecetario.conLoQueHay => (b.cobertura ?? 0).compareTo(
      a.cobertura ?? 0,
    ),
  };
  return lista..sort((a, b) {
    final c = criterio(a, b);
    return c != 0 ? c : titulo(a, b);
  });
}

/// Recetas que contienen todos los ingredientes buscados.
///
/// Sirve para «¿qué hago con calabacín y huevos?»: cada término se busca en
/// el catálogo (con sinónimos) y, si no está, en el texto de las líneas.
///
/// Args:
///   recetas: recetas donde buscar.
///   terminos: ingredientes escritos por el usuario.
///   catalogo: ingredientes base.
///
/// Returns:
///   Las recetas que los tienen todos.
List<Receta> conIngredientes(
  List<Receta> recetas,
  List<String> terminos,
  Iterable<IngredienteBase> catalogo,
) {
  final buscados = [
    for (final t in terminos.map(normalizar).where((t) => t.trim().isNotEmpty))
      (texto: t.trim(), base: reconocerIngrediente(t, catalogo)),
  ];
  return [
    for (final r in recetas)
      if (buscados.every(
        (b) =>
            (b.base != null && r.bases.contains(b.base)) ||
            r.ingredientes.any((l) => normalizar(l.texto).contains(b.texto)),
      ))
        r,
  ];
}
