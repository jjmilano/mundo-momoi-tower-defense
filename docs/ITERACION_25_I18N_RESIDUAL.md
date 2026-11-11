# Iteración 25 · R5 — i18n residual de HUD y campo

Estado: **completado** (commit `8f0b6a9`, build web `8f0b6a9`).
Objetivo: que ningún texto visible del HUD ni del combate quede en español cuando el juego está
en inglés, y que el lint detecte esa clase de regresión en el futuro.

## Criterio y resultado

| Criterio del roadmap | Resultado |
| --- | --- |
| Auditar `run_hud.gd`, `battle_view.gd`, `upgrade_choice_panel.gd` | 5 scripts escaneados por el lint (se sumó `upgrade_choice_panel.gd`), revisión manual de los `draw_string` y de los textos compuestos |
| Corregir los literales que no pasaban por `L10n` | 9 literales corregidos en `battle_view.gd` (avisos de encuentro, feedback de combate, tamaño de fuente y aviso de fuera de alcance) |
| Ampliar `iteration_24_i18n_lint` | nueva sección D (`draw_string` y bloques `labels`), 44 checks |
| Suites i18n PASS (60/261/45/44) | PASS 60/261/45/**71**/44 (la suite de battle_view creció de 44 a 71) |
| Sin sobrescrituras ES en modo EN en captura de combate | `web-battle-en-320` ok=true, 0 pageerrors, 0 requestfailures; captura verificada a ojo |
| Doc | este archivo |

## Cómo traduce el juego (contexto)

`scripts/l10n.gd` instala un catálogo (`data/locale/ui_en.json`, 667 mensajes) en
`TranslationServer` y auto-traduce **todos los `Control`** cuyo texto coincida con una clave.
Por eso los literales estáticos de `Label`/`Button`/`tooltip_text` solo necesitan estar en el
catálogo; el lint los valida desde la sección C.

En cambio, lo que se pinta con `draw_string` (combate, avisos flotantes, tarjetas dibujadas) **no**
pasa por `TranslationServer`: cada cadena tiene que envolverse a mano en `L10nScript.t(...)`.
Ese era el hueco real de R5.

## Hallazgos y correcciones

Todos en `scripts/battle_view.gd`:

| Línea | Texto | Síntoma en EN | Corrección |
| --- | --- | --- | --- |
| 752-755 | `JEFE · FASE 2`, `RESISTE · CONTROL REDUCIDO`, `JEFE DERROTADO`, `BOTÍN TEMPORAL · RECOGIDO` | avisos de encuentro en español (se dibujan como texto flotante) | `L10nScript.t(...)` en cada `encounter_toast` |
| 771 | `RETIRADA` / `GUARDIA LISTA` | etiquetas de feedback del campo en español (`draw_string` en 886-887) | `L10nScript.t(...)` en ambos lados del ternario |
| 779 | `¡COMBO!` / `CORTADO` | ídem | `L10nScript.t(...)` en ambos lados del ternario |
| 885 | comparación `str(item.text) in ["¡COMBO!", "CORTADO"]` | en EN el texto traducido ya no coincidía y el combo perdía el tamaño de fuente grande (18 px → 16 px) | comparar contra `L10nScript.t("¡COMBO!")`/`L10nScript.t("CORTADO")` |
| 1863 | `FUERA DE ALCANCE` | aviso de objetivo fuera de alcance en español | `L10nScript.t("FUERA DE ALCANCE")` |

Ya estaban bien y se confirmaron durante la auditoría:

- `battle_view.gd:893 _cardinal_label` usa `t("N"/"E"/"S"/"O")`.
- `battle_view.gd:897 _wall_caption` usa `L10nScript.t(" BRECHA")` y la clave existe en el catálogo
  (" BREACH"); igual el nombre de jefe (1390-1394) pasa por `L10nScript.content("enemies", ...)`.
- `_intent_caption` recibe `L10nScript.t("RECHAZO LISTO")` o el patrón de ataque ya traducido por
  `content_field(...)`.
- `upgrade_choice_panel.gd` (453 líneas) está 100 % por `L10nScript.t`: título, nivel, destinatario,
  addons (`Espinas`/`Escarcha`), rango y botón de omisión. Se agregó al lint para que no se degrade.
- `run_hud.gd` no usa `draw_string`: todo es `Control` y se auto-traduce con el catálogo
  (por ejemplo `run_hud.gd:387` "R · Emergencia del árbol" → "R · Tree emergency").

## Lint ampliado (`tests/iteration_24_i18n_lint.gd`)

Nueva sección **D · texto dibujado**. Recorre líneas de los 5 scripts y:

1. Tras cada `draw_string(` toma una ventana de líneas hasta el cierre de la llamada.
2. En cada `"text":` de un bloque `labels` toma la ventana hasta `, "color"`.
3. Borra las llamadas `L10nScript.(t|content|content_field)(...)` y las comparaciones
   `== "..."`/`!= "..."` (esas cadenas no se muestran).
