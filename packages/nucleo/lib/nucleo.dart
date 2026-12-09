/// Núcleo de ¿Qué hago de comer?: entidades, reglas y puertos.
///
/// No depende de Flutter, de la base de datos ni de la red. Lo que necesita del
/// exterior (hora, persistencia, descargas) lo pide a través de los puertos.
library;

export 'src/casos_uso/guardar.dart';
export 'src/casos_uso/pedir_propuestas.dart';
export 'src/casos_uso/registrar_comida.dart';
export 'src/dominio/alergeno.dart';
export 'src/dominio/comensal.dart';
export 'src/dominio/comida.dart';
export 'src/dominio/dia.dart';
export 'src/dominio/dieta.dart';
export 'src/dominio/error_dominio.dart';
export 'src/dominio/grupo_plato.dart';
export 'src/dominio/gusto.dart';
export 'src/dominio/ingrediente.dart';
export 'src/dominio/momento.dart';
export 'src/dominio/receta.dart';
export 'src/motor/motor_propuestas.dart';
export 'src/motor/pesos.dart';
export 'src/motor/propuesta.dart';
export 'src/puertos/reloj.dart';
export 'src/puertos/repositorios.dart';
