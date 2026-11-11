# Iteración 24 — Plan de mejoras pendientes (2026-11-11)

Documento de coordinación para cerrar la deuda de la iteración 23 y dejar el proyecto en un estado
publicable para prueba: i18n verificable, build web reproducible, QA en navegador, UX/accesibilidad
al día y ritmo de combate legible. Cada frente tiene un agente dueño, un scope de escritura cerrado
y criterios de aceptación medibles. **Este documento no promete diversión ni aceptación humana**:
eso sigue siendo del equipo.

## 0. Estado de partida (verificado)

- Rama de trabajo: `codex/iter24-mejoras` (creada desde `main` en `a7d2fe4`, local = `origin/main`).
- Iteración 23 cerrada y pusheada: i18n ES/EN, dificultades, kits, botín, afinidades, ajustes
  persistentes, evidencia nativa y QA del test legacy.
- Verificación base: **35/35 suites headless PASS** (1.641 checks + arnés de presión 12 corridas)
  con `work/momoi_f6/verify_all.ps1`; **3/3 suites nativas PASS** (`iteration_20_hud` 60/60,
  `iteration_20_performance` 8/8 con `problems: []`, `iteration_20_real_input` PASS) con
  `work/momoi_f6/native/run_native_suite.ps1`.
- Build Windows de iteración 23: `exports/iteracion-23/windows/MundoMomoi.exe` (140.674.768 B).
- El build **incluye `res://tmp/profile22-*`** porque `export_presets.cfg` no excluye `tmp/`.
- `.import` de assets aparecen como modificados por reimport de Godot aunque `git diff` está vacío
  (ruido de fin de línea / reimport); no commitear y no “arreglar” a mano.

## 1. Inventario de deuda (con fuente)

| id | Deuda | Evidencia | Impacto | Dueño |
| --- | --- | --- | --- | --- |
| D1 | i18n sin lint: 622 mensajes UI + 79 entradas de contenido mantenidos a mano; los mensajes internos (errores) quedan en español; piezas legacy fuera de `items16` caen a fuente | `docs/ITERACION_23_KDR_I18N.md` §Límites | Regresiones silenciosas al agregar texto | `i18n-lint` |
| D2 | Export empaqueta `tmp/`, `output/`, `.playwright-cli/`, `CLAUDE.md`; build Windows de 140,7 MB; no hay scripts de build/verificación dentro del repo | `export_presets.cfg`; log `work/momoi_f6/export_final.log` | Build sucio, no reproducible | `release-ci` |
| D3 | Web sin QA: `exports/web` es del 20/10; no hay evidencia de i18n/juego en navegador ni viewports móviles | `exports/web` (38,5 MB, 20/10/2026); `docs/PUBLICACION_22_ITCH.md` | La versión web puede romperse sin detectarse | `web-qa` |
| D4 | UX/accesibilidad: P0 del corte 22 a verificar contra el estado actual; textos EN largos en 320/393; inventario en primer frame a 320; detalle/Equipar en móvil; foco/back/contraste; fugas de nodos al salir | `docs/ESTADO_HANDOFF_22.md`, `docs/CIERRE_22_OPENCODE.md`, `docs/ACEPTACION_22.md` | Alpha con fricción real en móvil | `ux-access` |
| D5 | Ritmo de combate: `empty_seconds` de 48–63 s en presión (huecos entre eventos); señalización de élites mejorable; telemetría de uso de poderes incompleta | `evidence/iteracion-23/native/...`; `docs/ITERACION_23_KDR_F1.md` | Sensación de “no pasa nada” entre oleadas | `combat-pacing` |
| D6 | Performance nativa de una sola pasada (p95 7,31–12,16 ms); sin criterio multipasada | `docs/ITERACION_23_KDR_NATIVE_EVIDENCE.md` §9 | No se puede afirmar estabilidad | `release-ci` |
| D7 | Runner de verificación y binarios de build viven fuera del repo; 3 suites nativas no están en la batería | `work/momoi_f6/verify_all.ps1` | Onboarding y CI manual | `release-ci` |
| D8 | README/index desactualizados (siguen hablando del corte 22 y de i18n como gap) | `README.md`, `docs/ITERACION_23_KDR_INDEX.md` | Confusión de estado | Lead |
| D9 | `.uid` nuevos sin trackear de forma inconsistente; convención de evidencia | `git status`; 41 `.uid` trackeados | Ruido de repo | Lead |

