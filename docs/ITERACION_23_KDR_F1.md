# Iteración 23 — F1: presión, escalado por capítulo, élites y director medible

Fecha: 2026-11-10
Base: rama `codex/kdr-f0-contratos` (F0 sin commit todavía)
Alcance: fase F1 del plan de aplicación KDR → Momoi (`KDR_GAME_KNOWLEDGE/09_APLICACION_A_MUNDO_MOMOI.md` §5.2/§6).
Referencia de diseño: KDR 1.8.0 (informe estático), no se copiaron assets, textos ni contenido propietario.

## 1. Objetivo

Que la presión del combate escale por capítulo con identidad propia y que la dificultad se pueda
medir: hoy 3 guardianes AFK ganan 3/3 con el árbol recibiendo el 90,8 % del daño (baseline
`docs/PRESION_20.md`). F1 hace que el jugador pasivo pierda y que el jugador activo siga ganando,
sin reescribir el combate ni el HUD.

## 2. Datos (`data/balance/chapters.json`)

Se conservan las filas de F0 y se agrega, por capítulo, la regla de **élite variante**:

| cap | hp_mult | damage_mult | speed_mult | live_cap | role_budget (swarm/threat/front/support) | elite_variant |
|-----|---------|-------------|------------|----------|------------------------------------------|---------------|
| 1   | 1,00    | 1,00        | 1,00       | 18       | 11 / 4 / 2 / 1                            | deshabilitado |
| 2   | 1,55    | 1,28        | 1,06       | 25       | 15 / 6 / 3 / 1                            | chance 0,40 · máx 1 · hp ×2,2 · daño ×1,2 · vel ×0,92 · radio ×1,18 · xp ×2 |
| 3   | 2,40    | 1,64        | 1,12       | 40       | 24 / 10 / 4 / 2                           | chance 0,55 · máx 1 · mismos multiplicadores |

`schema_version` sigue en 1: la validación de F0 ignora claves extra, así que el archivo sigue
cargando aunque no exista todavía el campo de élites en el validador.

## 3. Código (`scripts/battle.gd`)

Cambios (diff: +~270/−11 líneas; el archivo pasó de 4.183 a ~4.443 líneas):

- `_balance_init()` en `setup()`: carga `BalanceDB` con `preload` local (`BalanceDBScript`), no con
  `class_name` (el registro global no está disponible en `--check-only` de otros scripts).
  Expone `balance_available`, `balance_chapters`, `balance_errors`.
- Escalado por capítulo en `_spawn_enemy()`: multiplica hp/daño/velocidad según la fila del capítulo
  **solo** para encuentros continuos con progresión y **nunca** para el jefe de encuentro (el jefe
  conserva sus 650 hp y su fase 2). El capítulo sale de `wave_id`.
- **Élite variante**: `_pick_elite_variant_member()` elige un miembro no jefe/no élite fija/no chamán
  al encolarse un evento (rng determinista, desde capítulo 2, máx. 1 viva). El spawn escala con
  `elite_variant` y guarda `chapter`, `role`, `elite_variant`, `xp_mult`. Se muestra como
  «Élite · <nombre>» y la IA de objetivo la prioriza (clase 1 con ETA ≤4 s, +12 de score).
- **Presupuesto por rol**: `_drain_run_spawn_queue()` compara vivos del rol contra `role_budget` del
  capítulo; si está lleno, re-encola la entrada (una sola vez por entrada cuenta el diferido) y
  registra `director_role_deferred`. No bloquea el resto de la cola.
- **Telemetría de director** (`_record_director_telemetry`, por frame): `peak_alive`, `empty_seconds`,
  `starvation_seconds`, `longest_empty_streak_s`, `first_tree_damage_s` (primer daño real al núcleo),
  `elite_variants_spawned`, `elite_variant_kills`, `role_deferred_total`.
- `live_cap` por capítulo se lee del JSON si el balance está disponible.
- `xp_mult` se aplica en `_remove_dead()`.

Contrato (aditivo, `contract_version` sigue en 1):

- `get_status()` agrega: `balance` (`available`, `errors`, `chapters`), `director_telemetry`,
  `elite_alive`, `role_pressure`.
- `_finish()` agrega al resultado: `elite_variants_spawned`, `elite_kills`, `balance_available`,
  `telemetry` (mismas claves de la telemetría).

## 4. Aceptación y evidencia

