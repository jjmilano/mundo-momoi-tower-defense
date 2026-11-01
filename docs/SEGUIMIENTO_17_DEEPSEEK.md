# Seguimiento 17 — ejecución de DeepSeek

Fecha de inicio: 01/11/2026. Autor de la ejecución: OpenCode / DeepSeek V4.1 Flash.
Encargo: `docs/PLAN_SUPERADOR_17_DEEPSEEK.md` (commit `38623b0`). Este documento es el tablero de
paquetes y el registro de pruebas; no acredita diversión, equilibrio ni compatibilidad.

## Estado de paquetes

| Paquete | Estado | Commit | Evidencia / nota |
| --- | --- | --- | --- |
| G00 — baseline, índice de pruebas y fixtures | verificado | `6159293` | `tests/iteration_17_fixtures.gd` (36 checks) y `evidence/iteracion-17/fixtures/manifest.json` |
| G01 — apuntado y lectura del guardián activo | verificado | `2b561af` | `tests/iteration_17_control.gd` (25 checks) y capturas `g01-*`; incluye corrección P0 de plantilla de tres guardianes |
| G02 — calibración de clases y cobertura | auditoría verificada | `d6c91f9` | Matriz de 30 microcasos y 80 escenarios completos; sin cambio de cifras porque la aceptación se cumple |
| G03 — director de hordas con ritmo | verificado | `a4b7fa4` | Roles, tregua, diferido acotado, avisos y estrés 25/40/60; 19 checks y escenarios antes/después |
| G04 — builds que transforman el combate | parcial: sin grabación de dos rutas | `6d1ea5b` | 12 mejoras y 2 evoluciones auditadas; rutas probadas contra ataques reales y vista compacta a 320×568 |
| G05 — enemigos y jefe con contrajuego | verificado | `7c72821` | Auditoría, interrupción y resistencia del jefe; 18 checks y victoria automática conservada |
| G06 — HUD orgánico y presentación | parcial: HUD/recompensa; arte no tocado | `350c927` | Marco de bandas, prioridad de dibujo y desglose de recompensa; capturas en cuatro tamaños |
| G07 — guardianes y armería visual | parcial: lista, no cuadrícula | `8459590` | Demostración de patrón con valores reales y armería con 100 piezas; 15 checks |
| G08 — progreso y economía | auditoría verificada | `14d4cec` | Auditoría de 10 defensas, compras exactas y próximo objetivo; 21 checks |
| G09 — expresividad audiovisual | verificado (rutas) | `919711b` | Cues de elección/evolución/jefe, límite de voces y enrutado; escucha real pendiente |
| G10 — rendimiento, arquitectura y legado | verificado (medición) | `de5f921` | Frame time real 18/25/40/60 a dos resoluciones; inventario de legado sin poda |
| G11 — entrega local y validación | verificado (técnico) / pendiente (humano) | `c787bd2` | Export v17, manifiesto, revisión web y protocolo humano; muestra de personas pendiente |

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

## G02 — reporte de cierre

Paquete/corte: G02 — calibración real de clases y cobertura.

HEAD inicial → final: `2b561af` → commit de G02.

Problema reproducido o hipótesis: el informe anterior comparaba roles con políticas distintas y no aislaba
la clase activa. Hipótesis: cada patrón debe tener al menos una situación donde conviene elegirlo, y la
plantilla inicial (Vigía + Tejedor) debe poder ganar con una política explícita sin metaprogresión.

Cambio y por qué mejora una decisión/lectura: no se cambió ninguna cifra. Se añadió evidencia que confirma
la ventaja de cada patrón y la viabilidad de la plantilla inicial. La matriz congela plantilla, posición,
equipo, semilla y ventana de 6 s; sólo cambia la clase activa. Los escenarios completos usan cinco semillas
fijas y cuatro políticas (sin input, apuntado inmediato, apuntado cada segundo y cambio al guardián que
alcanza). Las políticas eligen la primera mejora y usan poderes y emergencia, como una partida normal.

Resultados de la matriz (30 casos, `evidence/iteracion-17/g02/role-matrix.json`):

| Caso | Vigía | Tejedor | Paladín |
| --- | --- | --- | --- |
| `single_far` (200) | 46 de daño, baja en 2,25 s | 46, baja en 3,10 s | 30, deja 16 de vida; 296 pasos fuera de alcance |
| `group3_far` | 111, deja 27 | 138, limpia | 122, deja 16; 276 pasos fuera |
| `group5_far` | 122, deja 108 | **230, limpia** | 122, deja 108 |
| `group3_close` (85) | 111, deja 27 | 138, limpia | **138, limpia en 1,4 s** |
| `group5_close` | 111, deja 119 | 230, limpia en 3,0 s | **230, limpia en 1,4 s** |
| `tank_far` | **133 de daño** | 80 | 0; fuera de alcance |
| `runner_far` | baja en 1,45 s | baja en 2,30 s; 40 pasos fuera | baja en 4,20 s; 251 pasos fuera |
| `shaman_far` | baja en 3,20 s | baja en 4,50 s; 18 pasos fuera | 0; 360 pasos fuera |

Cada clase tiene una ventaja verificable: Vigía en blanco único/lejano y tanque; Tejedor en grupos
separados y a distancia; Paladín en grupos cercanos y en el menor tiempo de baja a corta distancia. La
debilidad de alcance del Paladín se conserva; no se le dio alcance global.

Escenarios completos (80 partidas, `evidence/iteracion-17/g02/full-scenarios.json`):

