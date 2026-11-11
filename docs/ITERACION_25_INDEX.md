# Iteración 25 — Mejora continua: índice de cierre

Cierre: 2026-11-11. Rama: `codex/iter25-continuo` (base `main` `4bc2d6e`), integrada por
fast-forward en `main` al cerrar. Estado: R1–R7 completados y verificados; R8 ejecuta el cierre
(batería final, build/paquete refrescado y merge).
Nada se publicó en itch.io ni se subió a Drive: la publicación sigue siendo una acción externa de José.

## 1. Por qué existe esta iteración

La iteración 24 dejó el juego en `main` con 38 suites, 3 nativas y builds locales, pero con
pendientes concretos que no bloqueaban el desarrollo: ruido de `.import` en `git status`, paquete de
publicación sin armar, QA web sin cubrir 320×568 ni 844×393, performance sin gate automático, texto
de combate dibujado que se quedaba en español y dos defectos de pulido del refugio (320 y 1440).
El plan vive en `docs/ITERACION_25_ROADMAP.md`; este documento es el índice de resultados.

## 2. Entregas por ítem

| Ítem | Resultado | Documento | Test / herramienta | Evidencia |
|---|---|---|---|---|
| R1 · higiene `.import` | 300/300 `.import` en LF, sin ruido de git | — (nota en roadmap) | `git status` acotado | `evidence/iteracion-25/r1-import-hygiene.txt` |
| R2 · paquete de publicación | ZIPs web/Windows, SHA256 y extracción verificados, **sin subir** | `docs/ITERACION_25_PUBLICACION.md` | `tools/package_release.ps1` | `evidence/iteracion-25/release/` |
| R3 · QA web extendida | 4 escenarios nuevos: flujo ES 320 y 844, teclado y recarga | `docs/ITERACION_25_WEB_EXTENDIDO.md` | `tools/web_qa/run_qa.mjs` | `evidence/iteracion-25/web/` |
| R4 · performance | gate de 5 pasadas; 40 vivos p95 ≤ 12,72 ms; 60 vivos con varianza documentada | `docs/ITERACION_25_PERF.md` | `tools/verify_perf.ps1` | `evidence/iteracion-25/perf/` |
| R5 · i18n dibujado | 9 literales ES del combate por `L10nScript.t`; lint con sección D | `docs/ITERACION_25_I18N_RESIDUAL.md` | `iteration_24_i18n_lint` (44), `iteration_24_i18n_battleview` (71) | `evidence/iteracion-25/i18n/` |
| R6 · pulido UX | sheet 320 sin recorte y sobre el dock; Héroes sin cortar; jerarquía 1440 | — (nota en roadmap) | `iteration_24_ux` (93) | `evidence/iteracion-25/ux/` |
| R7 · entrega/docs | este índice, distribución, nota de continuidad y README | `docs/DISTRIBUCION.md`, `docs/ITERACION_24_INDEX.md` | `tools/verify_all.ps1` | `work/iter25/R7/verify2/summary.json` |
| R8 · cierre | batería final, build/paquete rehechos y fast-forward de `main` | este índice | `verify_all` (1.849), 3 nativas, QA web | `work/iter25/R8/` |

Commits: `9bba0fa`/`17f00b4` (R1), `f76b9eb` (R2), `cea847d` (R3), `25f8f3f` (R4),
`8f0b6a9`/`1676627` (R5), `aba22ec`/`baca02a` (R6). R7 agrega el commit documental.

## 3. Verificación

### Headless — 38 suites, 1.849 checks, PASS

`pwsh -File tools\verify_all.ps1 -WorkRoot <workdir>` (perfil aislado por suite; salida
`summary.json`). Comando exacto de la corrida de cierre:
`pwsh -NoProfile -File tools\verify_all.ps1 -WorkRoot ...\work\iter25\R7\verify2`.

| Suite | Checks | Resultado |
|---|---|---|
| `iteration_24_ux` | 93 (antes 84) | PASS |
| `iteration_24_i18n_lint` | 44 (antes 42) | PASS |
| `iteration_24_i18n_battleview` | 71 (antes 44) | PASS |
| `iteration_23_i18n` / `_content` / `_ui` | 60 / 261 / 45 | PASS |
| `iteration_17_armory` | 37 | PASS (contrato de ancho intacto) |
| Resto de la batería | — | PASS, 0 fallos |

Nota de método: `iteration_24_ux` debe correr con `MOMOI_TEST_APPDATA` **recién creado**. Con saves
acumulados, el check de fugas del armario sube a 470 nodos y da un falso positivo; no es una fuga
real del código.

### Web — 5 escenarios Playwright

| Escenario | Tamaño | Resultado |
|---|---|---|
| `probe-393` (smoke del paquete) | 393×844 | ok=true, 0/0, canvas correcto |
| `web-flujo-es-320` | 320×568 | ok=true, 0/0, 11 capturas |
| `web-flujo-es-844` | 844×393 | ok=true, 0/0, 11 capturas |
| `web-teclado-393` | 393×844 | ok=true: foco canvas, Tab→Defensa→Héroes, Enter/Escape |
| `web-reload-320` | 320×568 | ok=true: EN y dificultad persisten tras recargar |
| `web-battle-en-320` | 320×568 | ok=true: combate EN con "TREE"/"Watcher", sin ES |

