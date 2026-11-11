# Iteración 25 · R4 — Gate de performance y varianza del caso 60 vivos

## Objetivo

Cerrar el ruido de performance con un gate repetible:

1. `tools/verify_perf.ps1` corre `tests/iteration_20_performance.gd` en ventana nativa, N pasadas,
   parsea el `frame-time.json` de cada pasada y falla si:
   - el proceso sale con error o con `problems` no vacío,
   - alguna fila no tiene las 8 combinaciones esperadas o `sample_count != 240`,
   - el p95 de **40 vivos** supera **16,6 ms** en cualquiera de las dos ventanas
     (1440×900 y 393×844).
2. Correr 5 pasadas y documentar la varianza del caso **60 vivos** (en iteración 24 se observó
   un p95 de 22,48 ms en una de tres pasadas).
3. Optimizar solo si el pico es reproducible; si no, documentar la varianza y dejar evidencia.

Criterio de aceptación (roadmap): gate ejecutable y verde, y este documento con la tabla de pasadas.

## Cómo correr el gate

Requisitos: sesión gráfica interactiva (el test abre una ventana real: no sirve `--headless`),
Godot 4.7.2 console y una copia del repo. El gate aísla `APPDATA` y `MOMOI_TEST_APPDATA` por
pasada dentro de `-WorkRoot`, así que no toca perfiles reales ni saves del usuario.

```powershell
cd 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi'

# Gate completo (5 pasadas por defecto) + copia de evidencia
pwsh -NoProfile -File tools/verify_perf.ps1 `
  -WorkRoot 'C:\Users\jjmil\Documents\King dies rich KDR\work\iter25\R4\perf'

# Variantes útiles
pwsh -NoProfile -File tools/verify_perf.ps1 -Passes 3 -SkipEvidence -WorkRoot '<workdir>'
pwsh -NoProfile -File tools/verify_perf.ps1 -P95LimitMs 16.6 -TimeoutSec 420
```

Salidas:

- `<WorkRoot>\passNN\frame-time.json` — crudo que escribe el test por pasada.
- `<WorkRoot>\summary.json` — pasadas, casos agregados, gate y metadatos de máquina.
- `evidence/iteracion-25/perf/passNN-frame-time.json` + `verify-perf-summary.json` — copia versionada
  (salvo `-SkipEvidence`).
- Línea final `RESULT | PASS|FAIL | ...`; exit code 0 si el gate pasa, 1 si no.

El test mide en ventana real con vsync desactivado, 60 frames de warmup y 240 muestras por fila,
para 18/25/40/60 enemigos en 1440×900 y 393×844 (8 filas). El caso de diseño es 40 vivos; 60 es
estrés y no entra en el umbral de fallo, pero se documenta.

## Entorno de medición

| Dato | Valor |
| --- | --- |
| CPU | AMD Ryzen 7 5800H, 16 hilos lógicos |
| GPU | NVIDIA GeForce RTX 3070 Laptop |
| SO | Windows 10.0.26220 |
| Godot | 4.7.2-stable (official) |
| Render | `gl_compatibility` |
| Ventana | Windows, windowed, vsync deshabilitado, `max_fps = 0` |
| Muestreo | 60 frames de warmup + 240 muestras por fila |
| Aislamiento | `APPDATA` y `user://` dentro de `<WorkRoot>\profile` (`appdata_isolated=true`) |
| Commit medido | `cea847d` (rama `codex/iter25-continuo`) |

## Tanda 1 — 5 pasadas (gate oficial)

`RESULT | PASS | perf gate (5 pasadas, p95 40 vivos <= 16.6 ms)` — 5/5 pasadas exit 0, sin `problems`,
31,6–33,7 s por pasada.

### Caso de diseño: 40 vivos (p95, ms)

| Pasada | 1440×900 | 393×844 |
| --- | ---: | ---: |
| 1 | 10,08 | 10,95 |
| 2 | 12,72 | 9,84 |
| 3 | 11,18 | 10,34 |
| 4 | 9,94 | 9,49 |
| 5 | 10,36 | 9,49 |
| **Mediana** | **10,36** | **9,84** |
| Rango | 9,94–12,72 | 9,49–10,95 |

### Caso de estrés: 60 vivos (p50 / p95 / máximo de un frame, ms)

| Pasada | 1440×900 p50 | 1440×900 p95 | 1440×900 máx | 393×844 p50 | 393×844 p95 | 393×844 máx |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 13,45 | **25,28** | 55,85 | 7,95 | 12,41 | 25,01 |
| 2 | 8,98 | 14,29 | 31,50 | 8,36 | 12,28 | 22,43 |
| 3 | 9,17 | 14,86 | 27,19 | 8,02 | 12,68 | 25,22 |
| 4 | 8,01 | 12,96 | 21,22 | 8,12 | 12,63 | 23,51 |
| 5 | 8,28 | 13,51 | 20,65 | 8,29 | 12,61 | 28,20 |
| **Mediana** | 8,98 | **14,29** | 55,85 | 8,12 | **12,61** | 28,20 |
| Rango | — | 12,96–25,28 | — | — | 12,28–12,68 | — |

## Tanda 2 — 3 pasadas extra (control)

