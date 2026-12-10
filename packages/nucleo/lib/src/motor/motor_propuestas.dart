import 'dart:math' as math;

import '../dominio/comensal.dart';
import '../dominio/comida.dart';
import '../dominio/dia.dart';
import '../dominio/dieta.dart';
import '../dominio/gusto.dart';
import '../dominio/ingrediente.dart';
import '../dominio/momento.dart';
import '../dominio/receta.dart';
import 'pesos.dart';
import 'propuesta.dart';

/// Datos que necesita el motor para proponer.
class EntradaMotor {
  /// Crea la entrada.
  ///
  /// Args:
  ///   dia: día para el que se propone.
  ///   momento: comida o cena.
  ///   presentes: comensales que comen.
  ///   recetas: todas las recetas (se filtran aquí).
  ///   historial: comidas de los últimos días (al menos [Pesos.diasGrupoRepetido]).
  ///   ultimaVez: última fecha en que se cocinó cada receta.
  ///   gustosReceta: gusto por (comensalId, recetaId).
  ///   gustosIngrediente: gusto por (comensalId, ingredienteBaseId).
  ///   ingredientesBase: catálogo, para saber cuáles son básicos.
  ///   diasEspeciales: días en que las dietas flexibles se relajan.
  ///   minutosMaximos: tiempo disponible, o null sin límite.
  ///   yaMostradas: recetas ya enseñadas en esta sesión.
  EntradaMotor({
    required this.dia,
    required this.momento,
    required this.presentes,
    required this.recetas,
    this.historial = const [],
    this.ultimaVez = const {},
    this.gustosReceta = const {},
    this.gustosIngrediente = const {},
    this.ingredientesBase = const [],
    this.diasEspeciales = const [],
    this.minutosMaximos,
    this.yaMostradas = const {},
  });

  /// Día de la propuesta.
  final Dia dia;

  /// Comida o cena.
  final Momento momento;

  /// Quienes comen.
  final List<Comensal> presentes;

  /// Recetas candidatas.
  final List<Receta> recetas;

  /// Comidas recientes.
  final List<Comida> historial;

  /// Última vez que se hizo cada receta.
  final Map<int, Dia> ultimaVez;

  /// Gustos por receta.
  final Map<(int, int), GustoReceta> gustosReceta;

  /// Gustos por ingrediente.
  final Map<(int, int), GustoIngrediente> gustosIngrediente;

  /// Catálogo de ingredientes.
  final List<IngredienteBase> ingredientesBase;

  /// Días especiales.
  final List<DiaEspecial> diasEspeciales;

  /// Tiempo disponible.
  final int? minutosMaximos;

  /// Ya mostradas en esta sesión.
  final Set<int> yaMostradas;
}

/// Calcula hasta tres propuestas aplicando las reglas R1 a R5.
///
/// Es una función pura: no lee ni escribe nada fuera de sus argumentos.
///
/// Args:
///   entrada: datos del día, comensales, recetas e historial.
///   pesos: pesos de puntuación.
///   cuantas: número máximo de propuestas.
///
/// Returns:
///   Propuestas ordenadas de mejor a peor, de grupos distintos, y el recuento
///   de descartes por filtro.
ResultadoPropuestas proponer(
  EntradaMotor entrada, {
  Pesos pesos = Pesos.porDefecto,
  int cuantas = 3,
}) {
  final descartes = <Filtro, int>{};
  final puntuadas = <Propuesta>[];
  final basicos = {
    for (final b in entrada.ingredientesBase)
      if (b.basico) b.id,
  };
  final recientes = entrada.historial
      .where(
        (c) =>
            c.dia.compareTo(entrada.dia) < 0 &&
            entrada.dia.diasDesde(c.dia) <= pesos.diasGrupoRepetido,
      )
      .toList();
  final recetasPorId = {for (final r in entrada.recetas) r.id: r};
  final gruposRecientes = {
    for (final c in recientes) ?recetasPorId[c.recetaId]?.grupo,
  };
  final basesRecientes = {
    for (final c in recientes) ...?recetasPorId[c.recetaId]?.bases,
  }.difference(basicos);
  // Estilos de hoy (la otra comida) y de los últimos días.
  final estilosRecientes = {
    for (final c in entrada.historial)
      if (c.dia.compareTo(entrada.dia) <= 0 &&
          entrada.dia.diasDesde(c.dia) <= pesos.diasEstiloRepetido &&
          !(c.dia == entrada.dia && c.momento == entrada.momento))
        ?recetasPorId[c.recetaId]?.estilo,
  };
  final tecnicasHoy = {
    for (final c in entrada.historial)
      if (c.dia == entrada.dia && c.momento != entrada.momento)
        ?recetasPorId[c.recetaId]?.tecnica,
  };
  final comidasHoy = entrada.historial
      .where((c) => c.dia == entrada.dia && c.momento != entrada.momento)
      .map((c) => c.recetaId)
      .toSet();

  // R1: candidatas.
  final candidatas = entrada.recetas.where(
    (r) => !r.archivada && r.sirvePara(entrada.momento),
  );

  for (final receta in candidatas) {
    // R2: filtros duros.
    final filtro = _primerFiltro(receta, entrada, comidasHoy);
    if (filtro != null) {
      descartes[filtro] = (descartes[filtro] ?? 0) + 1;
      continue;
    }
    puntuadas.add(
      _puntuar(
        receta,
        entrada,
        pesos,
        gruposRecientes,
        basesRecientes,
        estilosRecientes,
        tecnicasHoy,
      ),
    );
  }

  // R4: mejores primero, desempate estable por id, sin repetir grupo y, si
  // se puede, tampoco estilo.
  puntuadas.sort((a, b) {
    final porPuntos = b.puntuacion.compareTo(a.puntuacion);
    return porPuntos != 0 ? porPuntos : a.receta.id.compareTo(b.receta.id);
  });
  final elegidas = <Propuesta>[];
  for (final distintoEstilo in [true, false]) {
    for (final p in puntuadas) {
      if (elegidas.length == cuantas) break;
      if (elegidas.contains(p) ||
          elegidas.any((e) => e.receta.grupo == p.receta.grupo)) {
        continue;
      }
      if (distintoEstilo &&
          p.receta.estilo != null &&
          elegidas.any((e) => e.receta.estilo == p.receta.estilo)) {
        continue;
      }
      elegidas.add(p);
    }
  }
  elegidas.sort((a, b) {
    final porPuntos = b.puntuacion.compareTo(a.puntuacion);
    return porPuntos != 0 ? porPuntos : a.receta.id.compareTo(b.receta.id);
  });
  return ResultadoPropuestas(propuestas: elegidas, descartes: descartes);
}

