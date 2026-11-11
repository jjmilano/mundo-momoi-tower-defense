# Iteración 26 · R10 — Progresión hasta nivel 12

## Objetivo

Extender la progresión temporal de la incursión de **9 a 12 niveles**, con la serie de costes
`xp(n) = 10 + 8(n-1) + (n-1)(n-2)` (coste para pasar del nivel `n` al `n+1`), y dejar el contrato
**config-driven**: la tabla de `data/run_upgrades.json` manda y el código ya no asume nueve
niveles ni trece mejoras. No se tocan las fuentes de XP ni el equilibrio de combate.

## Tabla de XP

La serie se simplifica a `(n+1)(n+4)`:

| Nivel actual `n` | Coste al siguiente | Acumulado para llegar a `n+1` |
| ---: | ---: | ---: |
| 1 | 10 | 10 |
| 2 | 18 | 28 |
| 3 | 28 | 56 |
| 4 | 40 | 96 |
| 5 | 54 | 150 |
| 6 | 70 | 220 |
| 7 | 88 | 308 |
| 8 | 108 | 416 |
| 9 | 130 | 546 |
| 10 | 154 | 700 |
| 11 | 180 | 880 |

Los ocho primeros costes ya existían y coinciden con la serie; R10 añade `130`, `154` y `180`.
El nivel 12 cuesta 880 XP acumulados y ya no pide XP (`xp_to_next == 0`).

## Contrato de datos

`data/run_upgrades.json`:

```json
"progression": {
  "starting_level": 1,
  "maximum_level": 12,
  "xp_costs_to_next_level": [10, 18, 28, 40, 54, 70, 88, 108, 130, 154, 180],
  "offer_size": 3
}
```

`scripts/run_progression.gd`:

- `DEFAULT_MAXIMUM_LEVEL = 12` y `DEFAULT_OFFER_SIZE = 3` sustituyen a los valores hardcodeados
  en la inicialización y en `_reset_run()`.
- `_load_data()` lee `starting_level`, `maximum_level`, `offer_size` y la tabla de costes, y
  valida la coherencia: `_xp_costs.size() == maximum_level - starting_level`. Si no cuadra,
  falla con `Configuración de progresión incompatible: niveles %d–%d, %d costes y %d opciones.`
- Se eliminó la comprobación `_upgrade_defs.size() != 13`. En su lugar se exige que haya
  mejoras y los tres fallbacks, y se valida cada evolución: `requires` no vacío, mejora
  existente y rango requerido ≤ `max_rank` de esa mejora. Los mensajes son
  `La evolución %s no declara requisitos.`, `La evolución %s requiere la mejora desconocida %s.`
  y `La evolución %s exige un rango inalcanzable de %s.`
- El estado ya publicaba `maximum_level`; sigue siendo aditivo y ahora devuelve `12`.
  No se añadieron claves nuevas al contrato.

## ¿Hace falta ampliar el pool de ofertas?

No. Con el roster máximo actual (3 guardianes + 2 brotes) hay **32 rangos de mejora** (13
mejoras; `archer_damage` 3, `squad_crit_chance` 5, etc.) y hasta 3 evoluciones. Una incursión
completa ofrece como máximo **14 elecciones**: 11 subidas de nivel (2→12) + 3 recompensas de
capítulo. Aunque se elija siempre una carta de combate, sobran cartas para las 14 decisiones y
nunca se llega a una oferta con menos de tres opciones elegibles. Con 2 guardianes + 2 brotes
quedan 25 rangos, todavía por encima de 14. Los fallbacks de curación/barrera siguen cubriendo
los huecos cuando el pool de conducta se agota en una configuración mínima.

Por eso R10 **no añade cartas ni evoluciones**: ampliar el catálogo habría cambiado el
equilibrio y los gates F1 sin necesidad. La aritmética queda cubierta por
`tests/iteration_26_levels.gd`, que recorre las once subidas con el roster completo y comprueba
tres cartas distintas y al menos una de conducta en cada una.

## Alcance real de la incursión actual

El escenario de la incursión (`data/scenarios/iteration_20_horde.json`, 180 s, 3 capítulos)
entrega **275 XP fijos** contando élites base (76 brotes ×1, 76 corredores ×2, 3 brutos ×5,
4 chamanes ×4, 2 élites ×8) más las variantes de élite, que aportan el XP base de un miembro
extra (1–5 XP por evento, como máximo 11 eventos). Un clear perfecto llega por tanto al
**nivel 7** (55/88 hacia el 8) y, con todas las variantes, como mucho al nivel 8. Los niveles
9–12 quedan como **margen de diseño** para incursiones más largas o capítulos futuros.

R10 no modifica XP por enemigo, escalado por capítulo, recompensas ni spawns: la tabla nueva
solo cambia el techo y los tres costes finales, que hoy no se alcanzan. Los gates F1
(`iteration_23_pressure`, 12/12) se mantienen intactos.

## Tests

- `tests/iteration_26_levels.gd` (nuevo, 52 checks): tabla y serie, estado config-driven,
  subida 9→10→11→12 con XP inyectada, tope en 12 sin decisiones extra, y oferta válida en cada
  nivel 2→12 con roster completo (tres cartas, sin duplicados, rangos pendientes, al menos una
  conducta, selección aceptada).
- `tests/iteration_14_progression.gd`: la tabla de costes ya no está hardcodeada; se carga de
  `data/run_upgrades.json` y las pruebas de rangos, evolución y XP usan esa tabla.
- `tests/iteration_16_evolution.gd`: recorre los costes configurados en vez de la constante
  `COSTS` de ocho entradas.
- `tests/iteration_16_hud_flow.gd`: no requería cambios; usa un `status` falso con
  `xp_to_next: 100` y no asume el nivel 9.

## Verificación

Comandos (headless, perfil temporal para las suites que instancian `Main`):

```powershell
& $godot --headless --path . --script res://tests/iteration_26_levels.gd
& $godot --headless --path . --script res://tests/iteration_14_progression.gd
& $godot --headless --path . --script res://tests/iteration_16_evolution.gd
```

Resultados: `iteration_26_levels` PASS 52 checks; `iteration_14_progression` PASS 33 checks;
`iteration_16_evolution` PASS. Regresiones de la ronda: ver `work/ralph/STATE_26.md`.

## Límites conocidos

- El nivel 12 no es alcanzable en la incursión actual; es techo de contrato y margen de diseño.
- `_build_options` puede devolver menos de `offer_size` cartas si una configuración futura no
  tiene candidatos suficientes; la UI ya tolera ofertas de 1–3 cartas y el test actual verifica
  que hoy siempre hay tres.
