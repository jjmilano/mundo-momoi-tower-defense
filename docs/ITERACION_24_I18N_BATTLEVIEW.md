# Iteración 24 · i18n de `battle_view`

## Contexto

`battle_view.gd` dibuja rótulos con `draw_string`, que **no** pasa por la auto-traducción
de Godot (esa solo cubre `Control` con auto-traducción). El resto de la UI ya usa
`L10nScript.t(...)` para textos dinámicos y `L10nScript.content(...)` para datos, pero
estos rótulos seguían saliendo siempre en español.

Gap cerrado en este parche (alcance: solo strings y lookups, sin tocar dibujo, colores,
posiciones ni contratos):

| Zona | Antes | Después |
| --- | --- | --- |
| cardinales de sector (`_draw_sector`) | `["N","E","S","O"][i]` crudo | `_cardinal_label(i)` → `L10nScript.t()` |
| rótulo de muro roto (`_draw_wall`) | `["N","E","S","O"][index] + t(" BRECHA")` | `_wall_caption(index, alive)` |
| caption de rechazo listo (`_draw_guardian_state_overlay`) | `"RECHAZO LISTO"` | `L10nScript.t("RECHAZO LISTO")` |
| captions de intención (`_draw_enemy_intent`) | `"CURA"` / `"GOLPE"` / `"GOLPE DE ÉLITE"` crudos | `L10nScript.t(...)` |
| caption del jefe (patrón anunciado) | `enemy.attack_pattern_name` crudo | `L10nScript.content_field("enemies", kind, "attacks", pattern_id, …)` |
| nombre del jefe (`_draw_enemy_health`) | `enemy_defs[kind].name` crudo | `L10nScript.content("enemies", kind, "name", …)` |

## Cambios en `scripts/battle_view.gd`

- Nuevo helper `_cardinal_label(index) -> String` (`battle_view.gd:893`): fuente única
  `["N","E","S","O"]` y `L10nScript.t(names[index])`.
- Nuevo helper `_wall_caption(index, alive) -> String` (`battle_view.gd:897`): cardinal +
  `" BRECHA"` traducido solo si el muro está caído.
- `_draw_sector` usa `_cardinal_label(i)` (`battle_view.gd:912`); se eliminó la lista local.
- `_draw_wall` usa `_wall_caption(index, alive)` (`battle_view.gd:965`).
- Caption de rechazo: `L10nScript.t("RECHAZO LISTO")` (`battle_view.gd:300`).
- Intención: `L10nScript.t("CURA")` / `t("GOLPE")` (`:1370`), `t("GOLPE DE ÉLITE")` (`:1376`)
  y `content_field(...)` para el patrón del jefe (`:1374`), leyendo
  `attack_pattern_id` (lo setea `battle.gd:2737-2738`).
- Nombre del jefe: `L10nScript.content("enemies", kind, "name", boss_name)` (`:1391`).

## Catálogo (`data/locale/ui_en.json`)

- `"GOLPE"`: `HIT` → `STRIKE` (`:265`).
- `"RECHAZO LISTO"`: `REBUFF READY` → `WARD READY` (`:461`).
- Ya existían y se conservan: `" BRECHA": " BREACH"` (`:6`), `"CURA": "HEAL"`,
  `"GOLPE DE ÉLITE": "ELITE STRIKE"`, `"O": "W"` (`:400`).
- **Corrección:** se eliminó `"N": "W"`, que venía del commit de localización de la
  iteración 23 (`1e18173`). Ningún `L10n.t("N")` lo consumía, pero habría mostrado
  «W» en el sector norte al empezar a traducir cardinales. `N`, `E` y `S` son
  idénticos en inglés y el lint (regla A) prohíbe traducciones idénticas fuera de su
  allowlist, así que no lleva entrada: `t("N")` cae a la fuente.

No se agregaron claves para `N`/`E`/`S` a propósito (ver arriba); `O` ya estaba. El
nombre y los patrones del jefe ya estaban en `content_en.json` (`enemies.boss`:
`Root Guardian`, `raiz_martillo`→`Root Strike`, `pulso_de_copa`→`Canopy Pulse`), por lo
que no hizo falta tocar ese catálogo.

## Test

`tests/iteration_24_i18n_battleview.gd` (44 checks): instala `en`, instancia
`BattleViewScript.new()` y verifica `_cardinal_label(0..3)` = `N/E/S/W`,
`_wall_caption(3,false)` = `W BREACH` y `(3,true)` = `W`, `t()` de `BRECHA`, `CURA`,
`GOLPE`, `GOLPE DE ÉLITE`, `RECHAZO LISTO`, `content`/`content_field` del jefe (boss y
boss_autumn), que `ui_en.json`/`content_en.json` contengan esas fuentes (y que no exista
`"N"` forzado), y que `battle_view.gd` enrute los literales por `L10nScript`. Vuelve a
`es` y comprueba que todo cae a la fuente.

## Verificación

```
godot --headless --path <repo> --check-only --script res://scripts/battle_view.gd   -> OK
godot --headless --path <repo> --check-only --script res://tests/iteration_24_i18n_battleview.gd -> OK
godot --headless --path <repo> --script res://tests/iteration_24_i18n_battleview.gd -> RESULT | PASS | 44
godot --headless --path <repo> --script res://tests/iteration_23_i18n.gd            -> RESULT | PASS | 60
godot --headless --path <repo> --script res://tests/iteration_24_i18n_lint.gd       -> RESULT | PASS | 42
```

Con `MOMOI_TEST_APPDATA`/`APPDATA` apuntando a `work/iter24/i18n_battleview/profile`.
Logs en `work/iter24/i18n_battleview/logs/`.

## Límites / no verificado

- Solo se cubrieron los `draw_string` listados por el brief. Queda texto dinámico de
  contrato/telemetría que no es un rótulo de pantalla (ids, `"%d / %d"` de vida) y otros
  `draw_string` de efectos que no muestran palabras.
- El lint de visibles no exige entradas nuevas para estos cambios porque los literales
  pasan por `t()` y las claves ya existen; no se tocó la allowlist del lint.
- No se verificó visualmente en dispositivo; la comprobación es headless (sin APK).
- `N`/`E`/`S` no tienen entrada de catálogo por la política de traducciones idénticas;
  si se quisiera explicitarlas habría que ampliar la allowlist del lint (fuera de alcance).