Fuera de alcance (declarado, no se finge): publicación en itch, subida a Drive, validación
en teléfono físico, juicio humano de diversión/belleza, reequilibrio a ciegas del combate base.

## 2. Frentes y agentes

### W1 — `i18n-lint` (dueño: agente `i18n-lint`)

Objetivo: garantizar por test que **todo texto visible** tiene traducción EN y que los textos
dinámicos usan el helper correcto.

- Crear `tests/iteration_24_i18n_lint.gd` (headless, sin Main obligatorio):
  - Recorre los literales usados en constructores de UI de `scripts/main.gd`,
    `scripts/refuge_ui.gd`, `scripts/run_hud.gd`, `scripts/battle_view.gd` (llamadas a
    `_label`, `_paragraph`, `_action_button`, `_button`, `set_text`, `tooltip_text`,
    `set_notice`, `show_banner`, textos de menús) y comprueba que, con idioma EN activo,
    cada literal visible tiene entrada en `data/locale/ui_en.json` o pasa por `L10n.t()`.
  - Comprueba que los campos visibles de contenido en `data/*.json` cubiertos por
    `content_en.json` siguen teniendo entrada y que `L10n.content_field` funciona para
    familias/habilidades/talentos/ataques.
  - Reporta un informe accionable (`work/iter24/i18n_lint/report.json`) con faltantes.
- Cerrar faltantes reales en `data/locale/ui_en.json` y `data/locale/content_en.json`.
- Documentar política: mensajes internos (push_error/assert) no se traducen; piezas legacy
  fuera de `items16` se documentan como fallback, o se añaden si son visibles.
- Scope de escritura: `data/locale/**`, `scripts/l10n.gd` (solo si es imprescindible),
  `tests/iteration_24_i18n_lint.gd`, `docs/ITERACION_24_I18N.md`, `work/iter24/i18n_lint/**`.
- Aceptación: lint PASS con 0 faltantes visibles; `iteration_23_i18n` 60,
  `iteration_23_i18n_content` 261, `iteration_23_i18n_ui` 45 PASS; `--check-only` OK.

### W2 — `release-ci` (dueño: agente `release-ci`)

Objetivo: build reproducible, limpio y verificable desde el repo.

- Arreglar `export_presets.cfg`: excluir `tmp/*`, `tmp/**`, `output/*`, `.playwright-cli/*`,
  `artifacts/*`, `CLAUDE.md` y cualquier archivo de trabajo; conservar lo necesario del juego.
- Crear `tools/build_release.ps1` (Windows + Web en `exports/iter24/{windows,web}`, con
  `--headless --export-release`, limpieza previa de la carpeta destino, manifiesto
  `MANIFEST.json` con versión/commit/sha256/tamaño) y `tools/verify_all.ps1` (batería headless
  del repo, perfil aislado por suite, resumen JSON; flag `-Native` para las 3 suites nativas
  usando el runner existente).
- Verificar que el paquete Windows ya no contiene `tmp/` (comparar tamaño antes/después y
  revisar log de export). Medir el ahorro.
- Ejecutar performance nativa **3 pasadas** de `iteration_20_performance` y reportar p95
  estable (mín/máx) y `problems` vacíos; documentar criterio de aceptación.
- Scope: `export_presets.cfg`, `tools/**`, `docs/ITERACION_24_RELEASE.md`,
  `evidence/iteracion-24/release/**`, `work/iter24/release/**`; `exports/` es gitignored.
- Aceptación: build Windows+Web exit 0, sin `tmp/`, tamaño Windows reducido (objetivo ≥20 MB),
  manifiesto generado, runner en repo PASS, 3 pasadas de performance documentadas.

