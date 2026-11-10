# Iteración 23 — aplicación del conocimiento de King Dies Rich a Mundo Momoi

Índice de la fase de implementación que siguió al paquete de conocimiento
`KDR_GAME_KNOWLEDGE` (capítulo 09, roadmap F0–F5). El trabajo está en la branch
`codex/kdr-f0-contratos`, commit `9f1b281` («feat: apply KDR research iteration 23…»).

Regla de identidad aplicada en toda la iteración: Momoi conserva su paleta carbón/ámbar, sus
textos y su lore; nada se copió de KDR (ni código, ni arte, ni nombres, ni sonido). Las
decisiones de diseño se tomaron desde el capítulo 09 y se validaron con las suites propias.

## Estado por fase

| Fase | Qué cambió | Test de aceptación | Documento |
| --- | --- | --- | --- |
| **F0** | `BalanceDB` (JSON manda, `.tres` solo referencial), `RngStreams` (run/loot/ui con FNV-1a estable), `contract_version` en `get_status()` | `iteration_23_balance_data` (42), `iteration_23_contract` (20) | — (código en `scripts/data/`) |
| **F1** | Escalado por capítulo, élites variantes, presupuesto por rol, telemetría de director y arnés de presión | `iteration_23_pressure` (12 corridas, aceptación PASS) | `ITERACION_23_KDR_F1.md` |
| **F2** | Rarezas y niveles 1–12, tablas de loot, botín extra por fuente, chatarra que protege lo valioso, descuento de mercado, save schema 4 con migración idempotente | `iteration_23_loot` (67) + `iteration_16_save_safety` (29) | `ITERACION_23_KDR_F2.md` |
| **F3** | Tercer umbral de afinidad (0/2/4/6) con dominio de familia (Senda/Raíz/Amparo) y UI «N/6» | `iteration_23_affinity` (84) | `ITERACION_23_KDR_F3.md` |
| **F4** | Dificultad Calma/Marcha/Asedio, hints persistidos, kits de equipo, botín visible en resultados + acceso a chatarra, back lógico, foco inicial y panel adaptado a móvil/desktop | `iteration_23_hub` (71) + refugios 21/22 | `ITERACION_23_KDR_F4.md` |
| **F5** | Ajustes reales persistidos (sonido, volumen 0–100, movimiento reducido), volumen aplicado al audio sintetizado, exportar/importar progreso validado y atómico | `iteration_23_settings` (52) | `ITERACION_23_KDR_F5.md` |

## Verificación usada antes del commit

- 16 suites de regresión clave: 826 checks, todas en PASS con perfil aislado
  (`MOMOI_TEST_APPDATA` = `APPDATA` = carpeta temporal).
- Batería amplia adicional (combate runtime, evolución, HUD, árbol, audio, director, enemigos,
  frame time, escenarios completos, matriz de roles, estrés, paladín, daño, horda, performance,
  input real): resultados en `work/momoi_f6/logs/` y en el informe de cierre.
- Capturas del hub final en `evidence/iteracion-23/f4/` (320×568, 393×844, 1440×900).

## Cómo reproducir

```powershell
$env:MOMOI_TEST_APPDATA = 'C:\Users\jjmil\AppData\Local\Temp\momoi_perfil_aislado'
$env:APPDATA = $env:MOMOI_TEST_APPDATA
$godot = 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --path 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi' --script res://tests/iteration_23_hub.gd
```

### Batería amplia adicional (headless, mismo perfil aislado)

PASS: `iteration_16_combat_runtime` 51 · `iteration_16_evolution` · `iteration_16_hud_flow` 50 ·
`iteration_16_tree_progress` 19 · `iteration_17_audio` 7 · `iteration_17_boss_lock` 10 ·
`iteration_17_builds` 26 · `iteration_17_choice_cue` 6 · `iteration_17_control` 28 ·
`iteration_17_director` 19 · `iteration_17_enemies` 18 · `iteration_18_paladin_rebuff` 101 ·
`iteration_19_damage_summary` 44 · `iteration_20_horde` 52.

Sondas de datos (imprimen su propio informe y salen en 0): `iteration_17_frame_time` (p95 de
pared 6,9–7,2 ms a 1440×900 y 393×844, con 18–60 vivos), `iteration_17_full_scenarios`,
`iteration_17_role_matrix`, `iteration_17_stress` (p95 2,18 / 4,91 / 10,54 ms con 25 / 40 / 60
vivos).

No evaluables en headless porque requieren ventana nativa (así lo documentan
`CIERRE_20_DEEPSEEK.md`, `COMBATE_20_UI.md` y `RENDIMIENTO_20.md`): `iteration_20_hud`
(se cuelga esperando dibujo real), `iteration_20_performance` (su propio informe pide render
nativo) y `iteration_20_real_input` (input por viewport real). En la entrega 22 constan PASS
en sus corridas nativas; esta iteración no las re-ejecutó.

Fallo preexistente verificado, no introducido por esta iteración:
`iteration_18_paladin_defender_route` da 1/18 (falla «se prepara el control de compatibilidad
legacy antiguo»: el perfil `tree_command_20` exige apuntado manual y la fixture legacy
provoca el error esperado antes de la comprobación). Se reprodujo igual en un worktree limpio
del commit anterior `a980811`, así que queda fuera del alcance de F1–F5.

## Límites conocidos (documentados, no ocultos)

- **i18n ES/EN**: diferida. La UI tiene cientos de cadenas de UI más contenido (ítems,
  habilidades, guardianes, lore) en datos; una traducción parcial daría un juego mitad
  inglés/mitad español. Es una fase propia con extracción de cadenas + archivos de locale +
  test de paridad.
- Exportar/importar requiere escritorio (FileDialog); en web solo avisa.
- Las pruebas de sonido verifican estado y `volume_db`, no percepción subjetiva.
- No se probó en dispositivo móvil físico; sí layout móvil simulado y capturas.

## Artefactos

- Código y datos: `scripts/data/{balance_db,rng_streams,loot_tables}.gd`,
  `data/balance/{stats,chapters,loot_tables}.json`, cambios en
  `scripts/{battle,item_inventory,expedition_store,profile_store,game_audio,main,refuge_ui}.gd`.
- Tests: `tests/iteration_23_{balance_data,contract,pressure,loot,affinity,hub,settings}.gd`.
- Documentos: `docs/ITERACION_23_KDR_F{1,2,3,4,5}.md` y este índice.
