# Peko City Modern

Prototipo de ciudad 3D para Android hecho con Godot 4.

## Incluido en esta etapa
- Ciudad de bloques moderna generada al iniciar.
- Personaje con movimiento y salto.
- Controles táctiles en pantalla.
- Peatones y tráfico de demostración.
- Ciclo básico de día y noche y luces de calle.
- Primer automóvil conducible: acercarse, pulsar **ENTRAR / SALIR**, conducir con los controles direccionales, frenar con **SALTAR** y volver a bajar.
- Luces traseras de freno que se iluminan al frenar.

## Controles
- WASD o flechas: caminar / conducir.
- Espacio: saltar.
- E: entrar o salir del automóvil cuando estés cerca.
- En pantalla: flechas, SALTAR y ENTRAR / SALIR.

## Estado y limitaciones
Este repositorio contiene el código fuente de un prototipo. La validación automática en Godot 4.4.1 ya se ejecutó correctamente en GitHub Actions. La exportación Android está configurada mediante un flujo automático que intenta generar `build/PekoCityModern.apk`; la APK solo se considera disponible cuando la compilación termina y el artefacto aparece publicado.

Aún faltan interiores explorables, sistema eléctrico funcional completo, semáforos con lógica de tráfico, cámara táctil, clima y más vehículos conducibles. El APK de prueba no equivale todavía a una versión final completa del juego.

El mapa original de Mini Block Craft no se modifica ni se importa automáticamente: este proyecto es independiente y trabaja sobre una copia/prototipo.
