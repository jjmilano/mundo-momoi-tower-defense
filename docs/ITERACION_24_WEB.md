# Iteración 24 — QA del build web (W3)

Fecha: 2026-11-11 · Responsable: `qa-fix` (W3) · Tarea compartida: `task-13`
Repo: `C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi` (rama `codex/iter24-mejoras`, HEAD `a7d2fe4`)
Alcance: QA del export web real en navegador (ES/EN, 4 tamaños), sin tocar código de juego.

## 1. Build probado

| Dato | Valor |
|---|---|
| Build | `exports/iter24/web/index.html` (9 archivos, 66.493.259 B) |
| Generado | 2026-11-11 14:53:26 -03:00 (`exports/iter24/MANIFEST.json` → `generated_at`) |
| Commit | `a7d2fe4215fa7722383cf14fe024af5e5bd1cd24` — *docs: record iteration 23 F6 localization, QA and native evidence* |
| `MANIFEST.json` sha256 | `56f402e83e4e86fd828153df7e7a290bf0f8946fd39cff0cae95d501eaa30d5c` |
| `index.pck` sha256 | `449d8fb499cd0094092482a95a127ccc89b477e1d48b1af38963a3ad020d454d` |
| `index.wasm` sha256 | `fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0` |
| `index.html` sha256 | `126da97362950ca718cb3095ca81e0e84b96bde288edb599eb67346aace09022` |
| tracked_dirty_count | 32 (el export incluye cambios sin commitear de `main.gd`, `battle.gd`, `refuge_ui.gd`, `ui_en.json`, `iteration_20_horde.json`, `.import`, etc.) |

> **Alcance del build:** este export **no** incluye el cambio de `scripts/battle_view.gd` de W6 (mtime 15:01) ni los últimos retoques de `data/locale/ui_en.json` (mtime 15:03), posteriores al build de las 14:53. El Lead recompilará el build final con W6 y hará el smoke de cierre; esta QA valida el flujo y la UI web del build de 14:53.

## 2. Entorno y método

- Windows 11, Godot 4.7.2 (export web single-threaded, `GODOT_THREADS_ENABLED=false`).
- Navegador: Chromium de Playwright `chromium-1248` (`C:\Users\jjmil\AppData\Local\ms-playwright\chromium-1248\chrome-win64\chrome.exe`) en **headless**, WebGL2 vía SwiftShader (`--enable-unsafe-swiftshader --use-angle=swiftshader`), `--mute-audio`, perfil de navegador nuevo por corrida (sin perfiles reales).
- Automatización: Playwright (Node v22.23.2, `playwright-core@1.65.0` instalado fuera del repo en `work\iter24\web\qa_node`) + runner propio.
- Servidor: `tools/web_qa/serve_web.py` (Python stdlib) en `http://127.0.0.1:18724/`, MIME `.wasm`, headers COOP/COEP, sin caché.
- Verificado en runtime: canvas 1:1 con CSS (`viewport_adapter` fija `content_scale_size` al viewport), `crossOriginIsolated=true`, Godot carga en ~2 s.

### Harness reusable (en repo)

| Archivo | Rol |
|---|---|
| `tools/web_qa/serve_web.py` | Servidor estático para builds Godot web (wasm/pck, COOP/COEP). |
| `tools/web_qa/run_qa.mjs` | Runner de escenarios JSON sobre Playwright; capturas + reporte con consola/errores; pasos `click`, `key`, `pixel`, `click_if_pixel`, `wait_pixel`, `repeat`, `wait_actions` (piloteo manual), `reload`, etc. |
| `tools/web_qa/scenarios/*.json` | Escenarios ES/EN por viewport, recarga/persistencia y sondeos. |
| `tools/web_qa/collect_report.py` | Consolida `*.report.json` + `MANIFEST.json` en `evidence/iteracion-24/web/report.json` (cobertura, errores bloqueantes, hashes). |
| `tools/web_qa/README.md` | Uso, formato de escenario y comandos. |

