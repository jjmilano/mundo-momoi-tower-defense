# Iteración 26 · R12 — Alto contraste

## Objetivo

Añadir un ajuste persistente `high_contrast` que refuerce **telegrafías, avisos y marcadores de
amenaza** del combate con una variante de alto contraste, manteniendo la identidad carbón/ámbar y
sin alterar daño, cadencias, radios ni tiempos. El ajuste es aditivo en `hub.settings`, se puede
activar desde Ajustes del refugio, desde el menú de Main y desde la pausa de la defensa, y los
guardados anteriores a R12 lo reciben en `false`.

## Contrato de datos

`scripts/expedition_store.gd`, `HUB_SETTINGS_DEFAULTS`:

```gdscript
const HUB_SETTINGS_DEFAULTS: Dictionary = {
    "muted": false,
    "reduced_motion": false,
    "high_contrast": false,
    "sfx_volume": 80,
    "language": "es",
}
```

- `set_hub_setting("high_contrast", bool)` valida el tipo con la misma regla que `reduced_motion`
  (solo booleanos) y persiste con `_commit`.
- Un `hub.settings` sin la clave sigue validando y `_normalize_hub_state()` rellena `false`.
- El estado del hub permanece en versión 1: no se añaden claves obligatorias ni se rompe la
  importación de guardados viejos.
- `export_payload()`/`import_payload()` transportan el ajuste dentro de `data.hub.settings`.

En batalla el contrato es de solo lectura:

- `battle.high_contrast` (bool) y `battle_view.high_contrast` (bool).
- `battle.get_status()["high_contrast"]` expone el valor activo para HUD, tests y telemetría.

## Interfaz

- **Ajustes del refugio** (`scripts/refuge_ui.gd`): nueva entrada check «Alto contraste» con id 7,
  añadida al final del `PopupMenu` para no reindexar los ids existentes. Al abrir el menú se
  sincroniza con `_read("high_contrast", false)`; al pulsarla se invoca `_toggle_high_contrast` y
  se refresca el check.
- **Menú de Main** (`scripts/main.gd`): `add_check_item("Alto contraste", 11)` en
  `_populate_menu()` y caso `11` en `_menu_action()`.
- **Pausa de la defensa**: botón `run_pause_contrast_button` justo después de movimiento, con
  texto «Contraste: alto»/«Contraste: normal», para poder alternarlo sin salir del combate.
- Textos ES/EN en `data/locale/ui_en.json`: `Alto contraste` → `High contrast`,
  `Contraste: alto` → `Contrast: high`, `Contraste: normal` → `Contrast: normal`.

## Variante visual

`scripts/battle_view.gd` gana `set_high_contrast(value)` (idempotente, `queue_redraw`) y un bloque
de refuerzos puramente de dibujo. La paleta sigue siendo carbón/ámbar: los elementos críticos
suman un contorno oscuro (`0d0b08`/`121b17`) y suben el ámbar a `ffb78c`/`ffe08a`/`fff6dc`.

| Elemento | Refuerzo con `high_contrast` |
| --- | --- |
| Telegrafía de guardián (`_draw_guardian_windup`) | Rim ×1.28, trazos ×2, alpha mínimo 0.72, arcos oscuros de fondo, tinte aclarado |
| Aviso de intención (`_intent_caption`) | Fuente mínima 13, fondo casi negro 0.97, borde de 1.5 px, alto +7 |
| Intención de sanador | Radio 105 con fondo oscuro, trazo 2.5 alpha 0.88, vínculos más fuertes |
| Intención de demoledor | Relleno 0.28–0.58, línea oscura 6–8 px debajo, trazo principal 3–5 px alpha pleno |
| Barra de intención | 9/8 px de alto, borde oscuro, fondo `121b17`, relleno aclarado |
| Marcador de amenaza del guardián | Diamante de 10 px con contorno oscuro, relleno `ffb78c`, «!» de 14 px negra |
| Cuña de slash | Opacidad mínima 0.82, fondo oscuro 6.5, barrido 5.0 alpha pleno, interior `fff6dc` |
| Impacto de ataque | Aro oscuro 5.0, anillo principal 4.4 alpha pleno, interior `fff8e6` 2.2 |
| Marcas de impacto | Opacidad mínima 0.85, tinte aclarado 0.2, trazos ×1.7 |

`reduced_motion` y `high_contrast` son independientes y combinables: el primero reduce animación y
el segundo refuerza legibilidad; ninguno cambia la simulación.

## Qué no cambia

- Daño, probabilidades de crítico, cadencias, radios de habilidad, tiempos de telegrafía y
  duración de la defensa.
- La semilla (`seed`), el número de enemigos y los contadores de daño/spawns.
- El HUD y el refugio: R12 solo afecta a la capa de dibujo del combate.

El test congela la batalla, captura `elapsed`, `core`, `seed`, `enemies`, `damage_by_sector`,
`total_spawned` y `tree_damage_real`, alterna el ajuste dos veces y exige que todos los valores
sigan iguales.

## Tests

`tests/iteration_26_contrast.gd` (57 checks):

- Contrato: default `false`, versión 1, aceptación de booleanos, rechazo de enteros/texto/claves
  desconocidas, persistencia en disco y normalización de guardados sin la clave.
- Export/import entre almacenes y validación de payloads: el ajuste viaja, un valor no booleano
  invalida el payload y un payload anterior a R12 sigue siendo válido.
- Catálogo ES/EN: las tres claves existen en `ui_en.json` y `L10n.t()` devuelve el texto inglés.
- UI real con Main y perfil aislado: la entrada de Ajustes existe, es check, arranca desmarcada,
  se activa, persiste y sigue marcada al reconstruir el refugio y abrir el menú.
- Batalla: la defensa hereda el ajuste, `battle_view` y `get_status()["high_contrast"]` lo
  exponen, el toggle lo apaga/enciende y no mueve tiempos, vida, semilla, enemigos, daño ni
  spawns. El botón de pausa alterna y actualiza su texto.

Regresiones verdes: `iteration_23_settings` (52), `iteration_24_ux` (93), `iteration_20_combat`
(115), `iteration_23_hub` (71), `iteration_24_i18n_lint` (44), `iteration_26_crit` (58),
`iteration_26_levels` (52), `iteration_26_onboarding` (78) y el gate F1 `iteration_23_pressure`
(12/12 corridas, `failures=0`).

## Límites reales

- El ajuste es binario y global al combate; no hay sliders por elemento ni presets por tipo de
  amenaza.
- No sustituye a una auditoría de accesibilidad completa (daltonismo, tamaños mínimos, foco de
  teclado en todos los controles); se limita a reforzar contraste y contorno de lo que ya se
  dibuja.
- El HUD, el refugio y los menús no cambian con `high_contrast`: la paleta base ya cumple el
  contraste de texto actual y R12 no la modifica.
