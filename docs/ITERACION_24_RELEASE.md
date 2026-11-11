# Iteración 24 — Release y CI (frente W2)

- **Fecha:** 2026-11-11 (hora local de la máquina de evidencia).
- **Frente:** W2 — release/CI del plan `docs/ITERACION_24_PLAN.md`.
- **Rama:** `codex/iter24-mejoras` · **HEAD:** `a7d2fe4215fa7722383cf14fe024af5e5bd1cd24` ("docs: record iteration 23 F6 localization, QA and native evidence").
- **Motor:** Godot 4.7.2 (`Godot Engine v4.7.2.stable.official.ed1daf0bf`), `gl_compatibility`.
- **Rol:** `native-evidence` (teammate). Este documento registra qué se hizo, qué se midió y qué queda fuera del alcance de W2.

## 1. Resumen ejecutivo

| Criterio | Resultado |
|---|---|
| Build Windows sale con exit 0 | **PASS** — 135.911.856 B |
| Build Web sale con exit 0 | **PASS** — 66.493.259 B en 9 archivos |
| El paquete Windows ya no empaqueta `res://tmp/` ni archivos de trabajo | **PASS** — 0 coincidencias en 8 patrones prohibidos; 222 archivos de trabajo fuera |
| Ahorro ≥ 20 MB en Windows | **NO ALCANZADO** — ahorro real 4.762.912 B (4,54 MiB / 3,39 %). Causa medida en §3.2 |
| Manifiesto de build (`MANIFEST.json`) | **PASS** — commit, fecha, sha256 y tamaños |
| `tools/verify_all.ps1` headless PASS | **PASS** — 35/35 suites, 1.641 checks |
| `tools/verify_all.ps1 -Native` PASS | **PASS** — 35/35 headless + 3/3 nativas |
| 3 pasadas nativas de `iteration_20_performance` documentadas | **PASS** — `problems: []`, `rows: 8/8` en las tres |
| Doc + evidencia + estado | **PASS** — este doc, `evidence/iteracion-24/release/**`, `work/iter24/release_STATUS.json` |

**Conclusión honesta:** la deuda D2 (export sucio) quedó cerrada y verificada: el build ya no lleva `tmp/`, `output/`, `.playwright-cli/`, `artifacts/`, `CLAUDE.md` ni scripts de trabajo. Pero la estimación de “≥ 20 MB más chico” partía de una premisa incorrecta: `tmp/` pesa 81,6 MB en disco, aunque solo 4,76 MB eran recursos empaquetables. El ahorro real es 3,39 %, no 14 %. No se recortaron recursos del juego para forzar el número.

## 2. Cambios realizados (solo scope W2)

### 2.1 `export_presets.cfg` — excluir archivos de trabajo

Se agregó el mismo bloque al `exclude_filter` de **ambos** presets (`Web` y `Windows Desktop`):

```text
tmp/*,tmp/**,output/*,output/**,.playwright-cli/*,.playwright-cli/**,artifacts/*,artifacts/**,
CLAUDE.md,Jugar.cmd,AGENTS.md,tools/*,tools/**,.codex-remote-attachments/*,.codex-remote-attachments/**
```

- `export_filter="all_resources"` se mantiene; no se tocó ningún otro campo de los presets (Web options, Windows options, `include_filter`, `export_path`).
- Copia del archivo previo (para auditoría): `work/iter24/release/baseline/export_presets.before.cfg`.
- SHA256 del archivo corregido: `914fefa70ac2aefb43b90b04c86068a5b8211706af0ece8852909abe2d4c71f4`.
- Diff exacto: dos líneas `exclude_filter` (una por preset), mismo contenido agregado.

### 2.2 `tools/build_release.ps1` (nuevo)

Export reproducible con manifiesto:

- Exporta Windows y Web con `--headless --export-release "<preset>" "<ruta>"` a `exports/iter24/windows` y `exports/iter24/web` (limpia solo esos destinos).
- **Aísla el perfil de Godot:** `APPDATA = MOMOI_TEST_APPDATA = <WorkRoot>\profile_export` y junction `Godot\export_templates` a las templates reales. No escribe en el perfil real.
- Registra metadata de repo (rama, commit, subject, tracked dirty, sha256 de `export_presets.cfg`) y de Godot (exe, sha256, versión).
- Escanea el log de export por 8 patrones prohibidos (`res://tmp/`, `res://output/`, `res://.playwright-cli/`, `res://artifacts/`, `res://CLAUDE.md`, `res://Jugar.cmd`, `res://AGENTS.md`, `res://tools/`) contando líneas `Storing File`.
- Escribe `exports/iter24/MANIFEST.json` (schema 1) con tamaño/sha256 por artefacto, lista de archivos Web, checks y, opcionalmente, comparación contra un build baseline (`-BaselineExe`).
- Sale con código ≠ 0 si falla un export o si aparece contenido prohibido.