### W3 — `web-qa` (dueño: agente `web-qa`; **bloqueado por el build web de W2**)

Objetivo: probar el build web real en navegador, en ES y EN, con viewports móviles.

- Servir `exports/iter24/web` localmente (Python `http.server`), abrir con Chromium/Playwright
  o Chrome headless (si no hay navegador disponible, documentarlo y hacer smoke HTTP).
- Probar: arranque sin errores de consola, idioma por defecto ES, cambio a EN, navegación por
  las 5 pantallas, Defender → combate, pausa, resultado, volver al refugio, recarga y
  persistencia de guardado/idioma.
- Viewports: 393×844, 320×568, 1440×900; rotación 844×393 si es posible.
- Capturas PNG en `evidence/iteracion-24/web/` con nombre `web-<lang>-<size>-<paso>.png` y
  `report.json` con pasos/estado/errores.
- Si aparece un bug concreto de web (no de diseño), arreglar solo `scripts/viewport_adapter.gd`
  o `project.godot` (mínimo) y avisar al Lead; no tocar main/refuge/battle.
- Scope: `tools/web_qa/**`, `docs/ITERACION_24_WEB.md`, `evidence/iteracion-24/web/**`,
  `scripts/viewport_adapter.gd`.
- Aceptación: informe con pasos verificados y capturas; 0 errores de consola bloqueantes; si hay
  fallos, lista priorizada con pasos de reproducción.

### W4 — `ux-access` (dueño: agente `ux-access`)

Objetivo: cerrar fricción real de refugio/HUD en móvil y accesibilidad de teclado.

- Capturar el estado actual en 320×568, 393×844, 1440×900 y 844×393, ES y EN (fixture visual),
  y auditar contra la lista P0 de `docs/ESTADO_HANDOFF_22.md` + `docs/CIERRE_22_OPENCODE.md`:
  ancho/clipping, primer frame con inventario, detalle/Equipar visible, retrato+stats, foco
  inicial, Escape/back, contraste, viñetas de nav.
- Corregir lo reproducible en `scripts/refuge_ui.gd`, `scripts/main.gd`, `scripts/run_hud.gd`
  (sin tocar `scripts/battle.gd` ni datos): layout dentro de pantalla, textos EN largos,
  targets ≥44 px, orden de foco y `ui_cancel`, avisos de fuga de nodos al salir.
- Crear `tests/iteration_24_ux.gd` (rects dentro de viewport en 320/393, foco inicial, back
  desde cada página, EN sin recorte básico) y capturas en `evidence/iteracion-24/ux/`.
- Scope: `scripts/refuge_ui.gd`, `scripts/main.gd`, `scripts/run_hud.gd`,
  `tests/iteration_24_ux.gd`, `docs/ITERACION_24_UX.md`, `evidence/iteracion-24/ux/**`.
- Aceptación: `iteration_21_refuge` 54, `iteration_22_refuge` 35, `iteration_23_hub` 71 PASS;
  nuevo test PASS; capturas ES/EN de los 4 tamaños; 0 fugas nuevas en el reporte de salida.

### W5 — `combat-pacing` (dueño: agente `combat-pacing`)

Objetivo: reducir el “no pasa nada” entre oleadas sin cambiar los contratos de combate ni el
balance de daño/HP acordado en F1.

- Medir con el arnés de presión el `empty_seconds`/`starvation_seconds` actual y el tiempo hasta
  el primer daño al árbol; identificar huecos en `data/scenarios/iteration_20_horde.json`.
- Rellenar huecos con eventos ligeros (swarm/threat) respetando capítulos, topes por rol y
  presupuesto (`data/balance/chapters.json`), o ajustar la cadencia de eventos; no tocar daño,
  HP, velocidad ni élites salvo que la validación F1 lo exija (documentar cada cambio).
- Añadir a la telemetría de `get_status()` (aditivo) el uso de poderes si falta
  (`skill_uses`, `emergency_uses`, `guardian_switches`) para legibilidad de presión; mantener
  contrato aditivo y suites existentes.
