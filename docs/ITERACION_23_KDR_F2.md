# Iteración 23 · F2 de KDR: ítems, loot y economía determinista

> Fase 2 del plan de aplicación de `docs/RESEARCH_20_KDR_APK.md`/capítulo 09. Cambia el modelo de
> recompensas y el esquema de guardado, pero no reescribe combate, cámara ni HUD.
> Base: `KDR_GAME_KNOWLEDGE/09_APLICACION_A_MUNDO_MOMOI.md` §5–§6 y cap. 09 §6 aceptación F2.

## Objetivo

Que cada partida devuelva piezas con rareza, nivel y valor de venta deterministas (mismo `run_id` +
`seed` ⇒ misma pieza), que el mercado tenga una oferta real por ciclo, y que el perfil guardado
suba a schema 4 con migración idempotente. Sin tocar los números de forja que fija
`tests/iteration_16_forge.gd` (mejora 5/8/12, reforge 6, techo 3) y sin romper el contrato de
`item_reward` que usan `iteration_16_flow_migration` e `iteration_17_economy`.

## Decisiones

1. **La recompensa histórica no cambia.** `_run_item_reward()` sigue devolviendo
   `kind`/`definition_id`/`name`/`instance_id`/`duplicate_light` para las suites viejas. La pieza
   nueva se reporta aparte en `loot_drops` (y `loot_drop_count` = 2 en victoria, 1 en derrota).
   Así el jugador recibe 2 piezas por victoria de 180 s y 1 por derrota, como pedía el plan.
2. **Metadatos aditivos en la instancia.** `rarity`, `item_level` y `sell_value` se guardan dentro
   de la instancia del inventario (`_make_instance(..., extras)`), con validación propia. Los
   estados viejos sin esas claves siguen siendo válidos (`_valid_instance` ya ignoraba claves
   extra). La chatarra usa `sell_value` de la instancia y **nunca** ofrece rareza distinta de
   common/uncommon.
3. **El descuento del mercado se deriva del ciclo** (`cycle > 0 && cycle % 3 == 0` ⇒ la primera
   oferta a mitad de precio) sin añadir campos al estado del mercado, para que
   `_market_state_valid()` y las suites de economía sigan pasando. `market_offers()` ahora expone
   además `base_price` y `deal` (aditivo).
4. **Schema 4 con recibo de loot** `{"version":1,"drops_awarded":N}`. La migración conserva
   versiones <3 (import de equipo legacy) y ≥3 (items ya migrados), rellena sanctuary/collection/
   market/tree/loot si faltan, es idempotente y no toca luz/intentos.
5. **Nada de `randf()` global.** El desvío de la pieza extra usa
   `absi(hash("loot:%s:%d" % [run_id, seed]))` con `RandomNumberGenerator` local; el resto del
   combate no cambia de secuencia.

## Datos nuevos

`data/balance/loot_tables.json` (schema 1):

| Bloque | Valores |
|---|---|
| `item_level` | min 1, max 12, +22 % estadística por nivel, +10 % radios por nivel, mejora máx 6 |
| `run_drops` | referencia 180 s, min 1, max 2 piezas |
| `rarities` | common 1,00 / venta 2 / 0 afijos · uncommon 1,08 / 3 / 1 · rare 1,16 / 5 / 2 · unique 1,25 / 8 / 1 |
| `sources` | normal 65/28/7/0 · elite 0/55/38/7 · boss 0/20/62/18 · market 0/89/11/0 |
| `market_deal` | cada 3 reposiciones, −50 % |

Venta: `(venta_base[rareza] + nivel) × rango`. Nivel por capítulo: 1→1..3, 2→4..6, 3→7..9
(extendido a 12 con tope por capítulo).

## Código

- `scripts/data/loot_tables.gd` (nuevo, sin `class_name`; se carga con `preload`):
  `load_all`, `validate`, `rarity_ids`, `item_level_min/max`, `stat_gain_per_level`,
  `radius_gain_per_level`, `rarity_profile/quality/sell_base`, `source_weights`, `roll_rarity`,
  `item_level_for`, `stat_multiplier`, `sell_value`, `drops_for_run`, `market_deal_active`,
  `deal_price`.
