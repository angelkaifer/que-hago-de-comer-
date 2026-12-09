import 'package:meta/meta.dart';

/// Pesos y ventanas de las reglas de puntuación (R3). Todos en un solo sitio.
@immutable
class Pesos {
  /// Crea un juego de pesos.
  const Pesos({
    this.leGustaReceta = 3,
    this.noLeGustaReceta = -4,
    this.leGustaIngrediente = 1,
    this.noLeGustaIngrediente = -2,
    this.topeIngredientesPorComensal = -6,
    this.platoReciente = -10,
    this.diasPlatoReciente = 7,
    this.divisorOlvidado = 3,
    this.topeOlvidado = 10,
    this.nuncaCocinada = 4,
    this.grupoRepetido = -5,
    this.diasGrupoRepetido = 2,
    this.ingredienteRepetido = -3,
    this.dietaRelajadaIncumplida = -3,
  });

  /// Pesos por defecto del PRD.
  static const porDefecto = Pesos();

  /// A un presente le gusta la receta.
  final int leGustaReceta;

  /// A un presente no le gusta la receta.
  final int noLeGustaReceta;

  /// Por cada ingrediente que le gusta a un presente.
  final int leGustaIngrediente;

  /// Por cada ingrediente que no le gusta a un presente.
  final int noLeGustaIngrediente;

  /// Lo más que pueden restar los ingredientes de un presente.
  final int topeIngredientesPorComensal;

  /// Se hizo en los últimos [diasPlatoReciente] días.
  final int platoReciente;

  /// Días en que un plato cuenta como reciente.
  final int diasPlatoReciente;

  /// Plato olvidado: suma días/[divisorOlvidado].
  final int divisorOlvidado;

  /// Máximo por plato olvidado.
  final int topeOlvidado;

  /// Nunca se ha cocinado.
  final int nuncaCocinada;

  /// Mismo grupo en los últimos [diasGrupoRepetido] días.
  final int grupoRepetido;

  /// Días en que un grupo cuenta como repetido.
  final int diasGrupoRepetido;

  /// Comparte un ingrediente no básico con lo comido esos días.
  final int ingredienteRepetido;

  /// Dieta flexible relajada que la receta no cumple.
  final int dietaRelajadaIncumplida;
}
