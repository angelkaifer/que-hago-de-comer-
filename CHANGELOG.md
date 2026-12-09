# Cambios

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/); versiones con [SemVer](https://semver.org/lang/es/).

## [Sin publicar]

### Añadido

- Monorepo con workspace de Dart: paquete `nucleo` (Dart puro) y app Flutter para Android e iOS.
- Tema claro y oscuro con la paleta de la marca; por defecto sigue al sistema y se puede fijar en Ajustes.
- Navegación con barra inferior: Hoy, Recetario, Comensales e Historial.
- Momento del día con corte a las 17:00 y reloj inyectable.
- Núcleo de dominio: comensales con alergias y dietas estrictas o flexibles, días especiales, recetas, ingredientes base con sinónimos, gustos por receta y por ingrediente, y registro de comidas.
- Motor de propuestas (R1–R5): filtros duros, puntuación con pesos configurables, tres propuestas de grupos distintos y sus motivos.
- Casos de uso `PedirPropuestas`, `RegistrarComida` (con dieta estricta solo se cambia por recetas que la cumplan), `GuardarReceta`, `GuardarComensal` y `Valorar`.
- CI con formato, análisis estricto, pruebas, cobertura mínima del núcleo y compilación Android e iOS.
