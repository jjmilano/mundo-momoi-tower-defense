# Estado local — iteración 19

Fecha: 01/11/2026. Rama privada: `codex/combate-con-identidad-12`. Resumen de daño implementado en `e4445da` y pantalla en `8ce1b8d`. La entrega local y sus hashes se identifican en `DISTRIBUCION.md` y el manifiesto de exportación. Sin merge ni publicación.

## Qué cambia

El resultado permite distinguir qué tipo de enemigo hizo más daño al árbol y cuál fue el último golpe. Battle registra sólo vida efectivamente perdida después de protección y barrera, limitada a la vida restante. No cuenta fallos, absorciones completas ni daño a guardia o muro como daño al árbol. Una curación no borra el daño recibido antes. El resultado conserva una copia independiente de la partida.

La pantalla separa la fuente principal y el último golpe cuando aporta otra amenaza o un patrón letal anunciado. Una sugerencia breve se apoya en el tipo registrado; no diagnostica por sí sola por qué perdió la persona. Un resultado viejo o malformado no inventa estadísticas. El resumen sigue siendo válido tras guardar y leer JSON.

**Defender otra vez** y **Volver al refugio** aparecen antes de los detalles. El premio muestra la luz concedida; su recibo completo queda en **Ver desglose**. Nivel, XP, destinatarios, rangos y elecciones omitidas se conservan en **Ver build**, sin alargar de entrada la pantalla. En 320×568 ambos botones principales caben sin desplazamiento y conservan 46 px de alto. Abrir los detalles permite scroll; escritorio mantiene un panel centrado de 680 px.

No se modificaron estadísticas de enemigos, daño de héroes, cadencias, duración, recetas ni economía en este corte.

## Evidencia y revisión

Los agentes verificaron el ledger con 44 comprobaciones y la pantalla a 320×568, 393×844 y 1440×900 con 42, 41 y 41 comprobaciones respectivamente. Coordinación revisó capturas completas de escritorio y 320×568, después del fade, y repitió las rutas afectadas en procesos aislados. El detalle final de suites y cualquier fallo previo se conserva en `evidence/iteracion-19/integration-20261101/summary.json`.

La primera pasada encontró dos aserciones heredadas que buscaban el texto y la comparación inline de la armería 16, retirada por la cuadrícula 17. Se actualizó esa prueba para recorrer selección, inspector, afinidad, cancelación y confirmación de venta; las verificaciones de migración, diarios y recibos se conservaron. El fallo inicial queda registrado, no se presenta como una ejecución aprobada.

La pasada final independiente aprobó **382 comprobaciones en nueve suites**, con salida 0 y sin errores de script en sus logs:

| Suite | Comprobaciones |
| --- | ---: |
| Daño efectivo y snapshots | 44 |
| Resultado integrado a 320×568 | 61 |
| Combate 16 | 51 |
| HUD y pausa | 50 |
| Migración, diarios y venta actualizada | 69 |
| Inventario | 44 |
| Cue de elección | 6 |
| Ruta real de poderes del Paladín | 18 |
| Armería en cuadrícula | 39 |

El resumen conserva la primera ejecución fallida y marca `migration-rerun` como la que la sustituye. El total aprobado no suma las 61 comprobaciones de aquella ejecución fallida ni vuelve a contar las de los agentes. No se ejecutó todo el catálogo histórico.

La integración controlada inicia Defender desde Main y ExpeditionStore, fija 100 de vida únicamente en el fixture y resuelve tres impactos por la API real de Battle. La señal de resultado pasa por Main, guardado y concesión de recompensa. Se observan 70 puntos de Corredor frente a 30 del último Demoledor y el patrón **Golpe anunciado**. El perfil temporal recibe +1 luz, Arco de Raíz y tres gemas. Repetir la señal o redibujar no duplica saldo, intentos, pieza ni gemas. No es una sesión jugada: las capturas con cero bajas y 00:00 corresponden deliberadamente a ese fixture.

Los cierres reproducibles son `CIERRE_DANIO_19.md` y `CIERRE_RESULTADO_19.md`. El plan y su contrato están en `ITERACION_19_DECISION.md`. Cada proceso con capacidad de guardar usa un APPDATA temporal propio y un marcador validado antes de cargar Main; se conservaron los perfiles reales.

También se verificó la negativa del fixture sin marcador: salida esperada 2 antes de cargar Main, aun usando APPDATA temporal como segunda protección. Su error intencional de seguridad está separado de los logs de suites aprobadas.

## Build local

Web y Windows se exportaron con Godot 4.7.2 y salida 0 desde `054dd1533e31941bf1bf0107a8cd1500761c98a4`, con archivos rastreados limpios. El manifiesto incluye SHA-256 y tamaño de trece archivos en `exports/v19-resultados-20261101`. Los cambios documentales posteriores no modifican ese código jugable.

El ejecutable Windows empaquetado arrancó cinco frames en modo headless con APPDATA temporal: salida 0 y stderr vacío. Es una prueba de arranque, no una partida completa del paquete ni una comprobación gráfica en Windows.

El primer intento de export con APPDATA aislado no encontró las plantillas de Godot instaladas en el perfil habitual. Se conserva ese log fallido por separado. El export se repitió desde el editor con las plantillas ya instaladas; no inicia Main ni cambia el perfil del juego. Todas las ejecuciones de Main y del paquete siguieron usando perfiles temporales.

## Límites y próximo aprendizaje

Este corte mejora información y navegación; no demuestra que la dificultad ni la diversión sean adecuadas. Falta jugar con personas para comprobar si el resumen ayuda a elegir un cambio útil para el siguiente intento, además de probar la evolución del Paladín y los poderes corregidos en 18.

Para la próxima prueba de 10–15 minutos: jugar una defensa sin explicar el resumen; al terminar preguntar qué amenaza dañó más y cuál dio el último golpe; preparar un cambio y repetir. Anotar si puede encontrar ambas acciones y decidir qué probar sin ayuda. No sugerirle la respuesta ni contar un fixture como participante. Conservar el protocolo general G11 del plan 17; este caso añade la hipótesis específica de resultado, no reemplaza esa evaluación.

Siguen pendientes teléfono físico, audio escuchado y recorrido completo de cartas/resultado en navegador. La limitación web registrada en 18 no se repitió ni se declaró resuelta. La demo pública conserva la entrega 15 registrada; la documentación y el build local no cambian su contenido.
