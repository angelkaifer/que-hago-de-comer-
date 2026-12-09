import '../dominio/dia.dart';
import '../dominio/error_dominio.dart';
import '../dominio/momento.dart';
import '../motor/motor_propuestas.dart';
import '../motor/pesos.dart';
import '../motor/propuesta.dart';
import '../puertos/reloj.dart';
import '../puertos/repositorios.dart';

/// Reúne los datos y pide al motor las propuestas del momento.
class PedirPropuestas {
  /// Crea el caso de uso con sus dependencias.
  const PedirPropuestas({
    required this.reloj,
    required this.comensales,
    required this.recetas,
    required this.gustos,
    required this.comidas,
    this.pesos = Pesos.porDefecto,
  });

  /// Hora actual.
  final Reloj reloj;

  /// Comensales.
  final RepositorioComensales comensales;

  /// Recetas e ingredientes.
  final RepositorioRecetas recetas;

  /// Gustos.
  final RepositorioGustos gustos;

  /// Historial y días especiales.
  final RepositorioComidas comidas;

  /// Pesos de puntuación.
  final Pesos pesos;

  /// Calcula las propuestas.
  ///
  /// Args:
  ///   presentes: ids de quienes comen; al menos uno.
  ///   momento: comida o cena; por defecto, según la hora (corte 17:00).
  ///   minutosMaximos: tiempo disponible, o null sin límite.
  ///   yaMostradas: recetas ya enseñadas («otras tres»).
  ///
  /// Returns:
  ///   Hasta tres propuestas y los descartes por filtro.
  ///
  /// Throws:
  ///   ErrorDominio: si no hay nadie presente o algún id no existe.
  Future<ResultadoPropuestas> call({
    required Set<int> presentes,
    Momento? momento,
    int? minutosMaximos,
    Set<int> yaMostradas = const {},
  }) async {
    exigir(presentes.isNotEmpty, 'Indica quién come.');
    final ahora = reloj.ahora();
    final hoy = Dia.de(ahora);
    final todos = await comensales.todos(soloActivos: false);
    final quienes = todos.where((c) => presentes.contains(c.id)).toList();
    exigir(
      quienes.length == presentes.length,
      'Hay comensales que no existen.',
    );
    final desde = hoy.sumar(-pesos.diasGrupoRepetido);
    final entrada = EntradaMotor(
      dia: hoy,
      momento: momento ?? Momento.para(ahora),
      presentes: quienes,
      recetas: await recetas.todas(),
      historial: await comidas.entre(desde, hoy),
      ultimaVez: await comidas.ultimaVezPorReceta(),
      gustosReceta: await gustos.porReceta(),
      gustosIngrediente: await gustos.porIngrediente(),
      ingredientesBase: await recetas.ingredientesBase(),
      diasEspeciales: await comidas.diasEspecialesDesde(hoy),
      minutosMaximos: minutosMaximos,
      yaMostradas: yaMostradas,
    );
    return proponer(entrada, pesos: pesos);
  }
}
