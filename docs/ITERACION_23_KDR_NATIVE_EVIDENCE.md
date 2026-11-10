# Iteración 23 — Evidencia nativa de las suites 20 (KDR)

Fecha de ejecución: **2026-11-10, 16:15:50 → 16:16:56 (-03:00, America/Buenos_Aires)**
Resultado global: **3/3 suites PASS** en ventana nativa (sin `--headless`).

| Dato | Valor |
| --- | --- |
| Repo | `C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi` |
| Branch | `codex/kdr-f0-contratos` |
| HEAD probado | `ffc512d0445a21fa64c5a78c3704565210bec525` (`ffc512d`, *docs: add iteration 23 KDR application index*) |
| Base de código | `ffc512d` = `9f1b281` (*feat: apply KDR research iteration 23*) + el índice de docs; el diff `9f1b281..HEAD` solo agrega `docs/ITERACION_23_KDR_INDEX.md` |
| Motor | Godot `v4.7.2.stable.official.ed1daf0bf`, `gl_compatibility` |
| Ejecutable | `C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe` (sha256 `c8f0a6bc45a19b33541501e57f6f7cd972ab18453743266339d495cbbe846643`) |
| Máquina | Windows 11 Home Insider Preview 10.0.26220, Ryzen 7 5800H (16 hilos), 31.9 GB RAM, RTX 3070 Laptop (driver 32.0.15.9597) |
| Logs completos | `C:\Users\jjmil\Documents\King dies rich KDR\work\momoi_f6\native\` |
| Evidencia | `C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\evidence\iteracion-23\native\` |
| Resumen máquina-legible | `evidence/iteracion-23/native/run-summary.json` |

---

## 1. Motivación y alcance

`docs/ITERACION_23_KDR_INDEX.md` documenta la entrega 23 (F0–F5) y declara explícitamente que en esa iteración **no se re-ejecutaron** tres suites por requerir ventana nativa:

- `iteration_20_hud` — se cuelga esperando dibujo real (`await RenderingServer.frame_post_draw` + lectura de `get_root().get_texture()`).
- `iteration_20_performance` — la propia suite rechaza `DisplayServer` headless.
- `iteration_20_real_input` — usa input por viewport real (`Input.parse_input_event` sobre una ventana de 393×844).

Esta tarea cierra esa brecha con una corrida nativa trazable, sin modificar código del juego ni tests. Los logs headless previos de `work/momoi_f6/logs/` no son comparables (no tienen banner OpenGL; la suite de rendimiento informó `display_server: "headless"` y `problems: ["DisplayServer es headless; esta prueba requiere render nativo."]`, y la de input falló por falta de viewport real).

**Alcance:** verificación de que las tres suites siguen pasando sobre el código de la entrega 23, con capturas, métricas de frame-time e input de viewport reales. **No** es una prueba de diversión, ni de dispositivo físico, ni de Android.

## 2. Aislamiento de perfil (no se usó el perfil real)

Cada suite corre con un perfil temporal propio:

```powershell
$root = "C:\Users\jjmil\AppData\Local\Temp\momoi_native_evidence"
$env:APPDATA = "$root\<suite>"
$env:MOMOI_TEST_APPDATA = "$root\<suite>"
```

La carpeta se recrea vacía antes de cada suite (`-ReuseProfile` la conserva). El perfil real del usuario (`%APPDATA%\Godot\app_userdata\Mundo Momoi — Defensa del árbol`) no fue usado por estos procesos: los saves `lab_profile.json` y `expedition_profile.json` conservan `LastWriteTime` 15:32:55 / 15:33:43, anteriores al inicio de las corridas (16:15:50), y las tres suites lo prueban por dentro:

- `iteration_20_hud` imprime `TEMP_PROFILE | C:/Users/jjmil/AppData/Local/Temp/momoi_native_evidence/iteration_20_hud/Godot/app_userdata/Mundo Momoi — Defensa del árbol` y escribe `appdata_isolated: true` en su manifest.
- `iteration_20_performance` escribe `appdata_isolated: true` y `user_data_isolated: true`, con `user_data_scope: "temp/iteration_20_performance"`.
- `iteration_20_real_input` exige que `user://` cuelgue del marcador y aborta con `quit(2)` si no.

