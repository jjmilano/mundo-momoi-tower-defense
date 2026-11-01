# Seguimiento 17 — ejecución de DeepSeek

Fecha de inicio: 01/11/2026. Autor de la ejecución: OpenCode / DeepSeek V4.1 Flash.
Encargo: `docs/PLAN_SUPERADOR_17_DEEPSEEK.md` (commit `38623b0`). Este documento es el tablero de
paquetes y el registro de pruebas; no acredita diversión, equilibrio ni compatibilidad.

## Estado de paquetes

| Paquete | Estado | Commit | Evidencia / nota |
| --- | --- | --- | --- |
| G00 — baseline, índice de pruebas y fixtures | verificado | `6159293` | `tests/iteration_17_fixtures.gd` (36 checks) y `evidence/iteracion-17/fixtures/manifest.json` |
| G01 — apuntado y lectura del guardián activo | verificado | pendiente | `tests/iteration_17_control.gd` (25 checks) y capturas `g01-*`; incluye corrección P0 de plantilla de tres guardianes |
| G02 — calibración de clases y cobertura | pendiente | — | — |
| G03 — director de hordas con ritmo | pendiente | — | — |
| G04 — builds que transforman el combate | pendiente | — | — |
| G05 — enemigos y jefe con contrajuego | pendiente | — | — |
| G06 — HUD orgánico y presentación | pendiente | — | — |
| G07 — guardianes y armería visual | pendiente | — | — |
| G08 — progreso y economía | pendiente | — | — |
| G09 — expresividad audiovisual | pendiente | — | — |
| G10 — rendimiento, arquitectura y legado | pendiente | — | — |
| G11 — entrega local y validación | pendiente | — | — |

## G00 — baseline reproducible

- HEAD al iniciar este encargo: `38623b0` (`docs: define evidence-led gameplay improvement plan for DeepSeek`),
  rama `codex/combate-con-identidad-12`, sincronizada con `origin`.
