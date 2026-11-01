# Iteración 18 — conectar Amparo y el ataque melee

Fecha: 01/11/2026. Estado: experimento de gameplay en implementación; no lore aprobado ni balance final.

## Problema y criterio

El Paladín es la única de las tres clases actuales sin evolución. Esa ausencia no justifica añadir una recompensa puramente numérica: aumentar un poco su ángulo apenas cambiaría una decisión. La hipótesis elegida conecta el casteo de Amparo con el siguiente barrido dirigido, conservando alcance corto y sin añadir otro botón.

Nombre provisional de diseño: **Amparo de rechazo**. ID estable propuesto: `evolution_sentinel_ward_rebuff`. Receta: `sentinel_cleave` rango 2 y `sentinel_ward_cooldown` rango 1. Los nombres narrativos y los activos finales quedan para Carlos; esta prueba no le atribuye su aprobación.

## Contrato del experimento

| Situación | Resultado esperado |
| --- | --- |
| Paladín sin evolución | No aparece carga ni cambia el básico. |
| Evolución obtenida y Amparo casteado con éxito | Se prepara una carga, con ventana inicial experimental de 4 s. |
| Amparo rechazado por su regla actual | No se prepara carga. |
| Otro Amparo válido durante la ventana | No se acumulan varias cargas. |
| Próximo básico manual válido | Consume la carga incluso si no encuentra enemigos: no se corrige el apuntado por IA. |
| Objetivo fuera del alcance o input inválido | No se considera básico válido; se conserva la regla de rechazo existente. |
| Básico reforzado conecta | Conserva daño, alcance, cadencia y máximo de blancos; amplía moderadamente el ángulo y empuja sólo comunes golpeados hacia fuera del árbol. |
| Jefe golpeado | Conserva las reglas anteriores de daño/control del equipo; la evolución no añade desplazamiento ni interrupción al jefe. |
| Pausa o carta | La duración de la carga queda congelada junto al tiempo de simulación. |
| Ventana agotada | Se apaga la carga y desaparece su señal. |

Valores iniciales para probar: +0,15 radianes de medio ángulo y 18 unidades de empuje, sin daño adicional. Son hipótesis de calibración, no cifras justificadas por otro juego ni resultados humanos.

## Por qué probar esta versión

Introduce una relación entre dos acciones ya presentes: cuándo gastar protección y hacia qué grupo dirigir el siguiente ataque. El beneficio principal es el espacio recuperado junto al árbol; no debe mejorar el DPS aislado ni volver irrelevante el área del Tejedor o la distancia del Vigía.

La carga necesita una señal contextual discreta en el mundo y un barrido que muestre su geometría real. No una tercera habilidad, una barra permanente o una etiqueta que tape avisos de enemigos.

Riesgos: pulsar Amparo sólo para generar el barrido puede degradar su función defensiva; empujar puede encadenarse con otros controles y retrasar excesivamente a comunes; un premio difícil de alcanzar puede quedar invisible en el piloto corto. El siguiente playtest deberá observar esas situaciones. No aumentar duración de la partida ni garantizar la receta artificialmente para ocultarlas.

## Validación técnica requerida

Receta elegible, no repetible y limitada a plantilla presente; activación por casteo real exitoso; rechazo sin carga; consumo ante fallo de ataque válido; caducidad; pausa/carta; ángulo y límites reales; empuje de comunes y ausencia de empuje de jefe; daño/cap/origen/alcance/cadencia conservados; estado visible consistente con simulación.

La prueba automática puede demostrar esas reglas. No demuestra que la evolución sea emocionante, fácil de entender o equilibrada. La aceptación humana permanece separada.

## Prueba web de esta ronda

Se sirvió el export integrado anterior por HTTP local en un puerto nuevo. El motor y el canvas cargaron; las capturas normales agotaron su tiempo de espera. La captura alternativa del compositor salió negra y una sonda de `requestAnimationFrame` observó 212 callbacks durante aproximadamente 212 s, aun informando pestaña visible y enfocada. No se confirmó la causa de la limitación ni un fallo del producto.

Evidencia: `evidence/iteracion-17/web-final-20261101/browser-diagnostic.json` y `compositor.png`. El recorrido carta/resultado en navegador sigue pendiente. La sesión de prueba se cerró sin modificar el juego para forzar un resultado ni presentar un fixture como partida humana.
