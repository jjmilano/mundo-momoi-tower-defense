# Cierre 22 — OpenCode / DeepSeek

Fecha: 02/11/2026. Rama privada `codex/combate-con-identidad-12`. Estado: **review_needed**, sin publicación, sin merge y sin push. Este documento describe lo implementado y verificado localmente; la aceptación visual y humana sigue pendiente del coordinador.

## Alcance real

Se rehizo la presentación del refugio y la armería sobre el corte22 de Luna, y se integró la economía22 (chatarra y mercado) en la interfaz. No se reescribió `main.gd`, combate, cámara ni HUD de pelea. No se tocaron perfiles reales, credenciales ni configuración global. Godot se usó desde la ruta ya instalada; no se instalaron dependencias.

## Cambios por archivo

- `scripts/refuge_ui.gd`
  - Paleta carbón `#171d22`, elevada `#242b31`, hueco `#11171b`, marfil `#f2e8ce`, bronce `#a97a43`, oro viejo `#d9ae61` y acción ámbar `#e8ac55`.
  - Rail de escritorio con cinco destinos distribuidos, selección oscura con filo dorado; nav móvil inferior con etiquetas cortas. Se retiró el emoji de espadas; el CTA usa un glifo propio y conserva el texto `Defender` para accesibilidad/pruebas.
  - Cabecera de armería con retrato PNG protagonista, flechas de 44 px, rol real y tres métricas compactas.
  - Dos ranuras visuales (Arma / Vínculo) con ilustración del objeto equipado y estado; el selector textual desapareció.
  - Barra compacta de filtro/orden; detalle siempre visible en escritorio, con comparación breve y acciones `Equipar`/`Retirar`/`Vender`. En móvil el detalle queda después del mosaico para no empujar el inventario fuera de la primera pantalla.
  - Mosaico con `AtlasTexture` del atlas22 (ilustración de 68–78 px), rango, afinidad, uso y compatibilidad. Se corrigió una fuga real: `_item_atlas_icon` creaba un `SkillIcon` de reserva en cada llamada aunque usara el atlas.
  - Dock de escuadrón compacto, capacidad real y CTA destacado; ya no hay tres cajas vacías.
  - Defensa: dos destinos con estado `ELEGIDO`/`ABIERTO`/`BLOQUEADO`, arte atenuado y una sola salida (Defender del dock). En móvil la hoja de Defensa tiene altura de contenido.
  - Códice: mosaico de piezas descubiertas/sin descubrir con ilustraciones reales y nombres completos; premios como chips compactos.
  - Gemas: ilustraciones del atlas para gemas/ranura y estado vacío intencional. Forja: se conserva el flujo heredado con el nuevo tema.
  - Chatarra: `Revisar` → propuesta con piezas/retorno/retención → `Confirmar venta`/`Cancelar`; revalidación y recibos delegados al backend.
  - Mercado: sección contextual plegable con cuatro ofertas, precio, estado comprado y compra; refresco solo si hay crédito.
- `scripts/hero_portrait.gd`: los PNG de `assets/iteration14/portraits/` tienen prioridad sobre el SVG provisional; el dibujo conserva la relación real de la textura. Esto afecta solo presentación del refugio.
- `tests/iteration_17_armory.gd`: actualizado al contrato22 (tres columnas de escritorio, detalle compacto sin plegado, panel de 470 px, textos de estado actuales). No se borraron aserciones de operaciones; se sustituyeron las obsoletas de "Comparar".
- `tests/iteration_22_refuge.gd`: nueva QA de interfaz con clics reales para flechas de guardián, ranuras, compra de mercado y chatarra con cancelación/confirmación; comprueba composición a 393, 320 y 844×393.
- `tests/iteration_22_visual_fixture.gd`: fixture con perfil temporal y variedad del catálogo para capturas; no forma parte del producto.
- `export_presets.cfg`: se excluye explícitamente `assets/iteration22/studies/` del export.
- `tools/build_itch_packages.py`: etiqueta `22` añadida conscientemente; el empaquetado sigue sin subir nada.

## Verificación efectiva

| Suite | Resultado | Log |
|---|---|---|
| `iteration_22_economy.gd` | PASS, 55 checks | `evidence/iteracion-22/opencode/final-economy/run.log` |
| `iteration_22_refuge.gd` | PASS, 29 checks | `evidence/iteracion-22/opencode/final-qa22/run.log` |
| `iteration_21_refuge.gd` | PASS, 54 checks | `evidence/iteracion-22/opencode/final-refuge21/run.log` |
| `iteration_17_armory.gd` | PASS, 37 checks | `evidence/iteracion-22/opencode/final-armory17/run.log` |
| `iteration_16_forge.gd` | PASS, 61 checks | `evidence/iteracion-22/opencode/final-forge16/run.log` |
| `iteration_16_save_safety.gd` | PASS, 29 checks | `evidence/iteracion-22/opencode/final-savesafety/run.log` |
| `iteration_20_real_input.gd` | PASS | `evidence/iteracion-22/opencode/test-realinput20/run.log` |
| Import headless | salida 0, sin errores de traducción CSV | `evidence/iteracion-22/opencode/final-import/run.log` |