- Motor: Godot `4.7.2.stable.official.ed1daf0bf` en `%LOCALAPPDATA%\CodexTools\Godot\` (restaurado en el corte
  anterior; el `_console.exe` es el que escribe stdout).
- Estado del árbol al iniciar: sólo archivos sin seguimiento previos (`.playwright-cli/`, evidencia de
  iteraciones 12/13/15, `tmp/`, `output/`). No se limpió ni movió nada.
- Suites vigentes: 9 suites y 355 comprobaciones en verde al cerrar el corte anterior (`583d608`). Este
  paquete añade `tests/iteration_17_fixtures.gd` (32 comprobaciones) sin tocar runtime.
- Export local del corte anterior: `exports/v16-opencode-20261031/` (Web y Windows, salida 0). No se regeneró
  en G00.

### Índice de pruebas vigentes

| Suite | Comando | Runner | Superficie | Última evidencia |
| --- | --- | --- | --- | --- |
| `iteration_16_combat_runtime` | `--script tests/iteration_16_combat_runtime.gd` | `SceneTree` | Apuntado, ataques, capítulos, resultado | `evidence/iteracion-16/corte-20261031/*.verified.log` |
| `iteration_16_equipment_combat` | `--script tests/iteration_16_equipment_combat.gd` | `SceneTree` | Equipo, afinidades, snapshot | ídem |
| `iteration_16_hud_flow` | `--script tests/iteration_16_hud_flow.gd` | `SceneTree` | HUD, pausa, selección | ídem |
| `iteration_16_item_inventory` | `--script tests/iteration_16_item_inventory.gd` | `SceneTree` | Inventario y transacciones | ídem |
| `iteration_16_forge` | `--script tests/iteration_16_forge.gd` | `SceneTree` | Gemas, fusión, mejora, reforja | ídem |
| `iteration_16_tree_progress` | `--script tests/iteration_16_tree_progress.gd` | `SceneTree` | Árbol, gemas, santuario, colección | ídem |
| `iteration_16_evolution` | `--script tests/iteration_16_evolution.gd` | `SceneTree` | Evolución tras receta | ídem |
| `iteration_16_flow_migration` | `--headless --path . res://tests/iteration_16_flow_migration.tscn` | escena (`Node`) | Flujo, migración, recibos | ídem |
| `iteration_16_save_safety` | `--script tests/iteration_16_save_safety.gd` | `SceneTree` | Diario dañado, respaldo, IDs | ídem |
| `iteration_17_fixtures` | `--script tests/iteration_17_fixtures.gd` | `SceneTree` | Perfiles de fixture | `evidence/iteracion-17/fixtures/` |
| `iteration_16_visual_fixture` | `--path . --script tests/iteration_16_visual_fixture.gd -- --capture --capture-hold --size=WxH --tag=...` | ventana + `SubViewport` | Capturas de estados | `evidence/iteracion-16/visual-20261031/` |
| `iteration_16_balance_probe` | `--script tests/iteration_16_balance_probe.gd` | `SceneTree` | Diagnóstico de presión | `evidence/iteracion-16/corte-20261031-balance.log` |
| `iteration_16_pressure_probe` | `--script tests/iteration_16_pressure_probe.gd` | `SceneTree` | Coste por paso headless | `evidence/iteracion-16/corte-20261031-pressure.log` |
| `headless_checks` (histórica) | `--script tests/headless_checks.gd` | `SceneTree` | API antigua | No usar sola para aprobar; tiene aserciones incompatibles |

### Perfiles de fixture (G00)

Generados por `tests/iteration_17_fixtures.gd` en `evidence/iteracion-17/fixtures/`; el manifiesto
`manifest.json` declara el estado esperado de cada uno. No contienen datos personales.

| Fixture | Uso previsto | Estado esperado |
| --- | --- | --- |
| `initial-profile.json` / `initial-expedition.json` | Partida desde cero | 2 guardianes, 30 de luz, schema 3 |
| `duplicates-expedition.json` | Inventario con piezas idénticas | 2 copias de la misma definición, 40 de luz |
| `advanced-expedition.json` | Progreso avanzado | 490 de luz y rangos `vitalidad`/`precision` en 1 |
| `legacy-profile.json` / `legacy-expedition.json` | Migración schema 1 → 3 | Archivos `.legacy-v1` conservados |
| `future-profile.json` / `future-expedition.json` | Guardado de versión futura | Solo lectura y bytes intactos |

La receta próxima a evolución no es un archivo de perfil: la progresión de partida vive en memoria. Ese
escenario se construirá en la prueba de G04 con `RunProgression`.

### Registro de incidencias

| ID | Reproducción | Gravedad | Estado / aceptación |
| --- | --- | --- | --- |
| I-01 | Guardián superior semioculto por la copa en vertical (observado en captura 393×844) | Media | Corregido en G01 con contorno, anillo y marca de origen; verificado en capturas |
| I-02 | Carta de mejora a 320×568 exige scroll para la tercera opción | Baja | Abierto; G04/G06 revisan la vista compacta |
| I-03 | Bandas verticales del fondo en teléfonos altos | Baja | Abierto; G06 |
| I-04 | Recompensa muestra «+18 luz» y «la pieza repetida se convirtió en 3 luz» sin desglose | Baja | Abierto; G06 |
| I-05 | Defender con tres guardianes no iniciaba: `_battle_config_for_run()` no enviaba perfil de runtime ni capacidad y Battle caía en `legacy-reference` (máx. 2) | Alta (P0) | Corregido en G01; regresión en `iteration_17_control` |

## G01 — reporte de cierre

Paquete/corte: G01 — apuntado y lectura del guardián activo.

HEAD inicial → final: `6159293` → commit de G01.

Problema reproducido: en vertical el guardián del puesto superior queda dentro de la copa; además, una
plantilla de tres guardianes no iniciaba Defender porque la configuración no declaraba perfil de runtime ni
capacidad y Battle aplicaba `legacy-reference` (máximo 2).

Cambio y por qué mejora una decisión/lectura:
- El guardián activo se dibuja con contorno oscuro, el anillo de selección pasa encima del sprite y el origen
  real del disparo tiene anillo y rombo propios. No se movió ningún origen ni hitbox: la geometría medida
  antes/después del cambio es idéntica.
- La ayuda pasa de una pista fija de cinco segundos a dos pistas por acción aprendida (primer apuntado y
  primer cambio) y no se repite al reabrir la defensa en la misma sesión.
- Mantener pulsado un retrato abre una ficha breve con etiqueta, descripción y recarga de reserva; soltar
  después no selecciona. Perder el foco cancela el gesto.
- Se conserva el rechazo fuera de alcance y se muestra el alcance, el punto pedido y el motivo.

Archivos propios: `scripts/battle_view.gd`, `scripts/run_hud.gd`, `scripts/main.gd`,
`scripts/refuge_ui.gd`, `tests/iteration_17_control.gd`, `tests/iteration_16_hud_flow.gd` (una aserción
actualizada al nuevo contador de ayuda), `tests/iteration_16_visual_fixture.gd` (opciones `--team` y
`--controlled`).

Pruebas ejecutadas y salida: 11 suites, 416 comprobaciones en verde
(`evidence/iteracion-17/g01/*.log`), incluidas `iteration_17_control` (25) e `iteration_17_fixtures` (36).
Capturas: `battle-g01-default.png`, `battle-g01-team3.png`, `battle-g01-team3-sentinel.png` y sus estados
de refugio, pausa, carta y resultado.

Evidencia visual/medición, condiciones y límites: `SubViewport` de 393×844 y 320×568 en esta PC; no es un
teléfono físico. La prueba de foco es sintética. La pista de anticipación contra Corredor no se implementó:
sigue como hipótesis que requiere observación humana.

Pendiente humano/dispositivo/audio: ninguna sesión humana ni dispositivo.

Riesgos o decisión necesaria: el contorno se suma al anillo; si en pruebas humanas resulta ruidoso, se puede
reducir a sólo anillo. No se modificó el balance.

Siguiente paquete: G02 — matriz de roles y cobertura.

## Plantilla de reporte por paquete

```text
Paquete/corte:
HEAD inicial → final:
Problema reproducido o hipótesis:
Cambio y por qué mejora una decisión/lectura:
Archivos propios:
Pruebas ejecutadas y salida:
Evidencia visual/medición, condiciones y límites:
Pendiente humano/dispositivo/audio:
Riesgos o decisión necesaria:
Siguiente paquete y archivos que va a tomar:
```
