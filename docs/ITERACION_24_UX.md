# Iteración 24 · W4 — UX y accesibilidad del refugio y del HUD

Rama: `codex/iter24-mejoras`. Frente: W4 (`task-11`). Repo: `Mundo Momoi`.
Estado: **corregido y verificado**; quedan límites documentados al final (sin dispositivo físico ni juicio humano).

## Objetivo

Cerrar la fricción real de refugio/HUD en móvil y la accesibilidad de teclado, sin tocar combate,
balance, datos ni catálogos i18n. Auditar contra los P0 de `docs/ESTADO_HANDOFF_22.md` y los límites
de `docs/CIERRE_22_OPENCODE.md`, corregir lo reproducible en `scripts/refuge_ui.gd`,
`scripts/main.gd` y `scripts/run_hud.gd`, y dejar pruebas automáticas.

## Estado inicial capturado

16 capturas ES/EN con el fixture visual (`tests/iteration_22_visual_fixture.gd`, sin headless) en
320×568, 393×844, 1440×900 y 844×393: `work/iter24/ux/baseline/`.

Confirmado antes de tocar código:

- **320×568**: las dos tarjetas de santuario se recortaban a la derecha (grid fijo de 2 columnas
  dentro de una hoja de 304 px).
- **320×568 y 393×844 armería**: la acción de equipo (`Equipar`/`Retirar`) quedaba bajo el pliegue;
  a 320 el mosaico mostraba una tarjeta y las acciones requerían scroll.
- **844×393 armería**: cabecera de héroe completa + ranuras ocupaban la hoja y el inventario no
  aparecía en el primer frame.
- **1440×900 refugio**: hoja de 470 px con ~290 px de contenido → hueco inferior vacío.
- **Teclado**: en el refugio *cualquier* tecla pulsada disparaba "atrás" (`main.gd::_input`).
- **Foco**: el anillo de foco era de 1 px poco visible.
- Nota: el fixture 22 reporta `problems: []` aunque la imagen muestre recorte; su
  `armory_visible_rows` exige ≥90 % del alto de tarjeta y top de `Defender`, así que no se usó como
  criterio único.

## Correcciones aplicadas

Solo `scripts/refuge_ui.gd` (+51/−11 líneas) y `scripts/main.gd` (+2 líneas). Fin de línea LF
preservado en todo el repo.

| # | Archivo / función | Corrección |
| - | ----------------- | ---------- |
| 1 | `refuge_ui.gd::_build_sanctuary_selector` | columnas = 2 solo si el ancho de hoja ≥ 340 px; a 320 una columna (sin recorte horizontal). |
| 2 | `refuge_ui.gd::_build_armory_hero_select` + nuevas `_compact_armory_screen()` / `_compact_armory_actions()` | cabecera compacta de héroe también en paisaje; acciones de equipo compactas en móvil y paisaje. |
| 3 | `refuge_ui.gd::_build_armory_equipment_page` | ranuras plegadas en pantallas compactas; inspector después del mosaico en compacto (con chip "Volver a piezas") y antes del mosaico solo en escritorio. |
| 4 | `refuge_ui.gd::_build_armory_controls` + nueva `_build_armory_quick_action` | acción rápida `ArmoryQuickAction` (64×44, `Equipar` primario / `Retirar` chip) en la misma fila de filtros: alcanzable sin scroll a 320, 393 y 844×393. La etiqueta "Piezas · N" recorta con elipsis. |
| 5 | `refuge_ui.gd::_reveal_armory_detail`, `_restore_armory_scroll` | usan el criterio compacto para revelar/restaurar el detalle. |
| 6 | `refuge_ui.gd::_build_information_panel` | hoja de escritorio del refugio: alto 470 → 392 px (se elimina el hueco vacío). |
| 7 | `refuge_ui.gd::_action_button` | anillo de foco de 2 px dorado con fondo transparente (visible sin tapar el color del botón). |
| 8 | `main.gd::_input` | en el refugio solo `Escape`/`ui_cancel` vuelve atrás; el resto de teclas ya no navega. |

El HUD (`run_hud.gd`) no necesitó cambios: los controles táctiles ya cumplen ≥44 px y quedan dentro
de pantalla a 320×568 (verificado en la suite nueva).