| Escenario | Plantilla | Política | Victorias | Vida media del árbol |
| --- | --- | --- | --- | --- |
| claro | Vigía+Tejedor (inicial) | sin input | 0/5 | 0 |
| claro | Vigía+Tejedor | apuntado inmediato | 5/5 | 0,86 |
| claro | Vigía+Tejedor | apuntado cada 1 s | 5/5 | 0,84 |
| claro | Vigía+Tejedor | cambio alcanzable | 5/5 | 0,90 |
| otoño | Vigía+Tejedor | apuntado inmediato | 5/5 | 0,96 |
| claro | tres guardianes | apuntado inmediato | 5/5 | 0,99 |
| otoño | tres guardianes | apuntado inmediato | 5/5 | 0,94 |

La plantilla inicial gana en las cinco semillas con una política explícita y pierde siempre sin input; no
hace falta comprar progreso permanente. La variación por semilla es pequeña en esta muestra y no demuestra
dificultad para personas.

Orden de escalado documentado: (1) estadística base de `data/units.json`; (2) valor resuelto por piezas,
gemas y afinidades en `_combat_effect_value`; (3) multiplicador de ataque = equipo × buff temporal (1,2) ×
árbol (`basic_damage_multiplier`, acotado 1,0–2,0) × cartas de Vigía/Paladín; (4) `_deal_damage` aplica
expuesto (×1,25 por defecto en Demoledor/jefe), lento del Tejedor y marcado (×1,25); (5) cadencia con suelo
de 0,3 s; recarga del árbol acotada 0,5–1,0 y la de Amparo 0,65–1,0. Los multiplicadores no anulan la
debilidad de alcance porque no modifican `range`.

Pruebas ejecutadas y salida: `iteration_17_role_matrix.gd` (30 casos) y
`iteration_17_full_scenarios.gd` (80 partidas) con salida 0; regresión de G01 y G00 en verde
(`evidence/iteracion-17/g01/*.log`).

Evidencia visual/medición, condiciones y límites: simulación headless, semilla fija y políticas
automáticas; no mide reacción humana, lectura ni diversión. El caso `both_sides` no aísla del todo el lado
porque la política persigue al enemigo más cercano; se conserva como indicador, no como prueba de alcance.

Pendiente humano/dispositivo/audio: playtest humano y teléfono.

Riesgos o decisión necesaria: el Paladín pasa cientos de pasos fuera de alcance en frentes lejanos. G03 debe
revisar la composición y los tiempos del encuentro (especialmente otoño) antes de plantear un aumento de
alcance; no se tocó su radio.

Siguiente paquete: G03 — director de hordas con ritmo.

## G03 — reporte de cierre

Paquete/corte: G03 — director de hordas con ritmo.

HEAD inicial → final: `d6c91f9` → commit de G03.

Problema reproducido o hipótesis: el calendario existente encadenaba eventos por tiempo sin declarar rol ni
presión, descartaba entradas al llenar la cola y podía vaciar la cola en un frame tras una pausa. Otoño y el
claro se diferenciaban sobre todo por sector y jefe.

Cambio y por qué mejora una decisión/lectura:
- Cada evento declara `role` (`swarm`, `front`, `threat`, `truce`), `pressure`, `priority` y `response_s`.
  El registro de combate guarda `director_event`, `director_truce`, `director_deferred` y
  `director_discarded` para poder leer frentes y picos.
- Tregua de 4 s a mitad del cruce en ambos santuarios: deja de entrar refuerzos, muestra «LA HORDA SE
  REPLIEGA» y no exige abrir un menú.
- Un evento que no cabe entero en la cola se difiere completo (no se parte su composición) hasta 8 s; si
  excede el límite se descarta y queda registrado. El jefe conserva prioridad y desplaza un común.
- La cola se drena como máximo a 1 enemigo cada ~0,15 s, así que reanudar no descarga todo en un frame.
- Avisos `threat_warning` para Chamán y Demoledor; se suman a los de jefe y élite.
- Otoño incorpora Demoledores en dos frentes y un Chamán junto al élite; el claro mantiene enjambres y el
  élite. La prioridad cambia por composición, no por multiplicar vida.

Archivos propios: `scripts/battle.gd`, `scripts/battle_view.gd`,
`data/scenarios/iteration_16_horde.json`, `data/scenarios/iteration_16_autumn.json`,
`tests/iteration_17_director.gd`, `tests/iteration_17_stress.gd`,
`tests/data/scenarios/iteration_17_stress.json`.

Pruebas ejecutadas y salida: `iteration_17_director` 19/19; regresión completa 12 suites y 435
comprobaciones en verde (`evidence/iteracion-17/g03/*.log`). El escenario de estrés local valida y mide
(`evidence/iteracion-17/g03/stress.json`):

| Enemigos | Media ms | p95 ms | Máximo ms | Vivos al final |
| --- | --- | --- | --- | --- |
| 25 | 0,46 | 2,19 | 5,31 | 24 |
| 40 | 0,81 | 4,99 | 7,64 | 39 |
| 60 | 1,46 | 10,52 | 15,13 | 59 |

Es simulación headless en esta PC; no son FPS de navegador ni de teléfono.

Escenarios completos antes/después (`evidence/iteracion-17/g02/full-scenarios-{before,after}-g03.json`):
la plantilla inicial sigue ganando 5/5 con política explícita y perdiendo 5/5 sin input. Claro: 0,86 de
vida media con apuntado inmediato (igual); otoño: 0,94 (antes 0,96). Tres guardianes: claro 0,99, otoño
0,95. La tregua y el escalonamiento no rompen la viabilidad; el cambio de otoño es pequeño y no demuestra
dificultad para personas.

Evidencia visual: `evidence/iteracion-17/g03/capture-run-result.png` (victoria automática con el director
nuevo, 152,1 s, 50 bajas, contenido `17.0-director`).