Comandos usados (perfil aislado, sin tocar perfiles reales):

```powershell
# servidor (job dedicado)
python tools/web_qa/serve_web.py --root exports/iter24/web --port 18724

# escenario
$env:QA_NODE_DIR='C:\Users\jjmil\Documents\King dies rich KDR\work\iter24\web\qa_node'
node tools/web_qa/run_qa.mjs --url http://127.0.0.1:18724/ `
  --scenario tools/web_qa/scenarios/web-flujo-393.json --outdir <dir>

# consolidado
python tools/web_qa/collect_report.py <dirs> --build-dir exports/iter24 `
  --findings work/iter24/web/findings.json --out evidence/iteracion-24/web/report.json
```

## 3. Matriz de cobertura

| Comprobación | 393×844 | 320×568 | 844×393 (landscape) | 1440×900 |
|---|---|---|---|---|
| Arranque sin errores bloqueantes, ES por defecto | ✅ | ✅ | ✅ | ✅ |
| 5 pantallas ES: Defensa, Héroes, Armería, Códice, Árbol | ✅ | ✅ | ✅ | ✅ |
| Ajustes (menú) abre; fila Idioma cambia a EN | ✅ | ✅ | ✅ | ✅ |
| 5 pantallas EN (persistente en el save) | ✅ | ✅ | ✅ | ✅ |
| Defender → combate (HUD, poderes, árbol) | ✅ | ✅ | ✅ | ✅ |
| Pausa (botón «II») y reanudar | ✅ | ✅ | ✅ | ✅ |
| Overlay «ELEGÍ UNA MEJORA» detectado y omitido (combate continúa) | ✅ | ✅ | ✅ | ✅ |
| Resultado natural (derrota/victoria) → «Volver al refugio» | ✅ (derrota, 393) | — | — | — |
| Recarga de página + persistencia de idioma/guardado | ✅ (393) | — | — | — |

**No probado en esta pasada (declarado explícitamente):**

- **Audio:** no verificado (Chromium headless con `--mute-audio`); el botón «Sonido: sí/no» se ve y responde visualmente, pero no se validó salida de audio.
- **Táctil real:** los taps son clics de mouse con viewport `isMobile/hasTouch`; no se probó en dispositivo físico ni con eventos táctiles reales.
- **Rotación dinámica:** los tamaños se fijaron al abrir la página; no se validó rotar el dispositivo a mitad de sesión.
- **Navegadores/dispositivos reales:** solo Chromium headless + SwiftShader (sin GPU real); falta Safari/iOS, Firefox y móviles reales.
- **Build final:** el smoke sobre el build recompilado con W6 + `ui_en.json` definitivo queda para el Lead.
- **Persistencia entre navegadores/perfiles y exportar/importar progreso en web:** no verificados (solo persistencia tras recarga en el mismo perfil).
- **Performance/FPS y streaming de assets:** no medidos (headless software).

## 4. Resultados funcionales

### 4.1 Flujos principal (5 pantallas, idioma y combate)

Todos los escenarios terminaron `ok=true` sin pasos fallidos:

| Escenario | Pasos | Capturas | Errores de página | Requests fallidos |
|---|---|---|---|---|
| `web-flujo-completo-es-en-393x844` | 1349 | 19 | 0 | 0 |
| `web-flujo-es-en-320x568` | 67 | 18 | 0 | 1 (`index.pck` ERR_ABORTED, no bloqueante) |
| `web-flujo-es-en-844x393` | 67 | 18 | 0 | 0 |
| `web-flujo-es-en-1440x900` | 67 | 18 | 0 | 0 |
| `web-reload-persistencia-393x844` | 18 | 4 | 0 | 0 |

Consola en todas las corridas: solo los banners de Godot («Godot Engine v4.7.2…», «OpenGL API … WebGL 2.0 … Compatibility», «Build configuration: Emscripten 4.0.20, single-threaded»), el banner WebGL y 4 warnings benignos `GPU stall due to ReadPixels` de SwiftShader. **0 errores de consola bloqueantes, 0 pageerrors.**

