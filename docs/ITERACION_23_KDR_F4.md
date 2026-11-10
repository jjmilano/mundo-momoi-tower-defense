# Iteración 23 — KDR F4: refugio, dificultad y meta

Estado: implementación aplicada en la branch `codex/kdr-f0-contratos` (sin commit al momento de escribir este documento).
Fase del plan: F4 de `KDR_GAME_KNOWLEDGE/09_APLICACION_A_MUNDO_MOMOI.md` §5.9 y §6.

## Objetivo

Cerrar la capa de refugio/meta con las mejoras M19–M28 que faltaban, sin cambiar el núcleo de combate ni la identidad visual de Momoi:

- **M19 · Dificultad previa**: selector Calma / Marcha / Asedio en el refugio, persistido y aplicado al combate.
- **M20 · Botín en resultados**: el resultado lista las piezas obtenidas y ofrece «Revisar chatarra» para ir directo a la armería con la vista previa preparada.
- **M22 · Consejos persistidos**: tarjeta «CONSEJO» que aparece una sola vez y se descarta para siempre.
- **M25 · Navegación**: `Escape`/`ui_cancel` vuelve a la página principal del refugio, foco inicial en la acción principal y safe insets en la barra superior, monedero, navegación y dock.
- **M27 · Bestiario mínimo**: el Códice existente (colección con hitos 3/6/9/12 y piezas ocultas) se considera cubierto; no se agregó una pantalla nueva.
- **M28 · Kits guardados**: tres presets de escuadrón/equipo en la página de guardianes.

No se copiaron textos, nombres ni assets de King Dies Rich: los umbrales son numéricos y las etiquetas son propias de Momoi («Calma», «Marcha», «Asedio», «CONSEJO», «Kit 1..3», «Revisar chatarra»).

## Cambios de datos

### `data/balance/stats.json`

Se agregó el bloque `difficulties` (schema_version sigue en 1; claves extra admitidas):

| id | enemy_hp_mult | enemy_damage_mult | elite_chance_bonus |
| --- | --- | --- | --- |
| calma | 0.85 | 0.85 | 0.00 |
| marcha | 1.00 | 1.00 | 0.00 |
| asedio | 1.15 | 1.15 | 0.10 |

`scripts/data/balance_db.gd` valida que estén las tres claves, con hp/damage en [0.5, 2.0] y bonus en [0, 0.5], y expone `difficulty_ids()`, `difficulty_row(id)`, `difficulty_value(id, field, fallback)`.

### `scripts/expedition_store.gd` (schema 4 → estado de refugio)

El perfil ahora incluye `hub`:

```json
{
  "version": 1,
  "difficulty": "marcha",
  "hints": {},
  "kits": []
}
```

- `_default_hub_state()`, `_valid_hub_state()`; `valid_profile()` rechaza un `hub` inválido y `_migrate_profile()` rellena uno válido (idempotente).
- API: `hub_state()`, `set_difficulty(id)`, `set_hub_hint(key, seen = true)`, `save_kit(slot, team, kit_name = "")`, `kit(slot)`.
- `save_kit` exige equipo de 2–3 guardianes y guarda una foto de `items.equipment` por héroe; `kit(slot)` la devuelve.
- `DIFFICULTIES = ["calma", "marcha", "asedio"]`, `DIFFICULTY_DEFAULT = "marcha"`, `KIT_SLOT_COUNT = 3`.

### `scripts/battle.gd`

- Variables `difficulty_id`, `difficulty_hp_mult`, `difficulty_damage_mult`, `difficulty_elite_bonus`.
- En `setup()` se llama `_apply_difficulty(str(config.get("difficulty", "marcha")))` después de `_balance_init()`; un id inválido cae en «marcha».
- El escalado de capítulo de `_spawn_enemy()` multiplica hp y daño por los multiplicadores de dificultad (solo dentro de `scales_applied`, es decir, oleadas continuas y nunca el jefe).
- `_pick_elite_variant_member()` suma `difficulty_elite_bonus` a la probabilidad de variante élite, con `clampf(chance, 0, 1)`.
- Contrato aditivo: `status["difficulty"]` y `result["difficulty"]` devuelven `{id, enemy_hp_mult, enemy_damage_mult, elite_chance_bonus}`.

