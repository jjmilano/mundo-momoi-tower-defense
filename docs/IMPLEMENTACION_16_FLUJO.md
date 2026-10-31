# Iteración 16 — flujo, migración y equipo persistente

Fecha: 30/10/2026. Estado: integrado en código local; no publicado. Cubre la ruta única de Defender, su persistencia y el primer recorrido de inventario entre partidas. No certifica el balance ni la diversión del encuentro con jugadores.

## Qué está implementado

- El refugio presenta Árbol, Guardianes y Equipo, con una sola acción de entrada: **Defender**. En esta ruta no aparecen Anillo, modos alternativos, Entrenar/Incursión, selectores de duración ni puestos cardinales.
- `main.gd` inicia `iteration_16_horde.json` y entrega a Battle un snapshot de equipo y afinidades resuelto al comenzar la partida. El HUD anterior no se instancia en Defender; la partida usa RunHUD y una pausa unificada.
- La armería permite elegir guardián y ranura, revisar piezas poseídas compatibles, comparar el efecto actual con el propuesto, equipar y vender piezas no equipadas con confirmación. El inventario vacío de un vínculo se explica como estado; no se ofrecen piezas aún no ganadas.
- `data/items16.json` define 12 objetos iniciales y tres familias de afinidad. `ItemInventory` es un modelo en memoria; `ExpeditionStore` carga el catálogo, conserva el estado y combina la luz con las ventas/recompensas en un único guardado.
- Las victorias y derrotas entregan luz y una pieza elegida de forma determinista por partida. Si la definición ya está poseída, se acredita su valor de venta como luz y queda un recibo idempotente. El resultado de una partida no entrega una cantidad de luz declarada por la interfaz.
- La pausa agrupa reanudar, sonido, movimiento reducido, ayuda y abandono confirmado. Ayuda y navegación de refugio no exponen nombres de esquemas ni claves de configuración.

## Migración y protección

`ExpeditionStore` usa schema 3. Al abrir saves schema 1 o 2, conserva la fuente como `.legacy-v1` o `.legacy-v2` antes de escribir la nueva forma. El saldo y el historial pasan sin pérdida; las alternativas de equipo que el save decía poseer se convierten en piezas conservadas por guardián y se equipa exactamente la alternativa que llevaba cada uno. Esas armas mantienen sus multiplicadores, quedan fuera de venta y se muestran en la UI como armas conservadas. Un ID de migración evita repetir la conversión.

El perfil de roster sigue en schema 3 y conserva su migración separada. El modelo de objetos no importa la configuración de `lab_profile`; tampoco se mezclan automáticamente sus antiguas preferencias de equipo con la expedición. Los saves futuros o inválidos quedan protegidos en solo lectura, sin borrar el archivo original. Los premios usan un diario pendiente para recuperar la misma partida después de una interrupción.

## Pruebas y límites

Comprobado con Godot 4.7.2 en modo headless:

- `tests/iteration_16_item_inventory.gd`: 44/44 checks de catálogo, starters, comparación, afinidades, recibos, ventas, legado e importación/fusión atómica.
- `tests/iteration_16_flow_migration.tscn`: 61/61 checks de configuración, migración, archivo de fuentes, victoria/derrota, recuperación de premios, armería construida, venta persistida y dos partidas consecutivas con equipamiento recargado.

La prueba de dos partidas valida el contrato de `main.gd` a través del snapshot que recibe Battle y la persistencia local. No reemplaza una sesión de juego con una persona ni la revisión visual/táctil de tamaños y dispositivos. El corte queda local y sin publicar.