### 2.3 `tools/verify_all.ps1` (nuevo)

- Batería headless de las **35 suites** canónicas de iteración 23 (misma lista y orden que `work/momoi_f6/verify_all.ps1`), con perfil aislado por suite (`<WorkRoot>\profiles\<suite>`, `APPDATA = MOMOI_TEST_APPDATA`), timeout duro, logs por suite y `summary.json`.
- PASS exige **exit 0 + `RESULT | PASS`** en el log (o `"acceptance_pass": true`, como valida `iteration_23_pressure`).
- Flag `-Native` que invoca `tools/run_native_suite.ps1` para `iteration_20_hud`, `_real_input` y `_performance`, y agrega el resultado nativo al resumen y al exit code.

### 2.4 `tools/run_native_suite.ps1` (nuevo, fork deliberado)

El runner de iteración 23 (`work/momoi_f6/native/run_native_suite.ps1`) tiene rutas fijas: escribe capturas en `res://evidence/iteracion-23/native/{hud,performance}` y logs en `work/momoi_f6/native`. Reutilizarlo tal cual para iteración 24 **habría pisado evidencia commiteada de iteración 23** citada en su documentación.

Por eso se creó un fork parametrizado (`-Suite`, `-Label`, `-Repo`, `-GodotExe`, `-WorkRoot`, `-EvidenceRes`, `-TimeoutSec`, `-ReuseProfile`):

- Evidencia en `res://evidence/iteracion-24/release/native/<suite>[/<label>]` y logs/perfiles en `work/iter24/release/native/`.
- Conserva la semántica original: sin `--headless`, `--capture --capture-hold` para hud/performance, APPDATA temporal absoluto, timeout con kill y exit 124.
- **No se modificó** el runner de iteración 23 ni su evidencia (ver §6.3).

## 3. Builds

### 3.1 Resultados

Comando ejecutado (desde cualquier cwd; el script resuelve el repo a partir de `tools/`):

```powershell
pwsh -NoProfile -File "C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\tools\build_release.ps1" `
  -BaselineExe "C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\exports\iter24\_baseline\windows\MundoMomoi.exe"
```

El baseline es un export con los presets **anteriores** (sin exclusiones) sobre el mismo HEAD, medido a las 14:52 en la misma máquina: 140.674.768 B, idéntico al build de cierre de iteración 23.

| Artefacto | Bytes | MiB | SHA256 | exit | tiempo |
|---|---:|---:|---|---:|---:|
| `exports/iter24/windows/MundoMomoi.exe` (nuevo) | 135.911.856 | 129,62 | `709fb3c070a357927403bbbe251480259061ed02a33b861c621766f99e269cca` | 0 | 19,4 s |
| Baseline Windows (presets sin fix) | 140.674.768 | 134,16 | — (ver log) | 0 | 24,8 s |
| **Diferencia Windows** | **−4.762.912** | **−4,54** | | | **−3,39 %** |

Build Web (preset `Web`, sin cambios de opciones):

| Archivo | Bytes | SHA256 |
|---|---:|---|
| `index.html` | 5.968 | `126da97362950ca718cb3095ca81e0e84b96bde288edb599eb67346aace09022` |
| `index.js` | 279.815 | `33c94cb3175f3333b82e2a3be5e8e86f77986f0aa2042b1631f6367a4e5bb6ba` |
| `index.wasm` | 39.514.754 | `fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0` |
| `index.pck` | 26.643.364 | `449d8fb499cd0094092482a95a127ccc89b477e1d48b1af38963a3ad020d454d` |
| `index.worker.js`* / worklets | 10.271 | (incluidos en `MANIFEST.json`) |
| `index.png` / `index.icon.png` / `index.apple-touch-icon.png` | 39.087 | (incluidos en `MANIFEST.json`) |
| **Total (9 archivos)** | **66.493.259** | ver `MANIFEST.json` |

\* `index.worker.js` no existe como archivo separado en este export: el worker va embebido en `index.js`; los worklets de audio suman 10.271 B.

- Exit 0 en ambos exports; stderr vacío (0 B) en ambos.
- `checks`: `windows_ok=true`, `web_ok=true`, `forbidden_clean=true`.
- Manifiesto: `exports/iter24/MANIFEST.json` (commit, fecha, rama, hashes y tamaños). Copia en evidencia: `evidence/iteracion-24/release/build/MANIFEST.json`.

### 3.2 De dónde sale el ahorro (y por qué no son 20 MB)

Comparando las líneas `Storing File` del log baseline y del log nuevo: el build nuevo tiene **222 archivos menos**, todos derivados de `tmp/` (194 `.json`, 4 `.gdc` y 4 `.import` son archivos de trabajo; los 10 `.remap`, 6 `.res` y 4 `.ctex` son cachés de exportación/importación generadas a partir de recursos de `tmp/`).

| Extensión | Archivos removidos |
|---|---:|
| `.json` | 194 |
| `.remap` | 10 |
| `.res` | 6 |
| `.ctex` | 4 |
| `.gdc` | 4 |
| `.import` | 4 |
| **Total** | **222** |

Casi todo son perfiles `res://tmp/profile22-*/.../{lab,expedition}_profile.json` y remaps de `editor_settings`, más 4 `.gdc` de scripts sueltos en `tmp/`. El `tmp/` en disco pesa 81,6 MB, pero **con `export_filter="all_resources"` Godot solo empaqueta recursos**: los `.cache`, `.log`, `.bak`, `.mjs` y cachés de editor de `tmp/` nunca entraban al build. Por eso el ahorro medido es 4,76 MB y no 20 MB. No se excluyó ningún recurso del juego para inflar el número.

