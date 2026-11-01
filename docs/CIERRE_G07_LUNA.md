# Cierre G07 — armería visual

## Resultado

Se cerró la deuda visual de G07 sobre la armería con inventario amplio. En 320×568 ahora entran dos filas completas de piezas antes de **Defender**. La cuadrícula conserva una columna a ese ancho; pasa a dos columnas en 393×844 y tres en 1440×900.

El panel móvil ya no repite el título que permanece activo en la navegación ni la instrucción de dos líneas. Se compactó el espacio entre controles, sin bajar la tipografía de las tarjetas ni reducir sus áreas de acción por debajo de 44 px. La página de escritorio conserva su título.

La comparación tiene un control visible junto al contador de piezas. Al abrirlo, el inspector de efecto, afinidad y acciones aparece antes del grid, incluso con 100 piezas; puede plegarse para devolver espacio al catálogo. Equipar, vender y retirar conservan el filtro, la selección válida y la posición guardada del scroll. Si se vende la selección, el inventario elige otra pieza válida. No se modificaron el inventario backend, las transacciones ni el snapshot de combate.

El orden «Reciente» sigue el orden de adquisición del inventario y desempata por ID. No se inventaron fechas. El orden «Compatible» conserva sus criterios de compatibilidad/rango/nombre y desempata por ID.

## Evidencia

Capturas de la armería con 100 piezas:

- [320×568 — vista inicial, dos filas completas](../evidence/iteracion-17/g07-luna/hub-320x568.png) — fixture: `armory_visible_rows=2`.
- [393×844 — vista inicial, dos columnas](../evidence/iteracion-17/g07-luna/hub-393x844.png) — fixture: `armory_visible_rows=5`.
- [1440×900 — vista inicial, tres columnas](../evidence/iteracion-17/g07-luna/hub-1440x900.png) — fixture: `armory_visible_rows=6`.
- [393×844 — comparación abierta antes del grid](../evidence/iteracion-17/g07-luna/hub-393x844-comparison.png) — fixture: `armory_inspector_expanded=true`, `armory_visible_rows=2`.

Las salidas completas de las pruebas y los informes de captura están en `evidence/iteracion-17/g07-luna/`.

## Pruebas ejecutadas

Godot `4.7.2.stable.official.ed1daf0bf`:

- `tests/iteration_17_armory.gd`: 39/39 checks; grid de 100 piezas, filtro, orden, inspector previo al catálogo, estados de equipar/retirar/vender, selección alternativa, persistencia de metadatos, blancos táctiles, capacidad del perfil, patrón de ataque y breakpoints de columnas.
- `tests/iteration_16_item_inventory.gd`: 44/44 checks; inventario, idempotencia, transacciones, migración, comparación y snapshot.
- `tests/iteration_16_equipment_combat.gd`: 39/39 checks; snapshot de equipo y sus efectos en combate.
- `tests/iteration_16_visual_fixture.gd`: capturas `hub-only` en 320×568, 393×844 y 1440×900, más una captura con el inspector expandido. Las cuatro capturas reportaron 100 piezas y cero problemas.

La fixture visual usó un `APPDATA` temporal en `evidence/iteracion-17/g07-luna/appdata/` para no borrar ni alterar `preview_expedition_profile.json` ni `preview_lab_profile.json` del proyecto. Los archivos reales conservaron tamaño y hora de modificación. El entorno bloqueó la limpieza recursiva del temporal; esa carpeta permanece local y no forma parte del commit.

## Límites

Las capturas se renderizaron en escritorio con un `SubViewport`; no certifican teléfonos físicos ni entrada táctil real. La prueba de G07 ejercita las operaciones de inventario y reconstruye la vista, pero no simula una secuencia humana completa de toques. No se exportó el juego ni se ejecutó la regresión completa.