- Actualizar `tests/iteration_23_pressure.gd` para reportar `empty_seconds` con objetivo
  (p. ej. ≤20 s por corrida) sin relajar `afk` (≤1/3 victorias), `activos` (3/3) ni
  `first_tree_damage` (≥60 s en cap. 1).
- Scope: `data/scenarios/iteration_20_horde.json`, `scripts/battle.gd`,
  `tests/iteration_23_pressure.gd`, `docs/ITERACION_24_PACING.md`,
  `evidence/iteracion-24/pacing/**`.
- Aceptación: presión PASS con criterios F1 intactos y `empty_seconds` reducido (objetivo ≥50 %
  de reducción en el peor caso); `iteration_20_horde` 52, `iteration_20_combat` 115,
  `iteration_22_economy` 55 PASS.

### W0 — Lead (integración)

- Este plan, tablero de tareas, revisión de scope y verificación final.
- Integrar cambios de los 5 agentes, resolver conflictos, actualizar
  `docs/ITERACION_23_KDR_INDEX.md` (o crear `docs/ITERACION_24_INDEX.md`) y `README.md`.
- Verificación final: batería headless completa (`tools/verify_all.ps1`), 3 nativas, smoke del
  build web final, capturas clave.
- Commits por rutas explícitas en `codex/iter24-mejoras`. **No se hace merge/push sin pedido
  explícito del usuario**: se deja el branch revisado y se informa (la iteración 23 ya está en
  `origin/main`).

## 3. Orden, dependencias y conflictos

1. W1, W2, W4, W5 en paralelo (scopes disjuntos).
2. W3 espera a que W2 termine el build web (`exports/iter24/web`).
3. Lead integra al final; reconstruye el build final con el código integrado y re-verifica
   (los builds intermedios no son entregables).

Conflictos conocidos y regla:

- `scripts/battle.gd` solo lo escribe W5. `scripts/main.gd`, `refuge_ui.gd`, `run_hud.gd` solo W4.
- `data/locale/**` y `l10n.gd` solo W1. `export_presets.cfg` y `tools/**` solo W2/W3 (W3 solo
  `tools/web_qa/**`). `data/scenarios/iteration_20_horde.json` solo W5.
- Nadie toca `evidence/` fuera de su carpeta `evidence/iteracion-24/<frente>/`.
- Prohibido: `git add .`, `git reset`, `git stash`, commits, push, publicar, modificar perfiles
  reales de usuario, borrar evidencia existente, instalar plugins.
- Todo cambio de texto de jugador va en español en fuente y con entrada EN si es visible.

## 4. Entorno de trabajo común

- Godot: `C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe`.
- Tests por script: `--headless --path <repo> --script res://tests/<suite>.gd`.
- Los tests que instancian Main exigen `MOMOI_TEST_APPDATA` = `APPDATA` = ruta temporal absoluta
  distinta de la real (una por agente, bajo `work/iter24/<agente>/profile`).