Pendiente humano/dispositivo/audio: ninguna sesión humana; la lectura de la tregua y de los avisos necesita
observación real.

Riesgos o decisión necesaria: la tregua sólo corta refuerzos; si en pruebas humanas no se percibe como
respiro, se puede añadir una pausa de daño enemigo explícita. El diferido de 8 s es una política de
producción; los eventos descartados quedan en el registro para revisarlos.

Siguiente paquete: G04 — builds que transforman el combate.

## G04 — reporte de cierre

Paquete/corte: G04 — builds que transforman el combate.

HEAD inicial → final: `a4b7fa4` → commit de G04.

Problema reproducido o hipótesis: el catálogo ya tenía tres familias, pero no había evidencia de que cada
ruta llegara al ataque real, de que las recetas se ofrecieran en el ticket correcto ni de que la vista de
carta fuera utilizable en el tamaño más pequeño.

Inventario: 12 mejoras (3 Vigía, 3 Tejedor, 3 Paladín, 2 de brotes, 1 de escuadrón), 2 evoluciones
(`Descarga triple`, `Raíces expansivas`) y 3 alternativas de árbol. No se añadieron cartas.

Rutas comprobadas:
- Vigía: `Tiro afinado` → `Rama bifurcada` ×2 + `Pulso de descarga` → `Descarga triple` (3 proyectiles).
- Tejedor: `Área de conjuros` / `Raíces persistentes` ×2 + `Corte de savia` → `Raíces expansivas`.
- Paladín: `Arco de guardia` ×2 + `Corte de raíz` / `Amparo presto`; no tiene evolución.

Cambio y por qué mejora una decisión/lectura:
- La carta conserva icono, título, destinatario, efecto y rango; en pantallas cortas oculta la línea
  «ALCANCE · Solo este guardián» (redundante) y baja la altura mínima para que las tres opciones y
  «Omitir mejora» quepan sin desplazamiento a 320×568.
- Al elegir una evolución se emite `evolution_unlocked(name)`; el HUD muestra un aviso breve
  «Evolución · <nombre>» reutilizando la banda de ayuda, sin abrir un panel ni tapar la amenaza.
- No se añadieron reroll, bloqueo de cartas ni compra en combate.

Archivos propios: `scripts/upgrade_choice_panel.gd`, `scripts/run_hud.gd`, `scripts/main.gd`,
`scripts/battle.gd`, `tests/iteration_17_builds.gd`.

Pruebas ejecutadas y salida: `iteration_17_builds` 26/26 y regresión completa 13 suites con 461
comprobaciones en verde (`evidence/iteracion-17/g04/*.log`). Comprobaciones clave:
`Tiro afinado` multiplica el daño real del Vigía; `Área de conjuros` el radio real del Tejedor;
`Arco de guardia` suma un objetivo; la evolución aparece tras la receta, se aplica y emite su nombre;
una mejora en rango máximo no se vuelve a ofrecer; un guardián ausente no recibe cartas de otra clase; dos
tickets conservan IDs distintos y no se aplican dos veces; la misma semilla produce la misma oferta.

Evidencia visual: `choice-g04-final-320.png` y `choice-g04-final-393.png`
(`evidence/iteracion-16/visual-20261031/`), con las tres cartas y el botón de omitir visibles.

Pendiente humano/dispositivo/audio: la percepción de las rutas y del aviso de evolución necesita una
sesión humana; no se grabó una partida con dos rutas distintas.

Riesgos o decisión necesaria: el Paladín no tiene evolución. Añadir una es una decisión de diseño y
contenido, no un bugfix; queda para Codex/Carlos. La vista compacta mantiene un solo toque para elegir; no
se introdujo confirmación en dos pasos.

Siguiente paquete: G05 — enemigos y jefe con contrajuego.

## G05 — reporte de cierre

Paquete/corte: G05 — enemigos y jefe con contrajuego.

HEAD inicial → final: `6d1ea5b` → commit de G05.

Auditoría (sin añadir especies):

| Enemigo | Amenaza | Aviso | Respuesta | Coste de ignorarlo | Recuperación |
| --- | --- | --- | --- | --- | --- |
| Brote | Presión básica, 8 de daño | 0,65 s | Área o foco | Daño sostenido al árbol | 1,5 s |
| Corredor | Urgencia, 38 de velocidad | 0,45 s | Foco rápido o control | Llega antes y abre hueco | 1,0 s |
| Demoledor | 38 de daño, 2,0 s de carga | Sí, con etiqueta | Interrumpir antes del impacto | Golpe grande al árbol | 2,6 s; expuesto 2,5 s ×1,25 |
| Chamán | Cura 20 en radio 105 cada 6 s | 2,0 s de canalización | Interrumpir o matar | Alarga la pelea | 2,0 s |
| Élite | 26 de daño, 1,8 s | Sí | Interrumpir | Golpe fuerte | 2,2 s; expuesto 3 s ×1,4 |
| Jefes | Dos patrones y fase 2 al 50 % | Aviso por patrón | Leer zona, cambiar de guardián, interrumpir | Golpes de 43–62 | 2,0–2,7 s |

Combinaciones ya presentes: Chamán protegido por brotes (claro `c2-03`) y élite con Chamán (otoño
`c2-05`). No se crearon especies ni combinaciones adicionales; el plan permitía como máximo dos.

Cambio y por qué mejora una decisión/lectura:
- El cambio de fase del jefe cancela su acción pendiente (`boss_action_cancelled`) en vez de heredar un
  golpe de la fase anterior. Regla explícita y registrada.
