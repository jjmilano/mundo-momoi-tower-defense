# Iteración 25 — Mejora continua (roadmap ejecutable)

Rama de trabajo: `codex/iter25-continuo` (base `main` = `4bc2d6e`).
Ejecutor: bucle Ralph (rondas con contexto fresco). Protocolo operativo detallado en
`C:\Users\jjmil\Documents\King dies rich KDR\work\ralph\PROTOCOL.md`.
Estado por ronda: `C:\Users\jjmil\Documents\King dies rich KDR\work\ralph\STATE.md`.

Cada ítem se completa en una o más rondas: implementar, verificar, documentar, commitear por rutas
explícitas, pushear la rama y marcar el checkbox. No detenerse por límites autoimpuestos; solo por
bloqueo real (credenciales externas, dispositivo físico) — en ese caso se marca `BLOQUEADO` con
causa y se continúa con el siguiente ítem.

## Ítems

- [x] **R1 · Higiene de repo: ruido de `.import`.** Añadir `*.import -text` a `.gitattributes`,
      renormalizar solo `assets/**/*.import` (rutas explícitas), commit y comprobar que ejecutar
      Godot (por ejemplo `--check-only --script res://scripts/l10n.gd`) ya no deja `.import`
      modificados en `git status`. Criterio: `git status --porcelain | Select-String '\.import'`
      vacío tras una corrida de Godot; suites de humo (`iteration_23_balance_data`,
      `iteration_23_contract`) PASS.
      _Hecho (9bba0fa):_ `*.import -text` en `.gitattributes` y `output/**/*.import` en `.gitignore`;
      25 `.import` del árbol normalizados a LF (los blobs ya eran LF). Verificado: Godot
      `--check-only` exit 0, balance_data 42 checks PASS, contract 20 checks PASS,
      `git status --porcelain | Select-String '\.import'` vacío y 300/300 `assets/**/*.import` en
      `i/lf w/lf`. Evidencia: `evidence/iteracion-25/r1-import-hygiene.txt`.

- [x] **R2 · Paquete de publicación listo (sin publicar).** Generar build final con
      `tools/build_release.ps1`, empaquetar en `exports/iter25-release/`
      (`mundo-momoi-web-iter25.zip`, `mundo-momoi-windows-iter25.zip`, `SHA256SUMS.txt`,
      `MANIFEST.json`), verificar integridad (Expand-Archive en temporal + servir la web + smoke
      Playwright), y escribir `docs/ITERACION_25_PUBLICACION.md` con checklist de subida a itch
      (título, descripción, tags, capturas, requisitos). No subir nada a itch/Drive.
      Criterio: smoke `ok=true`, 0 pageerrors, SHA256 recalculados coinciden, doc en español.
      _Hecho (build 17f00b4):_ `tools/build_release.ps1` exit 0 (Windows 135.913.648 B en 37,0 s;
      web 66.495.051 B en 9 archivos, 17,3 s; forbidden_clean y dirty=0). Nuevo
      `tools/package_release.ps1`: web ZIP 36.715.112 B, Windows ZIP 65.590.266 B, CRC leído
      completo, extracción 16/8 entradas sin diferencias, `SHA256SUMS.txt` (9 hashes) y
      `-VerifyOnly` 11 hashes PASS. Smoke `probe-393` sobre la web empaquetada: `ok=true`,
      pageerrors=0, requestfailures=0, canvas 393×844. Doc y evidencia en
      `docs/ITERACION_25_PUBLICACION.md` + `evidence/iteracion-25/release/`. **No se subió nada:**
      la publicación queda para José (checklist en el doc).

- [x] **R3 · QA web extendida.** Extender `tools/web_qa` con flujo completo ES a 320×568 y
      844×393 (además del 393 ya hecho), navegación solo-teclado en el hub (Tab/Enter/Escape),
      y recarga a 320 con persistencia de idioma y guardado. Evidencia nueva en
      `evidence/iteracion-25/web/`, doc `docs/ITERACION_25_WEB_EXTENDIDO.md`.
      Criterio: escenarios `ok=true`, 0 pageerrors/requestfailures, evidencia copiada, doc con
      matriz de cobertura.
      _Hecho (build f76b9eb):_ 4 escenarios nuevos — `web-flujo-es-320` (49 pasos, 37 s),
      `web-flujo-es-844` (49 pasos, 38 s, overlay a 3 columnas con checks propios),
      `web-teclado-393` (21 pasos, 13 s: foco inicial en canvas, Tab→Defensa→Héroes, Enter abre
      Héroes, Escape vuelve) y `web-reload-320` (22 pasos, 18 s: EN + Asedio persisten tras
      `reload`). Todos `ok=true`, 0 pageerrors, 0 requestfailures, 11/11/6/6 capturas en
      `evidence/iteracion-25/web/{320,844,teclado,reload-320}`. Doc con matriz de cobertura
      (320/393/844/1440), comandos y hallazgos en `docs/ITERACION_25_WEB_EXTENDIDO.md`.
      Fricciones anotadas: el overlay cambia de layout por viewport (checks medidos por tamaño) y
      la ficha de Vigía queda recortada a 320 (candidato para R6).

