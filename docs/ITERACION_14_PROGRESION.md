# Iteración 14 — Progresión temporal de incursión

Fecha: 23/10/2026. Estado: módulo de progresión y adaptador de combate integrados; faltan la revisión estática del integrador y la validación en partida. La progresión no modifica perfiles persistentes. El módulo emite eventos; `battle.gd` aplica sus efectos autorizados.

## Contrato de datos

`data/run_upgrades.json` es la fuente de verdad de nombres, descripciones, rangos, pesos, valores por rango, recetas y efectos de fallback. `scripts/run_progression.gd` valida su forma al configurar la incursión. El nivel inicial es 1 y el máximo es 9. Los costes para pasar de nivel son incrementales: nivel 1→2 cuesta 12 XP, y los siguientes cuestan 20, 30, 42, 56, 72, 90 y 110. Por eso los umbrales acumulados son 12, 32, 62, 104, 160, 232, 322 y 432 XP. El exceso de XP se conserva, pero no sube por encima de nivel 9.

El módulo recibe las instancias activas, sus definiciones y los brotes desplegados. En runtime se recomienda esta forma:

```gdscript
var progression: RefCounted = load("res://scripts/run_progression.gd").new()
progression.configure(
    [
        {"roster_instance_id": "run:archer-01", "definition_id": "archer"},
        {"roster_instance_id": "run:mage-02", "definition_id": "mage"}
    ],
    ["thorn", "frost"],
    run_seed
)
```

`configure(roster:Array, addons:Array, seed:int) -> bool` también acepta definiciones simples en `roster` (`["archer", "mage"]`) y add-ons simples o diccionarios con `addon_instance_id`/`addon_id`. Un escuadrón debe tener al menos un guardián activo. `configure` reinicia toda la XP, las decisiones, el registro de enemigos, los rangos, las evoluciones y las olas ya recompensadas.

## API del módulo

- `gain_xp(enemy_id, amount) -> bool`: suma XP positiva una sola vez por ID de enemigo dentro de la incursión; el ID debe identificar una muerte ya confirmada por el integrador.
- `request_wave_reward(wave_index:int) -> bool`: encola una elección de ola una sola vez por índice.
- `set_combat_context({core, core_max, barrier_hp?, barrier_remaining?}) -> bool`: sincroniza si el árbol puede aprovechar una curación o una barrera antes de materializar o confirmar una carta. `barrier_hp` y `barrier_remaining` son opcionales para consumidores sin barrera activa. Solo refresca la elegibilidad cuando llega el primer contexto o cambia una condición; no consume RNG ni vuelve a sortear ofertas. Las cartas válidas se agregan a una oferta ya materializada solo si queda espacio.
- `get_state() -> Dictionary`: incluye `run_level`, `xp_total`, `xp_current`, `xp_to_next`, `pending_choices`, `current_choice`, `upgrade_ranks`, `unlocked_evolutions` y `event_log`. Solo materializa las opciones de la primera decisión pendiente; las decisiones posteriores mantienen ID, origen y orden hasta pasar a ser la actual.
- `choose_upgrade(choice_id, option_id) -> Dictionary`: consume solo la decisión actual y una opción ofrecida. Devuelve `{"accepted":true,"event":...}` o `{"accepted":false,"reason":...}`.
- `skip_choice(choice_id) -> Dictionary`: consume la decisión actual sin efecto. Omitir no cura, no agrega barrera y no altera rangos.
- `get_modifiers(instance_id) -> Dictionary`: devuelve modificadores acumulados para un guardián, brote, o `"squad"`. Los campos ausentes equivalen a ningún cambio.

Los IDs de decisión siguen `run:<seed>:decision:<secuencia>`; los de opción son hijos de la decisión. La oferta usa un `RandomNumberGenerator` propio, derivado de la semilla de la partida; el RNG del combate no se lee ni se modifica. Las opciones se ponderan sin reemplazo. Un rango ya adquirido duplica su peso (`weight:2` frente a `weight:1` de una mejora sin adquirir). Si existe una mejora de combate elegible, al menos una aparece en la oferta. El máximo es de tres opciones únicas; si se agotan las opciones útiles, se muestran menos, sin duplicar cartas para completar el espacio. Las cartas duplicadas de una mejora apuntan a instancias distintas.

La cola conserva las subidas de nivel antes de las recompensas de ola, incluso si se pidieron recompensas antes de que llegara XP posterior. Cada carta requiere un destinatario activo (`target_instance_id`, `target_definition_id` y `recipient_scope`). Las cartas fallback explícitas son savia para el árbol, barrera para el árbol y barrera para el escuadrón. La curación solo aparece si el árbol tiene vida faltante; si la salud vuelve al máximo con una oferta pendiente, la carta se quita sin volver a sortear. La barrera solo aparece si no está completamente cargada o su duración restante es menor que 10 s. Las dos variantes de barrera comparten el mismo efecto no acumulable y no se ofrecen juntas. La oferta tiene hasta tres opciones únicas; nunca se duplica una carta para rellenar lugares. Si un ticket queda sin ninguna opción útil, se consume automáticamente con `choice_auto_skipped` y razón `no_eligible_options`, para no abrir una elección vacía.

