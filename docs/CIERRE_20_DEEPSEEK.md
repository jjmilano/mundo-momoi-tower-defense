# Cierre 20 — informe de DeepSeek

**Fecha:** 2 de noviembre de 2026
**Rama:** `codex/combate-con-identidad-12`
**Commit de código y evidencia:** `db4c1992368f2fc10457f1e1ad73cdcc33e68e92` («feat: cerrar bordes de entrada y evidencia del combate 20»), sobre `181e2d4`.
**Godot:** `4.7.2.stable.official.ed1daf0bf`.
**Estado:** cierre local completo; **sin push, sin merge y sin publicación**. La versión pública de itch.io sigue siendo la 19.

Este informe continúa el handoff [`HANDOFF_FINISH_20_DEEPSEEK.md`](HANDOFF_FINISH_20_DEEPSEEK.md). Se conservaron los cambios sin commit de los Luna y se completaron los bordes pendientes; no se empezó otro producto ni se agregaron sistemas.

## Qué se cerró

1. **`mouse-up` huérfano.** `ArenaCamera._gui_input` ignora un release sin pulsación previa: no mueve el apuntado ni reactiva `manual_firing`. El ciclo normal down → drag → up sigue funcionando y un toque mantiene el apuntado persistente.
2. **Foco y pausa de aplicación.** `cancel_active_pointer()` limpia pulsación, arrastre y disparo sostenido ante `WM_WINDOW_FOCUS_OUT`, `APPLICATION_FOCUS_OUT` y `APPLICATION_PAUSED`. Un release posterior a la notificación no rearma el árbol. Las rutas se probaron inyectando eventos, no en un teléfono físico.
3. **Retrato visible en portrait.** Q/E, tap y swipe llaman a `ScrollContainer.ensure_control_visible` una sola vez por cambio; el roster estrecho de tres guardianes deja a la vista el retrato elegido sin bucles.
4. **Swipe-select conservado.** Sobre la fila de retratos, el swipe horizontal de al menos 32 px cambia un solo guardián **al soltar**; el tap solo selecciona con recorrido ≤13 px; 13–32 px no selecciona. El release se sigue a nivel del HUD para no perderlo si el dedo sale de la ficha. Ningún gesto de selección gasta poderes.
5. **Resto del perfil 20 verificado sin cambios de diseño:** árbol de foco radio 45/alcance 300 desde `CENTER`, básicos simultáneos de guardianes, `mage_max_targets=4` limitado al básico automático del Tejedor, timer listo sin blancos, horda 42/54/66 con cola 40 y `defer_entire_event`.

## Pruebas ejecutadas

Todas con Godot 4.7.2. Los procesos que instancian `Main` se lanzaron con `APPDATA` y `MOMOI_TEST_APPDATA` absolutos a directorios temporales del cierre, mediante `ProcessStartInfo.Environment` antes de arrancar. No se leyó ni escribió ningún perfil real.

| Suite | Modo | Resultado |
|---|---|---|
| `tests/iteration_20_combat.gd` | headless | **115/115** |
| `tests/iteration_20_horde.gd` | headless | **52/52** |
| `tests/iteration_20_hud.gd` | nativo, capturas | **60/60** |
| `tests/iteration_20_mobile_composition.gd` | nativo, capturas | **41/41** |
| `tests/iteration_20_pressure_probe.gd -- --scenario=iteration_20_horde` | headless | **12/12 corridas, 0 fallas** |
| `tests/iteration_16_combat_runtime.gd` | headless | **51** |
| `tests/iteration_16_hud_flow.gd` | headless | **50** |
| `tests/iteration_16_item_inventory.gd` | headless | **44** |
| `tests/iteration_17_armory.gd` | headless | **39** |
| `tests/iteration_19_damage_summary.gd` | headless | **44** |
| `tests/iteration_19_result_flow.gd` (320×568) | nativo, perfil aislado | **42** |
| `tests/iteration_16_flow_migration.tscn` (escena, no `--script`) | headless, perfil aislado | **69** |

Ajustes justificados de tests históricos, sin borrar cobertura:

- `iteration_16_hud_flow.gd`: llama al método vigente `_sync_run_selected_guardian`, el `FakeBattle` expone `set_selected_guardian` y las alturas portrait esperadas pasan de 136 a **70 px**, el valor real del HUD20.
- `iteration_16_flow_migration.gd`: la ruta Defender ahora transmite `iteration_20_horde`; la comprobación obsoleta del escenario 16 se actualizó. La migración, los diarios, las transacciones y los premios siguen verificados. El escenario histórico 16 se conserva y lo ejerce `iteration_16_combat_runtime`.

Logs en [`evidence/iteracion-20/deepseek-close/`](../evidence/iteracion-20/deepseek-close/): `iteration_20_combat.log`, `iteration_20_horde.log`, `ui-native.log`, `mobile-native.log`, `pressure20-final.log`, `iteration_16_*.log`, `iteration_17_armory.log`, `iteration_19_*.log` y `iteration_16_flow_migration.log`.

## Probe de presión posterior al cap

Después de `mage_max_targets=4` se repitió **una** tanda de 12 corridas (semillas 17/42/73; 2 y 3 guardianes; AFK vs foco idealizado). Resultado resumido; detalle en [`PRESION_20.md`](PRESION_20.md) y el JSON crudo en [`deepseek-close/pressure20`](../evidence/iteracion-20/deepseek-close/pressure20/pressure20-iteration_20_horde.json):

- 2 guardianes AFK: 0/3 victorias, 0 % de árbol, primer golpe 21,183 s.
- 2 guardianes con foco: 3/3, 100 % de árbol, 5.892,36 de daño del árbol.
- 3 guardianes AFK: **3/3**, 90,8 % de árbol, primer golpe 193,267 s.
- 3 guardianes con foco: 3/3, 100 %, árbol 4.872,96 y guardianes 2.601,04.

Qué cambió respecto de la tanda previa: el cap movió 92,84 de daño del básico del Tejedor al árbol en la rama de tres guardianes con foco; en AFK casi no incidió porque el splash automático rara vez superaba cuatro brotes. **No se resolvió la falta de presión contra tres guardianes AFK** ni era el objetivo del cap. Sigue siendo el límite medido principal de la horda.

## Rendimiento nativo

Dos pasadas de `tests/iteration_20_performance.gd`, con `--output-dir` propio, `APPDATA` por marcador y la ruta real del círculo (`_tree_basic_attack`) más una habilidad pedida por Main. Se registró qué habilidad se aceptó: `legacy:sentinel|ability:sentinel:ward` en todos los casos.

| Ventana | Enemigos | p50 | p95 pasada 1 | p95 pasada 2 | Máx. | Draw calls |
|---|---:|---:|---:|---:|---:|---:|
| 1440×900 | 18 | 6,06 ms | 7,69 | 7,45 | 15,10 | 300 |
| 1440×900 | 25 | 6,06 ms | 7,84 | 10,85 | 17,30 | 313 |
| 1440×900 | 40 | 6,02 ms | 10,49 | 10,40 | 25,60 | 322 |
| 1440×900 | 60 | 8,12 ms | 13,50 | 11,79 | 19,30 | 452 |
| 393×844 | 18 | 6,06 ms | 7,05 | 7,47 | 14,58 | 297 |
| 393×844 | 25 | 6,06 ms | 7,71 | 7,68 | 14,91 | 310 |
| 393×844 | 40 | 5,92 ms | 9,87 | 9,87 | 17,67 | 321 |
| 393×844 | 60 | 7,54 ms | 11,14 | 11,23 | 20,34 | 449 |

Comparado con la línea base 19 (`RENDIMIENTO_20.md`, mediana de tres pasadas): 18 enemigos queda igual (≈7,5–7,7 ms), 25–40 sigue en rango y **60 enemigos sube de ~10,9 a ~11,8–13,5 ms de p95**, con ~23 draw calls más (429 → 452). Es una señal leve y no aislada (dos pasadas, una sola laptop, sin control térmico); no se optimizó nada sin un cuello medido. No es una medición de Android ni de web.

## Export local

Directorio: `exports/v20-focus-20261102/` (excluido de Git). Exportado desde el commit limpio `db4c199` con las plantillas del editor y `APPDATA` habitual, sin instanciar `Main`:

- Web (`--export-release "Web"`): salida 0.
- Windows Desktop (`--export-release "Windows Desktop"`): salida 0.
- Arranque del `.exe` empaquetado: se mantuvo vivo 8 s con `APPDATA`/`MOMOI_TEST_APPDATA` temporales y creó `user://` dentro de ese perfil; después se cerró. Es un smoke test, no una partida.

SHA256 principales (lista completa en [`export-manifest.json`](../evidence/iteracion-20/deepseek-close/export-manifest.json)):

| Archivo | Bytes | SHA256 |
|---|---:|---|
| `web/index.html` | 5.968 | `ff96a3cbefd558febc1700c60da3aee94f11f0739a320f013ace30fe651d9b9a` |
| `web/index.js` | 279.815 | `33c94cb3175f3333b82e2a3be5e8e86f77986f0aa2042b1631f6367a4e5bb6ba` |
| `web/index.pck` | 29.442.492 | `462a69e0d2db06d47c8bf40dfcc42926b1c39e4fb0988650915a92d63bf8bdcf` |
| `web/index.wasm` | 39.514.754 | `fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0` |
| `windows/MundoMomoi.exe` | 138.710.984 | `897814afbd6a17884744cae2ea5cd16860673f61a7bb4c739d9e6aa88b281116` |

No se subieron paquetes ni se tocó el packager de itch. El ZIP y la sustitución de la versión 19 quedan a cargo de Codex.

## Capturas revisadas

Además de que las fixtures pasen, se revisaron las imágenes reales:

- [`ui/battle-main-320x568.png`](../evidence/iteracion-20/deepseek-close/ui/battle-main-320x568.png) y [`ui/battle-main-393x844.png`](../evidence/iteracion-20/deepseek-close/ui/battle-main-393x844.png): tres retratos en una fila desplazable, dos poderes y R; el árbol y los tres guardianes quedan legibles, sin bandas planas.
- [`ui/portrait-third-selected-393x844.png`](../evidence/iteracion-20/deepseek-close/ui/portrait-third-selected-393x844.png): tras elegir al Tejedor, el roster se desplazó y el tercer retrato quedó visible con su nombre.
- [`mobile/battle-main-320x568.png`](../evidence/iteracion-20/deepseek-close/mobile/battle-main-320x568.png) y [`mobile/battle-main-393x844.png`](../evidence/iteracion-20/deepseek-close/mobile/battle-main-393x844.png): cámara a 720 unidades, cuatro frentes dentro del encuadre y fondo con recorte real, sin estirar el mundo.
- [`ui/battle-main-1440x900.png`](../evidence/iteracion-20/deepseek-close/ui/battle-main-1440x900.png): composición de escritorio.
- Fixtures de carga en [`perf/`](../evidence/iteracion-20/deepseek-close/perf/frame-time.json).

Las capturas son fixtures controladas con `APPDATA` aislado; no son partidas humanas ni validación de un teléfono real.

## Límites y pendientes para Codex

- **No hay playtest humano.** Comodidad táctil, legibilidad real del foco, mezcla de audio y diversión siguen sin probarse.
- **El balance no está resuelto:** tres guardianes AFK todavía ganan con 90,8 % del árbol. El cap del Tejedor no cambió esa conclusión.
- **Rendimiento:** único equipo Windows; la subida leve de p95 a 60 enemigos no tiene causa aislada. No se tocó para «hacer número».
- **Teléfono:** sin dispositivo físico; las rutas de foco/pausa y el swipe se validaron con eventos inyectados.
- **Distribución:** revisar el export 20, generar/actualizar el ZIP si corresponde y decidir la sustitución de la versión 19 en itch.io. Conservar Sites15 y los guardados por dominio.
- No se tocaron `.codex`, APKs, autenticación, configuración de proveedores, README/AGENTS ni archivos de distribución.

## Estado para Codex

`evidence/iteracion-20/deepseek-close/STATUS.json` queda en `complete` con el commit, las pruebas, el export y estas limitaciones. No se enviaron mensajes externos ni se hizo push.