Filtro? _primerFiltro(Receta receta, EntradaMotor e, Set<int> comidasHoy) {
  final presentes = e.presentes;
  if (presentes.any((c) => c.alergenos.any(receta.alergenos.contains))) {
    return Filtro.alergeno;
  }
  if (!receta.alergenosRevisados && presentes.any((c) => c.tieneAlergias)) {
    return Filtro.alergenosSinRevisar;
  }
  final incumpleDieta = presentes.any(
    (c) => c.dietas.any(
      (d) =>
          d.vigenteEn(e.dia) &&
          d.filtraEn(e.dia, e.momento, e.diasEspeciales) &&
          !receta.dietasQueCumple.contains(d.tipo),
    ),
  );
  if (incumpleDieta) return Filtro.dieta;
  final rechaza = presentes.any(
    (c) => receta.bases.any(
      (b) => e.gustosIngrediente[(c.id, b)] == GustoIngrediente.noLoCome,
    ),
  );
  if (rechaza) return Filtro.ingredienteRechazado;
  if (e.minutosMaximos != null && receta.minutos > e.minutosMaximos!) {
    return Filtro.tiempo;
  }
  if (comidasHoy.contains(receta.id)) return Filtro.yaComidaHoy;
  if (e.yaMostradas.contains(receta.id)) return Filtro.yaMostrada;
  return null;
}

Propuesta _puntuar(
  Receta receta,
  EntradaMotor e,
  Pesos pesos,
  Set<Object> gruposRecientes,
  Set<int> basesRecientes,
  Set<Object> estilosRecientes,
  Set<Object> tecnicasHoy,
) {
  var puntos = 0.0;
  final disfrutan = <String>[];
  final motivos = <(double, Motivo)>[];

  for (final comensal in e.presentes) {
    final gusto = e.gustosReceta[(comensal.id, receta.id)];
    if (gusto != null) {
      if (gusto == GustoReceta.leGusta) {
        puntos += pesos.leGustaReceta;
        disfrutan.add(comensal.nombre);
      } else {
        puntos += pesos.noLeGustaReceta;
      }
      continue;
    }
    var deIngredientes = 0;
    for (final base in receta.bases) {
      switch (e.gustosIngrediente[(comensal.id, base)]) {
        case GustoIngrediente.leGusta:
          deIngredientes += pesos.leGustaIngrediente;
        case GustoIngrediente.noLeGusta:
          deIngredientes += pesos.noLeGustaIngrediente;
        case GustoIngrediente.noLoCome || null:
          break;
      }
    }
    puntos += math.max(deIngredientes, pesos.topeIngredientesPorComensal);
  }
  if (disfrutan.isNotEmpty) {
    motivos.add((
      pesos.leGustaReceta * disfrutan.length + 0.0,
      LeGusta(disfrutan),
    ));
  }

  final ultima = e.ultimaVez[receta.id];
  if (ultima == null) {
    puntos += pesos.nuncaCocinada;
    motivos.add((pesos.nuncaCocinada + 0.0, const NuncaHecha()));
  } else {
    final dias = e.dia.diasDesde(ultima);
    if (dias <= pesos.diasPlatoReciente) {
      puntos += pesos.platoReciente;
    } else {
      final extra = math.min(
        dias / pesos.divisorOlvidado,
        pesos.topeOlvidado + 0.0,
      );
      puntos += extra;
      motivos.add((extra, HaceTiempo(dias)));
    }
  }

  if (gruposRecientes.contains(receta.grupo)) {
    puntos += pesos.grupoRepetido;
  } else if (gruposRecientes.isNotEmpty) {
    motivos.add((1, const VariaGrupo()));
  }
  if (receta.bases.any(basesRecientes.contains)) {
    puntos += pesos.ingredienteRepetido;
  }
  if (receta.estilo != null && estilosRecientes.contains(receta.estilo)) {
    puntos += pesos.estiloRepetido;
  }
  if (receta.tecnica != null && tecnicasHoy.contains(receta.tecnica)) {
    puntos += pesos.tecnicaRepetidaHoy;
  }

  final relajadasIncumplidas = e.presentes
      .expand((c) => c.dietas)
      .where(
        (d) =>
            d.vigenteEn(e.dia) &&
            !d.filtraEn(e.dia, e.momento, e.diasEspeciales) &&
            !receta.dietasQueCumple.contains(d.tipo),
      )
      .length;
  puntos += relajadasIncumplidas * pesos.dietaRelajadaIncumplida;

  motivos.sort((a, b) => b.$1.compareTo(a.$1));
  return Propuesta(
    receta: receta,
    puntuacion: puntos,
    motivos: motivos.take(2).map((m) => m.$2).toList(),
  );
}