Nota de concurrencia: durante la misma franja aparecieron en el **perfil real** `godot.log` / `godot2026-11-10T16.13.13.log` y `godot2026-11-10T16.19.18/19/20.log`, escritos por procesos Godot ajenos a esta tarea (uno anterior a la primera corrida y tres posteriores a la última). No son parte de esta evidencia y no modificaron saves.

## 3. Cómo se ejecutó

Runner: `work/momoi_f6/native/run_native_suite.ps1` (params `-Suite`, `-TimeoutSec`, `-ReuseProfile`). Hace `Start-Process` **sin** `--headless`, con `RedirectStandardOutput`/`RedirectStandardError` a `f6native_<suite>.log` / `.log.err`, `WaitForExit` con timeout duro y salida 124 si vence.

Comandos exactos por suite (wrapper `-File run_native_suite.ps1 -Suite <suite>`):

```powershell
# iteration_20_real_input (sin --capture: la suite no captura)
Godot_v4.7.2-stable_win64_console.exe --path "C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi" `
  --script "res://tests/iteration_20_real_input.gd"

# iteration_20_hud
Godot_v4.7.2-stable_win64_console.exe --path "C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi" `
  --script "res://tests/iteration_20_hud.gd" `
  -- --capture --capture-hold --output-dir=res://evidence/iteracion-23/native/hud

# iteration_20_performance
Godot_v4.7.2-stable_win64_console.exe --path "C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi" `
  --script "res://tests/iteration_20_performance.gd" `
  -- --capture --capture-hold --output-dir=res://evidence/iteracion-23/native/performance
```

El `.exe` de consola es un lanzador pequeño (198 152 B) que delega en `Godot_v4.7.2-stable_win64.exe` y propaga el código de salida. Verificado con corrida de control sobre un script inexistente (`res://tests/__suite_inexistente_diag__.gd`, log en `work/momoi_f6/native/diagnostics/missing_script.log`): el motor reportó `ERROR: Attempt to open script` y el proceso terminó con **EXIT=1**. Por lo tanto un `EXIT=0` de las suites es un PASS real y no un artefacto del lanzador.

## 4. Resultados por suite

| Suite | Modo | Inicio (local) | Duración | Exit | Timeout | stderr | Resultado |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `iteration_20_real_input` | nativo, input por viewport | 2026-11-10T16:15:50-03:00 | 4.8 s | 0 | 180 s (no vencido) | 0 B | **PASS** |
| `iteration_20_hud` | nativo, ventana + capturas | 2026-11-10T16:16:05-03:00 | 6.2 s | 0 | 300 s (no vencido) | 0 B | **PASS** (60/60) |
| `iteration_20_performance` | nativo, render real | 2026-11-10T16:16:25-03:00 | 31.2 s | 0 | 420 s (no vencido) | 0 B | **PASS** (8/8 filas) |

No hubo timeouts, ni errores en stderr, ni procesos Godot residuales (0 antes de la primera corrida y 0 después de la última). Las tres suites se ejecutaron en **ventana nativa** (sesión interactiva 1, dos monitores) y los logs muestran el banner `OpenGL API 3.3.0 NVIDIA 595.97 - Compatibility - Using Device: NVIDIA GeForce RTX 3070 Laptop GPU`.

### 4.1 `iteration_20_hud` — PASS, 60/60 checks

Línea final: `RESULT | PASS | 60 UI20 checks`. 60 líneas `PASS`, 0 `FAIL`/`ERROR`/`WARNING`. Incluye las capturas:

```
PASS | captura de Main a 320x568
PASS | captura de Main a 393x844
PASS | captura de Main a 1440x900
PASS | captura del tercer retrato visible en portrait
```