> El criterio “≥ 20 MB” del plan no es alcanzable solo con exclusiones de archivos de trabajo. Opciones legítimas para bajar más (fuera de scope W2, no ejecutadas): reducir assets de iteraciones viejas, comprimir texturas/audio, o build con template más chico. El build intermedio no es el entregable: el Lead hará el rebuild final.

## 4. Verificación

### 4.1 Batería headless — 35/35 PASS

```powershell
pwsh -NoProfile -File tools/verify_all.ps1
```

- **35/35 PASS**, 0 fallas, 0 timeouts, **1.641 checks**, suma de tiempos 156,1 s (la suite más lenta: `iteration_23_pressure`, 78,0 s).
- Perfil aislado por suite en `work/iter24/release/verify/profiles/<suite>`; logs en `work/iter24/release/verify/logs/`.
- Resumen: `work/iter24/release/verify/summary.json` → copia `evidence/iteracion-24/release/verify/summary_headless.json`.
- Salida final del script: `HEADLESS 35/35 PASS | checks=1641` y `RESULT | PASS | verify all (35 suites)`.

### 4.2 Batería completa con nativas — 35/35 + 3/3 PASS

```powershell
pwsh -NoProfile -File tools/verify_all.ps1 -Native
```

- **35/35 headless** (1.641 checks) **+ NATIVE 3/3 PASS** (`hud`, `real_input`, `performance`), exit 0.
- Resumen: `work/iter24/release/verify_native_full/summary.json` → copia `evidence/iteracion-24/release/verify/summary_headless_plus_native.json`.
- Esta corrida incluye una pasada extra de performance dentro del arnés (15:03:02, `problems: []`, 8/8 filas), como prueba de integración del flag.

### 4.3 Nativas individuales (ventana real, sin `--headless`)

| Suite | Resultado | Tiempo | Evidencia |
|---|---|---:|---|
| `iteration_20_hud` | `RESULT | PASS | 60 UI20 checks` | 5,9 s | `evidence/iteracion-24/release/native/hud/` (3 capturas + tercer retrato + `ui20-manifest.json`, `appdata_isolated=true`, `failures=[]`) |
| `iteration_20_real_input` | `RESULT | PASS | real viewport portrait input` (`INPUT_CASE | start=legacy:archer target=legacy:mage viewport_point=(140.5, 797.0)`) | 4,2 s | sin archivos por diseño (log en `native/logs/`) |
| `iteration_20_performance` | 3 pasadas; `problems: []`, `rows: 8/8` en todas | 31,5 / 31,9 / 31,9 s | `evidence/iteracion-24/release/native/performance/pass{1,2,3}/` (`frame-time.json` + 4 PNGs por pasada) |

Capturas del HUD (dimensiones exactas de ventana): `battle-main-320x568.png`, `battle-main-393x844.png`, `battle-main-1440x900.png`, `portrait-third-selected-393x844.png`.

### 4.4 Performance — 3 pasadas (p95 en ms por fila)

Entorno: ventana nativa, VSync desactivado, `Engine.max_fps=0`, 60 frames de calentamiento y 240 intervalos wall-clock por fila; perfiles aislados por pasada. Habilidad aceptada en las 8 filas de las 3 pasadas: `legacy:sentinel|ability:sentinel:ward`.

