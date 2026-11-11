# Iteración 24 · W5 — Ritmo de combate (combat pacing)

Frente W5 del plan de iteración 24. Objetivo: reducir el tiempo muerto (`empty_seconds`) del
combate continuo **sin cambiar el balance F1** y **sin relajar** ninguno de sus gates.

## 1. Criterio de aceptación

| Criterio | Antes | Después | Estado |
| --- | --- | --- | --- |
| `empty_seconds` por corrida | 9,5–63,8 s | 1,0–8,8 s | ✅ objetivo ≤20 s y ≥50 % de reducción del peor caso (63,8 s → 8,8 s, −86,2 %) |
| AFK ≤1/3 victorias (n2 y n3) | 0/3 | 0/3 | ✅ intacto |
| Activos 3/3 victorias (n2 y n3) | 3/3 | 3/3 | ✅ intacto |
| `first_tree_damage` ≥60 s en capítulo 1 | 131,7 s (n2) | 132,5 s (n2); n3 sin daño al núcleo | ✅ intacto |
| `starvation_seconds` ≤5 s | 0,0 s (12/12) | 0,0 s (12/12) | ✅ intacto |
| Regresiones | — | horde 52 · combat 115 · economy 55 · `--check-only` OK | ✅ |

No se modificó daño, vida, velocidad ni élites de ningún enemigo, ni valores de
`data/balance/chapters.json`. Todos los conteos del escenario (42/54/66 y 162 unidades)
quedaron idénticos.

## 2. Metodología

Arnés determinista: `tests/iteration_23_pressure.gd` (12 corridas = seeds 17/42/73 ×
plantillas de 2 y 3 guardianes × brazos `afk` / `aim_circle`), 60 pasos/s, tope 300 s,
escenario `iteration_20_horde`, perfil de combate `tree_command_20`.

Definición de la métrica (la del juego, ya existente en `scripts/battle.gd`, no se redefinió):

- `empty_seconds`: suma de `dt` mientras la corrida está activa, sin pausa, sin truce, con
  `enemies` vacío **y** `run_spawn_queue` vacío. Es decir: campo vacío y sin reservas.
- `starvation_seconds`: suma de `dt` con `enemies` vacío y cola **no** vacía (hambre de
  apariciones). Gate F1: ≤5 s.

El arnés ahora muestrea cada 1 s (vivos, cola, `empty_seconds`, `starvation_seconds`) y
registra ventanas de vacío para poder documentar *dónde* ocurre el tiempo muerto
(`tests/iteration_23_pressure.gd:18-19,123,193,201,210,280-283`).

Evidencia cruda: `evidence/iteracion-24/pacing/pressure23-before-baseline.json`,
`.../pressure23-before-instrumented.json`, `.../pressure23-after-v1.json` y los logs de las
suites en la misma carpeta.

## 3. Diagnóstico: dónde estaba el tiempo muerto

Ventanas de vacío medidas en el baseline (brazo activo de 3 guardianes, seed 17):

| Ventana | Inicio–fin | Duración |
| --- | --- | --- |
| 1 | 0,02–6,98 | 7,0 s (espera al primer evento) |
| 2 | 12,58–24,98 | 12,4 s |
| 3 | 31,40–43,98 | 12,6 s |
| 4 | 53,12–62,98 | 9,9 s |
| 5 | 70,02–82,98 | 13,0 s |
| 6 | 98,48–103,98 | 5,5 s |
| 7–8 | 135,6 / 150,3 | 1,4 + 0,7 s |

El 97 % del vacío se concentraba en los capítulos 1 y 2 (38,9 s + 21,5 s); el capítulo 3 ya
estaba cubierto por enemigos más duros y por los topes de rol que frenan la cola.

Causa física: la cobertura (tiempo con al menos un enemigo vivo) es, en primera
aproximación, `Σ vida útil de las 162 unidades`. Con el balance F1 esa suma da ~117 s sobre
180 s de corrida, y **re-timar eventos no cambia la suma**: solo mueve los huecos de sitio.
Las 14–18 unidades de un evento aparecían en el mismo instante y a la misma distancia, el
círculo de foco del árbol las limpiaba en 5–6 s y el resto del hueco quedaba vacío. Bajar el
goteo de la cola no sirve: retener unidades dispara `starvation_seconds` (el gate ≤5 s lo
prohíbe).

La palanca válida era **alargar la vida útil de cada unidad sin tocar sus números**: hacer
que las unidades de un mismo evento recorran el claro en fila, de modo que su tiempo de
presencia se sume al tiempo de combate.

## 4. Cambios aplicados

