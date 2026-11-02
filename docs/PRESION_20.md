# Presión 20 — prueba AFK y círculo de foco

**Estado:** simulación determinista de Battle, no partida humana. Datos del escenario optativo `iteration_20_horde`; la configuración histórica de la horda 16 no se modificó.

## Método

Se ejecutaron 12 partidas con Godot 4.7.2: tres semillas (`17`, `42`, `73`), dos y tres guardianes (`sentinel` + `archer`, y luego `mage`), con los mismos equipos equilibrados, talentos en cero, add-ons desactivados, sin poderes ni emergencia y sin mejoras elegidas. Las cartas disponibles se omitieron en ambas ramas. El brazo `AFK` dejó apagado el básico del árbol; `aim_circle` sostuvo el básico y, cada 0,1 s, eligió un centro permitido entre enemigos vivos usando una puntuación determinista de amenazas alcanzadas. Ese oráculo no modela latencia, errores, prioridades humanas ni destreza.

Cada corrida avanzó Battle a 60 pasos por segundo hasta derrota, victoria o 300 s. El archivo crudo conserva las 12 corridas, daño útil por fuente, primer daño al árbol, bajas, unidades emitidas, máximo de enemigos vivos/en cola, jefe, capítulos y premios. La tanda inicial, **anterior** al límite de cuatro blancos del básico automático del Tejedor, quedó en [`pressure20-iteration_20_horde.json`](../evidence/iteracion-20/pressure20/pressure20-iteration_20_horde.json). La repetición posterior al límite está en [`deepseek-close/pressure20`](../evidence/iteracion-20/deepseek-close/pressure20/pressure20-iteration_20_horde.json).

## Resultado de la tanda inicial (antes del cap del Tejedor)

| Guardianes | Rama | Victorias | Árbol restante medio | Primer daño al árbol | Bajas medias | Daño básico árbol | Daño básico guardianes | Máximo vivos |
|---:|---|---:|---:|---:|---:|---:|---:|---:|
| 2 | AFK | 0/3 | 0 % | 21,183 s | 67 | 0 | 2.548,08 | 20 |
| 2 | aim_circle | 3/3 | 100 % | Sin daño | 162 | 5.892,36 | 1.581,64 | 17 |
| 3 | AFK | 3/3 | 90,8 % | 193,15 s | 162 | 0 | 7.514,00 | 18 |
| 3 | aim_circle | 3/3 | 100 % | Sin daño | 162 | 4.779,80 | 2.694,20 | 17 |

El AFK de dos guardianes pierde las tres corridas al segundo 97,717: había emitido 78 de 162 unidades, llevaba 67 bajas y no había aparecido el jefe. Con tres guardianes, AFK derrota al jefe en las tres corridas; recibe su primer golpe al segundo 193,15 y conserva 90,8 % del árbol. Así, la horda y el círculo distinguen bien al jugador activo con dos guardianes, pero **no crean presión sustantiva contra tres guardianes AFK**. Este es un límite medido, no una afirmación de balance logrado.

## Repetición posterior al cap de cuatro blancos

Se repitió una sola tanda de 12 corridas con el mismo método después de que `guardian_basics.mage_max_targets=4` limitara solo el básico automático del Tejedor:

| Guardianes | Rama | Victorias | Árbol restante medio | Primer daño al árbol | Daño básico árbol | Daño básico guardianes | Máximo vivos |
|---:|---|---:|---:|---:|---:|---:|---:|
| 2 | AFK | 0/3 | 0 % | 21,183 s | 0 | 2.548,08 | 20 |
| 2 | aim_circle | 3/3 | 100 % | Sin daño | 5.892,36 | 1.581,64 | 17 |
| 3 | AFK | 3/3 | 90,8 % | 193,267 s | 0 | 7.514,00 | 18 |
| 3 | aim_circle | 3/3 | 100 % | Sin daño | 4.872,96 | 2.601,04 | 17 |

Qué cambió: en la rama de tres guardianes con foco ideal, el cap movió 92,84 de daño útil del básico del Tejedor al árbol (guardianes 2.694,20 → 2.601,04; árbol 4.779,80 → 4.872,96). En AFK el total de daño no cambió, porque el splash automático rara vez alcanzaba más de cuatro brotes con esa dispersión; el primer golpe al árbol se movió 0,117 s por el cambio de orden de las bajas. Las dos ramas de dos guardianes quedaron idénticas. La conclusión de presión no cambia: tres guardianes AFK siguen ganando con 90,8 % del árbol. El cap no pretendía convertir esa comparación en un balance y no lo hizo.

El círculo aporta 5.892,36 de daño útil medio con dos guardianes y 4.779,80 con tres; en AFK el básico del árbol queda en cero. Los pulsos del brazo activo fueron todos impactos (138 de 138 con dos guardianes; 118 de 118 con tres), sin disparos vacíos ni fallos registrados. El máximo de enemigos vivos fue 20, 18, 17 y 17 respectivamente. La cola alcanzó 18 de 40 unidades; no hubo eventos diferidos, descartes ni enemigos suprimidos.

## Equidad de las parejas y variación

Los resultados por semilla fueron idénticos dentro de cada combinación de roster y rama. Esto significa que tres semillas bastaron para repetir el mismo resultado en este calendario; no demuestra ausencia general de variación.

Las tres parejas de dos guardianes no completan la misma progresión: AFK pierde antes de terminar el segundo capítulo y por eso recibe un premio temporal menos y omite menos cartas que `aim_circle`. Ninguna rama selecciona mejoras, así que los upgrades elegidos son idénticos (ninguno), pero el avance y los premios automáticos no son comparables en esas parejas. Las tres parejas de tres guardianes sí completan los mismos capítulos y reciben los mismos premios y cartas omitidas.

## Calendario aplicado y guardas

[`iteration_20_horde.json`](../data/scenarios/iteration_20_horde.json) programa 42/54/66 enemigos por capítulo, 162 en total con el jefe, y conserva topes 18/25/40. Los burst comunes son de 14–18 unidades; el jefe aparece al segundo 172, después de la última tanda. Se mantienen las especies y los HP existentes; se conservan los IDs de capítulos y premios. La política `defer_entire_event` mantiene completo un grupo cuando la cola de 40 no tiene espacio. En la prueba del director, Battle emitió las 162 unidades sin supresiones ni descartes; también se verificaron la pausa, el resultado final, los cambios de tope y la espera íntegra de un evento común y del jefe.

## Verificación

- `tests/iteration_20_combat.gd`: **115/115 checks** (incluye el cap del Tejedor y el timer listo sin blancos).
- `tests/iteration_20_horde.gd`: **52/52 checks**.
- `tests/iteration_20_pressure_probe.gd -- --scenario=iteration_20_horde --output-dir=...`: **12/12 simulaciones completas, sin fallas de configuración, poderes, emergencia ni atribución de daño** en la tanda inicial y en la repetición posterior al cap.

La comparación responde una pregunta concreta: cuánto cambia el resultado cuando el básico del árbol se usa con foco idealizado. No prueba diversión, legibilidad ni accesibilidad de apuntado con una persona. El resultado AFK con tres guardianes deja pendiente ajustar la relación entre presión y daño automático antes de considerar esta horda balanceada.
