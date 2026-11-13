# Iteración 27 — Registro de defensas (historial visible)

Fecha: 2026-11-13. Rama: `codex/iter27-historial`, base `main` `1ee3ec1`.
Estado: implementado, probado y verificado. Sin cambios incompatibles de guardado.

## 1. Por qué

El refugio mostraba el total de luces y la colección, pero no dejaba ver **qué pasó en las últimas
defensas**: el jugador volvía del combate, veía el resultado una vez y al volver al refugio no
quedaba rastro del capítulo alcanzado, el tiempo, la dificultad ni la luz obtenida. La
investigación de KDR (cap. 09 y la referencia de meta-progresión) marca el valor de mostrar
progreso histórico para que el jugador entienda su curva y decida la próxima defensa; Momoi ya
tenía intentos/victorias y luces, pero no una lectura concreta de las últimas partidas.

Esta iteración entrega el registro mínimo verificable, sin tocar el combate, la economía ni los
gates de dificultad y sin copiar texto ni diseño de KDR: el vocabulario («Últimas defensas»,
«Victoria/Derrota», «Capítulo») es propio del proyecto.

## 2. Contrato de datos

El historial vive en el perfil de expedición (`ExpeditionStore`) como **clave aditiva**
`history`: una lista con las defensas más recientes primero, **máximo 10**.

```json
"history": [
  {
    "run_id": "iter27-run-2",
    "won": true,
    "sanctuary_id": "glade",
    "difficulty": "asedio",
    "chapter": 3,
    "elapsed_s": 200.2,
    "kills": 162,
    "light": 15,
    "at": 1762900000
  }
]
```

Reglas de derivación al registrar una recompensa (`award_run_result`):

| Campo | Origen |
|---|---|
| `run_id` | el mismo id de partida de la recompensa |
| `won` | `result.won` |
| `sanctuary_id` | santuario validado de la recompensa |
| `difficulty` | `result.difficulty.id` si está entre `calma/marcha/asedio`; si no, `marcha` |
| `chapter` | victoria: capítulos completados; derrota: completados + 1, acotado a 1–3 |
| `elapsed_s` | `result.elapsed`, redondeado a 0,01 s |
| `kills` | `result.kills` |
| `light` | luz total concedida por la recompensa (incluye duplicados) |
| `at` | unix time del servidor local (`Time.get_unix_time_from_system()`) |

Sin cambio de `SCHEMA_VERSION` (sigue en 4): los perfiles antiguos no tienen la clave y se
**normalizan al cargar** con `history = []`. La validación exige un máximo de 10 entradas, ids de
partida válidos y únicos, tipos correctos, dificultad conocida, santuario conocido, capítulo 1–3 y
valores no negativos. Una recompensa duplicada no agrega entradas.

API pública nueva:

- `run_history() -> Array` — copia normalizada (máximo 10, más reciente primero).
- El resto es automático: la recompensa registra y el perfil se guarda de forma atómica como
  cualquier otro cambio. El export/import de progreso ya incluye `history` porque viaja dentro
  del payload completo del perfil.

## 3. Código

### `scripts/expedition_store.gd`

- `HISTORY_LIMIT = 10`.
- `default_profile()` incluye `"history": []`.
- `valid_profile()` valida la clave si existe (`_valid_history`).
- `_valid_history()`: lista, tope, ids de partida válidos y sin repetir, tipos (`won` bool,
  `elapsed_s` número finito, `chapter/kills/light/at` enteros no negativos, `chapter` 1–3,
  dificultad y santuario conocidos).
- `_migrate_profile()` rellena `history = []` si falta o es inválido.
- `award_run_result()` añade la entrada **después** de validar la recompensa y antes del commit
  atómico, así un fallo de guardado no deja historial huérfano.
- `_history_entry_from_result()` + `run_history()`.

### `scripts/refuge_ui.gd`

- `_build_collection_page()` agrega, debajo del catálogo, la sección `RefugeHistorySection` con
  título «ÚLTIMAS DEFENSAS» y hasta 5 filas (`RefugeHistoryRow_0..4`).
- `_build_history_section()`: estado vacío («Aún no hay defensas registradas. Cada defensa deja una
  marca aquí.») y filas del tipo `Victoria · Capítulo 3 · 03:20 · +15 luz`, con el color del
  resultado (victoria en tinta, derrota en gris). Sin botones nuevos y sin desplazar al CTA
  Defender: la página del Códice ya vive dentro del `ScrollContainer` del panel.
- Las cadenas pasan por `L10nScript.t()`; los textos nuevos se agregaron a `data/locale/ui_en.json`
  (+5 mensajes, total 680) y el lint de i18n los valida.

### `tools/verify_all.ps1`

- La batería pasa a **43 suites** con `iteration_27_history`.

## 4. Tests

`tests/iteration_27_history.gd` — **46 checks**:

- **Contratos del store (34):** perfil nuevo con `history` vacío; derrota registrada con run_id,
  resultado, dificultad, capítulo alcanzado (3 tras completar 1–2), amenazas, tiempo, luz, fecha y
  santuario; recompensa duplicada rechazada sin agrandar la lista; victoria con capítulo 3 y orden
  «más reciente primero»; tope de 10 con descarte de la más vieja; persistencia en JSON; rechazos de
  validación (dificultad inválida, entrada sin capítulo, capítulo fuera de rango, `history` no lista,
  más de 10 entradas); perfil legado sin `history` carga sin solo-lectura y migra a lista vacía.
- **UI con Main real (12):** perfil aislado, dos defensas registradas por la app, Códice con la
  sección y dos filas, textos traducidos (Victoria/Derrota/Capítulo/tiempo/luz), cambio a inglés
  («RECENT DEFENSES», «Victory», «Chapter 3») y vuelta a español, y comprobación de que el CTA
  `RefugeDefender` sigue dentro de 393×844.

Comando:

```powershell
MOMOI_TEST_APPDATA=<temp> APPDATA=<temp> godot --headless --path . --script res://tests/iteration_27_history.gd
```

## 5. Verificación

- **Suite nueva:** `iteration_27_history` → `RESULT | PASS | 46 iteration 27 history checks`.
- **Dirigidas:** 8/8 PASS (427 checks): `iteration_24_i18n_lint`, `iteration_24_ux`,
  `iteration_23_hub`, `iteration_21_refuge`, `iteration_22_refuge`, `iteration_22_economy`,
  `iteration_16_save_safety` y la nueva.
- **Batería completa:** `tools/verify_all.ps1` → **43/43 suites PASS, 2.142 checks**, exit 0
  (`work/iter27/verify_final/summary.json`).
- **Nativas:** las tres suites de ventana real se ejecutan sobre el código final y quedan en
  `evidence/iteracion-27/native/` (detalle en `docs/ITERACION_27_INDEX.md`).
- **Guardado:** no se sube la versión del perfil; un guardado de iteración 26 sin `history` se
  migra al abrir y se puede revertir con el `.bak` habitual.

## 6. Límites

- Es un **registro de las 10 últimas defensas**, no telemetría histórica: no hay totales por
  capítulo, medias ni comparación de builds.
- No guarda botín por defensa (eso sigue viviendo en el resultado y en el inventario).
- No hay UI de «borrar historial»: se conserva mientras el perfil exista.
- La verificación demuestra contratos, migración, i18n y que la UI se construye; no juzga si el
  historial mejora la retención real de jugadores.