- Logs y artefactos de trabajo: `C:\Users\jjmil\Documents\King dies rich KDR\work\iter24\<frente>\`.
- Estado: `work/iter24/<frente>_STATUS.json` (`{agent, task_id, status, started, finished,
  files_touched, tests, notes}`) y reporte al Lead ≤25 líneas.
- Repo: `C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi` (ramas y untracked preexistentes: no tocar).
- Reglas de Momoi: `AGENTS.md` del repo (identidad carbón/ámbar, no reabrir portabilidad, no
  publicar, conservar saves/historial, evidencia vs hipótesis, español).

## 5. Definición de terminado de la iteración

- [ ] W1/W2/W3/W4/W5 completados con su doc y evidencia propios.
- [ ] Batería headless del repo 35/35 + nuevos tests PASS.
- [ ] 3 suites nativas PASS (3 pasadas de performance documentadas).
- [ ] Build Windows sin `tmp/` (ahorro medido) y build web generado y probado en navegador.
- [ ] Capturas UX ES/EN en 320×568, 393×844, 1440×900 y evidencia web.
- [ ] Presión: AFK ≤1/3, activos 3/3, `first_tree_damage` ≥60 s, `empty_seconds` reducido.
- [ ] Docs de la iteración y README/index actualizados; límites declarados.
- [ ] Branch `codex/iter24-mejoras` con commits locales revisados; push/merge pendiente de
      confirmación del usuario.

## 6. Riesgos y mitigaciones

| Riesgo | Mitigación |
| --- | --- |
| Cinco escritores concurrentes | Scopes cerrados por archivo; el Lead revisa el diff integrado |
| Cambios de export rompen el juego | Exportar a carpeta nueva, ejecutar el exe y smoke test |
| QA web sin navegador | Documentar; usar Chrome/Playwright disponible; smoke HTTP como mínimo |
| Pacing altera balance F1 | Criterios de aceptación ejecutados antes de integrar; solo eventos ligeros |
| Tests con perfiles reales | Perfil temporal aislado obligatorio por agente |
| Ruido de `.import`/`.uid` | Excluir de commits; stage por rutas explícitas |
| Falsa sensación de cierre | Cada doc distingue implementado / verificado / pendiente humano |


## 7. Estado de ejecución y cierre (2026-11-11)

Todos los frentes W1–W6 se completaron con sus tests y evidencia. Resumen de lo entregado:

| Frente | Dueño | Entregables | Verificación |
|---|---|---|---|
| W1 i18n lint | `content-i18n` | `tests/iteration_24_i18n_lint.gd`, +27 mensajes, `docs/ITERACION_24_I18N.md` | lint 42 PASS; i18n 60/261/45 PASS |
| W2 release/CI | `native-evidence` | `tools/{build_release,verify_all,run_native_suite}.ps1`, `docs/ITERACION_24_RELEASE.md`, `evidence/iteracion-24/release/` | builds exit 0; forbidden_clean; 3 pasadas de performance; runner PASS |
| W3 web QA | `qa-fix` | `tools/web_qa/**`, `docs/ITERACION_24_WEB.md`, `evidence/iteracion-24/web/` | 5 escenarios ES/EN × 4 tamaños + recarga; 0 errores bloqueantes |
| W4 UX/accesibilidad | `ui-i18n` | `docs/ITERACION_24_UX.md`, `tests/iteration_24_ux.gd`, `evidence/iteracion-24/ux/` | ux 84 PASS + regresiones (21/22 refuge, hub, economy, i18n_ui, save, armory, forge) |
| W5 pacing | `gameplay-core` | `docs/ITERACION_24_PACING.md`, presión 12 corridas, telemetría nueva | empty máx 63,8 → 8,8 s; gates F1 intactos; presión PASS |
| W6 battle_view | `content-economy` | `docs/ITERACION_24_I18N_BATTLEVIEW.md`, test 44 | battleview 44 + lint 42 + i18n 60 PASS |
| W0 Lead | Lead | README, índice, plan, correcciones W3-01/W3-04, smoke final, cleanups y commit | batería 38/38 PASS (1.811 checks) + 3 nativas |

Desviaciones y límites declarados:

- El objetivo de ahorro ≥20 MB en Windows **no se alcanzó**: 4,76 MB (3,38 %), porque de los 81,6 MB de `tmp/` solo 4,76 MB eran recursos empaquetables. La causa está medida y documentada en `docs/ITERACION_24_RELEASE.md`; no se fuerza recorte de assets del juego.
- La QA web se hizo sobre el export de las 14:53 (sin W6). El build final se recompiló después de las correcciones y se verificó con smoke ES/EN 393×844 (W3-01/W3-04 corregidos y comprobados).
- Sigue fuera de alcance: publicar en itch, subir a Drive, dispositivo físico, juicio humano de diversión/belleza.
- No se hizo merge ni push: la rama `codex/iter24-mejoras` queda commiteada localmente y `main` no se toca sin pedido explícito.