### 4.2 Resultado y vuelta al refugio (393×844, EN)

Secuencia verificada: Defender → combate → pausa → reanudar → omisión de mejoras → derrota natural → resultado → «Back to the refuge» → hub.

- Resultado observado: «THE TREE FELL» · Santuario del Claro · 96 amenazas vencidas · 02:21 · árbol al 0% · «Progress kept · +4 light» · botones «Defend again» / «Back to the refuge» / «View breakdown» / «View build».
- Tras «Back to the refuge», el hub muestra 34 luz (antes 30) y ya no aparece el tip (se guardó su descarte): evidencia de guardado de la corrida y de la UI de regreso.
- Capturas: `web-en-393x844-{13-battle,16-after-combat,17-result,18-hub-after-result}.png`.

### 4.3 Recarga y persistencia (393×844)

1. Arranque en ES, se descarta el tip, Ajustes → Idioma → EN.
2. `location.reload()` y espera de reinicio del engine.
3. Tras la recarga: UI en **EN**, sin tip de nuevo, «30 light AVAILABLE», mismos héroes/estado → el idioma, el descarte del tip y el guardado persisten (IndexedDB del build web).
4. Capturas: `web-es-393x844-00-before-reload.png`, `web-en-393x844-01-before-reload.png`, `web-en-393x844-02-after-reload.png`, `web-en-393x844-03-after-reload-defense.png`.

## 5. Hallazgos priorizados

| ID | Severidad | Estado | Hallazgo |
|---|---|---|---|
| W3-01 | **Media** | Abierto (reportado) | La flecha «→» (U+2192) se dibuja como tofu (▯) en el build web, en ES y EN (tip del refugio y textos localizados). En nativo se ve correcta: falta de fallback de fuente en web. Los literales están en `scripts/refuge_ui.gd` (8), `data/locale/ui_en.json` (10) y `scripts/main.gd` (1). Fix fuera del scope de W3; sugerencia: reemplazar por «›» o agregar fallback en el theme. |
| W3-02 | Info | Mitigado en harness | El overlay «ELEGÍ UNA MEJORA» congela el combate hasta elegir/omitir; el harness lo detecta por píxeles y omite, permitiendo llegar al resultado. |
| W3-03 | Info | Informado | Build probado de las 14:53; no incluye W6 en `battle_view.gd` ni retoques de `ui_en.json` de las 15:03. El Lead recompilará y hará el smoke final. |
| W3-04 | Baja | Abierto (reportado, dueño W1) | El overlay de mejora en EN mezcla español: «NIVEL 2 · ELEGÍ UNA MEJORA», «Omitir mejora», «RANGO · …», «ALCANCE · Solo este guardián». Cadenas en `scripts/upgrade_choice_panel.gd`, sin pasar por `L10nScript`. |
| W3-05 | Info | No bloqueante | Un `requestfailure` `index.pck` ERR_ABORTED en la corrida 320×568; el juego cargó y completó los 67 pasos sin errores. |

No hay fallos bloqueantes de carga, navegación, idioma ni combate en ninguno de los 4 tamaños.

## 6. Evidencia

Raíz: `evidence/iteracion-24/web/`

```
report.json                     # consolidado: build+hashes, resumen, cobertura, escenarios, hallazgos
reports/                        # reportes crudos del harness (uno por escenario) + batch log
es/393x844/  en/393x844/        # capturas ES/EN (incluye flujo completo y recarga)
es/320x568/  en/320x568/
es/844x393/  en/844x393/
es/1440x900/ en/1440x900/
hallazgos/                      # crops de confirmación del tofu de «→»
```

Nombres de captura: `web-<lang>-<size>-<paso>.png` (00–06 pantallas ES + Ajustes, 07–12 pantallas EN, 13–15 combate/pausa/reanudar, 16–18 overlay/resultado/hub).

## 7. Límites y siguientes pasos

