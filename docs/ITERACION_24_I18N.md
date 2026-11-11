# Iteración 24 · W1 — Política de i18n ES/EN

Documento de referencia del frente **W1 (i18n lint)**. El español sigue siendo la fuente y
no se reescribe: el inglés se aplica como overlay desde dos catálogos versionados.

## 1. Cómo se aplica el inglés

1. **Controls estáticos** (Label, Button, RichTextLabel, etc.): el árbol tiene
   `internationalization/rendering/root_node_auto_translate` activo y `L10n.install("en")`
   registra una `Translation` construida desde `data/locale/ui_en.json`. La clave es el
   **texto fuente exacto** que el Control guarda en `text`/`tooltip_text`.
2. **Textos dinámicos** (formatos, concatenaciones): pasan por `L10n.t(fuente) % args`.
3. **Contenido de datos** (nombres/descripciones de ítems, héroes, gemas, mejoras, oleadas…):
   `L10n.content(kind, id, field, fuente)` y, para campos anidados,
   `L10n.content_field(kind, id, field, nested_id, fuente)` contra
   `data/locale/content_en.json`.

Si falta una entrada, el juego cae a la fuente española en silencio; por eso el lint y las
suites de la iteración 23 comparan contra la fuente para detectar huecos.

## 2. Catálogo de UI — `data/locale/ui_en.json`

- Forma: `{"locale":"en","messages":{<fuente ES>:<EN>},"schema_version":1,"source_locale":"es"}`.
- **649 mensajes** tras W1 (622 al empezar la iteración).
- La clave debe coincidir **exactamente** con el literal fuente: mayúsculas, espacios,
  puntuación y especificadores (`%s`, `%d`, `%d%%`, …). Si cambia el texto español hay que
  actualizar la clave.
- El valor debe conservar la **misma cantidad y orden de especificadores** que la clave.
- Sin diacríticos españoles en el valor EN.
- Traducciones idénticas al español solo si están en la allowlist documentada del lint
  (formatos neutros, siglas y préstamos como `Ritual`).
- Formato del archivo: JSON con indentación de 2 espacios, claves ordenadas, LF y salto
  final. Respetarlo evita diffs espurios.

## 3. Catálogo de contenido — `data/locale/content_en.json`

- Forma: `{"schema_version":1,"locale":"en","source_locale":"es","entries":{…}}`.
- **14 secciones / 79 entradas / 153 campos** verificados: `items16`,
  `items16_families`, `items16_legacy_presets`, `gems`, `gems_families`, `units`,
  `units_addons`, `enemies`, `run_upgrades`, `tree_progress16`, `equipment`,
  `forge_reforge`, `waves`, `chapters`.
- Campos anidados (via `content_field`): `items16_families.labels`/`descriptions` por
  umbral (`"2"`, `"4"`, `"6"`), `units.skills`/`skill_descriptions` por `ability_id`,
  `units.talents`/`talent_descriptions` por id de talento (`precision`, `volley`, `roots`,
  `burst`, `shield`, `repair`) y `enemies.attacks` por id de ataque de jefe.
- Los JSON de `data/*.json` **no se tocan**: siguen en español y son la fuente.

## 4. Lint — `tests/iteration_24_i18n_lint.gd`

Test estático (headless, sin instanciar `Main`) que lee los scripts de UI como texto:

- **A. Catálogo de UI**: JSON válido, `locale`/`schema_version`/`source_locale`, validez para
  `L10n`, recuento, sin claves/valores vacíos, sin diacríticos ES en EN, paridad de
  especificadores de formato y traducciones idénticas solo en allowlist.
- **B. `L10n.t("…")`**: todo literal ruteado por `t()` en `main.gd`, `refuge_ui.gd`,
  `run_hud.gd` y `battle_view.gd` debe existir en el catálogo y traducir distinto.
- **C. Textos estáticos visibles**: primer argumento literal de `_label`, `_paragraph`,
  `_button`, `_action_button`, `_compact_button`, `_round_button`, `set_notice`,
  `show_banner`, `show_hub`, `_refresh_hub`, `_intent_caption`, `draw_string`, y literales de
  asignaciones `.text`/`.tooltip_text` y `var …: String = …`. Se saltan los literales
  neutrales de idioma, identificadores y fragmentos concatenados (comilla seguida de `+`).
- **D. Contenido**: cobertura de todos los campos anteriores, `content_field` incluido,
  fallback ES y `content_entry` vacío para ids desconocidos.
- **E. Reporte accionable** en JSON con faltantes y su `archivo:línea`.

Ejecución (desde la raíz del repo):