| Ventana | Enemigos | p95 pasada 1 | p95 pasada 2 | p95 pasada 3 | p95 mín–máx | p50 (1/2/3) | peor frame (1/2/3) | draw calls (1/2/3) |
|---|---:|---:|---:|---:|---:|---|---|---|
| 1440×900 | 18 | 8,79 | 8,71 | 9,65 | 8,71–9,65 | 6,05/6,05/6,06 | 15,56/15,19/20,57 | 298/284/277 |
| 1440×900 | 25 | 11,44 | 10,99 | 9,32 | 9,32–11,44 | 5,99/6,05/6,05 | 15,28/18,93/16,20 | 307/307/293 |
| 1440×900 | 40 | 10,31 | 10,52 | 9,41 | 9,41–10,52 | 6,40/6,67/6,51 | 18,35/20,29/17,48 | 322/319/322 |
| 1440×900 | 60 | 13,26 | 13,70 | 13,11 | 13,11–13,70 | 8,46/8,51/8,41 | 21,82/19,80/25,75 | 452/452/452 |
| 393×844 | 18 | 7,79 | 8,85 | 9,30 | 7,79–9,30 | 6,06/6,05/6,07 | 14,16/22,20/16,53 | 295/279/283 |
| 393×844 | 25 | 10,30 | 9,91 | 9,18 | 9,18–10,30 | 6,02/6,10/6,07 | 15,76/15,33/15,16 | 288/288/288 |
| 393×844 | 40 | 9,70 | 10,36 | 9,22 | 9,22–10,36 | 6,51/6,87/6,27 | 18,23/17,28/17,02 | 319/319/319 |
| 393×844 | 60 | 13,96 | 12,99 | 12,77 | 12,77–13,96 | 8,95/8,42/8,23 | 24,62/27,28/21,52 | 445/449/449 |

Lectura: p95 estable entre pasadas (dispersión máxima 2,12 ms en el peor par; la mayoría < 1,2 ms). Los valores son del mismo orden que las referencias de iteración 20 en esta misma máquina (medianas de 3 pasadas: 7,67/8,94/10,77/10,88 a 1440×900 y 7,84/9,03/10,18/10,74 a 393×844), sin señal de regresión clara; con 240 muestras y 3 pasadas no se puede afirmar más que eso.

## 5. Reproducción

```powershell
# 1) Builds + manifiesto (desde el repo Momoi, o con ruta absoluta al script)
pwsh -NoProfile -File tools/build_release.ps1
#    con comparación de ahorro:
pwsh -NoProfile -File tools/build_release.ps1 -BaselineExe "<ruta a un exe baseline>"

# 2) Batería headless (35 suites)
pwsh -NoProfile -File tools/verify_all.ps1

# 3) Batería headless + nativas (requiere sesión interactiva de Windows)
pwsh -NoProfile -File tools/verify_all.ps1 -Native

# 4) Nativas sueltas (ej.: una de las 3 pasadas de performance)
pwsh -NoProfile -File tools/run_native_suite.ps1 -Suite performance -Label pass1
```

Notas operativas:

- Las 3 suites nativas **no funcionan** en `--headless`: `hud` se cuelga esperando `frame_post_draw`, `performance` rechaza `DisplayServer` headless y `real_input` usa input por viewport real. Deben correr en una sesión con escritorio y render OpenGL (aquí: Windows interactivo, RTX 3070 Laptop).
- El build Web requiere servirse por **HTTP**; abrir `index.html` con `file://` no funciona (wasm/pck). No se probó en navegador en esta tarea (lo consume `web-qa`).
- Los perfiles de export/suite quedan en `work/iter24/release/` (temporales, no versionados). El perfil real de Godot del usuario no se usó.

## 6. Aislamiento y no interferencia

### 6.1 Perfiles temporales

| Uso | Ruta |
|---|---|
| Export builds | `work/iter24/release/profile_export` (+ junction a templates reales) |
| Suites headless | `work/iter24/release/verify/profiles/<suite>` y `.../verify_native_full/profiles/<suite>` |
| Nativas | `work/iter24/release/native/profile/<suite>[_<label>]` |

### 6.2 Perfil real del usuario

- Los builds/exports y las suites usaron solo los perfiles de arriba; `APPDATA` y `MOMOI_TEST_APPDATA` apuntaron siempre a rutas temporales absolutas.
- El perfil real (`%APPDATA%\Godot\app_userdata\Mundo Momoi — Defensa del árbol`) mantiene sus saves con mtime 11/10/2026 15:32–15:33, anterior a todo el trabajo de W2; no se escribió ahí desde esta tarea.