4. Extrae los literales restantes y, si `_is_visible_text` los considera visibles, los reporta en
   `drawn_literals.missing`.

El reporte suma `drawn_literals {windows, missing}`; el check exige `windows > 15` y
`missing` vacío. Total: **44 checks**, 17 ventanas dibujadas, 221 literales de `L10n.t`, 869 textos
visibles revisados (342 candidatos), 153 campos de contenido, 667 mensajes de catálogo.

Verificación negativa (para probar que la regla no es decorativa): se reintrodujo a propósito el
ternario crudo en `battle_view.gd:779` y el lint falló con

```
RESULT | FAIL | 44 iteration 24 i18n lint checks
missing: ["scripts/battle_view.gd:779 ¡COMBO!", "scripts/battle_view.gd:779 CORTADO"]
```

El archivo se restauró desde un backup del workdir y el lint volvió a PASS.

## Suites ejecutadas

Perfil aislado `...\work\iter25\R5\profile`, Godot 4.7.2 stable, todas exit 0:

| Suite | Checks | Resultado |
| --- | --- | --- |
| `iteration_23_i18n` | 60 | PASS |
| `iteration_23_i18n_content` | 261 | PASS |
| `iteration_23_i18n_ui` | 45 | PASS |
| `iteration_24_i18n_battleview` | 71 (antes 44) | PASS |
| `iteration_24_i18n_lint` | 44 (antes 42) | PASS |

La suite de battle_view ahora comprueba, en EN, el texto real de `_feedback` para los 8 tipos
(`RETREAT`, `GUARD READY`, `COMBO!`, `CUT`, `BOSS · PHASE 2`, `RESISTS · CONTROL REDUCED`,
`BOSS DEFEATED`, `TEMPORARY LOOT · COLLECTED`), los 9 pares del catálogo y que las líneas de
`battle_view.gd` contengan `L10nScript.t(...)` y no los literales crudos.

## Captura EN

Build web desde árbol limpio `8f0b6a9`:
`build_release.ps1 -SkipWindows` → PASS, 66.495.307 B en 9 archivos, 17,9 s.

Escenario `tools/web_qa/scenarios/web-battle-en-320.json` (320×568 móvil): hub ES → ajustes →
idioma EN → hub EN → Defender → combate EN. Reporte
`evidence/iteracion-25/i18n/battle-en-320.report.json`: `ok=true`, 0 `pageerrors`,
0 `requestfailures`, canvas 320×568.

Verificado a ojo en las capturas:

- Hub EN: "Glade Refuge", "30 light available", "Defeat the Root Guardian", "Got it", Difficulty
  Calm/Standard/Siege, "Sanctuaries", "CHOSEN", "Squad 2/3", "Defend", nav
  Defense/Heroes/Armory/Codex/Tree.
- Combate EN: "TREE" (no "ÁRBOL"), "01/03 · 02:55", "L1 · 1/16", guardián "Watcher", "R 1/2",
  sin restos en español.

## Evidencia

`evidence/iteracion-25/i18n/`:

- 6 capturas: `battle-en-320-es-320x568-00-hub.png`, `...-01-ajustes.png`,
  `...-en-320x568-02-ajustes-en.png`, `...-03-hub-en.png`, `...-04-combate-en.png`,
  `...-05-combate-en-tarde.png`.
- `battle-en-320.report.json`, `i18n-lint-report.json`, `web-build-manifest.json`,
  `suite-results.txt`.

## Reproducción

```powershell
$env:APPDATA = $env:MOMOI_TEST_APPDATA = '<workdir>\profile'
& $godot --headless --path '<repo>' --script res://tests/iteration_24_i18n_lint.gd
& $godot --headless --path '<repo>' --script res://tests/iteration_24_i18n_battleview.gd

pwsh -NoProfile -File tools/build_release.ps1 -WorkRoot '<workdir>\build' -OutputRoot '<workdir>\web' -SkipWindows
& $python tools/web_qa/serve_web.py --root '<workdir>\web\web' --port 0
node tools/web_qa/run_qa.mjs --url <url impresa> --scenario tools/web_qa/scenarios/web-battle-en-320.json --outdir '<workdir>\qa\battle-en' --browser-exe '<chromium>'
```

## Limitaciones

- El lint es de una sola línea/ventana acotada: no sigue variables ni valores de diccionarios
  construidos en varias líneas. Cubre las rutas reales de HUD/campo que usa la iteración.
- `_is_visible_text` es una heurística: prefiere no marcar literales neutros (números, unidades,
  identificadores) antes que dar falsos positivos.
- `scripts/tree_preview.gd` dibuja "PROTOTIPO"/"ÁRBOL CENTRAL", pero no está referenciado por ningún
  script ni escena: código muerto, fuera del alcance de R5.
- Los `.uid` que Godot genera para tests nuevos quedaron untracked (el repo ya tiene 41 tracked y
  53 untracked históricos); no se commitean y no afectan el criterio de árbol tracked limpio.