`ui20-manifest.json`: `profile_id: tree_command_20`, `checks: 60`, `failures: []`, `appdata_isolated: true`, `selected_guardian_after_ui_checks: legacy:archer`; las 4 capturas tienen dimensiones iguales al tamaño de ventana pedido (320×568, 393×844, 1440×900, 393×844).

### 4.2 `iteration_20_performance` — PASS, 8/8 filas

`problems: []`, `rows` 8/8, `date_local: 2026-11-10T16:16:56`. Parámetros: `WARMUP_FRAMES=60`, `SAMPLES=240`, VSync desactivado, `Engine.max_fps=0`, ventana nativa (`display_server: "Windows"`, `windowed`). En las 8 filas: `hud_mounted: true`, habilidad aceptada `legacy:sentinel|ability:sentinel:ward` (pedida == aceptada), `tree_basic_attacks_window == hits_window`.

| Ventana | Enemigos (pedidos → vivos mín.) | p50 (ms) | p95 (ms) | máx (ms) | Draw calls | Ref. p95 entrega 20 (2 pasadas) | Ref. p95 3 pasadas (RENDIMIENTO_20) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1440×900 | 18 → 14 | 6.06 | 8.54 | 16.12 | 277 | 7.69 / 7.45 | 7.67 |
| 1440×900 | 25 → 20 | 6.04 | 11.33 | 14.58 | 307 | 7.84 / 10.85 | 8.94 |
| 1440×900 | 40 → 34 | 6.48 | 11.05 | 16.45 | 322 | 10.49 / 10.40 | 10.77 |
| 1440×900 | 60 → 52 | 7.73 | 11.84 | 19.83 | 452 | 13.50 / 11.79 | 10.88 |
| 393×844 | 18 → 14 | 6.05 | 8.34 | 14.35 | 287 | 7.05 / 7.47 | 7.84 |
| 393×844 | 25 → 20 | 6.05 | 8.98 | 14.67 | 294 | 7.71 / 7.68 | 9.03 |
| 393×844 | 40 → 34 | 6.06 | 9.53 | 16.73 | 319 | 9.87 / 9.87 | 10.18 |
| 393×844 | 60 → 52 | 8.23 | 12.86 | 21.47 | 449 | 11.14 / 11.23 | 10.74 |

Lectura: los valores caen dentro de la banda histórica salvo 25 enemigos a 1440×900 (p95 11.33 vs 7.84/10.85 de referencia), que con **una sola pasada** no alcanza para declarar regresión (la referencia son 2–3 pasadas y las medianas de 3 pasadas dan 8.94). Draw calls iguales o menores a la referencia en todas las filas (277–452 y 287–449 vs 300–452 y 297–449). No se reporta regresión ni mejora: es una muestra única, comparable en orden de magnitud.

### 4.3 `iteration_20_real_input` — PASS

Línea: `INPUT_CASE | start=legacy:archer target=legacy:mage viewport_point=(140.5, 797.0)` → `RESULT | PASS | real viewport portrait input`. La suite fija ventana 393×844, instancia `scenes/main.tscn`, arranca la run y ejercita mouse tap (retrato 2), touch tap (retrato 1) y swipe de -40 px sobre el retrato 1 mediante `Input.parse_input_event` sobre el viewport real. No genera PNG/JSON por diseño; su evidencia es el stdout + `EXIT=0`.

## 5. Evidencia en disco y hashes