- Resistencia de control del jefe: 35 % base, +20 % por interrupción, máximo 75 %, expira a los 5 s sin
  control. Cada interrupción reduce el aturdimiento aplicado y deja recibo `boss_control_resisted`; el HUD
  muestra «RESISTE · CONTROL REDUCIDO» y el estado expone `boss_control_resistance`/`boss_control_stacks`.
  Evita cancelar al jefe para siempre sin volverlo inmune.
- No se añadió daño residual tras el resultado: el jefe muerto durante el aviso no golpea, y `_finish`
  congela tiempo y bajas.

Archivos propios: `scripts/battle.gd`, `scripts/battle_view.gd`, `data/enemies.json`,
`tests/iteration_17_enemies.gd`.

Pruebas ejecutadas y salida: `iteration_17_enemies` 18/18 y regresión completa 14 suites con 479
comprobaciones en verde (`evidence/iteracion-17/g05/*.log`). Comprobaciones clave: el Corredor gana terreno
más rápido; el Demoledor golpea si no se corta y su interrupción lo expone; el Chamán cura si completa y no
cura si se interrumpe; el jefe alterna sus dos patrones con aviso; la resistencia reduce aturdimientos
repetidos y expira; matar al jefe durante el aviso no daña al árbol; el resultado congela tiempo y bajas.

Evidencia visual: `evidence/iteracion-17/g05/capture-run-result.png` (victoria automática, 152,1 s,
50 bajas, contenido `17.0-director`).

Pendiente humano/dispositivo/audio: la lectura de avisos y la sensación de la resistencia del jefe
necesitan una sesión humana; no se probó en teléfono.

Riesgos o decisión necesaria: la resistencia del jefe es una mecánica nueva; si en pruebas humanas el jefe
se siente esponja o demasiado castigable, ajustar los tres valores de `data/enemies.json`. No se añadieron
inmunidades ni daño oculto.

Siguiente paquete: G06 — HUD orgánico y presentación del santuario.

## G06 — reporte de cierre

Paquete/corte: G06 — HUD orgánico y presentación del santuario.

HEAD inicial → final: `7c72821` → commit de G06.

Problema reproducido o hipótesis: las bandas verticales del encuadre se leían como un hueco; los números
flotantes podían tapar la retícula; la recompensa no separaba total y conversión.

Cambio y por qué mejora una decisión/lectura:
- El encuadre manual dibuja un borde sombreado arriba y abajo (`arena_camera._draw_arena_frame`) que funde
  las bandas con el mapa sin estirar el terreno ni recortar los frentes laterales.
- Prioridad de dibujo: efectos → señales de objetivo → motas/partículas/números → retícula y área efectiva.
  La retícula y el área de impacto quedan por encima de los números y la decoración.
- Resultado: total de luz y botón «Ver desglose» que despliega las líneas (victoria/avance, pieza o
  duplicado convertido, gemas, santuario desbloqueado y saldo). El botón cambia a «Ocultar desglose».
- La acción principal del resultado sigue siendo «Defender otra vez»; «Volver al refugio» queda secundaria.
  El estado de registro incompleto mantiene su aviso y la recompensa pendiente se reintenta por el diario.

Proyección mundo→pantalla documentada: mundo de 900×760 alrededor de `CENTER (450,350)`; zoom =
`min(ancho/900, alto/760)`; el terreno mide 1600×1066 y los frentes laterales entran a ±315 del centro más
el radio del enemigo. En modo manual la cámara no permite arrastre; en pantallas altas aparecen bandas que
ahora se enmarcan con el borde sombreado. No se estiran sprites ni se recortan frentes.

Archivos propios: `scripts/arena_camera.gd`, `scripts/battle_view.gd`, `scripts/main.gd`,
`tests/iteration_16_visual_fixture.gd` (informe de recompensa y captura del desglose).

Pruebas ejecutadas y salida: regresión completa 14 suites con 479 comprobaciones en verde
(`evidence/iteracion-17/g06/*.log`). El fixture visual informa `reward_lines` no vacío y
`breakdown_button_text = "Ocultar desglose"` tras pulsar el botón; capturas en 320×568, 393×844, 844×393 y
1440×900 (`battle-g06-final-*.png`, `result-g06-final-*.png`, `result-breakdown-g06-final-393x844.png`).
Las áreas táctiles de 44 px siguen cubiertas por `iteration_16_hud_flow`.

Evidencia visual/medición, condiciones y límites: `SubViewport` en esta PC; no es un teléfono físico. La
calidad reducida se apoya en «Movimiento: mínimo»; no se añadió un selector de calidad separado.

Pendiente humano/dispositivo/audio: revisión visual humana de la arena poblada y del desglose; teléfono
real.

Riesgos o decisión necesaria: el borde sombreado es sutil; si en una pantalla real no basta, se puede
ampliar la banda o añadir decoración segura, pero sin recortar frentes. El desglose añade una fila al
resultado; en 320×568 el resultado ya usa scroll.

Siguiente paquete: G07 — guardianes y armería con interacción visual.

## G07 — reporte de cierre

Paquete/corte: G07 — guardianes y armería con interacción visual.

HEAD inicial → final: `350c927` → commit de G07.

Problema reproducido o hipótesis: la ficha de guardián describía el rol con texto y cifras, pero no mostraba
la forma del ataque; la armería no se había probado con un inventario grande.

Cambio y por qué mejora una decisión/lectura:
- La ficha de guardián incorpora `PatternPreview`, una demostración que usa el alcance, la forma (línea,
  área o cono) y el radio reales de `data/units.json`. No aplica daño ni decide objetivos y respeta
  «Movimiento: mínimo».