### 6.3 Evidencia histórica

- La evidencia de iteración 23 en `evidence/iteracion-23/native/` **no fue tocada por W2**: máximo mtime 11/10/2026 17:40 (re-generación de otro agente el día anterior), ningún archivo con fecha 11/11.
- El fork `tools/run_native_suite.ps1` existe justamente para evitar que las corridas de iteración 24 pisen esos archivos.

### 6.4 Git

- No se ejecutó `git add/commit/push/reset/stash` ni limpieza global.
- Al momento del build, `git status` mostraba 32 archivos tracked modificados ajenos a W2 (mayoría `.import`, más 2 JSON de datos); no se revirtieron ni tocaron.
- Cambios de W2 en el repo (sin commitear): `export_presets.cfg` (M), `tools/build_release.ps1`, `tools/run_native_suite.ps1`, `tools/verify_all.ps1`, `docs/ITERACION_24_RELEASE.md`, `evidence/iteracion-24/release/**`.
- `exports/` está en `.gitignore` (confirmado con `git check-ignore`), así que los builds no ensucian el índice.

## 7. Evidencia y artefactos

| Qué | Dónde |
|---|---|
| Build Windows (intermedio) | `exports/iter24/windows/MundoMomoi.exe` — 135.911.856 B |
| Build Web (intermedio) | `exports/iter24/web/index.html` (+ 8 archivos) — 66.493.259 B |
| Manifiesto de build | `exports/iter24/MANIFEST.json` · copia en `evidence/iteracion-24/release/build/MANIFEST.json` |
| Logs de export | `work/iter24/release/build/{windows,web}-<stamp>.log` · copias en `evidence/.../build/export-{windows,web}.log` |
| Baseline (presets previos + log) | `work/iter24/release/baseline/` |
| Resumen headless | `work/iter24/release/verify/summary.json` · `evidence/.../verify/summary_headless.json` |
| Resumen headless + nativas | `work/iter24/release/verify_native_full/summary.json` · `evidence/.../verify/summary_headless_plus_native.json` |
| Capturas HUD | `evidence/iteracion-24/release/native/hud/` |
| Performance (3 pasadas) | `evidence/iteracion-24/release/native/performance/pass{1,2,3}/` |
| Logs nativos | `work/iter24/release/native/logs/` · copias `evidence/.../native/logs/` |
| Resumen máquina-legible de W2 | `evidence/iteracion-24/release/run-summary.json` |
| Estado del frente | `work/iter24/release_STATUS.json` |

## 8. Limitaciones

1. **El ahorro no llega a 20 MB** (4,76 MB / 3,39 %), por la causa medida en §3.2. El objetivo numérico del plan estaba basado en el tamaño de `tmp/` en disco, no en lo empaquetable.
2. Las mediciones de performance son de **una sola notebook** (Ryzen 7 5800H, RTX 3070 Laptop, `gl_compatibility`) en ventana nativa; no certifican móvil, navegador ni experiencia de juego. 3 pasadas y 240 muestras por fila alcanzan para estabilidad, no para conclusiones fuertes.
3. El **build Web no se ejecutó en navegador** en esta tarea; queda para `web-qa` (task-13). Requiere servidor HTTP.
4. Los **builds intermedios no son el entregable**: el Lead hará el rebuild final después de integrar todos los frentes. Los tamaños/hashes de este doc corresponden a HEAD `a7d2fe4` con los cambios W2 sin commitear.
5. La suite `iteration_20_performance` mide un **fixture sintético** (Brotes agrupados en cuatro frentes); el propio JSON aclara que no reproduce la composición/ritmo de una oleada normal.
6. Queda fuera de W2: firmar el `.exe`, publicar en itch/Drive, probar PWA/service worker y actualizar README del repo.

## 9. Anexo — diff de `export_presets.cfg`

```diff
- exclude_filter="...assets/vendor/**/*.zip,skills-lock.json,README.md"
+ exclude_filter="...assets/vendor/**/*.zip,skills-lock.json,README.md,tmp/*,tmp/**,output/*,output/**,.playwright-cli/*,.playwright-cli/**,CLAUDE.md,Jugar.cmd,AGENTS.md,tools/*,tools/**,.codex-remote-attachments/*,.codex-remote-attachments/**"
```

(Se aplicó dos veces, una por preset: `[preset.0] Web` y `[preset.1] Windows Desktop`.)
