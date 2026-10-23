# Iteración 14 — contrato de componentes de interfaz

Componentes desacoplados para la HUD de combate y las decisiones de progresión. La composición toma como referencia `docs/images/plan13/concepto-escuadron-v2.png`: retratos circulares, madera oscura y oro envejecido sobre el bosque pintado. El HUD usa por defecto `assets/iteration14/portraits/archer.png`, `mage.png` y `sentinel.png`, con rutas configurables; si falta un retrato, usa `hero_portrait.gd`. Los glifos siguen usando `skill_icon.gd`.

## `RunHUD`

Archivo: `scripts/run_hud.gd` (`class_name RunHUD`, extiende `Control`). Puede agregarse como nodo a una escena o instanciarse desde código.

```gdscript
var hud := RunHUD.new()
add_child(hud)
hud.configure(roster, unit_defs)
hud.update_state(composed_status)
```

`configure(roster, unit_defs)` recibe el roster de instancias y las definiciones de unidades. Cada instancia usa `{roster_instance_id, definition_id}`. Muestra hasta seis entradas para fixtures; una partida real pasa su roster de hasta tres guardianes.

`update_state(status)` recibe un diccionario plano que combina el estado de combate y el módulo de progresión. Campos que presenta la HUD:

| Campo | Tipo y uso |
| --- | --- |
| `roster_instances` | `Array[Dictionary]`; si viene, actualiza el roster configurado. |
| `selected_instance_id` | `String`, opcional; unidad seleccionada por el integrador. |
| `wave_index` (`wave` alternativo), `wave_total`, `wave_name` | Número de oleada, total y nombre. |
| `core` | `float` entre 0 y 1; también acepta vida absoluta con `core_max`. |
| `tree_emergency_ready`, `tree_emergency_cooldown` | Disponibilidad y segundos de enfriamiento de la emergencia. |
| `running`, `paused`, `awaiting_choice`, `finished` | Estado de combate. Bloquea poderes y emergencia si la batalla no permite actuar. |
| `run_level` (`level` alternativo), `xp_total`, `xp_current`, `xp_to_next` | Nivel y XP compartidos de esta incursión; también se leen dentro de `progression_state`. |
| `ability_cooldowns` | Mapa por instancia y poder con `{cooldown_remaining, cooldown_max, ready, valid}`. Ejemplo: `{ "guardia-1": { "ability:archer:volley": {"cooldown_remaining":4.2,"cooldown_max":16,"ready":false,"valid":true} } }`. |
| `progression_state.current_choice` o `current_choice` | Elección vigente para el panel. El estado de combate determina la pausa durante la elección. |

La HUD usa `cooldown_max` del runtime para reflejar modificadores temporales, como reducciones de enfriamiento. Si el integrador solo tiene `cooldowns` y `cooldown_bindings`, también puede resolverlos como alternativa. Para mostrar el enfriamiento de los dos poderes de cada guardián, la forma recomendada es `ability_cooldowns` con ambos `ability_id` por instancia.

Señales públicas:

```gdscript
signal guardian_selected(instance_id: String)
signal ability_requested(instance_id: String, ability_id: String)
signal emergency_requested
signal pause_requested
signal menu_requested
```

Elegir un retrato solo cambia el foco y emite `guardian_selected`; no dispara poderes ni asigna objetivos. El toque breve en una habilidad emite una sola solicitud. Mantenerla al menos 0,48 s muestra su descripción y el enfriamiento; soltarla después no emite una solicitud. En la fila de retratos, un gesto que se desplaza más de 13 px se trata como swipe y no selecciona. Teclado durante la incursión: `Q/E` rota el foco, `1/2` solicita los dos poderes, `R` solicita la emergencia y `Esc/P/Espacio` solicita pausar o reanudar. Las teclas de habilidad se procesan como input no atendido, por lo que una activación de botón con foco conserva prioridad.

En paisaje compacto, el HUD reserva un rail superior de 56 px y un dock inferior de 84 px. El dock mantiene retratos de 48 px, dos objetivos de habilidad de al menos 48 px y emergencia; las seis entradas de fixture se desplazan horizontalmente. En retrato conserva el rail de 80 px y usa un dock de 140 px en dos filas: roster completo arriba y poderes/emergencia abajo. `menu_requested` abre la confirmación para volver al equipo.

## `UpgradeChoicePanel`

Archivo: `scripts/upgrade_choice_panel.gd` (`class_name UpgradeChoicePanel`, extiende `Control`).

```gdscript
var choice_panel := UpgradeChoicePanel.new()
add_child(choice_panel)
choice_panel.update_choice(progress_state.get("current_choice", {}), composed_status)
```

La elección usa `choice_id`, `source`, `level`, `wave_index` y `options`. Cada opción usa `option_id`, `name`, `effect_text` o `description`, y puede incluir `target_instance_id`, `target_definition_id`, `recipient_name`, `target_name` y `range_text`. `state` debe incluir `roster_instances` y `unit_defs` para resolver el nombre del destinatario. Si no llega un alcance explícito, la tarjeta describe el alcance inferido del destinatario (un guardián, todas las copias de una definición o el escuadrón).

Señales públicas:

```gdscript
signal choose(choice_id: String, option_id: String)
signal skip(choice_id: String)
```

En ventanas angostas organiza las tres cartas en columna y permite desplazarlas verticalmente; en escritorio las presenta en fila. Las tarjetas informan nombre, destinatario, efecto y alcance, con texto de 16 px y área táctil mínima de 48 px. Omitir solo emite `skip`; el panel no aplica mejoras ni efectos de combate.

## Integración del runtime

`main.gd` compone el roster activo con `data/units.json`, conecta las señales a `cast_instance_ability`, `choose_run_upgrade` y `skip_run_choice`, y vuelve a alimentar ambos componentes en `status_changed`. La batalla es autoridad de la pausa: la interfaz no llama a `set_paused` para una elección. El input legacy queda inactivo en esta modalidad. Al cambiar el tamaño, el integrador vuelve a crear la capa visual y conserva el nodo de batalla y el retrato enfocado.

El modo de entrenamiento asignado usa el perfil `squad14` (máximo tres guardianes, coste 11) y escenarios `iteration_14_{quick,long}_{2,3}.json`. `quick` muestra oleadas de 60 s (3 min de ritual); `long`, oleadas de 180 s (9 min); ambos ritmos siguen siendo experimentales. Los perfiles existentes conservan su selección y el modo legacy sigue limitado a dos guardianes. La revisión de parseo y visual en Godot queda a cargo de la integración.

Al iniciar el laboratorio, una migración idempotente añade al Paladín al roster elegible y crea su instancia si falta; conserva `team`, formación y saldo. Solo modifica `lab_profile.json`; la economía de incursión sigue en `expedition_profile.json`. El `default_profile()` genérico no cambia.