- `scripts/item_inventory.gd`: `_make_instance(..., extras)`; `add_loot` valida
  rarity/item_level/sell_value (`invalid_loot_meta`); `_valid_instance` valida las claves
  opcionales si existen; `_sale_value` usa el `sell_value` guardado; `_is_junk_plain` rechaza
  rarezas altas por instancia.
- `scripts/expedition_store.gd`: `SCHEMA_VERSION 4`, `ITEMS_SCHEMA_VERSION 3`,
  `LOOT_STATE_VERSION 1`, `MARKET_DEAL_EVERY_CYCLES 3`, `MARKET_DEAL_DISCOUNT_PERCENT 50`;
  `_default_loot_state`, `_valid_loot_state`, `_market_deal_price`; `market_offers()` con
  `base_price`/`deal`; `valid_profile` acepta 1..4 y exige `loot` para v4; `_migrate_profile`
  reestructurado; `_roll_extra_loot()`; `_run_item_reward` añade `loot_drops`/`loot_drop_count`/
  `loot_source`; `award_run_result` anota colección y `drops_awarded`.
- `tests/iteration_23_loot.gd` (nuevo, 7 grupos, **67 checks**): tablas, rarezas/niveles,
  oferta del mercado, schema 4 y migración, recompensas deterministas, metadatos + chatarra,
  y «4 victorias alcanzan para 1 mejora + 1 oferta».

## Resultado

- `tests/iteration_23_loot.gd` → **RESULT PASS | 67 checks** (log
  `work/momoi_f2/logs/loot_02.log`).
- Evidencia de determinismo: dos refugios aislados, mismo `run_id`/`seed` ⇒ misma definición,
  misma rareza y mismo nivel; luz de victoria 45 (30 inicial + 15).
- Chatarra: con 2 comunes + 2 raras de la misma definición, el preview solo propone comunes y
  usa el `sell_value` guardado.
- Regresiones (logs `work/momoi_f2/logs/reg_f2_*.log`):

| Suite | Resultado |
|---|---|
| `iteration_22_economy` | PASS · 55 checks |
| `iteration_16_save_safety` | PASS · 29 checks |
| `iteration_16_forge` | PASS · 61 checks |
| `iteration_17_economy` | PASS · 21 checks |
| `iteration_23_balance_data` | PASS · 42 checks |
| `iteration_23_contract` | PASS · 20 checks |
| `iteration_21_refuge` (perfil aislado) | PASS · 54 checks |
| `iteration_22_refuge` (perfil aislado) | PASS · 35 checks |
| `iteration_16_flow_migration` (escena, perfil aislado) | FAIL · 9/69 — **preexistente** |

- El fallo de `iteration_16_flow_migration` está en el bloque de armería (espera el control
  «Comparar» y el botón «Vender · 3 luz» de una UI anterior; la armería vigente usa «Vender 3»
  y no expone ese control). Verificado en un worktree limpio de `HEAD` (`a980811`) con las mismas
  9 fallas: **no es una regresión de F2**. Los otros 60 checks de la suite pasan.

## Reproducir

```powershell
$exe='C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $exe --headless --path 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi' --script res://tests/iteration_23_loot.gd
```

## Pendientes / siguiente fase

- F3: afinidades por familia 2/4/6, dominio de familia en 6, UI «4/6 Raíz» y estado de dominio.
- F2 queda con knobs en JSON (`loot_tables.json`), sin fórmula de forja nueva (se conserva la
  tabla por niveles) y con la oferta de mercado ligada al ciclo; si más adelante se quiere Sd
  exponencial (`5 · 1,35^(n−1)`), habrá que actualizar también `iteration_16_forge`.
- Gap conocido: el descuento de mercado no se persiste como histórico (según el ciclo); si el
  ciclo avanza sin comprar, la oferta vuelve en la siguiente reposición.