### Performance — gate de 5 pasadas

`tools/verify_perf.ps1` corre `iteration_20_performance` en ventana nativa con perfil aislado y
falla si hay `problems`, filas faltantes o p95 > 16,6 ms con 40 vivos. Resultado: 5/5 PASS; 40 vivos
p95 9,94–12,72 ms (1440×900) y 9,49–10,95 ms (393×844); con 60 vivos apareció un pico aislado de
25,28 ms en 1 de 8 pasadas, con p50 y máximos también altos en esa pasada → no se optimiza y queda
documentado cómo repetirlo.

## 4. Paquete de publicación (local, sin subir)

| Paquete | Tamaño | SHA256 |
|---|---|---|
| `mundo-momoi-web-iter25.zip` | 36.715.913 B | `e91c8155…6f1b` |
| `mundo-momoi-windows-iter25.zip` | 65.591.139 B | `2c72c908…3279` |

`exports/iter25-release/` contiene además `SHA256SUMS.txt` (9 entradas), `MANIFEST.json` y
`PACKAGES.json`. La extracción coincide con el manifiesto (16 y 8 entradas) y `-VerifyOnly` recalcula
11 hashes PASS. El corte corresponde al build final `2b87395` (el paquete se rehízo en R8 para
incluir R5–R7); el smoke se repitió sobre ese build con `probe-393` y `web-battle-en-320`.

## 5. Cómo reproducir

```powershell
# Suites headless (perfil aislado por suite)
pwsh -NoProfile -File tools\verify_all.ps1 -WorkRoot C:\ruta\work\verify

# Nativo (ventana real, 3 suites)
pwsh -File tools\run_native_suite.ps1 -WorkRoot C:\ruta\work\native -Suite iteration_20_hud
pwsh -File tools\run_native_suite.ps1 -WorkRoot C:\ruta\work\native -Suite iteration_20_performance
pwsh -File tools\run_native_suite.ps1 -WorkRoot C:\ruta\work\native -Suite iteration_20_real_input

# Gate de performance (5 pasadas)
pwsh -File tools\verify_perf.ps1 -Passes 5 -WorkRoot C:\ruta\work\perf

# Build y empaquetado (sin publicar)
pwsh -File tools\build_release.ps1 -WorkRoot C:\ruta\work\release -OutputRoot C:\ruta\exports\iter25-release
pwsh -File tools\package_release.ps1 -ReleaseRoot C:\ruta\exports\iter25-release
pwsh -File tools\package_release.ps1 -ReleaseRoot C:\ruta\exports\iter25-release -VerifyOnly

# QA web
python tools\web_qa\serve_web.py C:\ruta\web 18725
node tools\web_qa\run_qa.mjs --url http://127.0.0.1:18725/ --scenario tools\web_qa\scenarios\web-flujo-es-320.json --outdir C:\ruta\qa
```

## 6. Decisiones y lecciones

- **`.import`:** `* text=auto` + `core.autocrlf` provocaba round-trip CRLF/LF aunque el blob fuera
  idéntico. `*.import -text` corta el ruido; Godot puede seguir reescribiendo el archivo sin que git
  lo marque.
- **i18n:** el catálogo ya estaba completo; lo que fallaba era el texto pintado con `draw_string`,
  que no pasa por `TranslationServer`. El lint ahora revisa **uso** de L10n en ventanas de dibujo,
  no solo la presencia de claves.
- **UX 320:** el sheet del árbol usaba `-160` en pantallas cortas mientras el resto usaba `-194`;
  el dock lo tapaba 32 px. Se unificó en `-196` y el contenido cierra sobre el pliegue.
- **Contratos:** ampliar el panel a 430 px en escritorio rompía `iteration_17_armory`; se revirtió y
  la jerarquía se logró con tipografía y espaciado, sin tocar el ancho.
- **Perfiles de test:** las suites que miden nodos o contenido deben correr con perfil vacío; los
  saves acumulados cambian el tamaño del armario.
- **`git status`:** acotarlo a rutas (`git status --porcelain -- <paths>`); los untracked históricos
  de `tmp/` tienen nombres larguísimos y ahogan la salida.

## 7. Límites y pendientes

- Publicación en itch.io: **bloqueada por credenciales**; el paquete y el checklist están listos.
- Dispositivo físico, audio real y playtest humano: no disponibles; la QA web es Chromium
  programático.
- El catálogo EN se mantiene a mano; el lint detecta huecos, no estilo de traducción.
- R8 ejecutado: batería final (38 suites + 3 nativas), build/paquete definitivo desde `2b87395` y
  fast-forward de `main`; el paquete final reemplaza al corte de R2 con los mismos nombres.
