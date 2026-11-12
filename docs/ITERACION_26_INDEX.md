# Iteración 26 — Profundidad de juego y accesibilidad: índice de cierre

Cierre: 2026-11-11. Rama: `codex/iter26-plan` (base `main` `ed81cc1`), integrada por
fast-forward en `main` al cerrar. Estado: R9–R13 completados y verificados.
Nada se publicó en itch.io ni se subió a Drive: el paquete queda en disco para revisión humana.

## 1. Por qué existe esta iteración

La iteración 25 cerró la mejora continua con 38 suites y builds locales. Quedaban diferidos dos
puntos de la investigación KDR —crítico elegible (cap. 09 §5.1) y progresión de incursión hasta
nivel 12 (cap. 09 §5.5)— y dos mejoras de producto detectadas en las iteraciones 22–25: explicar
la primera defensa y ofrecer una variante visual de alto contraste para las amenazas.
El plan ejecutable vive en `docs/ITERACION_26_ROADMAP.md`; este documento es el índice de
resultados y la evidencia de cierre.

## 2. Entregas por ítem

| Ítem | Resultado | Documento | Test / herramienta | Commit |
|---|---|---|---|---|
| R9 · crítico elegible | `+5 %` por elección, tope `25 %`, multiplicador fijo `1.75`; aplica a básicos del árbol y guardianes con el RNG determinista del combate; estado/resultado aditivos | `docs/ITERACION_26_CRITICO.md` | `iteration_26_crit` (58), `iteration_20_combat` (115), gate F1 12/12 | `2b8797c` |
| R10 · niveles 9 → 12 | serie `xp(n)=10+8(n−1)+(n−1)(n−2)`; costes 10, 18, 28, 40, 54, 70, 88, 108, 130, 154, 180; progresión config-driven; pool sin ampliar (32 rangos para 14 elecciones máx.) | `docs/ITERACION_26_NIVELES.md` | `iteration_26_levels` (52), `iteration_16_evolution`, `iteration_16_hud_flow` (50) | `1e86b9b` |
| R11 · onboarding del primer combate | 3 pasos no modales (apuntar, guardianes automáticos, pausa), descarte «Entendido», hint `combat_onboarding_v1` persistido; ES/EN | `docs/ITERACION_26_ONBOARDING.md` | `iteration_26_onboarding` (78), `iteration_20_combat` (115) | `c7fa428` |
| R12 · contraste de amenazas | ajuste `high_contrast` persistido; toggle en Ajustes (id 7), menú de pausa y menú de Main (id 11); refuerza telegrafías, avisos y marcadores sin tocar daño ni tiempos | `docs/ITERACION_26_CONTRASTE.md` | `iteration_26_contrast` (57), `iteration_23_settings` (52), `iteration_24_ux` (93) | `5c0c80f` |
| R13 · cierre | batería completa, nativas, smoke web ES/EN, build/paquete, este índice y README | este documento | `verify_all`, `run_native_suite`, `run_qa` | commit de cierre |

Sin cambios de guardado incompatibles: `high_contrast` es una clave nueva de `hub.settings` con
default `false`, y el hint de onboarding es una clave nueva de `hub.hints`. Los perfiles antiguos
se normalizan al cargar y el export/import conserva ambos.

## 3. Verificación

### Headless — 42 suites, 2.096 checks, PASS

Comando: `pwsh -NoProfile -File tools\verify_all.ps1 -WorkRoot ...\work\iter26\verify26`.
Salida `summary.json`: `headless.total=42`, `headless.pass=42`, `checks_total=2096`,
`failures=[]`. Incluye las 38 suites previas más las cuatro nuevas:

| Suite nueva | Checks | Resultado |
|---|---|---|
| `iteration_26_crit` | 58 | PASS |
| `iteration_26_levels` | 52 | PASS |
| `iteration_26_onboarding` | 78 | PASS |
| `iteration_26_contrast` | 57 | PASS |

Gate F1 `iteration_23_pressure`: PASS, `acceptance_pass=true`, `failures=0`, 12 corridas
(2 y 3 guardianes, AFK y aim_circle), `max_starvation_seconds=0` en todas.

### Nativas — 3/3 PASS

| Suite | Resultado | Evidencia |
|---|---|---|
| `iteration_20_hud` | `RESULT \| PASS \| 60 UI20 checks` | `evidence/iteracion-26/release/native/hud/` |
| `iteration_20_performance` | 8/8 filas, `problems=[]`, p95 8,45–14,18 ms (60 vivos: 14,18 ms) | `evidence/iteracion-26/release/native/performance/frame-time.json` |
| `iteration_20_real_input` | `RESULT \| PASS \| real viewport portrait input` | `work/iter26/native/logs/f6native_real_input.log` |

### Web — 4 escenarios ES/EN en 393×844 y 320×568, PASS

Build servido desde `exports/iter26/web` en `http://127.0.0.1:18726/` con
`tools/web_qa/serve_web.py` y medición headless con Chromium vía `tools/web_qa/run_qa.mjs`.

| Escenario | Vista | Pasos | Reporte |
|---|---|---|---|
| `web-flujo-es-320` (ES completo: hub → páginas → combate → pausa → elección) | 320×568 | 49 | `ok=true`, 0 pageerrors, 0 requestfailures |
| `web-battle-en-320` (ES → ajustes → EN → combate) | 320×568 | 19 | `ok=true`, 0 pageerrors, 0 requestfailures |
| `web-smoke-es-393` (ES: defensa, onboarding, pausa, reanudar) | 393×844 | 18 | `ok=true`, 0 pageerrors, 0 requestfailures |
| `web-smoke-en-393` (ES → EN: defensa, onboarding, pausa, reanudar) | 393×844 | 24 | `ok=true`, 0 pageerrors, 0 requestfailures |

