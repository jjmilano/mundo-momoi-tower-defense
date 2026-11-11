# Iteración 24 — Plan de mejoras pendientes y ejecución

Cierre: 2026-11-11. Rama: `codex/iter24-mejoras`, integrada por fast-forward en `main` y
pusheada a `origin` el 2026-11-11 a pedido del usuario.
Estado: W1–W6 completados, verificación completa y builds locales. No publicado.

> **Nota de continuidad — iteración 25:** el corte siguiente tomó los pendientes de esta iteración
> (higiene de `.import`, paquete de publicación, QA web 320/844, gate de performance, i18n del texto
> dibujado y pulido UX 320/1440). Resultados actuales de las suites que este índice cita: UX **93**
> checks (antes 84), lint i18n **44** (antes 42) y battleview **71** (antes 44); el resto sigue en
> verde. Índice y límites: [ITERACION_25_INDEX](ITERACION_25_INDEX.md).


## 1. Por qué existe esta iteración

Después de la iteración 23 (KDR → Momoi: balance, loot, afinidades, refugio, ajustes, i18n) quedaban
pendientes conocidos en tres frentes: calidad de la localización, entrega/build y experiencia móvil.
El pedido fue: *"que quedó pendiente para mejorar, un plan detallado y que cada agente se encargue"*.
El plan vive en `docs/ITERACION_24_PLAN.md`; este documento es el índice de resultados.

## 2. Entregas por frente

| Frente | Documento | Tests | Evidencia |
|---|---|---|---|
| W1 · i18n lint | `docs/ITERACION_24_I18N.md` | `tests/iteration_24_i18n_lint.gd` (42) | reporte JSON del runner |
| W2 · release/CI | `docs/ITERACION_24_RELEASE.md` | runners `tools/verify_all.ps1`, `tools/build_release.ps1`, `tools/run_native_suite.ps1` | `evidence/iteracion-24/release/` |
| W3 · QA web | `docs/ITERACION_24_WEB.md` | `tools/web_qa/**` + escenarios | `evidence/iteracion-24/web/` |
| W4 · UX/accesibilidad | `docs/ITERACION_24_UX.md` | `tests/iteration_24_ux.gd` (84) | `evidence/iteracion-24/ux/` |
| W5 · ritmo de combate | `docs/ITERACION_24_PACING.md` | `tests/iteration_23_pressure.gd` (ampliado) | `evidence/iteracion-24/pacing/` |
| W6 · i18n del campo de batalla | `docs/ITERACION_24_I18N_BATTLEVIEW.md` | `tests/iteration_24_i18n_battleview.gd` (44) | — |
| W0 · integración | este índice + `README.md` + plan + fixes W3-01/W3-04 | batería completa | `evidence/iteracion-24/native/`, `web/final-smoke/` |

### Resultados principales

- **i18n**: catálogo UI 667 mensajes (eran 622 antes de la iteración). Lint que vigila paridad de
  especificadores, vacíos, diacríticos ES infiltrados, estáticos visibles no catalogados y contenido
  por campo. Corregidos: flecha «→» (glifo inexistente en las fuentes web) y overlay de mejora en
  español dentro del modo EN.
- **Build limpio**: Windows 135.913.648 B (antes 140.674.768 B) con 0 coincidencias de patrones
  prohibidos (`tmp/`, perfiles de prueba, logs de QA); Web compatible con servidor estático.
  El ahorro grande esperado no existe: de los 81,6 MB de `tmp/` solo 4,76 MB eran empaquetables.
- **QA web**: flujo completo en navegador (hub ES → Ajustes → EN → Defender → combate → pausa →
  resultado → hub) a 393×844 y matrices de 320×568, 844×393 y 1440×900; recarga con idioma y
  guardado persistentes. Hallazgos W3-01/W3-04 corregidos y reverificados en el build final.
- **UX móvil**: santuarios sin recorte a 320, acción rápida Equipar/Retirar alcanzable sin scroll,
  inventario visible en el primer frame, foco de teclado visible y único atajo de atrás.
- **Ritmo**: `empty_seconds` máximo 63,8 s → 8,8 s (−86 %) escalonando llegadas por distancia, sin
  tocar vida/daño/velocidad/conteos; gates de presión F1 intactos (3 AFK ya no gana).

