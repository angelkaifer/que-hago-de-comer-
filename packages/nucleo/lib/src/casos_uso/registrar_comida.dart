import '../dominio/comida.dart';
import '../dominio/dia.dart';
import '../dominio/dieta.dart';
import '../dominio/error_dominio.dart';
import '../dominio/momento.dart';
import '../puertos/repositorios.dart';

/// Apunta lo que se come (R6), o lo cambia ese mismo día.
class RegistrarComida {
  /// Crea el caso de uso.
  const RegistrarComida({
    required this.comensales,
    required this.recetas,
    required this.comidas,
  });

  /// Comensales.
  final RepositorioComensales comensales;

  /// Recetas.
  final RepositorioRecetas recetas;

  /// Historial.
  final RepositorioComidas comidas;

  /// Apunta la receta elegida para un día y momento.
  ///
  /// Si ya había una comida apuntada, se sustituye. La receta nunca puede
  /// contener un alérgeno de quien come ni tener alérgenos sin revisar si
  /// alguien tiene alergias, y debe cumplir las dietas estrictas de los
  /// presentes. Por eso, con una dieta estricta solo se puede cambiar por
  /// recetas que la cumplan.
  ///
  /// Args:
  ///   dia: día de la comida.
  ///   momento: comida o cena.
  ///   recetaId: receta elegida.
  ///   presentes: ids de quienes comen.
  ///
  /// Throws:
  ///   ErrorDominio: si la receta no existe o no es segura para los presentes.
  Future<void> call({
    required Dia dia,
    required Momento momento,
    required int recetaId,
    required Set<int> presentes,
  }) async {
    final receta = await recetas.porId(recetaId);
    exigir(receta != null, 'La receta no existe.');
    final quienes = (await comensales.todos(soloActivos: false))
        .where((c) => presentes.contains(c.id))
        .toList();
    exigir(
      quienes.length == presentes.length,
      'Hay comensales que no existen.',
    );
    for (final c in quienes) {
      final comunes = c.alergenos.intersection(receta!.alergenos);
      exigir(
        comunes.isEmpty,
        '${c.nombre} es alérgico a ${comunes.map((a) => a.etiqueta).join(', ')}.',
      );
      exigir(
        receta.alergenosRevisados || !c.tieneAlergias,
        'Revisa los alérgenos de la receta antes de cocinarla para ${c.nombre}.',
      );
      for (final d in c.dietas) {
        exigir(
          d.flexibilidad != Flexibilidad.estricta ||
              receta.dietasQueCumple.contains(d.tipo),
          'La receta no cumple la dieta ${d.tipo.etiqueta.toLowerCase()} de '
          '${c.nombre}.',
        );
      }
    }
    await comidas.guardar(
      Comida(
        dia: dia,
        momento: momento,
        recetaId: recetaId,
        comensales: presentes,
      ),
    );
  }
}
