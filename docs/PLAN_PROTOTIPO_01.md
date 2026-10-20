# Plan ejecutado — Prototipo 01

Primera entrega local. Estado: balance y arte pendientes de evaluación del equipo.

## Objetivo

Completar el recorrido hub → equipo → pelea → resultado → hub, con decisiones durante el combate y progreso persistente mínimo. Motor elegido por José: Godot. Lenguaje de implementación: GDScript. Plataforma de esta entrega: Windows local; no implica elegir el lanzamiento final.

## Dirección recibida

- El centro de la diversión debe ser la pelea y el timing; las builds personalizan cómo se enfrenta.
- Ataques normales automáticos, sectores elegibles y poderes manuales.
- Posiciones fijas; árbol central y amenazas desde varias direcciones como primera interpretación.
- La luz persiste entre partidas y sirve para reclutar, mejorar y acelerar recargas.
- Hub como menú que muestra árbol, equipo y acceso a compras/reclutamiento.
- Arte básico reemplazable, sin fijar pixel art ni estética final.

## Implementación por pasos

1. **Base:** proyecto Godot, escena principal y configuración portable del motor.
2. **Combate:** tres anillos con vida, cristal, cuatro sectores, oleadas, objetivos y condiciones finales excluyentes.
3. **Decisiones:** dos puestos y presupuesto siete; ataques automáticos distintos, poderes, pausa y velocidad.
4. **Economía:** saldo inicial de prueba, gasto de recarga, reclutamiento, fortificación y premio único por incursión.
5. **Recorrido:** hub, ayuda/controles, arena con HUD, resultado y retorno al hub.
6. **Comprobación:** parseo, ejecución headless, invariantes de guardado/combate/economía, simulaciones y revisión de capturas renderizadas.

## Supuestos implementados

| Pregunta pendiente | Regla de esta prueba |
|---|---|
| Cuándo se gana | Tercera oleada generada y ningún enemigo pendiente/activo |
| Qué pasa al caer un anillo | Los enemigos avanzan al siguiente intacto; finalmente al cristal |
| Cuánto dura | Aproximadamente dos a tres minutos en velocidad ×1, según estrategia |
| Cantidad de entradas | Cuatro sectores cardinales; los tipos de enemigo todavía no tienen culturas/direcciones propias |
| Luz | Una reserva persistente; treinta inicial, veinte por victoria, cinco por recarga |
| Progreso mínimo | Reclutar Custodio y dos niveles de fortificación; sin XP/rareza todavía |
| Uso de arte | Figuras dibujadas en código, sin assets de terceros |
| Hub/jardín | Solo hub funcional; jardín sin mecánica definida |

Los valores no constituyen economía final ni compromiso de precio. No se implementaron ads, premios diarios, dinero real, multijugador, servicios online ni guardado en nube.

## Arquitectura y reutilización

Las fichas de unidades, enemigos y oleadas viven en JSON. La UI consume las mismas fichas de unidades que el combate para nombres, costo y colores. El progreso tiene un único dueño y transacciones que revierten en memoria si falla el guardado. La sesión de combate contiene su estado propio y comunica cambios/resultados mediante señales.

El render vive actualmente junto con la escena de combate para mantener el prototipo pequeño. El siguiente cambio de arte debe extraer una vista por entidad si los sprites y animaciones lo requieren. No se construyó un motor propio, framework universal o editor de contenido adicional.

## Criterios para la revisión del equipo

- Pueden entrar, formar equipo y terminar una incursión.
- Entienden qué se protege y por qué cae cada anillo.
- Pueden escoger sector y activar una habilidad con intención.
- Pueden ganar sin acelerar con luz; dejar todo en automático no debe ser la estrategia óptima.
- Entienden qué luz gastaron y ven el saldo después de volver a abrir.
- Reclutar permite una build distinta; fortificar tiene un efecto explicado.
- Cambiar los números de una ficha no requiere copiar toda la lógica.

La revisión humana todavía está pendiente. Las simulaciones automáticas son evidencia técnica de rutas de victoria/derrota, no una validación de diversión ni dificultad para jugadores.

## Resultado de la comprobación local

- Motor real: Godot 4.7.2 stable, portable, sin cambiar PATH.
- Importación y ejecución local sin errores de script.
- Suite headless: **63 comprobaciones aprobadas**, salida 0; cubre composición de equipo, compras, guardado/backup, recompensas únicas, pausa, poderes, sectores, anillos y retorno al hub.
- Balance sobre semillas 1/2/3: solo ataques automáticos termina en derrota a 144,8 / 149,0 / 146,9 segundos. Estrategia sectorial con poderes, sin gasto de luz, gana a 138,2 / 136,7 / 135,4 segundos. La estrategia consulta cada medio segundo el sector más poblado y activa poderes disponibles cuando hay al menos dos enemigos.
- Capturas reales de hub, combate y resultado revisadas; el modo de captura acelera la simulación y usa un perfil separado. Su última incursión completó las tres oleadas con 51 bajas y victoria sin gasto de luz.
- Pendiente: playtest de los tres integrantes, balance por observación humana, integrar sprites/sonidos propios y decidir plataforma de publicación.
