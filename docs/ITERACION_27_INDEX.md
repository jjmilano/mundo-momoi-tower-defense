# Iteración 27 — Índice de cierre: historial de defensas

Fecha: 2026-11-13. Rama de trabajo: `codex/iter27-historial`, base `main` `1ee3ec1`.
Commit de código y evidencia: `f4f5aa9` («feat: record recent defenses in the codex (iteration 27)»).
Estado: cerrada, verificada, integrada por fast-forward en `main` y pusheada.

## 1. Qué se implementó

El refugio gana una lectura concreta del pasado reciente: las **10 últimas defensas** quedan
guardadas en el perfil y se muestran en el **Códice** como «Últimas defensas» (hasta cinco filas
visibles), con resultado, capítulo alcanzado, duración y luz obtenida.

| Pieza | Archivo | Detalle |
|---|---|---|
| Datos | `scripts/expedition_store.gd` | `HISTORY_LIMIT = 10`; clave aditiva `history` en el perfil (schema 4 sin subir); validación, migración, registro atómico en `award_run_result` y `run_history()` |
| UI | `scripts/refuge_ui.gd` | `_build_history_section()` dentro del Códice: `RefugeHistorySection`, filas `RefugeHistoryRow_N`, estado vacío y colores por resultado |
| Textos | `data/locale/ui_en.json` | +5 mensajes (680 en total): título, vacío, Victoria/Derrota y formato de fila |
| Verificación | `tools/verify_all.ps1` | bate a 43 suites con `iteration_27_history` |
| Test | `tests/iteration_27_history.gd` | 46 checks (contratos del store + UI real ES/EN) |
| Doc | `docs/ITERACION_27_HISTORIAL.md` | contrato, derivación, compatibilidad, límites |

No se toca combate, economía, dificultad ni gates; el único cambio de UI es una sección dentro del
scroll del Códice. Detalle completo del contrato en [ITERACION_27_HISTORIAL](ITERACION_27_HISTORIAL.md).

## 2. Verificación

- **Suite nueva:** `iteration_27_history` → `RESULT | PASS | 46 iteration 27 history checks`.
- **Dirigidas:** 8/8 PASS, 427 checks (`i18n_lint`, `ux`, `hub`, `21_refuge`, `22_refuge`,
  `22_economy`, `16_save_safety`, `27_history`).
- **Batería completa:** `tools/verify_all.ps1` → **43/43 suites PASS, 2.142 checks, exit 0**
  (`work/iter27/verify_final/summary.json`).
- **Nativas** (ventana real, código final, `work/iter27/native`, evidencia en
  `evidence/iteracion-27/native/`): `hud` exit 0 en 5,9 s; `performance` exit 0 en 28,5 s;
  `real_input` exit 0 en 3,7 s; sin timeouts ni stderr. Frame time nativo de la pasada de
  performance:

| Ventana | Vivos | p50 | p95 | máx | draw calls |
|---|---|---|---|---|---|
| 1440×900 | 18 | 6,09 ms | 10,91 ms | 20,02 ms | 288 |
| 1440×900 | 25 | 6,06 ms | 9,72 ms | 14,85 ms | 305 |
| 1440×900 | 40 | 6,10 ms | 10,62 ms | 16,58 ms | 330 |
| 1440×900 | 60 | 7,44 ms | 11,81 ms | 19,23 ms | 460 |
| 393×844 | 18 | 6,05 ms | 10,73 ms | 19,24 ms | 303 |
| 393×844 | 25 | 6,06 ms | 7,74 ms | 12,14 ms | 322 |
| 393×844 | 40 | 6,06 ms | 9,06 ms | 15,33 ms | 349 |
| 393×844 | 60 | 7,21 ms | 11,31 ms | 18,40 ms | 457 |

  `problems: []` en las ocho filas; p95 por debajo de 16,6 ms en todos los casos (los máximos
  puntuales de 19–20 ms son picos aislados, no p95).

## 3. Build y paquete

Generado por `tools/build_release.ps1` desde el commit `f4f5aa9` con árbol tracked limpio
(`tracked_dirty_count = 0`), y empaquetado con `tools/package_release.ps1`:

| Artefacto | Tamaño | SHA-256 |
|---|---|---|
| Windows `MundoMomoi.exe` | 135.935.480 B | `b9d80918…b005f585` |
| Web total (9 archivos) | 66.516.879 B | — |
| Web `index.pck` | — | `1c365a04…74229f7` |
| Web `index.wasm` | — | `fc74679e…9bfa57d0` |
| `mundo-momoi-web-iter27.zip` | 36.735.041 B (16 archivos) | `86d3d92488bb…e4e1e` |
| `mundo-momoi-windows-iter27.zip` | 65.611.028 B (8 archivos) | `d6bc3aa2ad6c…fa91e9` |

`FORBIDDEN_CLEAN=True` (sin `tests/`, `docs/`, `evidence/`, `tools/`, `tmp/` ni perfiles),
`SHA256SUMS.txt` con 9 entradas recalculadas OK, zips verificados por extracción (16 y 8 archivos),
`PACKAGES.json` con `uploaded: false`. Todo en `exports/iter27/` (ignorado por git).

## 4. Reproducción

```powershell
pwsh -NoProfile -File tools\verify_all.ps1 -WorkRoot <work>\verify27
pwsh -NoProfile -File tools\run_native_suite.ps1 -Suite hud -WorkRoot <work>\native -EvidenceRes res://evidence/iteracion-27/native
pwsh -NoProfile -File tools\run_native_suite.ps1 -Suite performance -WorkRoot <work>\native -EvidenceRes res://evidence/iteracion-27/native
pwsh -NoProfile -File tools\run_native_suite.ps1 -Suite real_input -WorkRoot <work>\native -EvidenceRes res://evidence/iteracion-27/native
pwsh -NoProfile -File tools\build_release.ps1 -OutputRoot exports\iter27 -WorkRoot <work>\release
pwsh -NoProfile -File tools\package_release.ps1 -ReleaseRoot exports\iter27 -Label iter27 -WorkRoot <work>\package
```

## 5. Límites reales

- **Registro, no analítica.** Guarda 10 entradas locales; no hay medias por capítulo, series
  temporales ni comparación de builds.
- **Sin botín por defensa.** El loot sigue viviendo en el resultado inmediato y el inventario.
- **Sin borrado manual.** El historial se conserva mientras exista el perfil; el export/import de
  progreso lo incluye porque viaja dentro del payload del perfil.
- **Nativas de una pasada.** La evidencia nativa es una ejecución por suite; sirve como gate, no
  como estudio de rendimiento sostenido.
- **Sin publicación.** No se subió nada a itch.io ni a Drive; la demo pública sigue en corte22.
  El paquete está listo y verificado localmente.
- **Sin juicio de diversión.** La verificación acredita contratos, migración, i18n, regresiones y
  rendimiento; no demuestra que el historial mejore la retención real.

## 6. Commits

- `f4f5aa9` — historial de defensas: perfil, Códice, textos, test, evidencia nativa, README y doc.
- Commit de cierre — este índice y el puntero actualizado en `main`.
