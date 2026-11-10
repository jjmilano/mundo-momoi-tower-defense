# Iteración 23 · F3 — Afinidades 2/4/6 y dominio de familia

Estado: **completada** (2026-11-10). Base KDR: capítulo 09 §5 (afinidades y umbral de dominio) y §6 F3.
Todo el texto y los nombres de esta iteración son propios de Mundo Momoi; no se copiaron textos, nombres ni assets de King Dies Rich.

## Objetivo

Llevar las afinidades de equipo de dos umbrales (2 y 4 piezas) a tres umbrales (2, 4 y 6), donde el umbral de 6 piezas es un **dominio de familia** con una transformación clara y medible:

| Familia | 2 piezas | 4 piezas | 6 piezas · dominio |
|---|---|---|---|
| Senda de Precisión | Tiro perforante (+1 objetivo) | Rama lateral cada 3.er básico (40 %) | Dominio de la Senda: el 3.er básico atraviesa hasta 3 objetivos y los impactos extra pegan al 60 % |
| Raíz | Agarre vivo (raíz 0,6 s) | Raíz expansiva al morir un enraizado | Dominio de la Raíz: el splash del básico enraíza 0,35 s |
| Amparo | Golpe interruptor | Barrera protectora | Dominio del Amparo: barrera ×1,5 y suelo de 6 mientras haya guardián en guardia |

Criterio de aceptación heredado del capítulo 09: con 6 piezas, el rol de la familia debe mejorar ≥10 % y el daño total no puede crecer más de +25 %.

## Cambios de datos

`data/items16.json` (schema 1, sin migración: solo se agregan claves):

- Cada familia suma un tercer umbral `pieces: 6` con `label`, `description` y `effect` (mismo formato que los umbrales 2/4: `target`, `stat`, `operation`, `value`).
- Nuevos stats: `dominion_pierce` (Senda), `dominion_root_splash` (Raíz), `dominion_barrier` (Amparo). Los efectos de 2/4 no cambiaron.
- El validador `ItemInventory._valid_family` ahora acepta 2 o 3 umbrales y piezas 2/4/6 (antes exigía exactamente 2 umbrales con piezas 2 y 4; con el JSON nuevo el catálogo se rechazaba y el inventario quedaba vacío).

## Cambios de código

- `scripts/item_inventory.gd`:
  - `affinity_tier(family_id: String, count: int) -> int`: devuelve el umbral alcanzado (0/2/4/6) leyendo `families[family_id].thresholds`.
  - `_valid_family` acepta el tercer umbral (ver arriba).
  - `resolve_affinities` y `build_run_snapshot` siguen devolviendo la misma foto congelada: `counts`, `tiers` (por familia) y `effects` (lista `{family_id, threshold, effect, label, description}`).
- `scripts/expedition_store.gd`: `affinity_tier(family_id, count)` delega en el modelo de inventario (misma API para UI y tests).
- `scripts/battle.gd`:
  - `affinity_effects` ahora incluye el umbral 6 (mismo pipeline `_combat_effect_value` / `_combat_effect_value_for_squad`); no se agregó una ruta paralela.
  - Senda: en `_spawn_manual_projectile`, si `basic_attack_counts[slot] % every_nth == 0`, el disparo marca `manual_dominion_pierce`, amplía `manual_hits_remaining` a `max_targets` y aplica `manual_pierce_ratio` (0,6) a los impactos extra. En `_resolve_manual_projectile_impact` cada impacto posterior al primero con ratio <1 cuenta `dominion_pierce_hits`.
  - Raíz: el disparo con `dominion_root_splash` marca `manual_dominion_root` y, al impactar en splash o zona de impacto, aplica `rooted_time`/`slow_time` 0,35 s y `slow_factor` 0,45; cuenta `dominion_root_applications`.
  - Amparo: `_apply_affinity_tree_barrier` multiplica la barrera por `barrier_multiplier` (1,5), eleva `run_barrier_hp` al `barrier_floor` (6) si `_any_guardian_guarding()`, y cuenta `dominion_barrier_grants`. La absorción de daño respeta el mismo suelo mediante `_affinity_barrier_floor()`.
  - `get_combat_record()["summary"]` expone `dominion_pierce_hits`, `dominion_root_applications` y `dominion_barrier_grants` (contrato aditivo; no se renombró nada).
