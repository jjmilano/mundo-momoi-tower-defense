# Aceptación 22 — paquetes A–G

Fecha: 02/11/2026. Entregado por OpenCode / DeepSeek para revisión del coordinador. **No es una aceptación humana ni una publicación.**

## A — Inventario del corte

- Cwd: `C:/Users/jjmil/Documents/ChatGPT/Mundo Momoi`.
- Rama: `codex/combate-con-identidad-12`.
- HEAD al iniciar: `fd0e60e` (`wip: preserve visual22 and economy22 cuts for OpenCode handoff`).
- `writers_released=true` en `evidence/iteracion-22/HANDOFF_STATUS.json`; no se reactivaron Luna ni Codex.
- Archivos22 modificados: `scripts/refuge_ui.gd`, `scripts/hero_portrait.gd`, `tests/iteration_17_armory.gd`, `export_presets.cfg`, `tools/build_itch_packages.py`.
- Nuevos: `tests/iteration_22_refuge.gd`, `tests/iteration_22_visual_fixture.gd`, `docs/CIERRE_22_OPENCODE.md`, `docs/ACEPTACION_22.md`.
- Estado: aceptado localmente. Evidencia: `evidence/iteracion-22/opencode/STATUS.json`.

## B — Fidelidad visual de Armería

- Rail de escritorio de 84 px con cinco entradas de 74 px distribuidas; nav móvil de cinco iconos con etiquetas.
- Panel de armería de 470 px en escritorio, 377 px en móvil y 304 px a 320.
- Retrato protagonista PNG (no SVG escalado), nombre/rol y métricas reales.
- Ranuras visuales de arma y vínculo con el objeto equipado y su rango.
- Mosaico `AtlasTexture` con ilustración de 68–78 px, rango, afinidad, uso y compatibilidad.
- Detalle compacto con comparación y acciones; en móvil se muestra después del mosaico.
- Capturas: `evidence/iteracion-22/final/armory-22-final-{desktop,mobile,320,landscape}.png`.
- Estado: implementado. **Falta juicio visual humano**; el coordinador debe comparar con `assets/iteration22/studies/refuge-direction.png`.

## C — Coherencia del resto del refugio

- Defensa: dos destinos con insignia `ELEGIDO`/`ABIERTO`/`BLOQUEADO`, arte atenuado y una sola salida.
- Códice: mosaico con piezas descubiertas y siluetas `?` para las no descubiertas; premios en chips.
- Gemas: ilustraciones del atlas y estado vacío intencional con explicación.
- Forja: flujo heredado con el nuevo tema, coste y saldo visibles.
- Guardianes: retrato grande, build equipada y métricas; acción de equipo compacta.
- Árbol: lista de mejoras con coste y estado, sin mezclar compra con preparación.
- Capturas: `tree-22-final-*`, `collection-22-final-*`, `gems-22-final-*`, `forge-22-final-*`, `team-22-final-*`, `growth-22-final-*`.
- Estado: implementado; revisión visual humana pendiente.

## D — Operaciones y economía

- Backend22 sin cambios de contrato; suite de 55 checks PASS.
- Chatarra integrada en Inventario con preview, cancelación y confirmación; revalidación y recibos del backend.
- Mercado contextual plegable con cuatro ofertas, precio, affordabilidad y estado comprado; refresco solo con crédito.
- QA de interfaz con clics reales: 29 checks PASS, incluida compra que descuenta el precio exacto, cancelación que no vende y confirmación que retira solo el lote propuesto.
- Estado: implementado y probado en perfil temporal.

## E — Input y orientación

- Clics reales de ratón en `tests/iteration_22_refuge.gd` (flechas, ranuras, mercado, chatarra).
- 393×844: sin desbordamiento horizontal; una fila de inventario visible; dock/nav fijos.
- 320×568: una columna; contenido con scroll vertical; sin botones fuera de pantalla.
- 1440×900: tres columnas; dos filas visibles; rail y dock separados.
- 844×393: hoja lateral y dock sin intersección; Defender de 44 px.
- La rotación no reinicia el estado ni borra selección; no se declara compatibilidad física.
- Estado: implementado en viewports de Godot; dispositivo físico pendiente.

## F — Regresiones

- `iteration_22_economy.gd` 55/55.
- `iteration_22_refuge.gd` 29/29.
- `iteration_21_refuge.gd` 54/54.
- `iteration_17_armory.gd` 37/37.
- `iteration_16_forge.gd` 61/61.
- `iteration_16_save_safety.gd` 29/29 (incluye el error de parseo esperado del fixture dañado).
- `iteration_20_real_input.gd` PASS.
- Import headless: salida 0, sin errores de traducción.
- Sin advertencias de fuga en los logs finales.
- Estado: PASS local. No se repitió todo el repositorio por rutina.

## G — Build local y revisión

- HEAD `d4fc21ee33ab9fa4f11091d204c2ac0145e5e7dd`; `dirty_tracked=false`.
- Export Web y Windows a `exports/v22-opencode-20261102/`; salidas 0 registradas en `evidence/iteracion-22/export-manifest.json`.
- Boot del ejecutable con perfil temporal: proceso vivo a los 10 s, OpenGL, `lab_profile.json` creado; log en `evidence/iteracion-22/export-boot.log`.
- ZIP22 generados con el packager etiquetado `22`: `MundoMomoi-22-web.zip` (40.311.458 bytes, sha256 `dc4487…e35d`) y `MundoMomoi-22-windows.zip` (68.148.059 bytes, sha256 `06d588…a3be`). Sin subir a itch.
- `STATUS.json` termina en `review_needed`.
- Estado: build local listo para revisión; publicación bloqueada hasta aprobación visual del coordinador.

## Puerta de publicación

No publicar hasta que el coordinador:

1. Abra las capturas finales y compare composición/proporciones/densidad con la referencia.
2. Confirme que el detalle móvil y el scroll a 320 son aceptables.
3. Decida si necesita gemas pobladas y una captura adicional.
4. Verifique que la versión pública21 no se reemplazó.

La entrega no afirma "más adictivo", "igual que KDR" ni compatibilidad móvil certificada.
