# Iteración 05 — leer, reservar y responder

## Objetivo e hipótesis

Que el jugador encuentre razones para reservar y combinar poderes, además de pulsarlos cuando termina su recarga. La hipótesis es que encuentros con escoltas, acciones anunciadas y consecuencias visibles crean mejores decisiones que una sucesión de enemigos aislados. La implementación no demuestra todavía que esa hipótesis funcione con personas.

Se mantienen dos guardianes, dos poderes por guardián, autoataques, autoobjetivos, talentos, un anillo de cuatro secciones y victoria por proteger el cristal hasta completar el ritual. No se agregan economía, mapas, jefes ni progresión.

## Encuentros y oportunidades

El ritual dura **120 segundos**, con tres fases de **40 segundos**. `data/waves.json` contiene cinco encuentros por fase, quince en total. `events[].at` es tiempo relativo al comienzo de su fase; la simulación construye una agenda absoluta ordenada. Un encuentro trae varios enemigos juntos, con separación angular de 0,075 radianes para permitir áreas útiles de radio 75. Los integrantes avanzan a su propia velocidad: la formación se puede dispersar.

| Amenaza | Decisión buscada | Regla implementada |
| --- | --- | --- |
| Brotes agrupados | Esperar un grupo y aprovechar Descarga o control + área | Encuentros de tres o más integrantes cercanos |
| Corredores | Responder a una entrada rápida y a las brechas | Su velocidad y recuperación diferenciadas se conservan |
| Demoledor con escolta | Cortar el golpe, eliminarlo o anticipar Amparo | Preparación de 2 s, 38 de daño, recuperación de 2,6 s |
| Chamán con escolta | Impedir una curación útil mientras el resto presiona | Canaliza 2 s solo si hay un aliado herido a 105 unidades; cura hasta 20 por aliado elegible y espera 6 s entre oportunidades |

El chamán vuelve a comprobar aliados vivos, heridos y cercanos al completar su acción. No cura por compartir sector ni produce curación ficticia sobre vida completa. Matar, separar o interrumpir puede dejar su acción sin destinatarios.

## Poderes y efectos útiles

- Raíces conserva ralentización y capacidad de cortar acciones. La selección automática favorece preparaciones peligrosas. Estallido conserva el daño adicional de 50 a 80 sobre ralentizados.
- Interrumpir una preparación viva provoca una recuperación de 2 s, además del aturdimiento correspondiente. Interrumpir movimiento conserva la recuperación corta anterior y no cuenta como cancelar una preparación.
- `interrupts_confirmed` cuenta únicamente cancelaciones reales de `windup` o `heal`, con vida y tiempo de preparación restantes. Matar antes de aplicar el control no suma una interrupción.
- `combo_hits` cuenta impactos de Estallido donde la ralentización produjo daño adicional efectivo. No cuenta sobreimpactos que ya habrían eliminado al enemigo con daño base; no es un contador de enemigos únicos.
- Amparo sigue priorizando presión de impacto próxima; Savia cristal herido y después muralla viva dañada. Daño evitado y curación real siguen disponibles al terminar.
- Se conserva la selección automática aprobada. La intención del jugador está en el momento y la combinación; no se introduce apuntado cardinal manual.

Los guardianes ocupan estaciones a radio **145**, dentro de la muralla, en lugar de quedar superpuestos a la copa. Esto también cambia cobertura: la formación inicial pesa más en el alcance de los autoataques. Es una decisión de laboratorio que requiere evaluación de las tres parejas.

## Lectura y presentación

