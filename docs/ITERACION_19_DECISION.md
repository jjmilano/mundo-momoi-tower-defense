# Iteración 19 — entender el resultado y preparar otro intento

Fecha: 01/11/2026. Estado: implementado sobre la iteración 18; ver `ESTADO_IMPLEMENTACION_19.md` para pruebas y entrega. No cambia daño, dificultad, recompensas ni lore.

## Problema observado

`Main.show_result()` presenta bajas, tiempo, vida y todas las mejoras antes de los botones principales. No muestra qué enemigos dañaron realmente al árbol. Con muchas elecciones, el detalle alarga el recorrido hasta reintentar o volver al refugio. Esa combinación dificulta aprender de una derrota y preparar un cambio concreto.

La recomendación es un resumen factual breve y una build plegable. No un tablero de estadísticas ni una afirmación automática de por qué perdió la persona. La mayor fuente de daño y el último golpe son hechos distintos.

## Contrato de datos

Battle añadirá al resultado `defense_summary`:

```text
schema_version: 1
total_core_damage: float
damage_sources: [{kind, name, damage, hits}]
last_tree_hit: {kind, name, damage, elapsed, attack_pattern_name, lethal}
```

La lista se ordena por daño descendente, con desempate estable por kind. `last_tree_hit` queda vacío si no hubo un golpe efectivo. Los nombres se resuelven al ocurrir el impacto para no depender de enemigos vivos al final.

Se contabiliza únicamente la pérdida real de vida del árbol: después de protección y barrera y limitada a la vida que quedaba. Fallos, absorciones completas, daño a guardia o muralla y daño solicitado que excede la vida restante no se presentan como daño recibido por el árbol. Si hay curación, el acumulado de daño puede superar la pérdida neta: no derivarlo de la vida final.

El ledger se reinicia al configurar otra partida y se copia al resultado sin alias. No se guarda como otra autoridad de economía ni crea recibos nuevos. Los campos adicionales son compatibles con resultados anteriores; sin datos no se inventa un desglose.

## Presentación

- Mostrar la fuente principal de daño efectivo y un último golpe cuando aporte contexto, sin declarar que la fuente principal causó por sí sola la derrota.
- Una sugerencia breve puede mencionar la respuesta conocida a ese tipo de amenaza. Debe leerse como algo para probar, no como evaluación de la habilidad del jugador.
- Con un resumen válido de cero daño, informar ese hecho. Con resumen ausente o inválido, ocultar el bloque o mostrar un límite honesto.
- Mantener total de premio y sus recibos, con el desglose existente. La modificación visual no concede otro premio.
- Mantener nivel/XP y plegar el listado largo de mejoras en `Ver build`. Los botones de reintento y refugio tienen prioridad sobre detalles opcionales.
- Probar 320×568, 393×844 y escritorio, sin reducir controles por debajo del objetivo táctil de 44 px.

## División de trabajo

- Luna `damage_summary19`: propiedad de `scripts/battle.gd`, pruebas y evidencia propias del ledger; cierre `CIERRE_DANIO_19.md`.
- Luna `result_screen19`: propiedad de `scripts/main.gd` y componentes de resultado nuevos si hacen falta, pruebas/capturas propias; cierre `CIERRE_RESULTADO_19.md`.
- Coordinación: revisar contrato, integración, documentación, export y respaldo. Sin cambios concurrentes sobre esos archivos de runtime.

Ambos agentes usan Luna con razonamiento máximo. No hay selector explícito de modo rápido en la herramienta disponible.

## Criterios de aceptación

1. Impactos reales de dos tipos producen totales y orden correctos; el último golpe puede ser distinto de la fuente principal.
2. Se verifican mitigación, barrera, overkill, curación, fallo y objetivos no correspondientes al árbol.
3. Configurar otro run limpia el ledger; modificar el estado posterior no altera el resultado ya emitido.
4. La pantalla soporta victoria sin daño, derrota, datos antiguos y valores malformados sin inventar causas ni bloquear la navegación.
5. La build larga se puede abrir/cerrar y no entierra las acciones principales. Los premios siguen siendo idempotentes.
6. Las pruebas que instancian Main validan un perfil temporal antes de cargar la escena. Las capturas sintéticas se etiquetan como tales: no sustituyen una partida humana.

La hipótesis a comprobar después con personas es si pueden identificar una amenaza relevante y elegir un cambio para el siguiente intento. Que los números y la UI funcionen no demuestra por sí mismo que esa enseñanza se haya logrado.
