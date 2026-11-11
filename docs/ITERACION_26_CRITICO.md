# Iteración 26 · R9 — Crítico elegible

## Objetivo

Convertir el bloque `crit` que ya existía (apagado) en una opción real de incursión, sin romper
los gates F1: **+5 % de probabilidad de crítico por elección, máximo 25 %**, con multiplicador
fijo **×1,75**. El crítico aplica a los básicos del árbol y de los guardianes, usa el RNG de
combate determinista por seed y se publica de forma aditiva en `get_status()` y en el resultado.

## Contrato de datos

`data/balance/stats.json` ya declaraba el bloque; en R9 se habilita:

```json
"crit": {
  "enabled": true,
  "chance_range": [0.0, 0.25],
  "multiplier": 1.75
}
```

- `enabled` pasa de `false` a `true`: el sistema existe como opción, pero la probabilidad base
  sigue siendo **0** hasta elegir la mejora.
- `chance_range` marca el piso y el techo: cualquier bonus se recorta a `[0, 0.25]`.
- `multiplier` es fijo; no hay mejoras que lo suban en esta iteración.

La mejora nueva de `data/run_upgrades.json` es `squad_crit_chance` («Filo certero»), con
`recipient_scope: squad`, `max_rank: 5`, `base_weight: 2` y:

```json
"rank_values": {"crit_chance_bonus": 0.05, "crit_chance_cap": 0.25}
```

Cada rango suma `0.05`; cinco rangos llegan a `0.25` y el tope se aplica aunque un fixture
inyecte un rango mayor. El catálogo EN vive en `data/locale/content_en.json`
(`run_upgrades.squad_crit_chance`: «True Edge», «+5% crit chance per rank (max. 25%). A critical
hit deals ×1.75 damage.»). El texto ES está en el propio JSON de mejoras y la UI de la carta lo
resuelve por `upgrade_id` con fallback al nombre fuente.

## Implementación

### Progresión

- `scripts/run_progression.gd`: la tabla ahora exige **13 mejoras** (12 anteriores + crítico) y
  tres fallbacks. El mensaje de error se actualizó a «La tabla debe contener las trece mejoras y
  los tres fallback esperados.».
- `_match_upgrade_modifiers` añade la rama:

```gdscript
"squad_crit_chance":
    result["crit_chance"] = minf(
        float(values.get("crit_chance_cap", 0.25)),
        float(values.get("crit_chance_bonus", 0.05)) * rank)
```

- `get_modifiers("squad")` ya devolvía el acumulado de las mejoras de escuadra; no se cambió su
  API.

### Combate

`scripts/battle.gd` incorpora helpers junto a `_basic_damage`:

| Helper | Comportamiento |
| --- | --- |
| `_crit_enabled()` | `balance_db != null` y `crit_enabled()` |
| `_crit_chance_cap()` | techo de `chance_range` (fallback 0,25) |
| `_crit_multiplier()` | `multiplier` del balance (fallback 1,75) |
| `_basic_crit_chance()` | 0 si el crítico está apagado, no hay run o no hay progresión; si no, `crit_chance` de escuadra recortado al techo |
| `_roll_basic_crit(chance)` | si `chance <= 0` devuelve `false` **sin consumir RNG**; si no, incrementa `crit_rolls` y hace `rng.randf() < chance` |
| `_crit_damage(damage, critical)` | multiplica por ×1,75, suma `crit_hits` y acumula el extra en `crit_damage_real` |
| `_crit_status()` | `{enabled, chance, multiplier, rolls, crits, extra_damage}` |

Puntos de tirada (una por golpe/pulso, no una por enemigo):

- **Árbol**: `_tree_basic_attack()` tira una vez tras calcular los objetivos y aplica el
  multiplicador a cada enemigo alcanzado. Los eventos `tree_basic_fired`/`tree_basic_resolved`
  incluyen `crit` (y `crit_multiplier` en el disparo).
- **Guardián cuerpo a cuerpo automático**: una tirada antes del barrido de objetivos;
  `_crit_damage` se aplica al daño de cada objetivo alcanzado (cleave incluido).
- **Guardián a distancia automático**: la tirada viaja en `basic_effect["crit"]`; al impactar,
  `_update_effects` aplica `_crit_damage` al daño del objetivo alcanzado.
