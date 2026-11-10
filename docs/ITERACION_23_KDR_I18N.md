# Iteración 23 — F6: internacionalización ES/EN

Fecha: 2026-11-10 (-03:00, America/Buenos_Aires)
Objetivo: que todo el texto visible de Mundo Momoi pueda jugarse en español (fuente) e
inglés (destino), incluidos los textos dinámicos y el contenido que vive en datos, sin
duplicar la lógica de las pantallas ni romper saves ni tests.

Estado: **implementado y verificado** (núcleo, contenido y UI). El español sigue siendo el
idioma por defecto; el inglés se activa desde los ajustes (menú de cabecera y menú del
refugio) y se persiste en el perfil.

---

## 1. Arquitectura

- **Fuente = español.** Los literales siguen escritos en español dentro del código y de los
  JSON de datos; no se reescribieron las pantallas.
- **Inglés = catálogo.** Dos archivos JSON:
  - `data/locale/ui_en.json` — mensajes de interfaz `es → en` (clave = texto fuente exacto).
  - `data/locale/content_en.json` — contenido de datos por tipo/id/campo.
- **Núcleo sin autoload:** `scripts/l10n.gd` (`RefCounted`, API estática) se usa por
  `preload`. Motivo: los tests `--script` no inicializan autoloads y el proyecto no tenía
  infraestructura de traducción.
- **Auto-traducción del árbol activa:** el proyecto usa el default de Godot
  (`internationalization/rendering/root_node_auto_translate = true`), así que los textos
  estáticos de `Label`/`Button` se traducen al dibujar si su texto fuente está en el catálogo
  de UI. `install()` agrega una `Translation` de locale `en` al `TranslationServer` y fija el
  locale global; al volver a español se retira la traducción (si no, el fallback del proyecto
  mantendría los textos en inglés).
- **Textos dinámicos compuestos** (formatos `%d`/`%s`, concatenaciones, mensajes de estado):
  `L10n.t(fuente)` en el punto de creación; la fuente exacta debe existir en el catálogo.
- **Contenido de datos:** `L10n.content(kind, id, field, fuente)` y
  `L10n.content_field(kind, id, field, nested_id, fuente)` para campos anidados (familias del
  equipo, habilidades/talentos de héroes, ataques de jefes).
- **Persistencia:** `hub.settings.language` en el expediente (`"es"` por defecto, `"en"`
  disponible). `Main` lo lee al arrancar antes de construir la UI, lo guarda al cambiarlo y lo
  re-aplica al importar progreso. Los hubs antiguos sin la clave reciben `"es"`.
- **Idioma activo distinto del locale del SO:** `install()` fija `L10n.active_language()`;
  `t()` y `content()` solo traducen cuando el idioma del juego es `en`. Así un `Battle`
  instanciado directamente por un test headless sigue en español aunque el locale del proceso
  sea inglés; lo cubren `iteration_23_i18n` y `iteration_19_damage_summary`.
- **Conmutación:** `Main._cycle_language()` (menú de cabecera, id 10) y el menú de ajustes del
  refugio (id 6) alternan `es ↔ en`, instalan la traducción, persisten y reconstruyen la
  pantalla actual (o muestran un aviso si se está en combate).

## 2. Archivos

| Archivo | Rol |
| --- | --- |
| `scripts/l10n.gd` | núcleo: carga de catálogos, `install`, `t`, `content`, normalización y validación |
| `data/locale/ui_en.json` | catálogo de mensajes de UI (schema 1) |
| `data/locale/content_en.json` | overlay de contenido EN (schema 1; 14 secciones, 79 entradas) |
| `scripts/main.gd` | arranque con idioma persistido, cambio de idioma, textos dinámicos de menús/resultados/export-import |
| `scripts/refuge_ui.gd` | entrada de idioma en ajustes y textos propios del refugio |
| `scripts/expedition_store.gd` | `hub.settings.language`: defaults, validación y persistencia |
| `tests/iteration_23_i18n.gd` | núcleo y Main real (idioma, conmutación, persistencia, export/import) |
| `tests/iteration_23_i18n_content.gd` | cobertura del catálogo de contenido (261 checks) |
| `tests/iteration_23_i18n_ui.gd` | catálogo de UI y textos dinámicos de las pantallas |

## 3. Contenido cubierto

`data/locale/content_en.json` (14 secciones / 79 entradas):