- [x] **R4 · Performance: gate automático y outlier 393×844/60.** Crear `tools/verify_perf.ps1`
      (corre `iteration_20_performance` en ventana nativa N pasadas, parsea el frame-time JSON y
      falla si p95 con 40 vivos > 16,6 ms o si hay `problems`), correr 5 pasadas y documentar la
      varianza del caso 60 vivos (se observó 22,48 ms en una de tres). Si el pico es reproducible,
      aplicar una optimización barata y medir antes/después; si no, documentar varianza.
      Criterio: gate ejecutable y verde; doc `docs/ITERACION_25_PERF.md` con tabla de pasadas.
      _Hecho (build cea847d):_ `tools/verify_perf.ps1` (N pasadas, umbral 40 vivos ≤ 16,6 ms,
      valida `problems`, 8 filas y 240 muestras) → 5/5 pasadas exit 0 en 31,6–33,7 s. 40 vivos p95
      9,94–12,72 ms (1440×900) y 9,49–10,95 (393×844). 60 vivos: p95 mediana 14,29/12,61; un solo
      pico > 16,6 en 8 pasadas (25,28 ms en 1440, pasada 1, cuyo p50 también subió a 13,45 y el
      máximo llegó a 55,85 ms) → stall puntual de la máquina, no coste sostenido. Tanda 2 de
      control sin servidor local (3 pasadas): 60 vivos p95 11,84–15,52 y ningún pico > 16,6.
      Decisión: **no se optimiza** porque el pico no es reproducible. Doc
      `docs/ITERACION_25_PERF.md` (tablas de las 8 pasadas, entorno y criterio de re-ejecución);
      evidencia `evidence/iteracion-25/perf/` (5 `passNN-frame-time.json` + 2 summary).

- [x] **R5 · i18n residual de HUD/campo.** Auditar `run_hud.gd`, `battle_view.gd` y
      `upgrade_choice_panel.gd` en busca de literales en español dibujados sin pasar por `L10n`
      (captions, tooltips, avisos de estado, textos de `draw_string`), catalogarlos, corregirlos y
      ampliar `iteration_24_i18n_lint` para cubrir esas rutas si es viable.
      Criterio: lint y suites i18n PASS (60/261/45/44), sin sobrescrituras ES en modo EN en una
      captura de combate EN; doc `docs/ITERACION_25_I18N_RESIDUAL.md`.
      _Hecho (build 8f0b6a9):_ el catálogo ya tenía las claves; el hueco era el texto **dibujado**
      con `draw_string`, que no pasa por `TranslationServer`. 9 literales corregidos en
      `scripts/battle_view.gd`: avisos de encuentro (752-755), feedback `RETIRADA`/`GUARDIA LISTA`
      (771) y `¡COMBO!`/`CORTADO` (779) por `L10nScript.t`, comparación del tamaño de fuente del
      combo (885) y `FUERA DE ALCANCE` (1863). `upgrade_choice_panel.gd` ya estaba 100 % por L10n y
      se sumó al lint. Nueva sección D: ventanas de `draw_string(` y bloques `"text":` sin llamadas
      L10n ni comparaciones (17 ventanas, 44 checks). Verificación negativa: reintroducir el crudo
      en 779 da `RESULT | FAIL | 44` con `¡COMBO!`/`CORTADO` en `missing`. Suites: 60/261/45/**71**/44
      PASS (`iteration_24_i18n_battleview` creció con los 8 textos EN de `_feedback`). Captura
      `web-battle-en-320`: ok=true, 0 pageerrors/requestfailures, combate con "TREE", "Watcher" y
      "R 1/2", sin restos ES. Doc `docs/ITERACION_25_I18N_RESIDUAL.md`; evidencia
      `evidence/iteracion-25/i18n/` (6 capturas + reporte + lint + manifest + suites).

