# Iteración 15 — Ataque dirigido desde el árbol

Estado histórico: primer corte integrado y publicado en la iteración15; ver DISTRIBUCION.md para evidencia de entrega. El plan de reemplazo vigente es PLAN_MAESTRO_16_REEMPLAZO.md; sus cambios todavía no están implementados.

## Hipótesis

El jugador puede sostener la defensa tomando una decisión clara de foco: orientar a un guardián hacia una zona de amenaza y cambiar de integrante cuando el frente lo requiera. La cadencia conserva el ritmo de cada básico y los demás guardianes permanecen junto al árbol. El objetivo de evaluación es comprobar si apuntar y cambiar de héroe añade decisiones útiles sin tapar la lectura de la arena.

## Control y contrato

- `manual_tree_control: true` fuerza la defensa del árbol y fija a los guardianes en un anillo cercano al centro. La plantilla y las mejoras de la progresión 14 se conservan.
- `set_controlled_guardian(roster_instance_id)` cambia el guardián que ejecuta básicos. El identificador se valida contra el roster; si no es válido, el cambio falla.
- `set_manual_aim(world_position, firing)` actualiza el punto de ataque y el estado de disparo. En la arena, tocar o hacer clic fija el objetivo; arrastrar lo mueve. El disparo repite con la cadencia del guardián mientras el control permanece activo. En pausa, pérdida de foco y elección de mejora, el disparo se detiene; se necesita una nueva entrada para reanudarlo.
- Q/E y el deslizamiento por retratos se conectan desde la HUD llamando `set_controlled_guardian`. La cámara permanece centrada en esta variante.
- El puntero muestra el área de ataque: un círculo de impacto para el Tejedor, trayectoria y zona de colisión para el Vigía, y cono limitado al alcance para el Paladín.

## Reglas de combate

- Solo el guardián seleccionado ejecuta básicos. Los otros no disparan automáticamente; los brotes equipados conservan sus ataques automáticos.
- El Vigía lanza una flecha recta, sin seguimiento de objetivo. La flecha comprueba colisión en cada tramo de su trayectoria; si no cruza un enemigo, se pierde.
- El Tejedor lanza al centro indicado y resuelve ahí su radio de daño, con el tamaño de área de su ficha y sus mejoras. No escoge un enemigo por su cuenta.
- El Paladín aplica su golpe dentro de un cono corto en la dirección elegida y su alcance de melee existente. No daña amenazas lejanas.
- Se mantienen equipo, buffs temporales, daño marcado, mejoras de progresión, ramificación del Vigía, área del Tejedor y cleave del Paladín cuando corresponden.

## Presentación y alcance

En modo manual la escala de cámara prioriza mostrar los cuatro accesos: al menos 900 × 760 unidades de mundo cuando el viewport lo permite. El arte del santuario mantiene su proporción y las zonas fuera de la imagen se rellenan con un fondo de bosque oscuro para evitar franjas negras. No se mueve ni se amplía el árbol.

La comparación principal es observar si el jugador puede sostener el frente correcto, entender por qué un disparo impacta o falla y cambiar de guardián a tiempo. El código puede validarse en headless; eso no confirma diversión ni balance con personas. La referencia KingDiesRich informa el control por zona, sin copiar arte ni contenido.