```powershell
$env:MOMOI_TEST_APPDATA = "C:\Users\jjmil\Documents\King dies rich KDR\work\iter24\i18n_lint\profile"
$env:APPDATA = $env:MOMOI_TEST_APPDATA
$env:MOMOI_I18N_LINT_REPORT = "C:\Users\jjmil\Documents\King dies rich KDR\work\iter24\i18n_lint\report.json"
& "C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe" `
  --headless --path "C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi" `
  --script res://tests/iteration_24_i18n_lint.gd
```

- `MOMOI_I18N_LINT_REPORT` es opcional; por defecto escribe
  `user://i18n_lint_report.json`. El reporte incluye `status`, `checks`, `failures`,
  `ui.format_mismatches`, `t_literals.missing`, `visible_literals.missing` y
  `content.missing`.
- Si hay faltantes, el proceso termina con código 1. Para corregir: añadir la entrada EN
  exacta a `ui_en.json` (texto estático) o rutear el texto por `L10n.t()` (dinámico); para
  contenido, añadir el campo a `content_en.json`.
- Estado actual: **PASS · 42 checks · 0 faltantes**, con 862 literales revisados, 333
  candidatos a traducción, 175 literales de `t()` y 153 campos de contenido.

## 5. Política de exclusiones

No se traducen (y el lint no los exige):

- **Mensajes internos**: `push_error`, `push_warning`, `assert`, `print` y líneas de
  diagnóstico (`INFO`, `REPORT`, `SKIP`, `CAPTURE`). No los ve el jugador.
- **Identificadores y claves de datos**: ids, nombres de nodo/clase, rutas `res://`,
  claves de JSON y valores usados como clave lógica. Se traduce el valor visible, nunca el
  identificador.
- **Metadatos de desarrollo** en los JSON: `source`, `notes`, `applies_to`, `timing_note`,
  `balance_note` y descripciones marcadas como legacy.
- **Fixtures de benchmark/QA**: `data/scenarios/*.json` son datos de prueba (sus nombres de
  fase se muestran en previews y benchmarks, no son contenido de juego). Quedan fuera del
  catálogo de contenido; si se promueven a contenido real, se añaden como sección nueva.
- **Literales neutrales de idioma**: solo especificadores/puntuación (`"%s · %s"`,
  `"%d / %d"`), unidades y teclas (`R · %ds`, `%.1f s`), identificadores en minúscula y la
  allowlist `{F, R, SOS, II, >, ?, <, E, S, N, O, W, +, ✓}`.
- **Fragmentos concatenados**: un literal seguido de `+` no es una clave estable y el lint
  lo ignora. Los textos compuestos deben rutear cada fragmento por `L10n.t()` (así lo hacen
  los casos cubiertos por `tests/iteration_23_i18n_ui.gd`).
- **Textos construidos desde variables** no literales: los cubre la suite runtime de la
  iteración 23, no el lint estático.

## 6. Huecos conocidos (fuera de W1)

`battle_view.gd` dibuja con `draw_string`, que **no** pasa por la auto-traducción. Sus
literales están catalogados, pero necesitan wiring explícito con `L10n.t()`; es un cambio en
`battle_view.gd`, fuera del scope de W1 y reportado al Lead:

- `battle_view.gd:957`: cardinales `["N","E","S","O"]`; en inglés «Oeste» debería dibujar `W`.
- `battle_view.gd:1362` y `1366`: captions `CURA` / `GOLPE` / `GOLPE DE ÉLITE` (catálogo:
  `HEAL` / `HIT` / `ELITE STRIKE`).
- `battle_view.gd:300`: `_intent_caption("RECHAZO LISTO", …)` (catálogo: `REBUFF READY`).
- `battle_view.gd:1380`: el nombre del jefe se toma crudo de `enemy_defs` y se dibuja sin
  pasar por el catálogo de contenido.

## 7. Verificación de aceptación

| Suite | Resultado |
| --- | --- |
| `tests/iteration_24_i18n_lint.gd` | PASS · 42 checks |
| `tests/iteration_23_i18n.gd` | PASS · 60 checks |
| `tests/iteration_23_i18n_content.gd` | PASS · 261 checks |
| `tests/iteration_23_i18n_ui.gd` | PASS · 45 checks |
| `--check-only --script res://tests/iteration_24_i18n_lint.gd` | OK (exit 0) |

Logs y reporte en `work/iter24/i18n_lint/` (fuera del repo).

## 8. Mantenimiento

1. Texto nuevo en un Control estático → añadir la entrada exacta a `ui_en.json`.
2. Texto nuevo dinámico → `L10n.t(fuente) % args`.
3. Texto nuevo en datos → añadir sección/entrada a `content_en.json` y cubrirlo en
   `tests/iteration_23_i18n_content.gd` si es contenido de jugador.
4. Correr el lint; si falla, el `report.json` indica `archivo:línea` y el texto exacto.
5. No editar los JSON fuente de `data/` para traducir, ni los textos españoles de los
   scripts: el español es la fuente.