## 3. Verificación

### Headless (38 suites, 1.811 checks, PASS)

`tools/verify_all.ps1 -WorkRoot <workdir>` — perfil aislado por suite, salida `summary.json`.
Cubre, entre otras: `iteration_23_pressure` (12 corridas de aceptación), i18n 60/261/45, lint 42,
UX 84, battleview 44, hub 71, settings 52, loot 67, affinity 84, balance 42, contract 20,
economy 55, save safety 29, combat 115, horde 52, paladin_route 18.

### Nativo (ventana real, 3 suites)

`tools/run_native_suite.ps1 -WorkRoot <workdir> -EvidenceRes res://evidence/iteracion-24/native`

| Suite | Resultado | Tiempo |
|---|---|---|
| `iteration_20_hud` | PASS 60/60 | 6,6 s |
| `iteration_20_performance` | PASS 3 pasadas × 8 filas, `problems: []` | 32,1 s c/u |
| `iteration_20_real_input` | PASS | 4,1 s |

Frame time de pared (p95) con 18/25/40/60 vivos:

| Viewport | p95 (ms) | Máximo (ms) |
|---|---|---|
| 1440×900 | 8,93 – 15,66 | 16,26 – 41,10 |
| 393×844 | 9,40 – 22,48 | 14,13 – 38,91 |

En el punto de diseño (40 vivos) el p95 queda en 9,99–14,28 ms (1440×900) y 10,24–13,52 ms (393×844),
dentro del objetivo de 16,6 ms. Con 60 vivos hubo un pico aislado de 22,48 ms en una de las tres
pasadas; no se considera regresión (dispersión entre pasadas ≤ 9,86 ms y el escenario de 60 vivos es
estrés, no referencia).

### Web

Ver `docs/ITERACION_24_WEB.md` y `evidence/iteracion-24/web/`: 5 escenarios Playwright, matrices
ES/EN y 4 tamaños, recarga con persistencia, más el smoke final del build corregido
(`final-smoke/`). Sin errores de página ni fallos de red bloqueantes.

## 4. Builds de esta iteración (locales, gitignored)

| Artefacto | Tamaño | Notas |
|---|---|---|
| `exports/iter24/windows/MundoMomoi.exe` | 135.913.648 B | sin `tmp/`; sha256 en `exports/iter24/MANIFEST.json` |
| `exports/iter24/web/` | 66.495.051 B (9 archivos) | servir por HTTP (wasm); `index.pck` 26.643.364 B |

## 5. Cómo reproducir

```powershell
# Suites headless (perfil aislado por suite)
pwsh -File tools\verify_all.ps1 -WorkRoot C:\ruta\work\verify

# Suites nativas (requieren sesión gráfica)
pwsh -File tools\run_native_suite.ps1 -WorkRoot C:\ruta\work\native -Suite iteration_20_hud
pwsh -File tools\run_native_suite.ps1 -WorkRoot C:\ruta\work\native -Suite iteration_20_performance
pwsh -File tools\run_native_suite.ps1 -WorkRoot C:\ruta\work\native -Suite iteration_20_real_input

# Builds
pwsh -File tools\build_release.ps1 -WorkRoot C:\ruta\work\release

# QA web (Python + Chromium)
python tools\web_qa\serve_web.py exports\iter24\web 18725
node tools\web_qa\run_qa.mjs --scenario <escenario.json> --out <salida>
```

## 6. Límites declarados

- No se publicó en itch ni se subió a Drive; el merge a `main` y el push a `origin` sí se hicieron a
  pedido explícito del usuario (los límites de entrega pública siguen vigentes).
- Sin dispositivo físico, sin audio real y sin táctil real; la QA web usa Chromium programático.
- El juicio humano de diversión/belleza sigue pendiente; los tests prueban contratos y layout.
- El objetivo de ahorro ≥20 MB no se alcanzó (4,76 MB reales, causa medida y documentada).
- El catálogo EN es mantenido a mano; el lint detecta huecos de UI y contenido, no estilo de traducción.
- Ruido conocido en `git status`: 27 `.import` con diff de fin de línea generado por reimport de Godot
  (no se commitea) y evidencia reescrita por tests que debe revertirse antes de commitear.