- La armería conserva selección por ranura, comparación, afinidad, equipar/retirar, venta confirmada, gemas
  y forja; el scroll y la selección se conservan entre operaciones.
- La capacidad mostrada sale del perfil (`_capacity()`), no de un tres fijo; se probó con dos guardianes.

Archivos propios: `scripts/pattern_preview.gd` (nuevo), `scripts/refuge_ui.gd`,
`tests/iteration_17_armory.gd`, `tests/iteration_16_visual_fixture.gd` (opciones `--hub-page` y `--scroll`).

Pruebas ejecutadas y salida: `iteration_17_armory` 15/15 y regresión completa 15 suites con 494
comprobaciones en verde (`evidence/iteracion-17/g07/*.log`). Comprobaciones clave: 100 piezas de fixture se
cargan y guardan; la armería muestra al menos 50 piezas compatibles; seleccionar muestra comparación y
equipar; equipar marca «En uso»; vender acredita luz; equipado y venta persisten al recargar; la capacidad
sale del perfil; la demostración de cada clase usa alcance, forma y área reales.

Evidencia visual: `hub-g07-team-desktop.png` (ficha con la demostración del patrón) y
`hub-g07-team.png` (vista móvil con la ficha y las tarjetas de plantilla).

Pendiente humano/dispositivo/audio: revisión visual humana de la ficha y de la armería; teléfono real.

Riesgos o decisión necesaria: la armería sigue siendo una lista vertical con inspector, no una cuadrícula;
con 100 piezas es navegable pero larga. Cambiar a cuadrícula y añadir orden por reciente/compatible queda
como mejora posterior si una sesión humana lo pide. No se añadieron fixtures de 6/12 entradas porque sólo
existen tres definiciones; inventar personajes sería contenido falso.

Siguiente paquete: G08 — progreso y economía.

## G08 — reporte de cierre

Paquete/corte: G08 — progreso que invita a repetir sin tapar mal combate.

HEAD inicial → final: `8459590` → commit de G08.

Problema reproducido o hipótesis: no había una matriz de ingresos/gastos que separara luz permanente,
duplicados y compras, ni una comprobación de que morir temprano no fuera la mejor fuente de recursos.

Auditoría (`tests/iteration_17_economy.gd`, `evidence/iteracion-17/g08/economy.json`):
- Perfil inicial: 30 de luz. Secuencia de 10 defensas: 5 victorias, 3 derrotas con 1/2/3 capítulos y 2
  derrotas tempranas sin capítulos.
- Luz base: 5×15 + 2 + 4 + 6 + 1 + 1 = 89. Duplicados convertidos: 6. Piezas nuevas: 7, duplicadas: 3.
- Compras: vitalidad 5, precisión 5, renuevo 6 (16). Saldo final: 109, nunca negativo.
- Diez derrotas tempranas producen 10 de luz base (más duplicados), muy por debajo de cinco victorias (75).
- Reclamar el mismo `run_id` no duplica luz; el abandono no llama a la concesión.

Cambio y por qué mejora una decisión/lectura:
- La página Árbol muestra una sola línea de próximo objetivo: abrir otoño, comprar la mejora permanente
  asequible o reunir luz. No añade alertas, obligaciones diarias, anuncios ni tienda real.
- No se movieron recursos en la vista: las compras siguen pasando por `purchase_tree_upgrade` con recibo.

Archivos propios: `scripts/refuge_ui.gd`, `tests/iteration_17_economy.gd`.

Pruebas ejecutadas y salida: `iteration_17_economy` 21/21. La regresión de persistencia sigue cubierta por
`iteration_16_save_safety` (29) y `iteration_16_flow_migration` (61).

Evidencia visual: `hub-g08-objective.png` (línea «Próximo objetivo: Raíces vitales (5 luz)»).

Pendiente humano/dispositivo/audio: saber si la economía invita a repetir requiere personas; esta matriz
sólo describe escenarios de diseño.

Riesgos o decisión necesaria: la luz de derrota (2 por capítulo) puede seguir haciendo rentable alargar una
derrota; no se cambió sin datos humanos. La siguiente mejora permanente se sugiere por orden de rama, no por
impacto percibido.

Siguiente paquete: G09 — expresividad audiovisual.

## G09 — reporte de cierre

Paquete/corte: G09 — expresividad audiovisual sin ocultar la pelea.

HEAD inicial → final: `14d4cec` → commit de G09.

Problema reproducido o hipótesis: las señales visuales de ataque existían (anticipación, viaje, impacto,
recuperación, destello, sacudida), pero el audio no distinguía elección, evolución ni jefe, y no había una
prueba de rutas/límites.

Cambio y por qué mejora una decisión/lectura:
- Audio sintetizado en memoria: se añadieron `choice`, `evolution` y `boss`; el feedback enruta
  `boss_warning`/`boss_telegraph`/`boss_phase` a `boss`, `boss_defeated` a `win` y `evolution` a
  `evolution`. La carta reproduce `choice` al abrirse.
- Se conservan 8 voces, los topes de repetición por tipo y el silencio total al mutear. `played_count`
  permite probar rutas sin depender de escucha.
- No se añadieron shaders ni animaciones nuevas: se reutilizan anticipación/lunge, destello de impacto,
  respiración idle y los shaders `forest_light`/`heart_oak`. «Movimiento: mínimo» sigue siendo la versión
  reducida.

Archivos propios: `scripts/game_audio.gd`, `scripts/main.gd`, `tests/iteration_17_audio.gd`.