Harness: `tests/iteration_23_pressure.gd` (12 corridas deterministas: seeds 17/42/73 × 2/3
guardianes × brazos AFK/aim_circle, sobre `iteration_20_horde`, 60 pasos/s, máx. 300 s).
Evidencia: `work/momoi_f1/evidence/pressure23-iteration_20_horde.json` y `pressure23_f1b.log`.

| celda | victorias | daño máx. al núcleo | primer daño al árbol | empty_seconds | élites | diferidos |
|-------|-----------|---------------------|----------------------|---------------|--------|-----------|
| AFK 2 | 0/3 | 100 % (derrota) | 21,2 s | 9,5 s | 0–2 | 43–45 |
| AFK 3 | 0/3 | 100 % (derrota) | 130,8–131,4 s | 27,3 s | 1 | 59 |
| activo 2 | 3/3 | 33,4–44,8 % | 131,7 s | 48,8–49,1 s | 1–3 | 79 |
| activo 3 | 3/3 | 0 % | — | 62,5–63,8 s | 1–3 | 79 |

Checks de aceptación (todos PASS, 0 fallas): `afk3_wins_le_1_of_3` (0/3),
`afk3_core_damage_le_60pct` (solo aplica a victorias AFK; no hay), `aim3_wins_2_or_3` (3/3),
`aim2_wins_at_least_1` (3/3), `first_tree_damage_ge_60s`, `starvation_seconds_le_5s` (0,0 s),
`balance_loaded`, presencia de élites variantes.

Antes de F1 (PRESION_20): AFK 2 → 0/3; AFK 3 → 3/3 con 90,8 % del árbol; activos 3/3.
Después de F1: AFK 3 pasa a 0/3 (pierde en el capítulo 3, ~142–144 s) y los activos siguen 3/3.
Dirección correcta sin tocar el combate base.

### Adaptación de métricas

`empty_seconds` de KDR mide huecos de un director continuo; el escenario de Momoi es una secuencia
de eventos con 13–17 s entre oleadas, así que el hueco es diseño, no falla. En F1:

- `empty_seconds` se reporta como **diagnóstico** (sin gate).
- `starvation_seconds` (cola con entradas pendientes mientras no hay enemigos vivos) se gatea ≤5 s:
  0,0 s en las 12 corridas → el director nunca se traba.

### Regresiones (todas PASS)

```
iteration_22_economy      RESULT | PASS | 55 economy22 checks
iteration_16_save_safety  RESULT | PASS | 29 safety checks
iteration_20_combat       RESULT | PASS | 115 iteration 20 combat checks
iteration_23_balance_data RESULT | PASS | 42 iteration 23 balance checks
iteration_23_contract     RESULT | PASS | 20 iteration 23 contract checks
iteration_21_refuge       RESULT | PASS | 54 checks            (MOMOI_TEST_APPDATA/APPDATA temp)
iteration_22_refuge       RESULT | PASS | 35 checks            (MOMOI_TEST_APPDATA/APPDATA temp)
```

Logs en `work/momoi_f1/logs/`.

## 5. Cómo correr

```powershell
$godot = 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe'
$momoi = 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi'
# parse
& $godot --headless --path $momoi --check-only --script 'res://scripts/battle.gd'
# presión F1
& $godot --headless --path $momoi --script 'res://tests/iteration_23_pressure.gd' -- --output-dir='C:\Users\jjmil\Documents\King dies rich KDR\work\momoi_f1\evidence'
```

## 6. Ajuste fino sin tocar código

Los números viven en `data/balance/chapters.json`: `hp_mult`/`damage_mult`/`speed_mult`,
`live_cap`, `role_budget` y `elite_variant.{chance,max_alive,hp_mult,damage_mult,speed_mult,
radius_mult,xp_mult}`. Para endurecer más el capítulo 3 subir `chance` o `hp_mult` del élite; para
aliviar, bajar `role_budget` o `damage_mult`.

## 7. Pendientes / notas

- `empty_seconds` no gatea; si en F2+ el director gana relleno continuo, se puede volver a medir.
- El harness no registra `elapsed` por corrida (solo el tiempo de derrota/victoria); agregarlo en F2
  si hace falta para p95/ritmo.
- La rama sigue con F0+F1 sin commit; el usuario decide cuándo commitear.
- Siguiente fase: F2 — ítems/loot/economía con `loot_rng` determinista y save schema 4.
