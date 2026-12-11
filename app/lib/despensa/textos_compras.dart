import 'package:nucleo/nucleo.dart';

import '../l10n/app_localizations.dart';

/// Nombre de una partida de gasto (y sección del súper).
///
/// Args:
///   textos: textos de la app.
///   categoria: partida.
///
/// Returns:
///   El nombre para mostrar.
String nombreCategoria(Textos textos, CategoriaGasto categoria) =>
    switch (categoria) {
      CategoriaGasto.frutaVerdura => textos.catFrutaVerdura,
      CategoriaGasto.pan => textos.catPan,
      CategoriaGasto.carne => textos.catCarne,
      CategoriaGasto.pescado => textos.catPescado,
      CategoriaGasto.lacteosHuevos => textos.catLacteosHuevos,
      CategoriaGasto.despensa => textos.catDespensa,
      CategoriaGasto.congelados => textos.catCongelados,
      CategoriaGasto.bebidas => textos.catBebidas,
      CategoriaGasto.menaje => textos.catMenaje,
      CategoriaGasto.otros => textos.catOtros,
    };

/// Euros con dos decimales y coma: «12,40 €».
///
/// Args:
///   euros: importe.
///
/// Returns:
///   El texto.
String euros(double euros) =>
    '${euros.toStringAsFixed(2).replaceAll('.', ',')}\u00a0€';
