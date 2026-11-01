# Iteración 19 — resultado de defensa

Fecha: 01/11/2026. Estado: UI implementada y verificada localmente; sin exportar ni publicar.

## Resultado

La pantalla ahora pone primero el resumen de la defensa, el premio breve y las acciones **Defender otra vez** y **Volver al refugio**. La build completa queda detrás de **Ver build** e incluye nivel, XP, mejoras elegidas, destinatario y rango. El desglose de premio también queda plegado y conserva los recibos de pieza, gemas y saldo.

Cuando el resultado trae un `defense_summary` válido, la pantalla distingue el daño acumulado de la fuente principal del último impacto. Sólo muestra este último si aporta otra fuente o si fue letal y trae un nombre de patrón. Las sugerencias son breves y dependen del tipo confirmado; no afirman qué causó la derrota. Un resumen ausente, viejo o contradictorio no añade afirmaciones. Un total válido de cero muestra **El árbol no recibió daño**.

La recompensa visible usa directamente `reward_result.light` después de que `_on_result` la concede. El cálculo y la concesión siguen intactos. El recibo completo, incluido el saldo, se conserva bajo **Ver desglose**; para resultados anteriores sin ese total visible, se mantiene el mensaje de recompensa disponible.

En 320×568 el panel ocupa el ancho útil, las dos acciones principales caben sin scroll y cada botón conserva 46 px de alto. La pantalla permite desplazamiento vertical al abrir detalles y mantiene foco inicial de teclado en **Defender otra vez**. En desktop el panel conserva un ancho centrado de 680 px.

## Verificación y evidencia

Los fixtures sintéticos cargan `scenes/main.tscn` con un perfil temporal validado antes de cargar Main. Las capturas describen estados de UI, no partidas humanas.

| Caso | Resultado | Evidencia principal |
| --- | ---: | --- |
| 320×568 | 42 checks en verde | [derrota plegada](../evidence/iteracion-19/final3-320/result-320x568-defeat-build-collapsed.png), [build expandida](../evidence/iteracion-19/final3-320/result-320x568-defeat-build-expanded.png), [fin de scroll](../evidence/iteracion-19/final3-320/result-320x568-defeat-build-scroll-end.png) |
| 393×844 | 41 checks en verde | [derrota plegada](../evidence/iteracion-19/final3-393/result-393x844-defeat-build-collapsed.png), [build expandida](../evidence/iteracion-19/final3-393/result-393x844-defeat-build-expanded.png) |
| 1440×900 | 41 checks en verde | [derrota plegada](../evidence/iteracion-19/final3-1440/result-1440x900-defeat-build-collapsed.png), [build expandida](../evidence/iteracion-19/final3-1440/result-1440x900-defeat-build-expanded.png) |
| Integración 320×568 | 61 checks en verde | [resultado integrado con premio breve](../evidence/iteracion-19/integrated-final4/result-320x568-integrated-reward-collapsed.png), [recibo desplegado](../evidence/iteracion-19/integrated-final4/result-320x568-integrated-reward-breakdown.png) |

Los otros estados cubiertos en los mismos fixtures son victoria con daño cero, resultado antiguo sin `defense_summary`, doce mejoras plegadas/expandidas, último golpe distinto de la fuente principal, patrón letal de la misma fuente, payload ausente, números negativos o no finitos, suma contradictoria y orden exacto por daño, incluidos valores casi iguales. Los resultados de ejecución están en `evidence/iteracion-19/godot-iteration19-result-final3-320.log`, `godot-iteration19-result-final3-393.log`, `godot-iteration19-result-final3-1440.log` y `godot-iteration19-result-integrated-final4.log`.

La integración inició Defender desde Main, fijó el núcleo a 100 sólo en el perfil temporal y resolvió tres impactos por la ruta de impacto de Battle. `Battle._finish(false)` emitió el resultado hacia `_on_result`: el resumen conservó 70 de Corredor frente a 30 del último Demoledor y el patrón **Golpe anunciado**. La recompensa atravesó el flujo real y entregó +1 luz, Arco de Raíz y 3 × Gema de Filo al inventario temporal. Una segunda señal y el re-render no duplicaron luz, intentos, pieza ni gemas. El resultado guardado siguió válido después de leerlo de JSON.

Para repetir, ejecutá `tests/iteration_19_result_flow.gd` con Godot 4.7.2 y argumentos `-- 320 568 evidence/iteracion-19/recheck-320`; agregá `--integration` al final para incluir el caso integrado. Cada proceso debe iniciar con un `ProcessStartInfo` propio y valores absolutos e independientes en `APPDATA` y `MOMOI_TEST_APPDATA`. El fixture comprueba que `OS.get_user_data_dir()` esté dentro de esa ruta antes de cargar Main. Se ejecuta sin `--headless` para que las capturas incluyan el fade completo.

## Límites

La integración controla tres impactos para recorrer la señal, el guardado y el premio sin esperar una partida completa. No es una sesión jugada. Las capturas no prueban diversión, compatibilidad con un teléfono físico, export web ni una publicación.

## Corrección de la prueba heredada de armería

La suite `tests/iteration_16_flow_migration.tscn` conservaba dos expectativas de la armería anterior: buscaba el texto retirado **Piezas compatibles** y esperaba ver la comparación con el inspector todavía plegado. Se actualizó únicamente el test para seguir el flujo actual: cuadrícula con la pieza poseída, apertura de **Comparar**, detalle de comparación/afinidad y confirmación de venta. También comprueba que cancelar no altere saldo ni inventario y que confirmar venda una sola vez y persista el recibo. La migración y sus comprobaciones de recibos no se modificaron; no cambió runtime.

Ejecución aislada de la escena: **69 checks en verde**, con `APPDATA` y `MOMOI_TEST_APPDATA` exclusivos para el proceso y comprobación de `user://` antes de instanciar MainApp. Log completo: [migration-updated.log](../evidence/iteracion-19/migration-updated.log).
