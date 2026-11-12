# Iteración 26 — Profundidad de juego y accesibilidad (roadmap ejecutable)

Base: `main` = `ed81cc1` (iteración 25 merged). Rama de trabajo: `codex/iter26-plan`.
Ejecutor: bucle Ralph con contexto fresco. Protocolo: `work/ralph/PROTOCOL_26.md`.
Memoria entre rondas: `work/ralph/STATE_26.md`.

Origen de los ítems: lo que quedó diferido del capítulo 09 de la investigación KDR
(`C:\Users\jjmil\Documents\King dies rich KDR\KDR_GAME_KNOWLEDGE\09_APLICACION_A_MUNDO_MOMOI.md`,
§5.1 crítico elegible y §5.5 XP hasta nivel 12) más dos mejoras de producto detectadas en las
iteraciones 22–25 (onboarding del primer combate y contraste de amenazas).

Reglas: identidad carbón/ámbar, guardados compatibles, contratos aditivos, gates F1 intactos
(`iteration_23_pressure` 12/12), sin publicar externamente. Cada ítem: implementar, test, doc,
commit por rutas explícitas, push de la rama, checkbox. Bloqueo real → `BLOQUEADO` con causa y seguir.

## Ítems

- [x] **R9 · Crítico elegible (cap. 09 §5.1).** Usar el bloque `crit` ya presente en
      `data/balance/stats.json` (`enabled`, `chance_range` [0, 0.25], `multiplier` 1.75) y añadir
      una mejora de incursión que conceda **+5 % de crítico por elección, máximo 25 %**, con
      multiplicador fijo 1.75. Debe aplicar a los básicos del árbol y de los guardianes, usar el RNG
      de combate (determinista por seed) y exponerse en `get_status()`/resultado de forma aditiva.
      Catálogo ES/EN y UI de la carta de mejora incluidos. Tests: nuevo
      `tests/iteration_26_crit.gd` (probabilidad acotada, cap 25 %, multiplicador exacto con RNG
      forzado vía seed/fixture, contrato de status/result) + `iteration_20_combat`,
      `iteration_23_pressure` y `iteration_16_evolution` verdes. Doc
      `docs/ITERACION_26_CRITICO.md`.

- [x] **R10 · Progresión hasta nivel 12 (cap. 09 §5.5).** Extender `data/run_upgrades.json`
      (`progression.maximum_level` 9 → 12) con los costes de XP faltantes según
      `xp(n) = 10 + 8(n-1) + (n-1)(n-2)` (verificar la serie existente y documentar la tabla), y
      ampliar el pool de ofertas/evoluciones si hace falta para no repetir cartas muertas. Los
      tests que asuman nivel 9 deben actualizarse al contrato config-driven. Tests:
      `iteration_16_evolution`, `iteration_16_hud_flow`, `tests/iteration_26_levels.gd` nuevo
      (subida 9→10→11→12 con XP inyectada, tope en 12, oferta válida por nivel). Doc
      `docs/ITERACION_26_NIVELES.md`.

- [x] **R11 · Onboarding del primer combate.** Secuencia guiada de 3 pasos la primera vez que se
      pulsa Defender (nunca jugado): apuntar con ratón/dedo, los guardianes atacan solos, pausa
      con Esc/menú. No bloquea el combate, se descarta con «Entendido» y se persiste en
      `hub.settings`/`hints` para no repetirse; textos ES/EN en catálogo y lint actualizado.
      Tests: nuevo `tests/iteration_26_onboarding.gd` (aparece solo la primera vez, persiste,
      no reaparece tras import/export, no rompe flow) + `iteration_20_combat` y refugios verdes.
      Doc `docs/ITERACION_26_ONBOARDING.md`.

- [x] **R12 · Contraste de amenazas (accesibilidad).** Nuevo ajuste `high_contrast` (hub settings,
      toggle en Ajustes, persistido) que refuerce telegrafías, avisos y marcadores de amenaza con
      una paleta de alto contraste (respetando carbón/ámbar y reduced motion). Tests: nuevo
      `tests/iteration_26_contrast.gd` (persistencia, validación, variante activa en batalla vía
      contrato/estado, no altera daño/tiempos) + `iteration_23_settings` y UX verdes. Doc
      `docs/ITERACION_26_CONTRASTE.md`.

- [ ] **R13 · Cierre de la iteración.** Verificación final: `tools/verify_all.ps1` (todas las
      suites), 3 suites nativas, smoke web ES/EN 393 y 320; rebuild del paquete con
      `tools/build_release.ps1` y `tools/package_release.ps1`; `docs/ITERACION_26_INDEX.md`;
      actualización de README/roadmap y de `work/ralph/STATE_26.md`; commit final,
      `git switch main`, `git merge --ff-only codex/iter26-plan`, `git push origin main` y push de
      la rama. Criterio: `main == origin/main`, árbol tracked limpio, 0 ruido `.import`, todas las
      suites PASS.

## Fuera de alcance

- Publicar en itch.io / Drive (credenciales externas; el paquete de la iteración 25 ya está listo).
- Dispositivo físico, audio real y juicio humano de diversión.
- Reequilibrar a ciegas o tocar los gates F1.