Las capturas y reportes completos quedan en `work/iter26/web/{es,en}-{320,393}/`. En todas las
corridas `console` solo contiene el banner de Godot y avisos de `ReadPixels` del driver WebGL
provocados por las capturas; no hay errores de página ni fallos de red.

### Build y paquete (local, sin publicar)

`tools/build_release.ps1 -OutputRoot exports/iter26 -WorkRoot work/iter26/release`:

| Artefacto | Tamaño | SHA256 | Resultado |
|---|---|---|---|
| `exports/iter26/windows/MundoMomoi.exe` | 135.931.544 B (−4.743.224 B; −3,37 % vs baseline iter23) | `a0aaa8939c9d…f80d6` | exit 0 |
| `exports/iter26/web/` | 66.512.943 B en 9 archivos | — | exit 0 |

`checks.forbidden_clean=true` (sin `tmp/`, `tools/`, `CLAUDE.md`, `Jugar.cmd`, etc. dentro del
export). `tools/package_release.ps1 -ReleaseRoot exports/iter26 -Label iter26`:

| Paquete | Tamaño | SHA256 | Extracción |
|---|---|---|---|
| `mundo-momoi-web-iter26.zip` | 36.731.846 B | `d16c8b7ccb90…9986` | 16 archivos, 0 mismatches |
| `mundo-momoi-windows-iter26.zip` | 65.606.999 B | `12171d7a3ecf…410a7` | 8 archivos, 0 mismatches |

El paquete termina con `RESULT | PASS | release package`; `SHA256SUMS.txt` (9 entradas),
`MANIFEST.json` y `PACKAGES.json` quedan en `exports/iter26/`.

Procedencia: el export se generó desde el commit de código `5c0c80f` (R12). R13 solo agrega
documentación, el escenario de smoke, `tools/verify_all.ps1` y evidencia; nada de eso entra al
export (`forbidden_hits["res://tools/"]=0`). El `MANIFEST.json` registra 12 archivos tracked
sucios en el momento del build: los 11 artefactos de evidencia preexistentes de iteraciones
anteriores más `tools/verify_all.ps1`; no hay código de juego sucio y esos artefactos se
restauraron a `HEAD` antes del merge.

## 4. Reproducción

```powershell
pwsh -NoProfile -File tools\verify_all.ps1 -WorkRoot <work>\verify26
pwsh -NoProfile -File tools\run_native_suite.ps1 -Suite hud -WorkRoot <work>\native -EvidenceRes res://evidence/iteracion-26/release/native
pwsh -NoProfile -File tools\run_native_suite.ps1 -Suite performance -WorkRoot <work>\native -EvidenceRes res://evidence/iteracion-26/release/native
pwsh -NoProfile -File tools\run_native_suite.ps1 -Suite real_input -WorkRoot <work>\native
pwsh -NoProfile -File tools\build_release.ps1 -OutputRoot exports\iter26 -WorkRoot <work>\release
python tools\web_qa\serve_web.py --root exports\iter26\web --port 18726
node tools\web_qa\run_qa.mjs --url http://127.0.0.1:18726/ --scenario tools\web_qa\scenarios\web-flujo-es-320.json --outdir <work>\web\es-320 --node-dir <qa_node>
pwsh -NoProfile -File tools\package_release.ps1 -ReleaseRoot exports\iter26 -Label iter26 -WorkRoot <work>\package
```

## 5. Límites reales

- **Sin publicación.** No se subió nada a itch.io ni a Drive; la demo pública sigue en corte22.
  Publicar requiere credenciales y decisión humana.
- **Smoke web, no dispositivo físico.** Los escenarios corren en Chromium headless con viewport
  móvil emulado; no cubren Safari/iOS, GPU móvil real, gestos multitáctiles ni latencia de red.
- **Contraste asistivo, no certificación.** `high_contrast` refuerza el dibujo y los avisos, pero
  no sustituye una auditoría WCAG completa ni una revisión con usuarios.
- **Sin juicio de diversión.** La verificación mide contratos, regresiones y rendimiento; no
  acredita que el juego sea divertido ni equilibrado para todos los perfiles.
- **Ruido preexistente.** El árbol conserva cientos de archivos untracked de iteraciones previas
  (`evidence/iteracion-12..22`, `tmp/`, `.playwright-cli/`); no se tocaron. Los tracked sucios
  ajenos a esta iteración se restauraron a `HEAD` para dejar `main` limpio salvo untracked.
- **Evidencia nativa pesada.** `evidence/iteracion-26/release/native/` ocupa ~10,6 MB (PNG de
  capturas); se commitea por consistencia con iteración 24, no es necesaria para ejecutar.

## 6. Commits de la iteración

- `a14221f` — R0: roadmap ejecutable.
- `2b8797c` — R9: crítico elegible con tirada determinista y carta de escuadra.
- `1e86b9b` — R10: progresión de incursión hasta nivel 12.
- `c7fa428` — R11: onboarding de 3 pasos en la primera defensa.
- `5c0c80f` — R12: `high_contrast` con refuerzo visual de amenazas.
- Commit de cierre (R13): verificación, smoke, build/paquete, este índice y README.