### 4.1 Escalonado de llegadas (`scripts/battle.gd`)

- Constantes nuevas `scripts/battle.gd:61-67`:
  `PACING_STAGGER_INTERVAL_S = 1.1`, `PACING_STAGGER_MAX_S = 12.0`,
  `PACING_MAX_SPAWN_DISTANCE = 560.0`, `PACING_BASE_SPAWN_DISTANCE = 315.0`.
- Cada unidad encolada de un evento continuo recuerda su posición dentro del evento
  (`"pacing_seq": member`, `scripts/battle.gd:1757`).
- Al spawnear (`scripts/battle.gd:1873-1879`):
  `delay = min(12, pacing_seq × 1.1)` y
  `distance = min(560, 315 + delay × speed_de_la_unidad)`.
  La unidad aparece más lejos del claro y camina hasta el borde de ataque; como la velocidad
  real del enemigo se usa en la fórmula, la llegada se separa ~1,1 s por unidad y ~12 s como
  máximo por evento.
- Efecto: el mismo evento de 14 unidades pasa de 5–6 s de presencia a ~13 s (las que esperan
  siguen vivas y visibles caminando). No cambia hp, daño, velocidad, élites ni conteos.

### 4.2 Re-timing del escenario (`data/scenarios/iteration_20_horde.json`)

Mismos eventos, mismas composiciones y mismos totales; solo cambia `at` (segundos dentro del
capítulo; los capítulos siguen empezando a 0/60/120 y el jefe sigue a 172,0):

| Evento | `at` antes | `at` después |
| --- | --- | --- |
| c1-01 | 7 | 1 |
| c1-02 | 25 | 20 |
| c1-03 | 44 | 38 |
| c2-01 | 3 | 0 |
| c2-02 | 23 | 15 |
| c2-03 | 44 | 30 |
| c3-01 | 3 | 0 |
| c3-02 | 17 | 11 |
| c3-03 | 31 | 23 |
| c3-04 | 44 | 35 |
| c3-boss | 52 | 52 (intacto) |

El adelanto del primer evento elimina la espera inicial y el resto acompaña a la duración real
de cada tanda ya escalonada; el capítulo 3 apenas cambia.

### 4.3 Telemetría aditiva en `get_status()` (`scripts/battle.gd`)

Contrato v1: las claves solo se agregan (no se renombra nada existente).

- `guardian_switches` (`:124`): cambios de guardián controlado; se resetea en `setup` (`:806`)
  y se incrementa en `set_selected_guardian` (`:1217`).
- `skill_uses` (`:4224`): copia del arreglo existente (`abilities_used` sigue igual).
- `emergency_uses` (`:4225`): alias de `tree_emergency_uses`, que ya existía.

### 4.4 Arnés de presión con objetivo (`tests/iteration_23_pressure.gd`)

- `EMPTY_SECONDS_OBJECTIVE = 20.0` y `PACING_SAMPLE_INTERVAL = 1.0` (`:18-19`).
- Bloque `pacing` por corrida: `samples`, `empty_windows`, `events` y
  `meets_empty_objective` (`:280-283`); documento `pacing_objective` (`:56-59`); resumen por
  bucket con `empty_meets_objective` (`:383`).
- Check nuevo `empty_seconds_le_objective` (`:442-447`): exige las 12 corridas ≤20 s. No toca
  ni relaja los ocho checks F1 preexistentes.

## 5. Evidencia antes / después

`empty_seconds` por corrida (s):

| Brazo | Plantilla | Antes (s17/s42/s73) | Después (s17/s42/s73) | Reducción |
| --- | --- | --- | --- | --- |
| aim_circle | n3 | 62,5 / 63,2 / 63,8 | 8,8 / 8,8 / 8,8 | −86 % |
| aim_circle | n2 | 49,1 / 49,1 / 48,8 | 6,9 / 6,9 / 6,9 | −86 % |
| afk | n3 | 27,3 / 27,3 / 27,1 | 4,3 / 4,3 / 4,3 | −84 % |
| afk | n2 | 9,5 / 9,5 / 9,5 | 1,0 / 1,0 / 1,0 | −89 % |

Ventanas del después (aim_circle n3, seed 17): `0,02–0,98` (1,0 s),
`14,83–19,98` (5,2 s) y `72,4–74,98` (2,6 s) → 8,8 s en total. Ya no hay huecos dentro de los
capítulos: los tramos restantes son el arranque y dos transiciones entre tandas.

Resumen por bucket:

