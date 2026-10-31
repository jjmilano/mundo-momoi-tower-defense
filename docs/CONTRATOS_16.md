# Contratos de flujo 16

Fecha: 30/10/2026. Estado: contrato vigente para la integración local 16A/16C. Los campos opcionales de estado pueden crecer sin obligar al HUD a controlar reglas de combate.

## Main → Battle: `setup(config: Dictionary)`

| Campo | Tipo | Contrato |
|---|---|---|
| `run_id` | `String` | Identificador único de la partida; clave de idempotencia del resultado. |
| `scenario_file` | `String` | Ruta fija `res://data/scenarios/iteration_16_horde.json` para Defender. |
| `scenario_id` | `String` | `iteration_16_horde`. |
| `manual_tree_control` | `bool` | `true`; el jugador apunta y el árbol es el objetivo vital. |
| `defense_mode` | `String` | `tree`. |
| `seed` | `int` | Semilla estable de la partida; el valor de captura/diagnóstico puede venir de CLI. |
| `roster` | `Array[Dictionary]` | Copia completa de los 2–3 guardianes preparados, con `roster_instance_id`, `definition_id` y firma. La selección define cuál controla el jugador. |
| `item_loadouts` | `Dictionary` | Snapshot de ranuras y piezas indexado por `roster_instance_id`; se copia al comenzar y no cambia durante una partida. |
| `item_definitions` | `Dictionary` | Definiciones inmutables resueltas por ID para las piezas del snapshot. |
| `affinity_modifiers` | `Dictionary` | Conteos, tiers y efectos de afinidad calculados para el roster desplegado. Battle recibe esta foto completa. |
| `equipment` | `Dictionary` | Adaptador interno legado neutro; no es fuente de estadísticas ni se presenta en la armería. |
| `tree_addons` | `bool`, opcional | Estado de apoyos temporales/defensivos del árbol. |
| `team`, `talents`, `addon_loadout` | opcionales | Datos de preparación heredados que Battle consume durante la transición. No habilitan modos alternativos. |

La duración es autoridad del archivo del escenario (180 s en este piloto); no se acepta del refugio ni se muestra como selector.

## Battle ↔ RunHUD: control y lectura

`RunHUD` preserva los contratos `configure(roster, unit_defs)`, `update_state(status)`, `set_safe_insets(Vector4i)`, `set_manual_tree_control(bool)` y `get_selected_instance_id()`. Conserva las señales `guardian_selected(String)`, `ability_requested(String, String)`, `emergency_requested`, `pause_requested` y `menu_requested`.

Main conecta selección con `set_controlled_guardian(instance_id)` y el apuntado con `set_manual_aim(world_position, firing)`. El HUD muestra el estado que recibe; no calcula daño, decide objetivos, cambia el escenario ni adjudica recursos. `pause_requested` abre un único panel con reanudar, ajustes, ayuda y abandono confirmado; `menu_requested` sigue siendo un adaptador disponible para solicitar ese abandono.

Estado contextual acordado para el piloto: `chapter_index`, `encounter_phase`, `boss_present`, `boss_hp`, `aim_requested`, `aim_effective`, `aim_in_range` y `aim_out_of_range`. Battle conserva también `manual_aim_in_range` como alias legado para lectores internos.

## Battle → `battle_finished(result)`

| Campo | Tipo | Uso |
|---|---|---|
| `run_id` | `String` | Se valida contra la partida activa y se usa una sola vez al guardar. |
| `won`, `outcome` | `bool`, `String` | La victoria del escenario requiere derrotar al jefe; agotarse el reloj por sí solo no gana. |
| `elapsed`, `kills`, `completed_waves` | `float`, `int`, `int` | Resumen del resultado. |
| `completed_chapter_ids` | `Array[String]` | Capítulos efectivamente completados, con IDs estables del escenario: `approach`, `crossing`, `root_guardian`. Su longitud permite calcular el avance en una derrota. |
| `completed_chapter_numbers` | `Array[int]` | Índices 1-based para lectores heredados que necesiten números de capítulo. |
| `chapter_rewards` | `Array[String]` | Recibos/IDs idempotentes de cartas elegibles, por ejemplo `chapter:<encounter_id>:<chapter_id>`. No son importes de luz. |
| `encounter_id`, `boss_defeated`, `boss_kills` | `String`, `bool`, `int` | Trazabilidad del cierre del encuentro y del jefe. |

Otros campos de combate pueden acompañar el resultado. La persistencia sólo confía en `run_id`, `won`, `completed_chapter_ids`/`completed_waves` y `elapsed` para decidir el premio permanente.

## Persistencia

### Perfil local, schema 3

`ProfileStore` mantiene `version`, guardianes `unlocked`, `team`, `roster_instances`, `active_roster`, `formation` y `upgrades`. Las preferencias actuales de talento y apoyos pueden acompañar el perfil. No contiene la billetera ni historial de partidas. Los campos `post_id` que siga requiriendo un adaptador se generan internamente; no son una elección del jugador.

Migración admitida: schema 1 o 2 a schema 3. Se archiva el archivo fuente como `.legacy-v1`/`.legacy-v2` antes de escribir el nuevo. Se retiran al guardar `light`, resultados duplicados, duración/modo de entrenamiento y defensa antigua. Un schema futuro queda en solo lectura.

### Expedición, schema 3

Única autoridad de luz, inventario/equipo disponible e historial de resultados:

```text
version: 3
light: int
items: {
  version: 1,
  inventory: Array[ItemInstance],
  equipment: Dictionary[guardian_id, {weapon: instance_id, bond: instance_id}]
  claimed_rewards: Dictionary[reward_id, fingerprint],
  transactions: Dictionary[transaction_id, receipt]
}
completed_runs: Array[String]
attempts: int
victories: int
migration_sources: Array[String]
legacy_progress: Array[Dictionary]
```

Migración admitida: schema 1 o 2 a schema 3. `owned` y `equipment` antiguos se convierten en instancias de equipo conservadas con IDs estables `legacy:<hero>:<preset>`; se conservan las alternativas poseídas, el efecto exacto y la selección de cada guardián. No son vendibles. Una fuente de perfil legado se importa una sola vez mediante `migration_sources`; `legacy_progress` deja trazabilidad de saldo, resultados e IDs de origen. El archivo anterior se conserva como `.legacy-v1` o `.legacy-v2` antes del primer guardado nuevo. El equipamiento de `lab_profile` no se importa automáticamente.

`ItemInventory` (schema 1) opera en memoria y exporta/importa estado validado de forma atómica. Sin estado inicial crea tres armas starter; un estado explícitamente vacío se usa para migraciones. `ExpeditionStore` es quien guarda, da luz de ventas y resuelve premios. `data/items16.json` es la definición fija del catálogo, no progreso del usuario.

### Recompensa de resultado

`award_run_result(run_id, result)` es idempotente. Victoria: 15 de luz. Derrota: `2 × capítulos completados`, con mínimo 1 y máximo 14; si no se identifica ningún capítulo, se calcula por minutos de combate, también con mínimo 1 y máximo 14. Cada resultado confirmado también entrega una pieza compatible con los guardianes desplegados. La elección es estable a partir de `run_id` y `seed`; si el usuario ya posee todas las piezas compatibles, el duplicado se convierte en luz por su valor de venta y el recibo queda reclamado. La fórmula no lee `chapter_rewards`, `drops_earned` ni montos enviados por la interfaz. El diario `<save>.pending_reward.json` permite reintentar tras interrupciones; una recompensa pendiente diferente no se sobreescribe.