Total de checks de suites afectadas: **265** (55+29+54+37+61+29). Las capturas y el fixture visual no cuentan como aceptación humana.

Las advertencias de fuga de la captura de handoff ya no aparecen en los logs finales. La fuga era el `SkillIcon` de reserva creado y no añadido en `_item_atlas_icon`.

## Capturas finales

Desde `tests/iteration_22_visual_fixture.gd`, que instancia `Main` real con APPDATA temporal y variedad de catálogo; no se pegó el mockup:

- `evidence/iteracion-22/final/armory-22-final-desktop.png` — 1440×900, 10 piezas, 2 filas visibles.
- `evidence/iteracion-22/final/armory-22-final-mobile.png` — 393×844, 2 columnas, 1 fila visible; sin desbordamiento.
- `evidence/iteracion-22/final/armory-22-final-320.png` — 320×568, 1 columna; el contenido requiere scroll.
- `evidence/iteracion-22/final/armory-22-final-landscape.png` — 844×393; hoja a la izquierda y dock abajo a la derecha, sin solaparse.
- `evidence/iteracion-22/final/tree-22-final-tree-desktop.png` y `tree-22-final-tree-mobile.png`.
- `evidence/iteracion-22/final/collection-22-final-collection.png`.
- `evidence/iteracion-22/final/gems-22-final-gems.png`, `forge-22-final-forge.png`, `team-22-final-team.png`, `growth-22-final-growth.png`.
- `evidence/iteracion-22/final/market-22-final-market.png` (ofertas comprables con precio).
- `evidence/iteracion-22/final/junk-22-final-junk.png` (propuesta de chatarra con retorno y confirmación).

Cada ejecución generó su `visual-*.json` con tamaños, rectángulos y lista `problems` vacía. Los JSON están en la misma carpeta.

## Límites y pendientes priorizados

1. **Acción de equipo bajo el pliegue en móvil.** `refuge_ui.gd::_build_armory_equipment_page` coloca el detalle después del mosaico en móvil. El usuario debe desplazarse para pulsar `Equipar`. Coste: un gesto extra; no hay pérdida de selección ni scroll horizontal. Prueba que fallaría si se rompe: `iteration_22_refuge.gd` (selección y acciones) más revisión visual.
2. **320×568 no muestra inventario en el primer frame.** `_build_information_panel` deja una hoja de 283 px entre cabecera y dock; el mosaico queda tras scroll. No hay recorte horizontal ni botones fuera de pantalla. Requiere una variante compacta de cabecera si el coordinador la considera imprescindible.
3. **Gemas pobladas no están en la captura.** El fixture no ejecuta una defensa real, así que la página de Gemas se documenta en su estado vacío intencional. El backend de engaste/fusión sí está cubierto por `iteration_16_forge.gd`. Para una captura poblada hace falta un fixture que llame a `award_run_result` con un resultado válido.
4. **Balance de combate20 sin cambios.** Persiste el problema de 3 guardianes AFK descrito en `docs/COMBATE_20_DISENO.md`; menús22 no lo resuelven.
5. **Validación física pendiente.** No se probó en teléfono real ni se certifica compatibilidad universal. Las capturas usan viewports reales de Godot, no un dispositivo.
6. **Mercado: crédito visible solo cuando existe.** El botón `Renovar` aparece con créditos; la fuente (defensa completada) está en el tooltip y en `docs/ECONOMIA_22.md`. No hay historial de créditos en UI.
7. **Datos de fixture.** Las 10 piezas de las capturas provienen de un perfil temporal; el perfil real no se modificó. El fixture está excluido del export.

## Backlog de combate (no implementado en esta entrega)

No se cambió el combate20. Queda como experimento medir el aporte del foco manual con builds de 2 y 3 guardianes, ventanas de poderes y presión legible, sin subir HP a ciegas ni nerfear todo. Campos útiles para la próxima prueba: objetivos alcanzados por golpe, tiempo listo sin blanco, hueco entre ataques, daño por fuente, primer daño al árbol, picos vivos/cola y uso real de poderes. La `nativeperf` previa en RTX3070 no demuestra web ni Android.

## Build local

- HEAD exportado: `d4fc21ee33ab9fa4f11091d204c2ac0145e5e7dd`.
- Manifest: `evidence/iteracion-22/export-manifest.json` (13 archivos, `dirty_tracked=false`).
- Web: `exports/v22-opencode-20261102/web/index.html` (71.031.819 bytes).
- Windows: `exports/v22-opencode-20261102/windows/MundoMomoi.exe` (140.468.456 bytes).
- Boot del `.exe` con APPDATA temporal: vivo tras 10 s, OpenGL activo y `lab_profile.json` creado (`evidence/iteracion-22/export-boot.log`).
- ZIP sin subir: `evidence/iteracion-22/packages/MundoMomoi-22-web.zip` y `MundoMomoi-22-windows.zip`; hashes en `packages-manifest.json`.
- El estudio `assets/iteration22/studies/` no está en el ZIP web; el atlas22 viaja dentro del `.pck` como recurso del juego.
- No se subió nada a itch ni se reemplazó la versión pública21.
