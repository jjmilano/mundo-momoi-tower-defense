# Iteración 11 — guardianes, botín y progresión

**Estado al cierre del 21/10/2026: en implementación; no publicada.** Este documento registra el corte de diseño aprobado por Carlos y los parámetros que el equipo estaba implementando en esa fecha. La sección posterior de evidencia registra el cierre de Iteración 11 y su publicación en Sites v12; las cifras siguen siendo provisionales.

## Decisiones aprobadas

### Guardianes y espacios de equipo

En estado idle, los guardianes permanecen estáticos dentro del árbol. La preparación separa las plazas: dos para héroes y dos para apoyos/add-ons. Los add-ons no compiten por las plazas de héroe. Este corte no fija aquí un movimiento de los guardianes durante el combate que todavía no haya sido confirmado.

### Recompensa de luz

La recompensa de incursión distingue victoria, derrota y actividades sin riesgo:

| Resultado | Fases completadas | Luz |
| --- | ---: | ---: |
| Derrota | 0 | 0 |
| Derrota | 1 | 2 |
| Derrota | 2 | 4 |
| Derrota | 3 | 6 |
| Victoria | 3 | 15 |
| Entrenamiento o abandono | — | 0 |

La victoria paga 15 en total; no suma los 6 de completar tres fases en derrota. La progresión más amplia de incursión —qué se desbloquea y por qué conviene volver— sigue abierta para consulta con Carlos.

### Add-ons del prototipo

Los apoyos ocupan sus dos plazas independientes y son gratuitos en esta etapa:

| Add-on | Efecto actual |
| --- | --- |
| Thorn | 10 de daño cada 1,8 s. |
| Frost | 5 de daño cada 2,2 s y ralentización durante 1,8 s. |

Los nombres Thorn y Frost son identificadores de referencia. Los valores no están validados como balance final. La diferencia actual intenta ofrecer una elección entre daño directo y control; si ambos terminan siendo intercambiables o uno domina, habrá que revisar los efectos antes de sumar mejoras.

### Emergencia

Emergencia tiene una carga inicial y concede una segunda al limpiar la segunda fase; admite hasta dos usos por incursión. La recarga es de 45 s de combate. En un radio de 315 aplica 20 de daño, empuja 55 unidades y aturde durante 2 s. Si no hay un objetivo válido, no consume la carga. Estos son los parámetros provisionales de implementación, no una señal de que el poder ya esté balanceado o que su identidad visual esté resuelta.

### Botín temporal entre fases

Al limpiar la fase 1 y la fase 2 aparece un drop en cada ocasión. Se asigna rápidamente a un héroe o a un add-on; es temporal para la partida. Los efectos actuales son:

| Drop | En héroe | En add-on |
| --- | --- | --- |
| Ward | Aumenta el daño de ataques normales un 20 % durante 12 s. En el Paladín, restaura 40 de guardia en lugar de ese aumento; si la guardia está llena o el Paladín está retirado, no consume el drop. | Aumenta la cadencia un 20 % durante 12 s. |
| Spark | Reduce un 25 % la recarga restante de sus dos habilidades, una vez. | Otorga tres disparos con daño en área de radio 45. |

El uso durante la incursión está definido para esta implementación. Si esos hallazgos deben desaparecer al cerrar la partida o alimentar una colección persistente queda abierto; no se da por aprobada la persistencia.

## Cómo evaluar este corte

Las hipótesis son concretas: las plazas independientes hacen más clara la composición del equipo; la luz parcial recompensa llegar a más fases sin premiar entrenamiento o abandonar; Thorn y Frost ofrecen perfiles de apoyo distintos; Emergencia crea una respuesta puntual a una acumulación peligrosa; y los drops entre fases agregan una decisión sin convertir cada mejora en progreso permanente.

No se concluye todavía que estas decisiones sean divertidas, justas o legibles. Para distinguirlo harán falta casos de combate variados y observación con personas: si se entiende cuándo conviene conservar Emergencia, si hay una razón real para elegir Thorn o Frost, y si el botín intermedio se siente como decisión o trámite.

## Estado y preguntas abiertas

El diseño se implementó en el corte 11. La entrega y la publicación se registran en DISTRIBUCION.md. Las decisiones ya confirmadas —guardianes estáticos en idle, plazas separadas, estructura de recompensa y efectos propuestos— no se reabren en la consulta.

Para completar la dirección de producto y la identidad, quedan cinco preguntas para Carlos en [Preguntas para Carlos — Iteración 11](PREGUNTAS_CARLOS_11.md). Son opciones de conversación con una recomendación explícita, no requisitos nuevos.


## Evidencia de integración y balance

Web y Windows11 exportados sin errores. Publicación Sites versión12 confirmada; misma URL. Código3059eb6.

- Importación de Godot sin errores de scripts; capturas nativas con GLES3/NVIDIA en 1440×900, 393×844 y 844×393. El mismo combate se conserva al redimensionar. Arrastrar la cámara no consume emergencia.
- La asignación de botín al brote Norte registra un uso y un efecto activo de 12 s; el panel desaparece y se muestra el estado activo. [Captura móvil](evidence/iteracion-11-mobile.png) · [Botín aplicado](evidence/iteracion-11-loot.png).
- Diagnóstico determinista, semilla42, equipo equilibrado, dos Espinos, sin asignar drops: 9 simulaciones. Sin poderes: Vigía/Tejedor pierde con 68 bajas; las parejas con Paladín ganan con 490/600 y 386/600 de vida. Activando habilidades cada vez que el API acepta: las tres parejas ganan con 600/600, 552,5/600 y 562/600. Con emergencia inmediata cuando está disponible: dos usos como máximo y tres victorias. [Datos](evidence/iteracion-11-balance.json).
- Ajuste provisional de resistencia enemiga: Brote62, Corredor37, Demoledor184 y Chamán83 de vida. Sin ese ajuste las tres parejas ganaban sin activar poderes. No se aumentó el daño ni la cantidad de enemigos (80).
- La automatización de habilidades reacciona de inmediato y no representa a un jugador. Que una pareja gane pasivamente indica una defensa tolerante, no un balance certificado. Falta observar timing humano, uso real de drops, elección de brotes y claridad de la emergencia en teléfonos físicos.
- La UI de botín deshabilita destinos sin efecto: brote vacío, Paladín con guardia llena o recuperándose y héroe sin recargas pendientes para Chispa. Los efectos no se guardan entre partidas.

## Aclaración posterior — Iteración 12

La frase de la sección de decisiones describe el registro disponible al comienzo de la Iteración 11; la decisión confirmada para el corte actual es que los guardianes permanecen estáticos también durante el combate. El Paladín conserva su puesto mientras bloquea, recupera guardia o ataca automáticamente. La publicación Sites v12 completó Iteración 11 después del estado fechado en el encabezado; la siguiente entrega y su evidencia están en [Iteración 12](ITERACION_12.md) y [Distribución](DISTRIBUCION.md).