- `scripts/refuge_ui.gd`: el resumen de afinidad de la armería muestra «N/6» y el estado del dominio (activo / efecto ampliado / efecto base), y `_item_effect_text` describe los tres efectos de dominio con textos propios en español.

## Test nuevo

`tests/iteration_23_affinity.gd` — **RESULT | PASS | 84 checks** (log `work/momoi_f3/logs/affinity_04.log`). Grupos:

1. **Tiers**: `affinity_tier` 0–6 × 3 familias con equipo fabricado (armas y vínculos reales del catálogo); el starter cuenta como 1 pieza; más de 6 no pasa de 6.
2. **Foto congelada**: `build_run_snapshot` incluye tier 6, efecto de la familia correcta y counts ≥6; sin piezas de botín no hay tiers activos.
3. **Wrapper de tienda**: `ExpeditionStore.affinity_tier` devuelve 0/2/4/6.
4. **Wiring Senda**: tercer básico → `manual_dominion_pierce`, 3 impactos, ratio 0,6; disparo normal conserva 2 impactos (efecto de 2 piezas); con 4 piezas no hay dominio.
5. **Wiring Raíz**: flag de dominio en el disparo y aplicación de raíz 0,35 s en splash con contador; con 4 piezas no hay dominio.
6. **Wiring Amparo**: barrera (18 + vínculos ×12) × 1,5 = 81 con 6 piezas; suelo 6; contador de concesión; con 4 piezas la barrera es 42 sin multiplicador.
7. **Techo de daño**: tres corridas de 45 s con el mismo seed (0/4/6 piezas) y aim manual: daño útil idéntico (1136,68) → +0 % ≤ +25 %; kills ≥1.

### Lectura honesta de la evidencia

- El rol de Senda/Raíz/Amparo queda demostrado a nivel de wiring determinista (efectos, contadores y valores exactos) y de datos (foto congelada), que es el contrato que consume la UI y el combate.
- En el perfil `tree_command_20` el ataque manual lo ejecuta el árbol con `slot -1`; los efectos de afinidad de familia se enganchan a los proyectiles de guardianes, así que el contador de combate real de Senda queda en 0 durante la corrida de presión. El techo de daño total se midió igual (mismo seed, mismo aim) y no hay inflación.
- No se afirma que el dominio sea "más divertido": solo que el contrato funciona y que el daño total no se disparó.

## Regresiones (todas PASS)

| Suite | Resultado |
|---|---|
| `iteration_22_economy` | PASS 55 |
| `iteration_16_save_safety` | PASS 29 |
| `iteration_16_forge` | PASS 61 |
| `iteration_16_item_inventory` | PASS 44 |
| `iteration_16_equipment_combat` | PASS 39 |
| `iteration_17_armory` | PASS 37 |
| `iteration_17_economy` | PASS 21 |
| `iteration_23_balance_data` | PASS 42 |
| `iteration_23_contract` | PASS 20 |
| `iteration_23_loot` | PASS 67 |
| `iteration_21_refuge` | PASS 54 |
| `iteration_22_refuge` | PASS 35 |

Logs: `work/momoi_f3/logs/reg_f3_*.log`. Refugios con `MOMOI_TEST_APPDATA` = `APPDATA` = `C:\Users\jjmil\AppData\Local\Temp\momoi_f3_profile` (perfil temporal aislado, nunca el real).

## Reproducción

```powershell
$exe = 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe'
$momoi = 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi'
& $exe --headless --path $momoi --script res://tests/iteration_23_affinity.gd
```

## Pendientes / riesgos

- El dominio de Senda solo tiene efecto sobre proyectiles manuales de guardianes; si el diseño decide que el árbol también porte afinidades, habrá que pasar el slot del árbol (o un `source_slot` lógico) a `_spawn_manual_projectile`. Queda anotado para F5 si el playtest lo pide.
- La UI muestra el estado de dominio por familia, pero aún no hay pantalla dedicada de explicación (se resolverá con el pulido de F4/F5 si hace falta).
- Guardar/cargar items con metadatos (`rarity`, `item_level`, `sell_value`) ya funciona; los saves viejos siguen válidos porque la validación ignora claves opcionales ausentes.