| Bucket | Victorias antes | Victorias después | empty máx. antes | empty máx. después |
| --- | --- | --- | --- | --- |
| afk n2 | 0/3 | 0/3 | 9,5 s | 1,0 s |
| aim_circle n2 | 3/3 | 3/3 | 49,1 s | 6,9 s |
| afk n3 | 0/3 | 0/3 | 27,3 s | 4,3 s |
| aim_circle n3 | 3/3 | 3/3 | 63,8 s | 8,8 s |

Otras lecturas del después: `starvation_seconds` 0,0 s en 12/12; 21 élites variantes vistas
(gate >0); `role_deferred_total` sube (183–280 frente a 133–237 antes) porque el director
retiene más unidades mientras caminan, sin llegar a hambre de apariciones; `max_alive_enemies`
sube como máximo a 29 (tope del capítulo 3: 40).

## 6. Verificación de gates F1 (los ocho, sin relajar)

| Check | Resultado | Evidencia |
| --- | --- | --- |
| `afk3_wins_le_1_of_3` | 0/3 ✅ | `pressure23-after-v1.json → acceptance.checks` |
| `afk3_core_damage_le_60pct` | no aplica (no gana) ✅ | ídem |
| `aim3_wins_2_or_3` | 3/3 ✅ | ídem |
| `aim2_wins_at_least_1` | 3/3 ✅ | ídem |
| `first_tree_damage_ge_60s` | sin tempranos ✅ | primer daño al núcleo activo: 132,5 s |
| `starvation_seconds_le_5s` | sin excedidos ✅ | 0,0 s en 12/12 |
| `balance_loaded` | sin faltantes ✅ | `data/balance/chapters.json` intacto |
| `elite_variants_seen` | 21 élites ✅ | ídem |

## 7. Suites de regresión

| Suite | Resultado |
| --- | --- |
| `tests/iteration_20_horde.gd` | **PASS · 52 checks** (conteos 42/54/66, 162 unidades, jefe a 172,0, caps, diferimiento) |
| `tests/iteration_20_combat.gd` | **PASS · 115 checks** |
| `tests/iteration_22_economy.gd` | **PASS · 55 checks** |
| `--check-only` de `scripts/battle.gd` | **OK (exit 0)** |

Los logs están en `evidence/iteracion-24/pacing/suite-*.log`.

## 8. Riesgos, límites y notas de diseño

- **Alcance**: el escalonado solo se aplica a encuentros continuos (`continuous_encounter`);
  los escenarios por oleadas quedan exactamente igual.
- **Victoria con una unidad en camino**: en las corridas activas el remate ocurre con 161/162
  bajas (la última unidad escalonada puede seguir caminando cuando cae el jefe). Ningún gate
  depende de despejar el campo; si más adelante se quiere cerrar ese caso, el lugar natural es
  el final de capítulo, no el director.
- **`_push_enemy_outward` recorta a 325** (`scripts/battle.gd:3147-3148`): solo afecta a
  empujes (rebuff de amparo); con el escalonado no se usa en este escenario, pero conviene
  recordarlo si se combinan ambas mecánicas.
- **Dependencia de la velocidad**: la fórmula usa la velocidad real de cada enemigo, así que
  corredores y brotes llegan separados en el tiempo; si en el futuro se cambian velocidades,
  el escalonado se reajusta solo.
- **Balance F1**: no se tocó ningún número de daño, vida, velocidad, élite ni de
  `data/balance/chapters.json`; la dificultad cambia solo en *cuándo* llega cada unidad.
- **Contrato de guardado**: intacto; la telemetría nueva es aditiva al `status`.

## 9. Reproducción

```powershell
$env:APPDATA = $env:MOMOI_TEST_APPDATA = '...\work\iter24\pacing\profile'
& $godot --headless --path <repo> --script res://tests/iteration_23_pressure.gd -- --output-dir=...\work\iter24\pacing\v1
& $godot --headless --path <repo> --script res://tests/iteration_20_horde.gd
& $godot --headless --path <repo> --script res://tests/iteration_20_combat.gd
& $godot --headless --path <repo> --script res://tests/iteration_22_economy.gd
& $godot --headless --path <repo> --check-only --script res://scripts/battle.gd
```

## Anexo · Archivos tocados

- `data/scenarios/iteration_20_horde.json` — re-timing de `at` (sin cambios de conteos).
- `scripts/battle.gd` — escalonado de llegadas + telemetría aditiva.
- `tests/iteration_23_pressure.gd` — objetivo de `empty_seconds`, muestreo y ventanas.
- `docs/ITERACION_24_PACING.md` — este documento.
- `evidence/iteracion-24/pacing/**` — JSON y logs de antes/después y de las suites.