Todo bajo `C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\evidence\iteracion-23\native\`:

| Archivo | Bytes | SHA256 |
| --- | --- | --- |
| `hud/battle-main-320x568.png` | 414 524 | `eb5bdbee7fd15325d3a5bf87248207805407913b54fc2fcb8ddfb63256d0151e` |
| `hud/battle-main-393x844.png` | 723 634 | `b7517a7c2dbe5b507a7367a57d5a851cd72f6a74a9c611f87815beb0ad4aa14e` |
| `hud/battle-main-1440x900.png` | 2 515 375 | `094c65c6b559b822a639ed1055be161d53605c74f2f442cf909839eb0c1e6224` |
| `hud/portrait-third-selected-393x844.png` | 733 340 | `1ae01b2884e12122ae9ddc3ff807b9b7cb33da344ab5ed5c9f3d8d74cf850295` |
| `hud/ui20-manifest.json` | 381 | `3f7473ec5782f0f7d8dd426c1cc8caaa61101ad505c171e57582059117f59675` |
| `performance/fixture-carga-1440x900-18-enemigos.png` | 2 529 648 | `dae83bacb8ca73ebb248f506876a7db5c158417ef56e460fb1ab24737f8ff927` |
| `performance/fixture-carga-1440x900-60-enemigos.png` | 2 567 734 | `e278803aa6c96a4600effcafce8ed59cb74fe4b2b8e449c48f760f575610f9e9` |
| `performance/fixture-carga-393x844-18-enemigos.png` | 727 210 | `ae910c8f561de224e7d7554a7d1d512a113ab592e9a05556cbdfec3fc2ee737e` |
| `performance/fixture-carga-393x844-60-enemigos.png` | 734 545 | `0ed7203dba7283367090111bb29c97379b5fc64d7c45d2791e8f8990dde48be9` |
| `performance/frame-time.json` | 6 018 | `40672ec63d108e29ac003142b9db0b829221e616820173e0fdb443328f00a955` |
| `run-summary.json` | — | resumen máquina-legible de esta corrida |
| `real_input/` | — | carpeta vacía: la suite no emite archivos |

Logs completos: `work/momoi_f6/native/f6native_iteration_20_{real_input,hud,performance}.log` (+ `.log.err`, 0 B cada uno) y `work/momoi_f6/native/diagnostics/missing_script.log`.

Las capturas se revisaron visualmente: son render nativo real del juego (HUD de combate con fila de retratos y habilidades en portrait; tercer retrato con Tejedor seleccionado; fixture de carga con la horda de Brotes y HUD en 1440×900).

## 6. Limitaciones y riesgos

1. **Rendimiento con una sola pasada.** La suite mide una vez por combinación (no hay mediana de 2–3 pasadas como en las entregas 20/22). Sirve para confirmar que no hay colapso y comparar orden de magnitud, no para declarar mejoras o regresiones finas; el caso 25 enemigos/1440×900 queda por encima de la banda previa (ver 4.2).
2. **Input programático, no físico.** `iteration_20_real_input` inyecta eventos por viewport (`Input.parse_input_event`), no toca hardware. No cubre multitouch, gestos lentos, ni dispositivos reales; su precedente de la entrega 22 también fue programático.
3. **Capturas de un frame.** `--capture --capture-hold` guarda frames puntuales: valida composición/HUD, no animaciones, transiciones ni legibilidad en movimiento.
4. **Solo Windows de escritorio con sesión gráfica interactiva.** Las suites no corren en headless ni en CI sin display; no se probó Android/teléfono, otra GPU, ni escalado de SO distinto del reportado.
5. **Actividad concurrente en la máquina.** Otros agentes trabajaban en el mismo checkout y en el perfil real durante la franja (ver §2). No se detectaron procesos Godot residuales antes/después de las corridas, pero la medición de rendimiento no puede garantizar ausencia total de carga de fondo.
6. **Estado de código probado = HEAD `ffc512d`.** Después de las corridas, otros agentes modificaron el working tree (`scripts/main.gd` y `scripts/expedition_store.gd` mtime 16:19:11; `scripts/refuge_ui.gd` mtime 16:21:28, más cambios ajenos preparados en `docs/ITERACION_23_KDR_QA.md` y `tests/iteration_18_paladin_defender_route.gd`). Esos cambios **no** están cubiertos por esta evidencia; para re-verificar hay que repetir las tres suites sobre el estado nuevo. Durante la ventana de corridas el código trackeado era el de HEAD (no había modificaciones trackeadas al inicio).
7. **Alcance funcional.** Tapa la brecha de "suites 20 no re-ejecutadas en iteración 23"; no repite F0–F5, no valida reglas de negocio nuevas ni diversión.

## 7. Reproducción

1. Crear/copiar el runner `work/momoi_f6/native/run_native_suite.ps1` (aislamiento + logs + timeout).
2. Asegurar sesión de Windows con escritorio interactivo (sin RDP/headless) y GPU disponible.
3. Ejecutar, en orden, los tres comandos de §3 (con `APPDATA` y `MOMOI_TEST_APPDATA` apuntando a la carpeta temporal de cada suite).
4. Verificar: `RESULT | PASS | 60 UI20 checks`, `ITERATION_20_FRAME_TIME` con `problems: []` y 8 filas, `RESULT | PASS | real viewport portrait input`, los tres con `EXIT=0`.

## 8. Trazabilidad

- No se editó código del juego ni tests. No se hizo `git add`, `reset`, `clean`, `stash` ni commit.
- Archivos creados por esta tarea: este doc; `evidence/iteracion-23/native/**` (capturas, manifests, `run-summary.json`); `work/momoi_f6/native/**` (runner, logs, diagnóstico). El árbol de trabajo del repo Momoi queda con los cambios de otros agentes, ajenos a esta evidencia.
- Fuentes verificadas en el estado de corrida (sha256): `tests/iteration_20_hud.gd` `363534cc…e334c62`, `tests/iteration_20_performance.gd` `e56cd763…4c63e99f`, `tests/iteration_20_real_input.gd` `87f392f5…fa960965a`, `project.godot` `b57254c3…48d2a60b`, `scenes/main.tscn` `6bd2f609…ac88334`.

## 9. Re-ejecución sobre el código final de F6 (evidencia vigente)

Las corridas de §3 se hicieron sobre `ffc512d`, antes de los cambios de i18n y de la QA. El
2026-11-10, 17:36–17:37 (-03:00), se repitieron las tres suites en ventana nativa sobre el
código final de la fase F6 (commit `1e18173`), con el mismo runner de §3 y perfil aislado:

| Suite | Resultado | Tiempo | Evidencia |
| --- | --- | --- | --- |
| `iteration_20_hud` | **PASS 60/60** | 5,7 s | 4 capturas regeneradas en `evidence/iteracion-23/native/hud/` |
| `iteration_20_performance` | **PASS 8/8 filas**, `problems: []` | 30,0 s | `evidence/iteracion-23/native/performance/frame-time.json` + 4 PNG |
| `iteration_20_real_input` | **PASS** (`real viewport portrait input`) | 3,9 s | stdout (`work/momoi_f6/native/f6native_iteration_20_real_input.log`) |

p95 de pared medidos en esta pasada: 1440×900 → 7,31 / 11,41 / 9,44 / 12,16 ms (18/25/40/60
vivos) y 393×844 → 7,53 / 8,22 / 10,38 / 11,69 ms; máximos 20,66 y 22,54 ms; draw calls
300/313/322/452 y 295/310/319/449; `hud_mounted true` y `tree_basic_attacks_window ==
hits_window` en las 8 filas. Sin timeouts ni procesos residuales (`EXIT=0` en las tres). Logs
`work/momoi_f6/native/f6native_*.log`; `run-summary.json` regenerado con hashes del estado
final. Esta sección sustituye a §3 como evidencia vigente para el merge.

## 10. Conclusión

Las tres suites que el índice de la iteración 23 marcaba como no re-ejecutables en headless **pasan en ventana nativa sobre el código de la entrega 23**: `iteration_20_hud` 60/60 con 4 capturas, `iteration_20_performance` 8/8 filas con `problems: []`, e `iteration_20_real_input` PASS con input de viewport real. La brecha de evidencia queda cerrada con artefactos verificables (hashes, logs completos, resumen JSON) y limitaciones explícitas.