## Verificación

### Prueba nueva `tests/iteration_24_ux.gd`

83 checks fijos (+1 condicional del aviso de inicio), **PASS**, en perfil temporal aislado
(`MOMOI_TEST_APPDATA`). Cubre:

- 320×568: panel dentro de pantalla, santuarios en una columna sin recorte, `Defender` ≥44 px,
  foco inicial en `Defender` y anillo de foco visible, navegación dentro de pantalla; armería con
  acción rápida ≥60×44 y una fila de inventario visible.
- 393×844: dos columnas de santuarios, panel y acción rápida dentro, fila de inventario visible.
- 844×393: cabecera compacta (≤70 px), acción rápida, una fila de inventario visible, hoja sin
  solaparse con el dock.
- 1440×900: hoja del refugio ≤420 px de alto (sin hueco vacío); en armería el inspector va antes
  del mosaico.
- Navegación: atrás desde `team`, `armory`, `collection` y `growth` vuelve al refugio; atrás en el
  refugio no hace nada; ajustes se cierra con atrás; `Escape` vuelve al refugio.
- Inglés: idioma cambia a `en`, acción rápida traducida (`Equip`/`Unequip`), panel y tarjetas dentro
  de pantalla, fila de inventario visible; vuelve a `es`.
- Fugas: reconstruir el refugio 4 veces no acumula nodos (Δ ≤ 80) y al salir no queda UI en la raíz.
- HUD a 320×568: partida arranca, pausa y emergencia ≥44×44 dentro de pantalla, habilidades ≥44 px,
  racimo de guardianes dentro de pantalla y vuelta al refugio.

Comando:

```
MOMOI_TEST_APPDATA=<perfil> APPDATA=<perfil> \
  <godot_console> --headless --path <repo> --script res://tests/iteration_24_ux.gd
```

### Suites de regresión (perfil aislado, headless)

| Suite | Resultado |
| ----- | --------- |
| `iteration_21_refuge` | PASS · 54 checks |
| `iteration_22_refuge` | PASS · 35 checks |
| `iteration_23_hub` | PASS · 71 checks |
| `iteration_22_economy` | PASS · 55 checks |
| `iteration_23_i18n_ui` | PASS · 45 checks |
| `iteration_16_save_safety` | PASS · 29 checks |
| `iteration_17_armory` | PASS · 37 checks |
| `iteration_16_forge` | PASS · 61 checks |

### Capturas finales

24 PNG en `evidence/iteracion-24/ux/`: `{es,en}-{tree,armory,settings}-{320x568,393x844,1440x900,844x393}.png`
(sin headless, ventana real; el menú de ajustes es un popup nativo y se captura desde la raíz).
Capturas intermedias de verificación: `work/iter24/ux/verify/`.

Revisión visual: ES intacto (mismos textos y layout), EN sin desbordes en los cuatro tamaños,
ajustes en inglés y popup dentro de pantalla en 320×568 y 844×393, sin recortes horizontales,
sin huecos vacíos en escritorio y con el CTA ámbar legible (el anillo de foco ya no lo oscurece).

## Pendientes y límites

- Sin dispositivo físico ni juicio humano: las capturas no acreditan tacto real, rendimiento en
  hardware ni diversión.
- Los P0 de diseño del corte 22 (jerarquía del dock, tamaño de ilustración, coherencia del resto de
  páginas) se mantienen como en `docs/ACEPTACION_22.md`; esta iteración no los reabre, solo evita
  regresiones y arregla lo reproducible de layout/accesibilidad.
- El fixture 22 sigue reportando `armory_visible_rows = 0` en 844×393 por su umbral del 90 % y el
  top de `Defender`, aunque la imagen final muestra la primera fila; la suite 24 mide con
  intersección ≥50 % propia.
- El catálogo EN y el lint de textos son scope de W1 (`i18n-lint`); en las capturas EN finales los
  textos que dependen de ese catálogo pueden mejorar cuando W1 cierre sus claves.
- No se tocaron `scripts/battle.gd`, datos, catálogos i18n, `export_presets.cfg` ni `tools/`.