- **Ataque manual cuerpo a cuerpo**: una tirada antes del barrido.
- **Proyectil manual**: una tirada por disparo en `_spawn_manual_projectile` (solo el disparo
  principal; las ramas/affinity no critican). El impacto manual usa el mismo crítico.
- La mejora no toca daño, cadencias, rangos ni telegrafías: solo multiplica el golpe cuando la
  tirada gana.

### Determinismo

`_roll_basic_crit` usa el `rng` del combate, sembrado con `combat_seed`. Con probabilidad 0 no se
consume ninguna tirada, por lo que los spawns y élites de F1 conservan exactamente la misma
secuencia. Con la mejora activa, dos batallas con la misma seed producen las mismas tiradas y el
mismo resultado (verificado en `tests/iteration_26_crit.gd`).

### Contrato aditivo

- `get_status()` publica `status["crit"]` con `enabled`, `chance`, `multiplier`, `rolls`, `crits`
  y `extra_damage`.
- El resultado de `_finish()` publica `result["crit"]` con el mismo esquema.
- No se renombró ni se quitó ninguna clave existente.

## Tests

Nuevo `tests/iteration_26_crit.gd` — **58 checks PASS**:

- balance: `enabled`, rango `[0, 0.25]`, recorte de 0,9 a 0,25, multiplicador 1,75;
- JSON de mejoras: cinco rangos, `+0.05` por rango, tope 0,25, nombre y texto;
- catálogo EN: nombre y efecto traducidos;
- progresión: sin rangos 0; un rango 0,05; cinco rangos 0,25; rango 6 recortado a 0,25;
- probabilidad 0: no consume RNG (`rng.state` intacto) y el golpe conserva el daño base;
- guardián: semilla con tirada ganadora → ×1,75, contadores y `get_status`; semilla perdedora →
  daño base;
- árbol: un pulso con dos objetivos hace **una** tirada, aplica ×1,75 a ambos y publica `crit` en
  el evento; un pulso fallido conserva el daño base;
- determinismo: dos batallas con la misma seed consumen las mismas tiradas y resuelven el mismo
  crítico;
- resultado: `enabled`, probabilidad, multiplicador, tiradas, impactos y daño extra.

Suites de regresión ejecutadas en R9:

| Suite | Resultado |
| --- | --- |
| `iteration_26_crit` | PASS · 58 checks |
| `iteration_20_combat` | PASS · 115 checks |
| `iteration_16_evolution` | PASS |
| `iteration_23_balance_data` | PASS · 42 checks |
| `iteration_23_i18n_content` | PASS · 263 checks |
| `iteration_24_i18n_lint` | PASS · 44 checks |
| `iteration_23_pressure` (gate F1) | PASS · 12/12 corridas, 0 fallos |

Gate F1 (`iteration_23_pressure`): AFK 0/3 victorias en ambos rosters y `aim_circle` 3/3 en
ambos; primer daño al núcleo 74,333 s / 129,267 s (AFK) y 132,517 s / sin dato (aim); daño máximo
al núcleo 100 % / 100 % (AFK) y 55,19 % / 0 % (aim). La corrida reescribió
`evidence/iteracion-23/pressure23/pressure23-iteration_20_horde.json`, que ya estaba modificado
en el árbol de trabajo y **no** forma parte del commit de R9.

## Riesgos y límites

- El crítico solo existe si la incursión tiene progresión (`run_progression`) y la mejora elegida.
  En F1 la probabilidad es 0 y el comportamiento es idéntico al de antes de R9.
- La tirada se hace por golpe/pulso, no por enemigo: es la lectura de cap. 09 §5.1 y evita que un
  crítico se vuelva más probable contra grupos grandes.
- El daño extra se mide contra el HP realmente descontado (`crit_damage_real`), no contra el daño
  nominal; los enemigos con overkill no inflan la métrica.
- Las ramas/affinity no critican en esta iteración (decisión explícita para no duplicar tiradas ni
  alterar el flujo de proyectiles secundarios).
- El balance del ×1,75 no se reequilibró a ciegas: la probabilidad máxima (25 %) exige cinco
  elecciones y compite con el resto del pool.