- Recompilar el build final (W6 + `ui_en.json` final) y repetir al menos el smoke ES/EN 393×844 + 1440×900; los escenarios y coords quedan versionados en `tools/web_qa/scenarios/`.
- W3-01 y W3-04 requieren cambios de código/fuentes fuera del scope autorizado de W3; quedan para W1/W4 o para una iteración de pulido.
- Para audio y táctil real hace falta correr en navegador con sonido y dispositivo/emulación táctil real.


## 8. Correcciones post-QA y smoke del build final (Lead, 2026-11-11)

Los dos hallazgos accionables de la QA se corrigieron después de cerrar W3, dentro del alcance del Lead:

- **W3-01 (tofu de «→») — corregido.** Se reemplazó U+2192 por U+00BB (`»`), presente en Atkinson Hyperlegible y Pixelify Sans (verificado con cobertura de glifos de los dos .ttf): 9 ocurrencias en `scripts/refuge_ui.gd` (8) y `scripts/main.gd` (1), y las claves/valores del catálogo `data/locale/ui_en.json`. El allowlist de formatos idénticos del lint se actualizó a `»`. Verificación: no queda U+2192 en `scripts/` ni `data/locale/`, y en el build web final el tip del refugio se dibuja «Armory » Gear » Safe scrap.» (captura `final-smoke/w3fix-02-hub-en.png`).
- **W3-04 (overlay de mejora en español con EN) — corregido.** `scripts/upgrade_choice_panel.gd` ahora usa `L10nScript.t()` para títulos, subtítulos, botón de omitir, prefijos (`FOR ·`, `RANK ·`, `REACH ·`), rangos y tooltip, y `L10nScript.content("run_upgrades", …)` para nombre/efecto de cada opción; el catálogo EN cubre los textos nuevos y los nombres de destinatarios (`Tree`, `Squad`, `Equipped charm`, etc.). Verificación en el build final: overlay completo en EN («LEVEL 2 · CHOOSE AN UPGRADE», «FOR · Watcher», «RANK · 0 to 1/2», «REACH · This guardian only», «Skip upgrade») en `final-smoke/w3fix-04-choice-en.png`.
- Catálogo UI: 648 → **667 mensajes** (+19). Lint 42 PASS; `iteration_23_i18n` 60, `iteration_23_i18n_content` 261, `iteration_23_i18n_ui` 45, `iteration_24_i18n_battleview` 44 y `iteration_24_ux` 84 PASS.
- **Build final recompilado** el 2026-11-11 16:06:29 -03:00 con W6 + estas correcciones: Windows 135.913.648 B (`sha256 ee1061b5…`), Web 66.495.051 B en 9 archivos (`index.html sha256 9ffb2b03…`, `index.pck sha256 d53b1005…`, `index.wasm` sin cambios). Manifiesto: `exports/iter24/MANIFEST.json` (gitignored).
  - Nota: ese manifiesto registra el commit `a7d2fe4` con árbol sucio porque la iteración 24 todavía no estaba commiteada. Al commitear se recompila y se actualiza el manifiesto para dejar la procedencia limpia (ver `docs/ITERACION_24_INDEX.md`).
- **Smoke final en navegador** (Chromium 1248 headless, `tools/web_qa/serve_web.py` en el puerto 18725, escenario `w3fix-smoke-final-en-393.json`, `ok=true`, 0 `pageerrors`, 0 `requestfailures`): hub ES con tip y dificultad → Ajustes → English → hub EN («Glade Refuge», «Defend», «Armory » Gear » Safe scrap.») → Defensa → Defender → combate EN → overlay de mejora EN (detección por píxeles) → «Skip upgrade» → combate. Evidencia: `evidence/iteracion-24/web/final-smoke/` (6 PNG + reporte + log).
- Sigue sin probarse (límite declarado): audio real, táctil real, Safari/Firefox y rotación dinámica.

**Estado de los hallazgos:** W3-01 y W3-04 corregidos y verificados; W3-02/W3-03/W3-05 informativos, sin acción.
