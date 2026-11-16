# Iteración 23 — aplicación del conocimiento de King Dies Rich a Mundo Momoi

Índice de la fase de implementación que siguió al paquete de conocimiento
`KDR_GAME_KNOWLEDGE` (capítulo 09, roadmap F0–F5 y F6 de i18n). El trabajo está en la branch
`codex/kdr-f0-contratos`: commit `9f1b281` (fases F0–F5) y commit `1e18173` (fase F6, i18n
ES/EN, QA y evidencia).

La copia íntegra del paquete de conocimiento (12 documentos) vive desde la iteración 28 en
[`docs/research/kdr-1.8.0/`](research/kdr-1.8.0/README.md), con procedencia, método y etiquetas de
certeza; la operación de merge y su verificación están en
[ITERACION_28_MERGE](../ITERACION_28_MERGE.md). Este índice conserva el registro de cómo se aplicó
cada fase al juego.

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
| **F6** | i18n ES/EN completa: núcleo `L10n` sin autoload, catálogo de UI (622 mensajes) y de contenido (14 secciones / 79 entradas), cableado de textos dinámicos, idioma persistido en el expediente y conmutador en ajustes | `iteration_23_i18n` (60), `iteration_23_i18n_content` (261), `iteration_23_i18n_ui` (45) | `ITERACION_23_KDR_I18N.md` |

## Verificación antes del merge

- **Batería headless completa** (`work/momoi_f6/verify_all.ps1`, perfil aislado por suite,
  35 suites): **35/35 PASS**, 1.641 checks + 12 corridas del arnés de presión; sin fallos ni
  suites omitidas. Logs y `summary.json` en `work/momoi_f6/verify/`.
- **Ventana nativa** (sin `--headless`, código final `1e18173`): `iteration_20_hud`
  PASS 60/60, `iteration_20_performance` PASS 8/8 filas con `problems: []` (p95 7.31–12.16 ms
  a 1440×900 y 7.53–11.69 ms a 393×844, con 18–60 vivos) e `iteration_20_real_input` PASS.
  Detalle en `ITERACION_23_KDR_NATIVE_EVIDENCE.md` y `evidence/iteracion-23/native/`.
- Fallo preexistente corregido: `iteration_18_paladin_defender_route` 18/18
  (`ITERACION_23_KDR_QA.md`).
- Capturas: hub final en `evidence/iteracion-23/f4/` (320×568, 393×844, 1440×900) y ES/EN en
  `evidence/iteracion-23/i18n/` (12 PNG verificados).

## Cómo reproducir

```powershell
$env:MOMOI_TEST_APPDATA = 'C:\Users\jjmil\AppData\Local\Temp\momoi_perfil_aislado'
$env:APPDATA = $env:MOMOI_TEST_APPDATA
$godot = 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --path 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi' --script res://tests/iteration_23_hub.gd
```

### Batería headless completa (runner propio)

```powershell
& 'C:\Users\jjmil\Documents\King dies rich KDR\work\momoi_f6\verify_all.ps1'
```

El runner crea un perfil temporal por suite, escribe logs en `work\momoi_f6\verify\logs\` y
un `summary.json`; la presión cuenta como PASS cuando su línea `PRESSURE23` trae
`"acceptance_pass": true`.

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

No evaluables en headless porque requieren ventana nativa (`CIERRE_20_DEEPSEEK.md`,
`COMBATE_20_UI.md`, `RENDIMIENTO_20.md`): `iteration_20_hud`, `iteration_20_performance` e
`iteration_20_real_input`. Re-ejecutadas en ventana nativa el 2026-11-10 (primero sobre
`ffc512d` y de nuevo sobre el código final `1e18173`): PASS las tres; comandos, tablas de p95,
capturas y límites en `ITERACION_23_KDR_NATIVE_EVIDENCE.md` y
`evidence/iteracion-23/native/`.

Fallo preexistente **corregido**: `iteration_18_paladin_defender_route` daba 1/18 porque la
fixture legacy copiaba `_battle_config_for_run()` de Main, que desde la iteración 20 fija el
perfil `tree_command_20` (opt-in, exige apuntado manual); el test nunca se había actualizado
desde `e5e9fa6`. El arreglo toca solo la fixture (`combat_profile_id=""`, `defense_mode="wall"`)
y la suite pasa 18/18; detalle y regresiones en `ITERACION_23_KDR_QA.md`.

## Límites conocidos (documentados, no ocultos)

- **i18n ES/EN**: completa (fase F6). El español sigue siendo la fuente y el idioma por
  defecto; el inglés se activa en ajustes y se persiste en el expediente. Los catálogos
  (`data/locale/ui_en.json`, `content_en.json`) se mantienen a mano: texto nuevo en español
  necesita su entrada EN o se muestra la fuente. Detalle en `ITERACION_23_KDR_I18N.md`.
- Exportar/importar requiere escritorio (FileDialog); en web solo avisa.
- Las pruebas de sonido verifican estado y `volume_db`, no percepción subjetiva.
- No se probó en dispositivo móvil físico; sí layout móvil simulado y capturas.

## Artefactos

- Código y datos: `scripts/data/{balance_db,rng_streams,loot_tables}.gd`,
  `data/balance/{stats,chapters,loot_tables}.json`, `scripts/l10n.gd`,
  `data/locale/{ui_en,content_en}.json`, cambios en
  `scripts/{battle,battle_view,item_inventory,expedition_store,profile_store,game_audio,main,refuge_ui,run_hud}.gd`.
- Tests: `tests/iteration_23_{balance_data,contract,pressure,loot,affinity,hub,settings}.gd`,
  `tests/iteration_23_i18n{,_content,_ui}.gd` y la fixture corregida
  `tests/iteration_18_paladin_defender_route.gd`.
- Documentos: `docs/ITERACION_23_KDR_F{1,2,3,4,5}.md`, `ITERACION_23_KDR_I18N.md`,
  `ITERACION_23_KDR_QA.md`, `ITERACION_23_KDR_NATIVE_EVIDENCE.md` y este índice.
- Evidencia: `evidence/iteracion-23/{f4,i18n,native,pressure23}/`.
