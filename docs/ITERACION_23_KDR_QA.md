# Iteración 23 — QA del fallo preexistente en `iteration_18_paladin_defender_route`

Fecha: 2026-11-10
Base: rama `codex/kdr-f0-contratos` @ `ffc512d`
Alcance: cierre del fallo preexistente **1/18** que `ITERACION_23_KDR_INDEX.md` dejó registrado fuera del alcance de F1–F5. Sin cambios de gameplay, de datos ni de la semántica F1–F5.

## 1. Síntoma

La suite histórica de integración del Paladín fallaba en un solo check:

```
RESULT | FAIL | 1/18 Defender ability route checks
 - se prepara el control de compatibilidad legacy antiguo
```

con el error inmediatamente anterior:

```
ERROR: Contenido de combate inválido: El perfil tree_command_20 requiere apuntado manual del árbol.
   at: push_error (core/variant/variant_utility.cpp:1023)
   GDScript backtrace (most recent call first):
       [0] setup (res://scripts/battle.gd:755)
```

Comando de reproducción (perfil aislado obligatorio; exit code 1):

```powershell
$env:MOMOI_TEST_APPDATA = 'C:\Users\jjmil\AppData\Local\Temp\momoi_qa_profile'
$env:APPDATA = $env:MOMOI_TEST_APPDATA
$godot = 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --path 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi' --script res://tests/iteration_18_paladin_defender_route.gd
```

Log de la reproducción: `C:\Users\jjmil\Documents\King dies rich KDR\work\momoi_f6\qa\iteration_18_baseline.log`.

## 2. Causa raíz

No es un bug de juego: es una **fixture desactualizada** que arma una configuración que el contrato vigente prohíbe a propósito.

Cadena exacta:

1. El test toma el config real de Main (`_battle_config_for_run()` en `scripts/main.gd:994`) y lo copia para el control legacy: `tests/iteration_18_paladin_defender_route.gd:41` y `:111`.
2. Ese config real declara el perfil opt-in desde la iteración 20: `var combat_profile_id: String = "tree_command_20"` (`scripts/main.gd:42`), `"defense_mode": "tree"` (`:1003`), `"combat_profile_id": combat_profile_id` (`:1004`) y de nuevo en `:1021`.
3. El control legacy solo cambia `manual_tree_control=false` y `deployment_mode="legacy_static"` (`tests/iteration_18_paladin_defender_route.gd:115-116`), pero conserva `combat_profile_id="tree_command_20"` y `defense_mode="tree"`: combinación imposible según el contrato.
4. `Battle.setup()` (`scripts/battle.gd:719`) carga el perfil (`:724-725`), lee el apuntado manual (`:746`) y agrega «El perfil tree_command_20 requiere apuntado manual del árbol.» (`:749-750`); deja `content_valid=false` y hace **return temprano** (`:753-756`) antes de `run_progression_enabled = bool(wave_defs.get("run_progression", false))` (`:758`). Por eso `run_progression_enabled` queda en `false` (reset en `:722`) y falla el check `:119`.
5. El check siguiente (`:120`, «el modo legacy sin apuntado manual sigue rechazado») pasaba por el motivo equivocado: `cast_instance_ability()` devuelve `false` en `scripts/battle.gd:3827-3829` cuando `run_progression_enabled` es falso o cuando el modo legacy no tiene progresión manual; nunca llegaba a ejercer un control legacy válido.

El comportamiento del motor es el documentado: `docs/COMBATE_20_DISENO.md:15` define `tree_command_20` como «Opt-in por configuración; no altera perfiles históricos. Requiere `manual_tree_control: true`». Rechazar la combinación con `content_valid=false` es el contrato, no un defecto.

Traza histórica que confirma «preexistente, ajeno a la iteración 23»:

- `e5e9fa6` (2026-11-01 12:27, «feat: add paladin ward rebuff evolution») crea el test. En ese commit `scripts/main.gd` tiene **0** ocurrencias de `combat_profile_id` (`git show e5e9fa6:scripts/main.gd`), así que la config copiada era un legacy válido y los 18 checks pasaban.
- `fa809a0` (2026-11-02 12:00, «Implement tree command combat profile 20») agrega el perfil y el requisito de apuntado manual en `scripts/battle.gd`.
- `babcb01` (2026-11-02 12:11, «feat: wire combat 20 HUD and guardian selection») conecta `combat_profile_id` en `_battle_config_for_run()`. Ahí la fixture deja de ser válida; el test no se re-ejecutó en el cierre 20 y el fallo quedó latente.
- El archivo de test no se tocó después de `e5e9fa6` (`git log e5e9fa6..HEAD -- tests/iteration_18_paladin_defender_route.gd` no devuelve commits), por lo que el fallo no pudo introducirlo la iteración 23.

