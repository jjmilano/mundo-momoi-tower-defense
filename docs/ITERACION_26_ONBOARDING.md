# Iteración 26 · R11 — Onboarding del primer combate

## Objetivo

Enseñar las tres reglas que un jugador nuevo necesita para sobrevivir a su primera defensa
**sin bloquear el combate**: apuntar con el ratón o el dedo, dejar que los guardianes ataquen
solos y pausar con Esc o con el botón de menú. La guía aparece una sola vez —la primera vez que
se pulsa **Defender** y el perfil no ha jugado nunca— y se descarta con **Entendido**.

## Cuándo aparece

`scripts/combat_onboarding.gd` expone el contrato en dos funciones puras:

```gdscript
static func should_show_for(hint_seen: bool, attempts: int) -> bool:
    return not hint_seen and attempts <= 0

static func should_show(store: Object) -> bool
```

`should_show(store)` lee `store.hub_state()["hints"]["combat_onboarding_v1"]` y
`store.data["attempts"]`. La guía se muestra solo si el hint no está marcado **y** el perfil no
ha completado ninguna incursión (`attempts <= 0`). `attempts` solo incrementa al reclamar la
recompensa de una incursión, así que un jugador que ya jugó no vuelve a verla aunque el hint se
haya perdido; el hint es la memoria explícita del descarte.

## Persistencia

El descarte se guarda con `expedition.set_hub_hint("combat_onboarding_v1", true)` en el bloque
`hints` del hub (`hub.settings`/`hints`, formato `momoi-expedition` v1). No se añadió ninguna
clave nueva al contrato: `hints` ya es un `Dictionary<String, bool>` validado y exportado, así
que el guardado sigue siendo **aditivo y compatible** con perfiles anteriores y con el
import/export existente. Un perfil nuevo arranca con `hints: {}` y ve la guía; uno importado
con el hint marcado no la ve, y exportar/importar el progreso conserva el descarte.

## Los tres pasos

| Paso | Texto ES | Qué enseña |
| ---: | --- | --- |
| 1 | «Apunta con el ratón o el dedo: el árbol dispara donde tocas.» | El árbol es la torre; se apunta tocando/arrastrando la arena. |
| 2 | «Los guardianes atacan solos. Tú eliges a quién darle los poderes.» | Los guardianes son automáticos; la decisión es a quién potenciar. |
| 3 | «Pausa con Esc o con el botón de menú cuando quieras.» | Esc/P/Espacio o el botón de menú abren la pausa. |

El panel muestra un paso cada vez, con contador `1/3`, `2/3`, `3/3`, botón **Siguiente** en los
dos primeros y **Entendido** siempre. **Entendido** cierra la guía en cualquier paso. No hay
botón de omitir separado: descartar es siempre un clic.

## No bloquea el combate

- La raíz del nodo es `MOUSE_FILTER_IGNORE`; solo la tarjeta (`MOUSE_FILTER_STOP`) captura
  clics. La arena sigue recibiendo taps y `battle.set_manual_aim()` sigue funcionando con la
  guía visible; el combate no se pausa ni cambia de estado.
- El nodo vive en `z_index = 35`: por debajo del panel de elecciones (`z = 40`) y del menú de
  pausa (`z = 70`), de modo que una subida de nivel o una pausa tapan la guía sin conflictos.
- Se instala dentro de `_build_battle_ui()`, después de `_install_run_progression_ui()`. Así
  reaparece correctamente si la pantalla se reconstruye por rotación o cambio de layout, y deja
  de hacerlo en cuanto se descarta (`combat_onboarding_suppressed`).
- La posición se recalcula con `set_safe_insets()` y `set_bottom_reserve(92)`: en retrato queda
  centrada y anclada al fondo, con el árbol por encima del centro; en apaisado se va a la
  esquina inferior izquierda para no tapar el centro de la arena. En 320×568 y 393×844 la
  tarjeta cabe entera y no cubre el punto central del árbol.

## Textos ES/EN

Los literales visibles viven directamente en `scripts/combat_onboarding.gd` (helpers `_label` y
`_button`) y se tradujeron en `data/locale/ui_en.json`:

| ES | EN |
| --- | --- |
| Primera defensa | First defense |
| Apunta con el ratón o el dedo: el árbol dispara donde tocas. | Aim with the mouse or your finger: the tree shoots where you touch. |
| Los guardianes atacan solos. Tú eliges a quién darle los poderes. | Guardians attack on their own. You choose who gets the powers. |
| Pausa con Esc o con el botón de menú cuando quieras. | Pause with Esc or the menu button whenever you want. |
| Siguiente | Next |
| Entendido | Got it (ya existía) |

`tests/iteration_24_i18n_lint.gd` incluye `res://scripts/combat_onboarding.gd` en
`SCANNED_SCRIPTS`, de modo que cualquier texto nuevo del panel debe entrar en el catálogo o el
lint falla. El contador `"1/3"` es neutro (sin letras) y no requiere traducción.

## Tests

`tests/iteration_26_onboarding.gd` (nuevo, 78 checks, PASS):

- Contrato puro: clave de hint estable, tres pasos, `should_show_for` para perfil nuevo,
  descartado, ya jugado, ya jugado y descartado, y sin store.
- Store real: el perfil nuevo dispara la guía; el descarte se guarda como hint, persiste en el
  JSON, sobrevive a recargar el perfil, se exporta/importa y no reaparece tras import/export.
- Catálogo ES/EN: las seis entradas existen y `L10n.install("en")` + `L10n.t()` traducen;
  se restaura el español al final.
- UI real con `Main`, perfil aislado en 320×568: Defender identificable → primera defensa →
  guía visible, tres pasos, un solo paso visible, contador 1/3, tarjeta dentro de la pantalla,
  bajo el árbol y sin tapar su centro; un clic en la arena fija la mira y el combate sigue
  corriendo; Siguiente avanza 2/3 y 3/3 y oculta Siguiente; rotación a 393×844 recoloca la
  tarjeta; Entendido la retira sin nodos huérfanos, marca `combat_onboarding_suppressed`,
  persiste el hint y `should_show` pasa a `false`.
- Segunda defensa: no reaparece. Perfil limpio: vuelve a verla. Import desde la UI: no
  reaparece si el perfil importado ya la descartó.

Regresiones verdes: `iteration_20_combat` (115), `iteration_23_hub` (71),
`iteration_23_settings` (52), `iteration_24_ux` (93), `iteration_24_i18n_lint` (44),
`iteration_16_hud_flow` (50) e `iteration_16_save_safety` (29).

## Verificación

```powershell
& $godot --headless --path . --script res://tests/iteration_26_onboarding.gd
```

Resultado: `RESULT | PASS | 78 iteration 26 onboarding checks`, exit 0. El detalle de la corrida
y las regresiones de la ronda está en `work/ralph/STATE_26.md`.

## Límites conocidos

- La guía se apoya en `attempts`, que cuenta incursiones **reclamadas**, no partidas
  abandonadas. Quien abandona la primera defensa sin reclamar recompensa volverá a ver la guía
  en la siguiente; es intencional (todavía no ha completado el bucle).
- No hay botón «Ver de nuevo»; el descarte es definitivo por perfil. La ayuda completa sigue
  disponible en «Cómo jugar» desde la pausa.
- El panel no oscurece la pantalla ni usa animación propia; respeta la identidad carbón/ámbar y
  no depende de `reduced_motion`.
