# Economía 22 — chatarra segura y mercado

**Estado:** backend local integrado en la interfaz22 de Armería. La revisión visual y humana sigue pendiente; no cambia el esquema principal del perfil ni sustituye la economía publicada.

## Chatarra

`ExpeditionStore.preview_junk_sale()` devuelve `accepted`, `ids`, `items`, `proceeds` y `reason`. Cada fila de `items` contiene `instance_id`, `name` y `sale_value`. Un preview válido sin candidatos mantiene `accepted: true`, `ids: []`, `proceeds: 0` y `reason: "no_safe_junk"`.

`ExpeditionStore.sell_junk_items(ids, transaction_id)` vuelve a calcular la elegibilidad con el inventario actual. Acepta el lote completo o no aplica nada; un ID obsoleto, protegido o ya equipado cancela todo el lote. Los recibos de `ItemInventory` permiten repetir la misma transacción después de que las piezas dejaron de estar en el inventario; reutilizar el ID de transacción con otro lote devuelve `transaction_conflict`. El saldo y las piezas solo cambian después de validar y guardar el perfil.

La regla conservadora agrupa por `definition_id` y affixes exactos; hoy solo admite affixes vacíos. En el catálogo actual solo entran piezas comunes e infrecuentes sin efectos especiales agregados. Una pieza puede salir si otra copia retenida tiene rango y nivel de forja iguales o superiores; si varias copias son incomparables, se conservan. Se excluyen piezas equipadas, favoritas, protegidas, starters concretos, legacy, piezas con sockets o gemas, y rarezas superiores. La regla conserva la frontera de rango/mejora y al menos una copia de cada grupo vendible.

El valor de venta conserva la regla existente del catálogo: `sell_value × rank`. El lote suma esos valores una sola vez y no cambia las gemas ni otros recursos.

## Mercado

`ExpeditionStore.market_offers()` devuelve cuatro ofertas con `offer_id`, `definition_id`, `name`, `price`, `rank`, `purchased`, `affordable` y `definition`. La selección es determinista: ordena por ID las piezas comunes/infrecuentes no starter, toma cuatro consecutivas y rota el comienzo cuatro lugares por ciclo. El ciclo inicial se guarda al crear un perfil; una oferta no puede comprarse de nuevo hasta el siguiente ciclo.

El precio es al menos tres veces el valor de venta de la pieza; en el catálogo actual resulta 6 de luz para piezas con valor 2 y 9 para las de valor 3. Esto evita margen positivo de reventa, incluso al recomprar la misma definición. No se copian precios ni catálogo de otro juego.

`purchase_market_offer(offer_id, transaction_id)` valida saldo, ciclo y compra previa. El perfil guarda en un único commit el descuento de luz, la instancia añadida, la colección descubierta, la oferta marcada y el recibo idempotente. Si el commit falla, no cambia el perfil en memoria.

`refresh_market(transaction_id)` consume un crédito que se concede junto con el commit de cada nueva defensa aceptada por `award_run_result`. El callback llega al cerrar una defensa; abandonar usa otro flujo y no concede crédito. Repetir el mismo resultado no vuelve a dar crédito. Sin crédito, el refresh devuelve `requires_completed_defense`; consumirlo rota las ofertas y limpia las marcas de compra del ciclo. Los créditos no se compran con luz.

## Integración UI 22

La chatarra vive en la página Equipo como acción contextual: `Revisar` llama a `preview_junk_sale()`, muestra piezas y retorno y exige `Confirmar venta` o `Cancelar`. La confirmación usa `sell_junk_items(ids, transaction_id)` con el lote mostrado; un fallo o un cambio de inventario no vende parcialmente.

El mercado es una sección plegable de la Armería. Muestra las cuatro ofertas de `market_offers()`, el precio y los estados comprado/sin saldo; `purchase_market_offer()` se llama desde el botón con un transaction_id nuevo por intento. `refresh_market()` solo aparece cuando `data.market.refresh_credits > 0`. No hay moneda premium, reloj ficticio ni tienda online.

`tests/iteration_22_refuge.gd` ejerce la interfaz con clics reales y perfil temporal: 29 checks PASS. Cubre cambio de guardián y ranura, compra con descuento exacto, una sola pieza añadida, oferta marcada, propuesta de chatarra, cancelación sin cambios y confirmación con retorno y retirada exactos. No demuestra que la economía sea divertida.

## Compatibilidad y pruebas

El perfil agrega un bloque `market` versionado y validado, sin incrementar `SCHEMA_VERSION`. Perfiles anteriores sin ese bloque siguen siendo válidos; `_migrate_profile()` añade cuatro ofertas iniciales y cero créditos. Los recibos de compra/refresh viven en ese bloque y los recibos de venta, en el inventario ya existente.

La suite sin UI `tests/iteration_22_economy.gd` cubre duplicados y piezas protegidas, rareza alta, affixes, gem/socket, rango/mejora, venta agrupada, selección obsoleta, replays y conflictos, balance insuficiente, compras de una sola vez, refresh limitado por defensas, persistencia, guardados anteriores y rollback ante error de commit. El resultado verificado y las regresiones relevantes quedan registrados en el cierre de esta iteración.

La selección segura y los precios son reglas iniciales para revisar dentro del HUD nuevo. La suite sin interfaz pasó **55/55 checks**; la QA de interfaz22 pasó **29/29**. Las regresiones de inventario **44/44**, economía heredada **21/21**, armería17 **37/37**, forja16 **61/61** y seguridad del guardado **29/29** también pasaron; la suite de seguridad emite el error de parseo esperado al crear un fixture JSON dañado, y termina con salida 0. La validación humana de balance y comodidad sigue pendiente.

La suite valida consistencia e idempotencia; no demuestra que la chatarra sea fácil de entender ni que la economía sea divertida.
