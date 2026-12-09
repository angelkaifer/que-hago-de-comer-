/// Núcleo de ¿Qué hago de comer?: entidades, reglas y puertos.
///
/// No depende de Flutter, de la base de datos ni de la red. Lo que necesita del
/// exterior (hora, persistencia, descargas) lo pide a través de los puertos.
library;

export 'src/dominio/momento.dart';
export 'src/puertos/reloj.dart';