- Árbol más alto, tronco y cristal visibles, deterioro según vida y destello al recibir daño. Se conserva su posición lógica.
- Guardianes dibujados con identidad propia: capucha verde/cobre, pelo lavanda y cristal celeste, armadura oro/azul. Los retratos ilustrados de menú se conservan; colores y equipamiento conectan retrato y figura de combate. La dirección artística sigue siendo provisional para trabajar con Carlos.
- Demoledor: arma elevada, zona de golpe hacia la defensa y barra «GOLPE».
- Chamán: alcance de curación, vínculos a aliados heridos y barra «CURA».
- Corredor: estela direccional. Interrupción, combo y protección tienen señales distintas, además del daño numérico.
- Sonidos sintetizados distintos para cada poder, advertencia, interrupción, combo e impacto sobre muralla. Límites de frecuencia evitan superponer avisos de un mismo tipo. Se mantienen silencio y movimiento reducido.

## HUD simplificado

Hay **cuatro botones de poderes**, sin la fila duplicada de la iteración 04: dos del guardián seleccionado y dos compactos junto al retrato del compañero. Los atajos 1–4 conservan su asignación global al equipo; no cambian al intercambiar el retrato.

Se mantienen Q/E, flechas y gesto/clic sobre retratos para cambiar el guardián mostrado. Los dos continúan atacando y sus recargas siguen avanzando. Cada poder tiene un glifo original, estado de recarga y descripción ampliada al enfocar. La disponibilidad útil se destaca; «sin blanco» no consume recarga.

La arena muestra la oportunidad actual y el siguiente encuentro con tiempo y dirección. El objetivo automático se previsualiza al enfocar un poder. Un aviso recomienda, no obliga: no debe interpretarse como garantía de la mejor jugada.

## Datos y arquitectura

- `data/waves.json`: agenda de encuentros, duración y vida del objetivo.
- `data/enemies.json`: estadísticas y parámetros de curación/preparación.
- `scripts/battle.gd`: agenda, estados, alcance de curación, reglas y contadores. Paso fijo conservado.
- `scripts/battle_view.gd`: figuras, preparación, impactos y señales; no decide daño.
- `scripts/main.gd`: HUD, carrusel, avisos y resultado.
- `scripts/skill_icon.gd`: seis glifos vectoriales originales; sin estado de combate ni entrada.
- `scripts/game_audio.gd`: efectos sintetizados locales, sin descargar recursos.

El estado añade `next_encounter`, `next_encounter_alert`, `opportunity`, `interrupts_confirmed` y `combo_hits`. El resultado conserva equipo, talentos, posiciones y semilla para describir la partida. No hay telemetría ni sincronización remota.

## Qué falta observar con jugadores

1. Si detectan la preparación antes del golpe y relacionan su poder con la cancelación o protección.
2. Si entienden el autoobjetivo y encuentran motivos para reservar poderes; las ventanas pueden seguir siendo demasiado indulgentes o poco frecuentes.
3. Si las tres parejas tienen respuestas interesantes. La victoria sin poderes puede ser posible y no se declara resuelta por cambiar cifras.
4. Si los avisos ayudan o se convierten en instrucciones permanentes que distraen del campo.
5. Si cambio de héroe, controles y jerarquía del HUD resultan cómodos. Swipe no certifica móvil.

Las métricas describen consecuencias; no puntúan diversión ni recompensan artificialmente pulsaciones. El playtest con el equipo sigue pendiente. El estado de compilación, capturas y publicación se registra en `docs/DISTRIBUCION.md`.

## Captura de la composición

Captura local de la versión integrada a 1440 × 900, tomada para revisar jerarquía y legibilidad. No equivale a validación de balance ni a una partida humana completa.

![Preparación de golpe y acceso a ambos guardianes](media/iteracion-05-combate.png)

## Entrega

Web y Windows compilados en release con salida 0. Publicación confirmada por Sites, versión 4, estado `succeeded`, despliegue `appgdep_6ad8936c39d88191aabf7ed1adba623e`, misma URL compartida. Código `6e31bbc5ca843e538ed745610ec01d66d6a16b89`; fuente del sitio `2b4cf52a165fda7d6abafdc895d8c17356c6619e`. El diseño y estado de entrega se añadieron al documento del equipo en Drive.

No se ejecutó una suite de gameplay ni un playtest humano. Los límites de evaluación descritos arriba siguen vigentes.