## Mejoras y efectos devueltos

| Destinatario | Mejora | Rangos | Modificador de `get_modifiers(instance_id)` |
|---|---|---:|---|
| Vigía | Tiro afinado | 3 | `basic_damage_multiplier`: +15% por rango |
| Vigía | Rama bifurcada | 2 | Cada 3 básicos, `branch_extra_damage_ratio`: 0.6 / 0.8 |
| Vigía | Pulso de descarga | 2 | `volley_radius_multiplier`: +20% por rango |
| Tejedor | Área de conjuros | 2 | `splash_radius_multiplier`: +20% por rango |
| Tejedor | Raíces persistentes | 2 | `roots_duration_bonus_s`: +1 s por rango |
| Tejedor | Corte de savia | 3 | `slow_target_damage_multiplier`: +15% por rango |
| Paladín | Arco de guardia | 2 | `cleave_targets_bonus`: +1 objetivo por rango |
| Paladín | Guardia reforzada | 3 | `guard_multiplier`: +20% por rango |
| Paladín | Amparo presto | 2 | `ward_cooldown_multiplier`: −10% por rango |
| Espinas | Espina doble | 1 | Cada 3 disparos, `every_third_shot_bonus_damage_ratio`: 0.6 |
| Escarcha | Escarcha prolongada | 2 | `slow_duration_bonus_s`: +0.6 s por rango |
| Escuadrón | Ritmo coordinado | 3 | `basic_interval_multiplier`: −5% por rango |

`get_modifiers(instance_id)` suma las mejoras del destinatario y, al consultar un guardián, el intervalo global del escuadrón. La rama usa `branch_every_n_basic_attacks:3`; Espina doble usa `every_n_shots:3`. El módulo no cuenta ataques ni altera el intervalo por sí mismo.

### Evoluciones de recompensa de ola

Las recetas se evalúan por instancia, no entre personajes. Si se cumplen, la carta correspondiente se incluye de forma garantizada en la siguiente recompensa de ola. No se activa hasta que el jugador la elige; las recetas no crean un efecto automático al subir de rango.

- `evolution_archer_triple_volley`: Rama bifurcada II + Pulso de descarga I. Devuelve `volley_evolution: {max_projectiles:3, projectile_damage_ratio:0.4}`.
- `evolution_roots_death_slow`: Raíces persistentes II + Corte de savia I. Devuelve `roots_death_slow: {duration_s:2, radius:60, max_targets:1, recursive:false}` para que el integrador ralentice un enemigo cercano cuando muere uno enraizado. No hace daño ni propaga en cadena.

La selección de fallback devuelve `event.type = "fallback_selected"` y un `event.effect`. Savia usa `effect_id:"heal_percent_max"`, destino `tree` y `amount_ratio:0.1`. Ambas cartas de barrera usan `effect_id:"barrier"`, destino `tree` o `squad`, `amount_ratio:0.1` de `core_max`, duración de 10 s y `stackable:false`. `battle.gd` modela una sola protección del árbol/escuadrón y la absorbe antes de restar vida al núcleo.

## Adaptador de combate

`battle.gd` habilita el sistema solo si el escenario define `run_progression:true`. Recibe XP confirmada al eliminar enemigos, solicita recompensas tras limpiar las oleadas 1 y 2 y mantiene la elección actual en pausa. Expone `cast_instance_ability(roster_instance_id, ability_id)`, `choose_run_upgrade(choice_id, option_id)` y `skip_run_choice(choice_id)`. `get_status()` contiene `progression_state`, los alias de XP/nivel, `current_choice`, `wave_index`, `wave_total`, `roster_instances` y `ability_cooldowns[instance_id][ability_id]`. El resultado y el registro de combate conservan `progression_state.event_log`, `upgrade_ranks` y el nivel/XP finales.

## Pruebas enfocadas

`tests/iteration_14_progression.gd` cubre determinismo con semilla, independencia del RNG de combate, XP idempotente, orden de cola nivel/ola, consumo único, elegibilidad por instancia, oferta de comportamiento, fallback explícito, doble peso de rangos adquiridos, tope máximo, evolución elegida en recompensa de ola y reset entre incursiones. Se ejecuta de forma aislada:

```powershell
godot --headless --path . --script tests/iteration_14_progression.gd
```

La prueba enfocada del módulo se ejecutó antes de la integración de combate. No se volvió a ejecutar tras esa integración. Ninguna prueba automatizada demuestra balance ni diversión; falta comprobar el ciclo completo en una partida.