## 3. Decisión

Corregir **solo la expectativa/fixture del test**, sin tocar código de juego:

- El control legacy debe representar una carga anterior a la iteración 20, que por definición no declara el perfil opt-in ni la defensa de árbol. Se limpian `combat_profile_id` y se fuerza `defense_mode="wall"` en la copia del config, con comentario que cita el contrato.
- No se relaja `battle.gd`: permitir `tree_command_20` sin `manual_tree_control` contradiría `COMBATE_20_DISENO.md`, eliminaría una guarda intencional y ocultaría estados inválidos. Tampoco se toca `main.gd`: que Defender actual use el perfil 20 con apuntado manual es el comportamiento vigente verificado por el check `:48` del mismo test.

## 4. Diff resumido

Único archivo de código/test modificado: `tests/iteration_18_paladin_defender_route.gd` (**+4 líneas**, solo fixture del control legacy).

```gdscript
 	old_config["manual_tree_control"] = false
 	old_config["deployment_mode"] = "legacy_static"
+	# El perfil tree_command_20 es opt-in y exige apuntado manual (COMBATE_20_DISENO):
+	# una carga legacy anterior a la iteración 20 no declara perfil ni defensa de árbol.
+	old_config["combat_profile_id"] = ""
+	old_config["defense_mode"] = "wall"
 	old_mode.setup(old_config)
```

Efecto: `old_mode.setup()` ahora carga un combate legacy válido (`content_valid=true`), con `run_progression_enabled=true` por `data/scenarios/iteration_14_quick_2.json`, y el check `:120` vuelve a ejercer realmente el rechazo de `cast_instance_ability()` en modo legacy sin apuntado manual.

## 5. Verificación

Comando base para todas las corridas (perfil aislado, `MOMOI_TEST_APPDATA` = `APPDATA` = carpeta temporal absoluta):

```powershell
$env:MOMOI_TEST_APPDATA = '<temp absoluto>'
$env:APPDATA = $env:MOMOI_TEST_APPDATA
& $godot --headless --path 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi' --script res://tests/<suite>.gd
```

| Suite | Resultado |
| --- | --- |
| `iteration_18_paladin_defender_route` | **PASS | 18** checks (antes 1/18) |
| `iteration_20_combat` | **PASS | 115** |
| `iteration_20_horde` | **PASS | 52** |
| `iteration_18_paladin_rebuff` | **PASS | 101** |
| `iteration_16_combat_runtime` | **PASS | 51** |
| `iteration_17_enemies` | **PASS | 18** |

Detalles:

- `iteration_18_paladin_defender_route` se corrió dos veces: con el perfil ya usado en la reproducción y con un perfil nuevo (`momoi_qa_profile_fresh_*`); ambas PASS 18/18, sin errores de contenido ni fugas.
- Los cinco logs de regresión y los dos del test principal están en `C:\Users\jjmil\Documents\King dies rich KDR\work\momoi_f6\qa\` (`iteration_18_baseline.log`, `iteration_18_fixed.log`, `iteration_18_fixed_fresh_profile.log`, `iteration_20_combat.regression.log`, `iteration_20_horde.regression.log`, `iteration_18_paladin_rebuff.regression.log`, `iteration_16_combat_runtime.regression.log`, `iteration_17_enemies.regression.log`).
- No se modificaron `scripts/battle.gd`, `scripts/main.gd`, datos, HUD, presentación ni la semántica F1–F5.

## 6. Límites y seguimiento

- Corridas headless con perfil aislado; no reemplazan verificaciones nativas de render/input de otras suites (`iteration_20_hud`, `iteration_20_performance`, `iteration_20_real_input`).
- `docs/ITERACION_23_KDR_INDEX.md` todavía lista este fallo como preexistente abierto; corresponde actualizar esa línea al integrar este arreglo (no se editó aquí para no pisar ediciones concurrentes de la entrega).
- El cambio no altera comportamiento de juego: solo corrige la fixture de una prueba.