## Cambios de UI

### `scripts/main.gd`

- `_battle_config_for_run()` incluye `"difficulty"` leído de `expedition.hub_state()`.
- `_on_result()` guarda `last_loot_drops` desde `reward_result.loot_drops` y agrega líneas «Botín: <nombre> · <rareza> · nivel N».
- `show_result()` agrega la sección «BOTÍN DE LA DEFENSA» con nombre, rareza, nivel y valor de venta, y el botón «Revisar chatarra» (`ResultReviewJunk`) que abre la armería en modo equipo con `refuge_open_junk = true`.
- `_input()` delega el `Escape` del refugio en `hub_ui.on_back_requested()`.
- Helpers: `_rarity_label`, `_difficulty_label`, `_set_difficulty`, `_dismiss_hub_hint`, `_save_kit`, `_apply_kit`.
- Los botones primarios conservan el texto oscuro también en foco/pressed (`font_focus_color`, `font_pressed_color` = `#132136`).

### `scripts/refuge_ui.gd`

- Página principal (tree): tarjeta «CONSEJO» de una fila con botón «Entendido» (clave `hub_tips_v1`), chips de dificultad `RefugeDifficulty_<id>` (deshabilitados hasta la primera victoria o si el perfil es de solo lectura) y debajo el selector de santuarios.
- Página de guardianes: sección «Kits guardados» con tres slots (`RefugeKitSave_N` / `RefugeKitUse_N`).
- Armería: si la meta `refuge_open_junk` está activa, se prepara la vista previa de chatarra al abrir (sin doble refresco).
- `on_back_requested()`: cierra el menú de ajustes si está abierto; si la página no es la principal, vuelve a ella; si ya es la principal, no consume el evento.
- `_apply_safe_insets()` aplica los insets del viewport a barra superior, monedero, navegación y dock (en desktop/tests son cero).
- `_focus_initial()` pone el foco en «Defender» en la página principal y en la pestaña activa en las demás.
- Paneles de información con más altura para la página principal: móvil anclado al dock (`-160` en pantallas cortas, `-194` en el resto), compact landscape hasta `min(430, alto - 96)` y desktop hasta `470`. Con eso las tarjetas de Santuario dejan de quedar cortadas.

## Tests

### Nuevo: `tests/iteration_23_hub.gd`

`RESULT | PASS | 71 iteration 23 hub checks` (exit 0). Log: `work/momoi_f4/logs/hub_05.log`.

Grupos:

1. **Estado del refugio** (`ExpeditionStore`): schema 4 con `hub` v1; dificultad por defecto «marcha»; `set_difficulty` acepta calma/asedio y persiste en JSON; id inválido se rechaza sin cambiar; `set_hub_hint` persiste; `save_kit` acepta slots 1 y 3, rechaza slot 4 y equipos de 1 guardián; el kit persiste.
2. **BalanceDB**: carga válida; ids esperados; valores 0.85/1.15/0.10; dificultad inexistente devuelve `{}`; hp fuera de rango se reporta con la ruta `difficulties.asedio`; restaurar deja el catálogo válido.
3. **Batalla**: con el mismo seed, `_spawn_enemy(false, "sprout", -1, 1)` da hp calma < marcha < asedio, con ratios 0.85 y 1.15; `status["difficulty"]["id"]` coincide.
4. **UI real** (Main a 320×568 y 393×844): hub construido; chips presentes y deshabilitados sin victorias; hint visible; «Entendido» persiste `hub_tips_v1` y no reaparece; `Escape` desde armería vuelve a la página principal; kit guardado usable; `_set_difficulty("asedio")` persiste y `_battle_config_for_run()["difficulty"] == "asedio"`; el resultado con botín muestra «Revisar chatarra» y la línea con el nombre; pulsarlo abre la armería y deja `refuge_junk_preview` como Dictionary; «Defender» inicia una batalla válida.