Pruebas ejecutadas y salida: `iteration_17_audio` 7/7 y regresión completa 17 suites con 522 comprobaciones
en verde (`evidence/iteracion-17/g09/*.log`). Comprobaciones: cues requeridos, 8 voces, fallo y disparo
limitados, silencio, enrutado de evolución/jefe/árbol/fallo y aviso de evolución con nombre.

Inventario de activos y encargo a Carlos:
- Kenney Tiny Town / Tiny Dungeon (CC0) y Pixelify Sans (OFL) siguen acreditados en `assets/vendor`.
- Terreno, props, retratos y enemigos pintados del proyecto son provisionales; no se atribuyen a Carlos.
- Audio: sintetizado en memoria, sin archivos ni licencias externas.
- Encargo propuesto a Carlos, por orden: árbol por capas (copa/tronco/raíces con pivote en la base),
  tres retratos/siluetas, una familia enemiga con siluetas distinguibles, dos animaciones de ataque
  (anticipación/golpe), impacto/idle y un set de iconos. Formato: PNG con alfa, 2×, pivote a los pies,
  atlas y resolución a acordar con el runtime ya medido.

Pendiente humano/dispositivo/audio: **escucha real pendiente**. No se puede afirmar mezcla, volumen ni
utilidad perceptiva desde headless. La lectura de anticipación/impacto necesita una sesión humana.

Riesgos o decisión necesaria: el audio sigue siendo sintético y provisional; si una escucha real detecta
saturación, ajustar `PLAYER_VOLUME_DB` o los topes antes de añadir más capas.

Siguiente paquete: G10 — rendimiento, arquitectura y retirada del legado.

## G10 — reporte de cierre

Paquete/corte: G10 — rendimiento, arquitectura y retirada del legado.

HEAD inicial → final: `919711b` → commit de G10.

Medición real con render (`tests/iteration_17_frame_time.gd`, `evidence/iteracion-17/g10/frame-time.json`):
Windows, AMD Ryzen 7 5800H, NVIDIA RTX 3070 Laptop, Godot 4.7.2, vsync desactivado, `SubViewport` con
Battle y BattleView, 240 frames tras 60 de calentamiento, apuntado y poderes activos.

| Resolución | Enemigos | p50 ms | p95 ms | Máximo ms | Draw calls |
| --- | --- | --- | --- | --- | --- |
| 1440×900 | 18 | 4,09 | 8,18 | 11,87 | 255 |
| 1440×900 | 25 | 4,80 | 8,90 | 13,62 | 280 |
| 1440×900 | 40 | 5,46 | 10,48 | 21,00 | 321 |
| 1440×900 | 60 | 7,64 | 16,70 | 34,94 | 394 |
| 393×844 | 18 | 4,53 | 8,55 | 14,27 | 255 |
| 393×844 | 25 | 4,56 | 9,14 | 14,29 | 258 |
| 393×844 | 40 | 5,50 | 10,29 | 20,75 | 321 |
| 393×844 | 60 | 7,73 | 17,08 | 36,16 | 394 |

El escenario de producción declara 18 vivos (cola 12); a esa densidad el p95 queda en 8,2–8,6 ms. El
presupuesto experimental de 16,7 ms se cumple hasta 40; a 60 queda en el límite y aparecen picos de ~35 ms.
No se promete nada para navegador ni teléfono: esta medición es de esta PC con ventana y render.

No se aplicó ninguna optimización nueva: no hay un cuello medido por encima del presupuesto en la densidad
de producción. La caché de objetivos de la iteración 16 se conserva; no se añadieron pooling ni partición
espacial por costumbre.

Inventario de legado (`rg` sobre `scripts/*.gd`):
- `assigned_posts`: 34 referencias (23 en `battle.gd`, 10 en `main.gd`, 1 en `profile_store.gd`). Defender
  no la usa, pero el fixture visual y parte de la migración/validación sí; no se retira sin prueba de
  dependencias.
- `legacy_static`: 7; `training_`: 5 (migración schema 1/2). Se conservan para no romper saves antiguos.
- `Entrenar`, `Incirsi` y `Anillo`: 0 en scripts; ya no están en la experiencia normal.
- `ring_bars`: usado sólo por el HUD heredado; `sector_buttons`: declarado y limpiado, sin uso. No se podó
  porque no hay problema jugable abierto que lo exija y el plan pide no borrar por costumbre.

Arquitectura: no se extrajo ningún subsistema; `battle.gd` sigue siendo la autoridad y la API de escena no
cambió. No se diseñó un motor genérico.

Pendiente humano/dispositivo/audio: rendimiento en navegador y teléfono, y tirones de creación de UI no
aislados; esta prueba no los cubre.

Riesgos o decisión necesaria: si el juego sube de 18 vivos en producción, repetir la medición antes de
anunciar 60. La poda de `assigned_posts`/`legacy_static` requiere un commit propio con pruebas de migración
y fixtures actualizados.

Siguiente paquete: G11 — entrega local y validación con personas.

## G11 — reporte de cierre

Paquete/corte: G11 — entrega local y validación con personas.

HEAD inicial → final: `de5f921` → commit de G11.

Regresión final: 17 suites, **522 comprobaciones en verde** (`evidence/iteracion-17/g11/*.log`), incluida
la histórica de flujo/migración (61). La sonda de estrés sigue midiendo 25/40/60 en headless y el frame time
real está en `evidence/iteracion-17/g10/frame-time.json`.

Export local: `exports/v17-opencode-20261101/{web,windows}` con Godot 4.7.2 y plantillas oficiales, salida 0
y registros sin errores. Manifiesto en `evidence/iteracion-17/g11/export-manifest.json`: HEAD `de5f921`,
rama privada, Godot `4.7.2.stable.official.ed1daf0bf`, fecha, presets y SHA-256 de cada archivo. El
manifiesto marca `dirty_tracked` por una actualización de evidencia (`stress.json`), no por código; el build
corresponde al código de `de5f921`.

