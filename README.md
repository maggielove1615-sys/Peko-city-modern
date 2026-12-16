# Peko City Modern

Proyecto independiente de ciudad 3D para Android hecho con Godot 4.4.1. Se trabaja sobre una copia y no modifica el mapa original de Mini Block Craft.

## Lo que ya existe en el prototipo
- Escenario urbano de 160 x 160 metros con avenida principal, aceras, cruces peatonales y señalización.
- 16 edificios de distintas alturas, fachadas con ventanas, cornisas y elementos de azotea.
- Un primer local con entrada abierta e interior transitable, mostrador, estanterías, cristales e iluminación interior.
- Parque pequeño, árboles, bancos y farolas.
- Personaje con modelo visible, movimiento y salto.
- 10 peatones con cuerpo, cabeza, brazos y piernas que deambulan por la ciudad.
- 5 vehículos de tráfico con carrocería, cabina, ruedas y luces.
- Un automóvil que se puede conducir y dejar.
- Ciclo básico de día y noche, luces de calle y semáforos de demostración.
- Controles táctiles para caminar, saltar/frenar, entrar/salir del coche y cambiar iluminación.

## Controles
- WASD o flechas: caminar / conducir.
- Espacio: saltar a pie; frenar al conducir.
- E: entrar o salir del automóvil cuando estés cerca.
- En pantalla: flechas, SALTAR / FRENO, ENTRAR / SALIR, LUCES y DÍA / NOCHE.

## Comprobaciones automáticas
La validación en Godot 4.4.1 importa el proyecto y ejecuta la escena principal. También se ejecuta una prueba de humo que comprueba que existen el jugador, el coche conducible, al menos 16 edificios, 10 peatones y 5 vehículos de tráfico, y que el jugador queda apoyado sobre el suelo. Esta prueba no sustituye una prueba visual y de controles en un teléfono Android real.

## Pendiente para acercarse al juego completo
- Más edificios con interiores y puertas/interacciones.
- Sistema eléctrico de ciudad con alimentación, interruptores, transformadores y fallos.
- Semáforos conectados a reglas de tráfico y vehículos que respeten las señales.
- Más modelos de vehículos, conducción y tráfico con rutas.
- Cámara táctil ajustable, animaciones, sonido, clima y optimización móvil.
- Pruebas de instalación y funcionamiento en dispositivos Android físicos.

**Estado:** prototipo en desarrollo. Una compilación APK exitosa no significa que todas las funciones planeadas estén terminadas ni que el juego final esté completo.