- [x] **R6 · UX: pulido fino pendiente.** Corregir dos defectos concretos del refugio detectados en
      320 y 1440: (a) línea de estado de la tarjeta de santuario al borde en 320×568; (b) jerarquía
      del panel de información en 1440 (espaciado/aire). Actualizar `tests/iteration_24_ux.gd` si
      hace falta y regenerar capturas ES/EN en `evidence/iteracion-25/ux/`.
      Criterio: ux 84+ PASS, capturas revisadas, sin recortes ni solapamientos.
      _Hecho (build 1676627):_ (a) en 320×568 el sheet del árbol terminaba 32 px por debajo del dock
      (`bottom = -160.0` en pantalla corta frente a `-194.0` del resto de páginas) y la tarjeta del
      santuario recortaba nombre y estado; ahora el sheet cierra en `-196.0`, la tarjeta mide 124 px
      con arte de 58 y, en una columna, nombre y estado van arriba del arte (visibles sobre el
      pliegue). En Héroes la ficha recortaba "EN EL EQUIPO" porque el VBox FULL_RECT desbordaba la
      tarjeta de 94 px: se rehizo con `_place` explícito (cara 54, nombre 58-76, estado 77-93) y
      tarjeta de 102 px. (b) en 1440 se conserva el ancho contratado por `iteration_17_armory`
      (390 px; la armería mantiene 470/460) y la jerarquía sube por tipografía y aire: objetivo 13 px,
      título de dificultad 12 y "Santuarios" 17, separación 10/7 y 8 px de cierre inferior.
      `tests/iteration_24_ux.gd`: checks nuevos de panel contra dock, nombre/estado sobre el pliegue y
      dentro de la tarjeta en 320, ancho ≥385 y fuentes
      ≥13/≥17 en 1440, y estado del héroe en 320 (93 checks, PASS con perfil limpio). Ojo: el check
      de fugas exige perfil nuevo; con saves acumulados el armario sube a 470 nodos y da falso
      positivo. Capturas ES/EN en 320 y 1440 (8 PNG) revisadas: sin recortes ni solapamientos.

- [x] **R7 · Entrega y docs.** Actualizar `docs/DISTRIBUCION.md`, `docs/ITERACION_24_INDEX.md`
      (nota de iteración 25) y crear `docs/ITERACION_25_INDEX.md` con todo lo hecho, verificación y
      límites; revisar enlaces del README. Criterio: doc completo en español, enlaces válidos
      (chequeo local de rutas), y `tools/verify_all.ps1` PASS ejecutado sobre el estado final.
      _Hecho (build baca02a):_ `docs/DISTRIBUCION.md` abre con la sección de la iteración 25
      (paquetes, hashes, requisitos, límites y enlace al checklist); `docs/ITERACION_24_INDEX.md`
      lleva una nota de continuidad con los conteos nuevos (UX 93, lint 44, battleview 71); se creó
      `docs/ITERACION_25_INDEX.md` con tabla R1–R8, verificación, paquete, comandos, decisiones y
      límites; README enlaza el índice y la guía de publicación. Chequeo local de enlaces: 0 rotos en
      los 9 documentos tocados/citados. `verify_all` sobre el árbol final: **38 suites, 1.849 checks,
      0 fallas, PASS**. La corrida destapó que ensanchar el panel a 430 px rompía el contrato de
      `iteration_17_armory`; se revirtió el ancho y la suite (37 checks) volvió a PASS.

- [x] **R8 · Cierre de rama.** Verificación final: `tools/verify_all.ps1` (38 suites) + 3 nativas +
      smoke web; commit final; `git switch main`, `git merge --ff-only codex/iter25-continuo`,
      `git push origin main` y push de la rama. Criterio: `main == origin/main`, árbol tracked
      limpio, índice actualizado.
      _Hecho (build 2b87395):_ batería final sobre el árbol limpio: `verify_all` **38 suites,
      1.849 checks, 0 fallas**; nativas `iteration_20_hud` (60 checks, exit 0), `iteration_20_performance`
      (8 filas, `problems: []`, 40 vivos p95 10,67/10,19 ms) y `iteration_20_real_input` (PASS); build
      final Windows 135.914.640 B / web 66.496.043 B con `tracked_dirty_count=0`, paquete rehecho
      (web 36.715.913 B `e91c8155…6f1b`, Windows 65.591.139 B `2c72c908…3279`, `-VerifyOnly` 11
      hashes PASS) y smoke `probe-393` + `web-battle-en-320` sobre ese build (ok=true, 0/0) para que
      el paquete incluya R5–R7. `main` actualizado por fast-forward y `origin/main` igual.

## Bloqueados / fuera de alcance

- **Publicar en itch.io**: requiere credenciales del usuario y una acción externa; el paquete (R2)
  queda listo para subir, pero no se publica desde el bucle.
- **Dispositivo físico / audio real**: no disponible en este entorno; los límites se documentan.
- **Subir a Drive**: no se hace desde el agente.

## Reglas invariables

- Identidad visual carbón/ámbar; textos propios de Momoi (nada copiado de KDR).
- No romper guardados ni contratos de combate; no reequilibrar a ciegas.
- Tests con perfil aislado; evidencia en `evidence/iteracion-25/`; logs en `work/iter25/`.
- Commits por rutas explícitas, sin `git add .`, `reset`, `clean` ni `stash` globales.
- Documentación y reportes en español; separar evidencia de hipótesis.