Revisión del paquete web servido por HTTP local (Chrome, 1707×908, sin excepciones de consola):
- Arranque del refugio y línea de próximo objetivo.
- Inicio de defensa, apuntado con ratón y retícula visible.
- Pausa con espacio.
- Abandono confirmado y regreso al refugio.
- Compra de `Raíces vitales` y persistencia tras recargar (30 → 25 luz, 1/3).
- Carta y resultado **no se alcanzaron en navegador** por el limitado avance de la pestaña; ambos están
  verificados en la ejecución de escritorio (`iteration_16_visual_fixture`, capturas g06/g04).

Protocolo humano (10–15 min, sin explicación extensa):
1. Primera partida sin ayuda: observar si en 30 s entiende dónde apuntar y quién dispara.
2. Antes del minuto 2, comprobar si identifica una prioridad y cambia de guardián por una diferencia real.
3. Tras la primera carta, preguntar qué mejora eligió y qué cambió en su ataque.
4. Repetir con otra ruta de build (Vigía/Tejedor/Paladín) y preguntar qué probaría distinto.
5. Al perder, preguntar qué dañó al árbol y qué haría diferente; no sugerir la respuesta.
6. Registrar sin datos personales: comprensión de apuntado/cambio, primera elección, errores fuera de
   alcance, cambios motivados, lectura de amenaza y deseo de repetir.

Objetivo provisional: 4/5 personas nuevas completan apuntado + cambio + carta sin ayuda. **No hay muestra
todavía**; no se inventa ni se sustituye por bots. El build local queda listo para probar.

Pendiente: sesión humana, teléfono físico, audio real, carta/resultado en navegador y muestra de 4/5.

Apéndice para Drive (Codex sincroniza): «Corte 17: control y lectura del guardián activo, tres rutas de
build, director con tregua y diferido, contrajuego de jefe, HUD con desglose de recompensa, armería con 100
piezas y economía auditada. 522 comprobaciones en 17 suites; build local v17 con manifiesto. Pendiente:
sesión humana, teléfono, audio y carta/resultado en navegador. Sin publicación.»

## Tanda de correcciones R1–R4 (revisión de coordinación)

Fecha: 01/11/2026. Fuente revisada: `docs/REVISION_COORDINACION_17.md` (`70193d4`). HEAD de partida
`a9f5b85`.

### R1 — bloqueo del jefe por básicos que interrumpen

Reproducción (`tests/iteration_17_boss_lock.gd`): build legal de Paladín con familia Amparo 2/2
(`amparo_weapon_sentinel` + `amparo_bond_all`), jefe con vida completa, apuntado fijo al jefe durante 20 s.
Antes de la corrección: 8 avisos de jefe, **8 interrumpidos, 0 impactos, 0 golpes al árbol**; el jefe nunca
completó una acción. La ablación controlada sin ventana reproduce el contrato anterior con más claridad:
**16 avisos, 16 interrumpidos, 0 impactos, 0 golpes al árbol**. Se confirma el bloqueo.

Corrección en `scripts/battle.gd` y `data/enemies.json`:
- Una interrupción por ataque básico (`source == "amparo_basic"`) sigue cortando el ataque actual, pero
  deja `basic_interrupt_immunity` durante `basic_interrupt_window_s` (2,6 s) y una recuperación corta
  (0,8 s) en el jefe. Durante esa ventana los básicos no vuelven a cancelar; las habilidades con recarga
  siguen interrumpiendo y la resistencia de control sigue acortando su aturdimiento.
- Se registra `boss_basic_interrupt_window` y `interruption` con `reason: boss_interrupt_window`.
- No se cambió el daño, el alcance ni la utilidad de una interrupción oportuna.

Después de la corrección, en la misma ventana: 8 avisos, 4 interrumpidos, **3 impactos y 3 golpes al árbol**;
el jefe completó ataques y siguió recibiendo interrupciones puntuales. La prueba incluye la comparación
con/sin ventana (10 checks) y escribe `evidence/iteracion-17/r1/boss-lock.json` con ambos casos.

### R2 — limpieza de la suite de control

El aviso no era ruido del fixture: `RunHUD` sacaba `_portrait_separator` del árbol con `remove_child()` al
entrar en layouts móviles y no lo liberaba si el HUD se cerraba en ese estado. Quedaba un `VSeparator`
huérfano con su `StyleBoxFlat` (1 RID CanvasItem + 3 ObjectDB). Corrección: el separador permanece
emparentado y sólo se oculta/muestra. La prueba de control ahora recorre tres ciclos de orientación y
comprueba que el separador sigue en el árbol; con `--verbose` ya no aparecen instancias filtradas.
`iteration_17_control` pasa de 25 a 28 comprobaciones.

### R3 — carta y resultado en web aislada

Se sirvió el export v17 en un origen nuevo (`127.0.0.1:8771`), con pestaña activa
(`Page.bringToFront`, foco emulado, ventana normal). El build arranca, acepta apuntado, pausa, abandono y
persistencia. El avance de la partida sigue limitado por el navegador: con tiempo real sólo avanzó ~4 s en
20 s, y con `Emulation.setVirtualTimePolicy` se logró un avance de ~10 s (reloj 02:56 → 02:46, 1 XP y daño
visible), insuficiente para llegar a la carta. **Carta y resultado en web no se completaron**; se registra
el límite y no se repite el mismo intento. Los estados siguen verificados en la ejecución de escritorio.
Capturas: `evidence/iteracion-17/r3/web-r3-hub.png`, `web-r3-virtual-30s.png` y `web-r3-advance-4.png`
(avance de ~10 s con 1 XP y daño visible, sin carta).