- `items16` (12: name, description) y `items16_families` (3: name, labels y descriptions por
  umbral 2/4/6) y `items16_legacy_presets` (3).
- `gems` (3: name, description) y `gems_families` (3).
- `units` (3 héroes: name, tag, description, ability_name, ability_description,
  skills/skill_descriptions, talents/talent_descriptions) y `units_addons` (3).
- `enemies` (7: name, role; ataques de jefe) y `run_upgrades` (18: name, effect_text).
- `tree_progress16` (3), `equipment` (3), `forge_reforge` (3), `waves` (3) y `chapters` (3).

Fuera de alcance, documentado: fixtures de `data/scenarios/*.json` (benchmark/QA, no contenido
de juego), metadatos de desarrollo y JSON sin texto de jugador (`formations`,
`tree_command_20`, `balance/stats`).

## 4. Verificación

- `--check-only` sin errores: `scripts/l10n.gd`, `scripts/main.gd`, `scripts/refuge_ui.gd`,
  `scripts/run_hud.gd`, `scripts/battle_view.gd`, `scripts/battle.gd`,
  `scripts/expedition_store.gd`, `scripts/profile_store.gd` y los tres tests de i18n.
- `tests/iteration_23_i18n.gd`: **60 checks PASS** (núcleo, Main real, persistencia,
  export/import, conmutación y vuelta a español del texto estático).
- `tests/iteration_23_i18n_content.gd`: **261 checks PASS** (14 secciones del overlay,
  cobertura de id/campo y fallback a la fuente).
- `tests/iteration_23_i18n_ui.gd`: **45 checks PASS** (catálogo de UI y textos dinámicos).
- **Batería headless completa** (`work/momoi_f6/verify_all.ps1`): **35/35 suites PASS**
  (1.641 checks + 12 corridas de presión, perfil aislado por suite).
- Capturas ES/EN: 12 PNG en `evidence/iteracion-23/i18n/` (`home`, `settings`,
  `armory-equipment` × `393×844`/`1440×900` × `es`/`en`), revisadas sin texto residual en el
  idioma equivocado ni recortes.
- Ventana nativa sobre el código final: `iteration_20_hud` PASS 60/60,
  `iteration_20_performance` PASS 8/8 (`problems: []`) e `iteration_20_real_input` PASS
  (`ITERACION_23_KDR_NATIVE_EVIDENCE.md`).

## 5. Límites

- El catálogo se mantiene a mano: agregar texto nuevo en español exige agregar su entrada en
  `ui_en.json` (o `content_en.json`). Si falta, la UI muestra la fuente en español (degradación
  segura, no texto vacío).
- El idioma no se autodetecta del sistema: por defecto español y se cambia desde ajustes.
- Los identificadores, claves de datos y nombres internos no se traducen.
- La traducción no cambia el tono ni la identidad de Momoi: es inglés de juego natural, sin
  copiar textos de King Dies Rich.

## 6. Reproducción

```powershell
$godot = "C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe"
$repo = "C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi"
$env:APPDATA = "C:\Users\jjmil\AppData\Local\Temp\momoi_f6_i18n_profile"
$env:MOMOI_TEST_APPDATA = $env:APPDATA
& $godot --headless --path $repo --script res://tests/iteration_23_i18n.gd
& $godot --headless --path $repo --script res://tests/iteration_23_i18n_content.gd
& $godot --headless --path $repo --script res://tests/iteration_23_i18n_ui.gd
```

En el juego: Ajustes → «Idioma: Español/English»; el refugio se reconstruye en el idioma
elegido y el cambio persiste entre sesiones.

## 7. Regresiones

Todas PASS con perfil aislado: `iteration_23_i18n` 60 · `iteration_23_i18n_content` 261 ·
`iteration_23_i18n_ui` 45 · `iteration_23_hub` 71 · `iteration_23_settings` 52 ·
`iteration_21_refuge` 54 · `iteration_22_refuge` 35 · `iteration_22_economy` 55 ·
`iteration_16_save_safety` 29 · `iteration_20_combat` 115 · `iteration_19_damage_summary` 44 ·
`iteration_23_loot` 67 · `iteration_16_item_inventory` 44. La batería completa (35 suites) y
las tres suites nativas cierran la verificación; ver `ITERACION_23_KDR_INDEX.md`.