Para separar el pico de la tanda 1 de una regresión real se repitió el gate con el servidor web de
QA de R3 detenido y sin otras tareas locales (`-Passes 3 -SkipEvidence`):

`RESULT | PASS | perf gate (3 pasadas, p95 40 vivos <= 16.6 ms)`

| Pasada | 40 vivos 1440 | 40 vivos 393 | 60 vivos 1440 p50/p95/máx | 60 vivos 393 p50/p95/máx |
| --- | ---: | ---: | ---: | ---: |
| 1 | 11,00 | 11,20 | 8,78 / 14,88 / 26,47 | 8,27 / 12,70 / 23,93 |
| 2 | 11,27 | 10,16 | 7,92 / 11,84 / 23,06 | 8,50 / 12,72 / 20,34 |
| 3 | 10,35 | 10,36 | 8,65 / 14,21 / 31,26 | 9,16 / 15,52 / 27,99 |

Agregado de las **8 pasadas** (mediana de p95 y rango entre pasadas):

| Ventana | 18 | 25 | 40 (gate) | 60 |
| --- | --- | --- | --- | --- |
| 1440×900 | 9,20 (8,47–11,21) | 9,42 (8,73–11,13) | **10,68 (9,94–12,72)** | 14,25 (11,84–25,28) |
| 393×844 | 8,87 (7,68–11,60) | 10,57 (9,37–11,35) | **10,25 (9,49–11,20)** | 12,66 (12,28–15,52) |

Máximo de un frame aislado en cualquier pasada: 55,85 ms (1440/60, pasada 1 de la tanda 1),
28,20 ms (393/60). En el resto de las pasadas los máximos quedaron en 20–31 ms: son picos de uno o
dos frames de las 240 muestras, no un nivel sostenido.

## Varianza del caso 60 vivos: qué se observó

- El pico de 22,48 ms de iteración 24 **se reprodujo una vez en 8 pasadas**: 25,28 ms de p95 en
  1440×900 (tanda 1, pasada 1). En esa misma pasada el p50 subió a 13,45 ms (el resto de las pasadas:
  7,92–9,17 ms) y el máximo llegó a 55,85 ms. Es decir, no fue un caso de 60 enemigos más caro:
  fue **la pasada entera más lenta**, consistente con contención de la máquina (primer lanzamiento
  tras el build de QA, servidor web local todavía vivo, antivirus/scheduler de Windows).
- No se repitió en las 7 pasadas restantes: 60 vivos se mantuvo en p95 11,84–15,52 ms y p50
  7,92–9,17 ms, por debajo incluso del umbral de diseño.
- La tanda 2 (sin servidor local) no mostró ningún p95 > 15,52 ms en 60 vivos, lo que refuerza la
  hipótesis de ruido puntual del entorno y no de coste de simulación.

## Decisión: no optimizar (con justificación)

El roadmap pedía optimizar solo si el pico era reproducible. Con 8 pasadas:

- 40 vivos (carga de diseño): 8/8 pasadas verdes, p95 9,49–12,72 ms (margen de 24–43 % bajo 16,6 ms).
- 60 vivos: mediana de p95 de 12,66–14,25 ms; el único valor > 16,6 ms aparece en una pasada cuyo
  p50 también se duplicó, patrón de stall de máquina, no de escalado con enemigos.
- Los picos de un frame (20–55 ms) existen en casi todas las pasadas y no mueven el p95: atacarlos
  requeriría instrumentar allocaciones/GC y shaders, sin una hipótesis reproducible que justifique
  el cambio de código.

Por eso **no se aplicó optimización** en iteración 25. Queda registrado como riesgo conocido: si una
pasada del gate falla por 40 vivos, revisar p50/máx de esa pasada y re-ejecutar; si el fallo se
repite con p50 estable, entonces sí hay regresión que optimizar.

## Riesgos y seguimiento

- El gate necesita sesión gráfica y ~3 min por 5 pasadas: no corre en `tools/verify_all.ps1`
  (headless). Se corre antes de cerrar release (R8) y cuando se toque `battle_*`, spawns o efectos.
- Un frame de 55 ms se percibe como tirón puntual; no se detectó en las pasadas de control. Si se
  quiere suavizar, candidatos a medir (no implementados): los `draw_calls_max` suben con enemigos
  (276/307/322/442 en 1440×900 para 18/25/40/60, y 295/282/316/449 en 393×844) y los efectos
  activos se mantuvieron en ≤3 por frame, así que el pico no se explica por una explosión de
  efectos; habría que perfilar el pipeline de dibujo y las pausas del sistema.
- El caso 60 vivos no es un umbral de fallo; si en el futuro el diseño sube el límite de enemigos,
  conviene añadirlo a la puerta con su propio umbral.

## Evidencia

- `evidence/iteracion-25/perf/passNN-frame-time.json` (5 archivos de la tanda 1).
- `evidence/iteracion-25/perf/verify-perf-summary.json` (agregado tanda 1).
- `evidence/iteracion-25/perf/verify-perf-summary-b2.json` (agregado tanda 2).
- Crudos de la tanda 2 (no versionados): `...\work\iter25\R4\perf-b2\`.
- Herramienta: `tools/verify_perf.ps1`. Test: `tests/iteration_20_performance.gd`.
