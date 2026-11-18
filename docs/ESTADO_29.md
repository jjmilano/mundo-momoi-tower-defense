# Estado local — iteración 29, K1 + K1.5

Fecha: 18/11/2026. Corte local sin publicar. Implementa **sólo K1** de `docs/PLAN_29_GAMEPLAY.md` y su paso de exposición K1.5: el círculo del árbol es la única fuente de golpe en un perfil nuevo y opt-in, ahora elegible desde el refugio. `tree_command_20`, sus pruebas y los saves quedan intactos. K2 no se empezó.

## K1 — perfil combat_29

`data/combat_29.json` comparte formación del anillo, apuntado posicional y política de objetivos con el histórico, pero declara `guardian_basics.auto_attacks = false`: los guardianes conservan formación, poderes y retirada, y no disparan básicos. El círculo sube de 14 de daño / 0,7 s / radio 45 / alcance 300 a **17 / 0,6 s / radio 85 / alcance 320** para compensar el DPS del escuadrón.

`scripts/battle.gd:64-66` declara la familia de perfiles de círculo; `is_tree_control_profile_id()` y `tree_control_profile_path()` (`:306-315`) eligen el JSON. `_validate_content()` rechaza perfil desconocido, `auto_attacks` no booleano, un `combat_29` con guardianes que disparan (`:408-409`) y **cualquier** perfil de círculo sin apuntado manual (`:792-793`). `_update_basic_attacks()` saltea el bucle de guardianes cuando el perfil lo pide (`:3037-3043`).

## K1.5 — interruptor y canalización

`scripts/expedition_store.gd:34` suma `"experimental_combat_29": false` a `HUB_SETTINGS_DEFAULTS`. La normalización aditiva ya existente (`:1394-1403`) fusiona defaults y descarta claves ajenas, así que un guardado viejo recibe la clave apagada sin subir `HUB_STATE_VERSION` (sigue 1).

Ajustes del refugio (`scripts/refuge_ui.gd:2681-2682`) agrega la casilla **«Combate experimental 29»** con id 8, índice 5 del menú, tooltip propio y sincronización al abrir (`:2709`) y tras la acción (`:2739-2741`). Con el interruptor activo el botón Defender explica que el círculo ataca y los guardianes canalizan (`:377-378`), y el preview del refugio usa el perfil real en vez del literal. `scripts/main.gd`: `experimental_combat_29` (`:123`), `_toggle_experimental_combat_29()` (`:756-761`) con aviso localizado, `_apply_combat_profile_choice()` (`:765-767`), persistencia (`:777`) y `_battle_config_for_run()` (`:1078`) deja `guardian_auto_attacks_enabled` en true sólo para `tree_command_20`.

`scripts/battle_view.gd:271-293` dibuja el canal: `_channels_to_tree()` exige `combat_29` y el básico de guardianes apagado, y `_draw_guardian_channels()` traza un hilo de dos pasadas (sombra verde y núcleo claro) de cada guardián al centro del Árbol con una chispa que respira; con movimiento reducido queda estático. Es sólo dibujo: no toca daño, objetivos ni estado. `data/locale/ui_en.json` suma 6 claves (686 mensajes, JSON válido).

## Medición

Contrato K1: `tests/iteration_29_combat.gd`, **43 comprobaciones**, 0 fallos. Contrato K1.5: `tests/iteration_29_switch.gd`, **37 comprobaciones**, 0 fallos: default apagado, rechazo de valores no booleanos, persistencia sin cambiar de versión, guardado viejo, perfil pedido por la configuración, aviso, ida y vuelta del menú, y memoria del interruptor al recrear `Main`.

Presión: `tests/iteration_29_pressure.gd`, 18 corridas deterministas (3 oráculos × semillas 17/42/73 × plantillas de 2 y 3) sobre `iteration_20_horde`, dt fijo 1/60 y refresco de foco cada 0,1 s. Evidencia en `evidence/iteracion-29/combat29/combat29-iteration_20_horde.json`.

| Oráculo | Victorias | Núcleo medio | Duración media | Daño del círculo | Blancos por pulso |
| --- | ---: | ---: | ---: | ---: | ---: |
| AFK | 0/6 | 0,00 % | 36,4 s | 0 | 0,00 |
| Grupo más grande | 4/6 | 17,42 % | 242,4 s | 12,8 k | 2,47 |
| Prioriza amenazas | 6/6 | 44,11 % | 233,4 s | 12,5 k | 2,60 |

`tools/verify_all.ps1` cierra **46/46 suites, 2.222 comprobaciones**. El export web se verificó con `tools/build_release.ps1 -SkipWindows` sobre un servidor local: el check del interruptor persiste al reabrir Ajustes y el hilo de canalización se ve en combate (capturas en `work/qa29/shots2/` y `work/qa29/shots3/crop-tree.png`).

## Qué no prueba

La pérdida AFK se cumple por construcción, no por dificultad. Los oráculos tienen conocimiento perfecto y refresco de 10 Hz, omiten cartas de progresión y no usan poderes. Las plantillas de 2 y 3 guardianes dan resultados idénticos al no aportar básicos. El probe no mide diversión ni reemplaza una partida humana, y la verificación web fue en escritorio, no en teléfono.

Nota de entorno: en esta máquina `RenderingServer.frame_post_draw` ya no se emite en `--headless` (probado con dummy y con opengl3; la misma suite pasa en ventana). Por eso las capturas de `iteration_20_hud` y `iteration_20_mobile_composition` no se corren headless acá; no forman parte de las 46 suites y el cuelgue no lo causa este cambio.

## Próximo paso

K2 del plan (efectos «on strike» de los guardianes como escuelas) queda sin empezar a propósito. Lo razonable ahora es jugar `combat_29` con el interruptor puesto y decidir si el gradiente medido alcanza como tensión antes de sumar capas.