### R4 — alcance y etiquetas

El tablero se corrigió para no presentar como completo lo que es auditoría o entrega parcial:
- G02 y G08: **auditoría verificada**, sin cambio de cifras ni prueba de retención.
- G04: rutas probadas, **sin grabación de dos partidas**; el Paladín sigue sin evolución.
- G06: HUD y recompensa; **no se modificaron animaciones, movimientos ni shaders**.
- G07: demostración de patrón y armería con 100 piezas; **lista vertical, no cuadrícula**; sin fixtures
  6/12 porque sólo hay tres definiciones.
- G09: rutas y límites de audio; **sin escucha real**.
- G10: medición y inventario; **sin poda de legado**.
- G11: build local y revisión web parcial; **carta/resultado web y muestra humana pendientes**.

### P3 — cue de apertura por ticket

Reproducción (`tests/iteration_17_choice_cue.gd`): dos `choice_id` distintos en cola. Antes de la
corrección, el segundo ticket no emitía cue porque `_update_run_progression_ui` ataba el aviso a
`run_choice_visible` (false→true) y el panel seguía visible al materializarse el siguiente. Resultado previo:
3/6 comprobaciones.

Corrección en `scripts/main.gd`: el aviso se ata a `run_choice_announced_id`; suena cuando el `choice_id`
vigente cambia, una sola vez por ticket, y se limpia cuando no hay elección. Repetir el mismo estado no
duplica la cue. Resultado: 6/6 comprobaciones; primera carta, segundo ticket, repetición y cierre/reapertura.

### Cierre de la tanda

Regresión final: 19 suites y **541 comprobaciones en verde** (`evidence/iteracion-17/p3/*.log`), incluidas
`iteration_17_boss_lock` (10), `iteration_17_control` (28) y `iteration_17_choice_cue` (6). El runtime cambió
en R1/R2 y en P3, así que el export vigente es `exports/v17-opencode-20261101-p3` (Web/Windows, salida 0) con
manifiesto en `evidence/iteracion-17/p3/export-manifest.json` (HEAD `dea07e0`); el export anterior `...-r2`
(HEAD `8280479`) se conserva como antecedente. Sin merge ni publicación.

## Integración posterior de coordinación y Luna — 01/11/2026

La continuación de DeepSeek se quedó sin actividad observable tres veces; se detuvo su ejecución sin descartar el diff y se entregó la continuación a dos Luna max con propiedad separada de archivos. No se ha confirmado la causa ni agotamiento de cuota. Registro: `COORDINACION_CONTINUIDAD_20261101.md`.

- G07 ahora incorpora cuadrícula, filtro, orden y comparación contextual antes del catálogo: commit `363c7fa`, cierre `CIERRE_G07_LUNA.md`. La captura revisada por coordinación en 320×568 muestra dos filas completas; el fixture informa dos columnas a 393×844 y tres a 1440×900. Las operaciones y el backend transaccional se conservan. Esto reemplaza la limitación anterior «lista vertical, no cuadrícula»; no valida teléfono físico ni secuencia humana de toques.
- G09 incorpora señales visuales diferenciadas de lanzamiento, viaje/impacto y recuperación, con geometría leída del combate, pausa y movimiento reducido: commit `fcd6b3a`, cierre `CIERRE_G09_LUNA.md`. El fixture propio tiene siete casos. No cambió la simulación ni los shaders: se conservaron los existentes porque añadir un postproceso no mejora por sí mismo la lectura. Coordinación revisó una captura del impacto del Paladín en vertical.
- Integración independiente sobre ambos commits: armería 39, combate 51, HUD 50 y control 28; **168 comprobaciones**, cuatro suites con salida 0 y sin avisos en sus logs. Evidencia nueva: `evidence/iteracion-17/integration-20261101-0624/`. No es otra ejecución completa de las 19 suites ni un playtest.
- Quedan abiertas las validaciones humanas, teléfono físico, escucha de audio y carta/resultado en navegador; tampoco se declara validado el gusto visual final. La evolución del Paladín y la poda de legado no se incorporaron en estos cortes.

Export integrado generado: `exports/v17-integrated-20261101/{web,windows}`, ambos presets con salida 0. El manifiesto `evidence/iteracion-17/integration-20261101-0624/export-manifest.json` identifica fuente `c78f392`, estado rastreado limpio y SHA-256 por archivo. El ejecutable exportado se arrancó en modo headless durante cinco frames con APPDATA aislado: salida 0 y stderr vacío. Eso comprueba arranque empaquetado, no una partida ni una revisión gráfica del export.

La fuente se verificó por código/capturas según los límites anteriores. El nuevo paquete Web no se recorrió interactivamente; la publicación sigue fuera de este alcance. La monitorización autónoma de escritores puede cerrarse al quedar ambos agentes terminados; la siguiente aceptación requiere jugar y revisar el build, sin inflar nuevamente el alcance para prolongar el trabajo.

## Plantilla de reporte por paquete

### Continuidad posterior 18–19

El corte 18 resolvió la ruta real de poderes de Defender y añadió la evolución experimental del Paladín; el 19 añadió resumen de daño efectivo y resultado con detalles plegables. Consultar `ESTADO_IMPLEMENTACION_18.md` y `ESTADO_IMPLEMENTACION_19.md`, además de sus manifiestos locales, antes de tratar los límites anteriores como estado actual. Esto no convierte las pruebas automatizadas en playtest ni resuelve teléfono físico, escucha o recorrido web pendiente.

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
