# Iteración 15 · interfaz de defensa activa

## Primer corte implementado

Este corte añade control manual de apuntado, disparo automático al último punto y cambio de guardián por retrato. No implica que ya esté implementado todo el inventario de mecánicas del juego de referencia. Los perfiles nuevos empiezan en **Defensa activa**; los perfiles existentes conservan su modo guardado hasta que el jugador lo cambie.

En ese modo, un toque o arrastre sobre la arena fija la dirección del guardián enfocado; el disparo conserva la cadencia del arma y continúa hacia el último punto apuntado. No hace falta mantener ni repetir el toque. El resto del equipo permanece en sus puestos.

La HUD indica estos controles durante la partida: «Toca o arrastra sobre la arena para apuntar; el guardián dispara automáticamente. Desliza retratos para cambiar». Un toque breve selecciona un retrato sin activar poderes; un deslizamiento horizontal entre los retratos cambia el foco. Q/E hace lo mismo con teclado. Los poderes siguen separados y se activan con sus botones o 1/2.

**Guardia automática** conserva el modo de dos guardianes que atacan con selección autónoma de objetivos. Se ofrece como opción de entrenamiento para comparar el ritmo y la carga de control.

## Integración

- `main.gd` envía `manual_tree_control=true` al escenario de Defensa activa.
- La batalla recibe `set_controlled_guardian(roster_instance_id)` al iniciar y cada vez que cambia el foco en la HUD.
- El `RunHUD` conserva la selección de retratos como acción de foco, añade el deslizamiento horizontal y muestra la instrucción solo en Defensa activa.
- El escenario usa la carga de dos puestos aunque el jugador despliegue tres guardianes. Así el primer experimento compara el control manual sin aumentar a la vez la cantidad de amenazas; no certifica el balance con tres guardianes.

## Qué observar

La prueba debe comprobar si el jugador puede entender dónde apunta el guardián, cambiarlo sin disparar un poder y decidir si el automático hacia el último punto reduce la repetición de toques. Conviene observar en móvil y escritorio, con dos y tres guardianes, especialmente si cambiar el foco interrumpe el disparo o si el último punto queda fuera de la arena.

La integración de código describe el contrato previsto; la comprobación interactiva y el ajuste de dificultad quedan pendientes de la revisión global de esta iteración.
