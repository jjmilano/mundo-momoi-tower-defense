# Implementación 16 — HUD y elección de mejoras

Fecha: 30/10/2026. Estado: cambios locales, sin publicar. Este corte modifica `scripts/run_hud.gd` y `scripts/upgrade_choice_panel.gd`; no modifica el flujo de combate, `main.gd`, `battle.gd` ni las pantallas del refugio.

## HUD de combate

- La franja superior ocupa el ancho como capa transparente: vida del árbol en una barra corta, etapa/tiempo y nivel/avance de XP sobre una línea fina. El porcentaje del árbol queda en el tooltip y se muestra como texto sólo en estado crítico.
- El botón único visible de pausa conserva `pause_requested`; ya no hay un botón `…` separado. Se mantiene `menu_requested` y su handler para compatibilidad, pero el HUD no presenta una segunda salida. El panel de pausa integrado por `main.gd` debe incluir continuar, opciones, ayuda y abandono confirmado.
- Abajo, los retratos, los poderes del guardián enfocado y la emergencia del árbol forman un grupo compacto. El fondo acompaña al grupo, no cruza el ancho de la pantalla. Los controles principales mantienen un área táctil de al menos 48 px.
- La emergencia se dibuja como brote. La vida del árbol no repite porcentajes fuera del estado crítico. Se retiraron estados de puesto y rótulos cardinales/técnicos del roster.
- La ayuda de apuntado aparece por cinco segundos al entrar; `set_manual_tree_control(true)` reinicia ese intervalo. Las descripciones de poderes siguen disponibles al mantener su control.

Composición definida por tamaño: retratos y poderes comparten una fila en 844×393 y escritorio; en 320×568 y 393×844 el grupo se divide en dos filas. El HUD inferior usa un máximo de 64 px en 844×393, 136 px en vertical y 82 px en escritorio, incluidos los controles de 48 px. Los retratos conservan desplazamiento horizontal si la plantilla supera los tres visibles.

## Cartas de mejora

- Tres opciones máximas en tarjetas clicables, con símbolo de familia, destinatario, efecto, rango actual/siguiente y máximo, y alcance.
- En vertical se apilan en una columna; en horizontal se muestran juntas. El panel se limita al viewport menos márgenes. Las tarjetas táctiles y «Omitir mejora» tienen al menos 48 px.
- La selección y el descarte conservan `choose(choice_id, option_id)` y `skip(choice_id)`.

## Contratos conservados para integración

`RunHUD` mantiene las señales `guardian_selected`, `ability_requested`, `emergency_requested`, `pause_requested` y `menu_requested`; conserva `configure`, `update_state`, `set_safe_insets`, `set_manual_tree_control` y `get_selected_instance_id`. El cambio de pausa debe seguir conectado al menú único que prepara `main.gd`; `menu_requested` permanece sin botón visible para no romper consumidores existentes.

## Verificación y límites

- Godot 4.7.2: `--headless --check-only --path . --script res://scripts/run_hud.gd` terminó con código 0.
- Godot 4.7.2: `--headless --check-only --path . --script res://scripts/upgrade_choice_panel.gd` terminó con código 0.
- La importación del proyecto en modo headless terminó con código 0 y sin errores registrados.
- Los cortes responsive están definidos para 320×568, 393×844, 844×393 y 1440×900; falta inspección visual en ejecución y una sesión de juego. El tamaño de controles y la lectura de las tarjetas no sustituyen la validación de apuntado, safe area o interacción táctil.

Este documento describe sólo el HUD local. No acredita que `main.gd` ya haya retirado el HUD legado, que la pausa ya exponga ayuda/opciones/abandono desde un único panel, ni que el producto haya sido publicado.