Aprendizajes de los tests (útiles para futuras suites):

- `ExpeditionStore` carga el `.bak` si falta el guardado principal: hay que borrar también `user://iteration_23_hub_store.json.bak`.
- Main persiste `user://expedition_profile.json` y `user://lab_profile.json`: borrarlos (y sus `.bak`) antes de instanciar `res://scenes/main.tscn`.
- Asignar a `last_loot_drops` / `last_reward_lines` exige arrays tipados (`Array[Dictionary]` / `Array[String]`).
- Al cambiar `root.size`, el hub se reconstruye y los handles quedan liberados: re-buscar por nombre después.
- Un botón dentro de un `ScrollContainer` fuera del área visible no recibe clic: el hint se movió al principio y se compactó.

## Capturas

`evidence/iteracion-23/f4/`:

- `hub-f4d-320x568-home.png`, `hub-f4d-393x844-home.png`, `hub-f4d-1440x900-home.png`: selector de dificultad, hint y santuarios; en móvil las tarjetas muestran imagen y nombre (la segunda línea de estado queda al borde, con scroll interno disponible); en 393 y desktop se ven completas.
- `hub-f4e-320x568-home.png`: ajuste final del panel corto en 320×568.

## Regresiones

Todas ejecutadas con `Godot_v4.7.2-stable_win64_console.exe --headless --path <Momoi> --script res://tests/<suite>.gd`; logs en `work/momoi_f4/logs/reg_f4_<suite>.log`.

| Suite | Resultado |
| --- | --- |
| iteration_21_refuge | PASS · 54 checks (perfil aislado) |
| iteration_22_refuge | PASS · 35 checks (perfil aislado) |
| iteration_23_hub | PASS · 71 checks |
| iteration_22_economy | PASS · 55 checks |
| iteration_16_save_safety | PASS · 29 checks |
| iteration_20_combat | PASS · 115 checks |
| iteration_23_balance_data | PASS · 42 checks |
| iteration_23_contract | PASS · 20 checks |
| iteration_23_loot | PASS · 67 checks |
| iteration_23_affinity | PASS · 84 checks |
| iteration_16_forge | PASS · 61 checks |
| iteration_16_item_inventory | PASS · 44 checks |
| iteration_16_equipment_combat | PASS · 39 checks |
| iteration_17_armory | PASS · 37 checks |
| iteration_17_economy | PASS · 21 checks |

`iteration_23_hub` corre 39 checks sin `MOMOI_TEST_APPDATA` (omite el grupo de UI con Main) y 71 con el perfil aislado.

## Límites y pendientes

- El Códice se mantiene como bestiario mínimo; no se agregó una pantalla de criaturas nueva.
- La dificultad queda bloqueada hasta la primera victoria (equivalente a la progresión natural del refugio); no hay UI de dificultad en mitad de una run.
- Los safe insets solo tienen efecto en web (viewport adapter); en desktop/tests son cero y el layout no cambia.
- Sin cambios en combate base, cámara, HUD de pelea, fórmulas de loot, forja ni mercado de F1–F3.
- No se afirma diversión ni calidad percibida: los tests y capturas verifican contrato y layout, no la experiencia.

## Reproducción

```powershell
$godot = 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe'
$momoi = 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi'
$env:MOMOI_TEST_APPDATA = 'C:\Users\jjmil\AppData\Local\Temp\momoi_f4_profile'
$env:APPDATA = $env:MOMOI_TEST_APPDATA
& $godot --headless --path $momoi --script res://tests/iteration_23_hub.gd
& $godot --path $momoi --script res://tests/iteration_16_visual_fixture.gd -- --capture --capture-hold --size=393x844 --tag=f4-393x844-home --output=evidence/iteracion-23/f4 --hub-only
```
