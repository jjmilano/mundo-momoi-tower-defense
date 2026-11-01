# Corte de trabajo — 31/10/2026 (OpenCode)

Registro de la sesión autónoma que siguió `docs/HANDOFF_OPENCODE_MOMOI.md`. El plan maestro
(`docs/PLAN_MAESTRO_16_REEMPLAZO.md`) sigue siendo la referencia de alcance. Este documento separa
**hechos ejecutados**, **hipótesis** y **pendientes**; no acredita diversión, equilibrio, compatibilidad
ni publicación.

## 0. Entorno y baseline

- Rama de trabajo: `codex/combate-con-identidad-12`, último commit al iniciar `97f2ea6`. No se cambió de
  rama, no se hizo merge ni se publicó nada.
- El binario documentado (`%LOCALAPPDATA%\CodexTools\Godot\Godot_v4.7.2-stable_win64.exe`) **no existía**
  en esta PC. Se descargó la compilación oficial `4.7.2.stable.official.ed1daf0bf` desde
  <https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip>
  y se restauró en esa misma ruta, que es la que usa `Jugar.cmd`. Cambio fuera del repositorio.
  Para capturar salida en consola se usó el ejecutable `..._console.exe` del mismo paquete; el `.exe`
  normal no escribe stdout en PowerShell.
- El árbol ya traía cambios ajenos y evidencia sin seguimiento (iteraciones 12, 13, 15, `.playwright-cli/`,
  `tmp/`, `output/`). No se limpió, movió ni reescribió nada de eso.
- Baseline automatizado antes de tocar código: 8 suites en verde (51 + 39 + 50 + 44 + 61 + 19 + 1 + 61
  comprobaciones). Logs en `evidence/iteracion-16/baseline-20261031/`.

## 1. Defectos reproducidos y corregidos

### 1.1 Un diario de recompensa dañado bloqueaba todas las recompensas futuras

- **Síntoma reproducido:** con `save.json` válido y `save.json.pending_reward.json` ilegible,
  `load_profile()` abría el guardado pero cada `award_run_result()` posterior fallaba con
  «Hay otra recompensa pendiente; no se reemplazó». El jugador no volvía a recibir luz, piezas ni gemas,
  y la interfaz sólo mostraba «no se pudo confirmar la recompensa» tras cada partida.
- **Causa:** `_write_pending_reward()` trataba cualquier archivo pendiente existente como una recompensa
  válida de otra partida. `_recover_pending_reward()` detectaba el daño pero lo dejaba en su sitio.
- **Corrección (`scripts/expedition_store.gd`):**
  - `_pending_payload_usable()` valida que el diario tenga `run_id` y `result` utilizables.
  - `_quarantine_pending_reward()` renombra el diario inutilizable a
    `<save>.pending_reward.json.corrupt-<ticks>`: se conserva para inspección y deja de bloquear.
  - Un diario **válido** de otra partida sigue bloqueando el reemplazo, como exige el contrato.
  - Un mismo `run_id` con un resultado distinto ahora informa el motivo en vez de devolver un error vacío.
- **Verificación:** `tests/iteration_16_save_safety.gd`, 29 comprobaciones, incluye diario ilegible,
  diario sin `result`, temporal de escritura interrumpida, respaldo con la versión anterior y saldo negativo.

### 1.2 El identificador de partida aceptaba valores no identificables

- **Síntoma reproducido:** `award_run_result("con espacio", …)` y `award_run_result("..", …)` se aceptaban
  porque `String.validate_filename()` sólo rechaza caracteres reservados de ruta.
- **Corrección:** `_valid_run_id()` exige 1–96 caracteres `[A-Za-z0-9._-]` y prohíbe empezar por punto.
  Los identificadores reales de `main.gd` (`<ticks>-<randi>`) y los de las pruebas siguen siendo válidos.
- **Verificación:** la misma sonda rechaza `../escape`, `con espacio`, `a/b`, `` y `..` sin alterar el progreso.

### 1.3 El aviso de apuntado y la retícula se encogían con la cámara

- **Síntoma observado en captura real (393×844):** «FUERA DE ALCANCE» se dibujaba a ~5,7 px de alto y la
  retícula a ~4 px; en una pantalla estrecha no se leía dónde caería el ataque ni por qué no disparaba.
- **Causa:** las señales de interfaz dibujadas dentro del mundo (`battle_view.gd`) se escalaban con el zoom
  de la cámara (`min(ancho/900, alto/760)`), que en vertical es ≈0,44.
- **Corrección (`scripts/battle_view.gd`):**
  - `_ui_scale()` compensa el zoom (1/escala, acotado a 1–3) y `_readable_font_size()` garantiza un mínimo
    en pantalla para textos del mundo.
  - La retícula, el arco de alcance, la línea de impacto y el aviso «FUERA DE ALCANCE» conservan tamaño
    legible; las **áreas de daño** (splash, cono, radio de emergencia) siguen en unidades del mundo para no
    mentir sobre la geometría real.
  - El aviso lleva fondo oscuro y se coloca al lado contrario del borde cuando el punto pedido está cerca
    del extremo de la pantalla.
  - Se aplicó el mismo mínimo legible a «GOLPE»/«CURA», números de daño y nombre/vida del jefe.
- **Verificación:** capturas antes/después en `evidence/iteracion-16/visual-20261031/` (ver §3) y las 51
  comprobaciones de `iteration_16_combat_runtime`.

### 1.4 La emergencia del árbol se confundía con un tercer poder

- **Síntoma observado:** en vertical, el botón de emergencia se dibuja junto a los dos poderes del guardián
  con la etiqueta «LISTA»/«CARGA»/«45s». Parecía una tercera habilidad del personaje activo.
- **Corrección (`scripts/run_hud.gd`):**
  - La etiqueta identifica siempre la acción: «ÁRBOL 2/2», «ÁRBOL 1/2» o «ÁRBOL 45s».
  - `LeafEmergencyButton` dibuja un arco de recarga propio, distinto del aro de los poderes.
  - El estado de combate expone `tree_emergency_max_charges`; el HUD lo lee como autoridad y sólo conserva un valor de reserva.
  - El tooltip explica qué hace y por qué está deshabilitada.
  - La etiqueta también se muestra en horizontal, donde antes se ocultaba.
- **Verificación:** capturas finales en los cuatro tamaños; `iteration_16_hud_flow` sigue en 50/50.

### 1.5 El HUD superior perdía contraste sobre el mapa pintado

- **Síntoma observado (844×393 y 1440×900):** vida del árbol, tiempo y XP se dibujaban directamente sobre
  terreno claro; «01/03 · 02:59» quedaba casi ilegible.
- **Corrección:** degradado corto (`TopShade`) detrás de la fila superior, sin panel duro ni recorte del mapa.
- **Verificación:** capturas finales 844×393 y 1440×900.

### 1.6 La ruta de captura `--capture` no llegaba al resultado

- **Síntoma reproducido:** con la ruta Defender 16, `--capture` congelaba la simulación en la primera
  elección de nivel y `result.png` era en realidad la carta; `CAPTURE_RESULT` salía vacío.
- **Causa:** el bucle de captura no resolvía `awaiting_choice` y, en modo manual, tampoco apuntaba, así que
  el guardián no usaba sus básicos.
- **Corrección (`scripts/main.gd`):**
  - `--capture-hold` permite que un fixture externo conduzca la captura sin lanzar la secuencia automática.
  - La secuencia automática omite las cartas pendientes y apunta con una política «alcanzable» explícita
    (`_capture_aim_at_threat`), marcada como política de captura, no como jugador.
- **Verificación:** `--capture --seed=42` completó una partida real de 152,8 s con victoria
  (`kills 51`, 3 capítulos, árbol al 97 %, 25 poderes usados) y generó el resultado en pantalla.
  Es una ejecución automática en el juego real, **no** un playtest.

### 1.7 Copia heredada en la experiencia de jugador

- «LABORATORIO DE COMBATE» (cabecera de escritorio) pasó a «DEFENSA DEL ÁRBOL».
- «incursión» se sustituyó por «defensa» en los textos visibles y en dos comentarios de cabecera.

## 2. Lo que se revisó y no se cambió

- **Geometría de ataque:** Vigía lineal, Tejedor de área y Paladín de cono corto ya respetan el punto pedido,
  el alcance efectivo y el impacto; fuera de alcance no se gasta ataque. No se tocó la simulación.
- **Cambio de guardián y recarga:** cada guardián conserva su temporizador; el cambio no rearma el disparo.
  El fixture comprobó que cerrar una elección deja `manual_firing = false`.
- **Pausa:** detiene combate y recargas, y el botón de pausa queda deshabilitado mientras hay una carta.
- **Persistencia ya cubierta:** guardado futuro en solo lectura, respaldo `.bak`, migraciones v1/v2→v3,
  idempotencia por `run_id`, transacciones de forja y recibos de colección siguen pasando sus suites.
- **Balance:** no se cambiaron cifras. Ver §4.
- **Escuadrón/puestos, Anillo, Entrenar/Incurción:** no aparecen en la ruta Defender observada; la lógica
  heredada sigue en el código pero `_on_status` sale antes para Defender y el refugio no ofrece esos modos.

## 3. Pruebas y evidencias de este corte

Ejecutado con `Godot_v4.7.2-stable_win64_console.exe --headless --path .`.

| Suite | Resultado |
| --- | --- |
| `iteration_16_combat_runtime.gd` | PASS · 51 checks |
| `iteration_16_equipment_combat.gd` | PASS · 39 checks |
| `iteration_16_hud_flow.gd` | PASS · 50 focused checks |
| `iteration_16_item_inventory.gd` | PASS · 44 focused checks |
| `iteration_16_forge.gd` | PASS · 61 focused checks |
| `iteration_16_tree_progress.gd` | PASS · 19 checks |
| `iteration_16_evolution.gd` | PASS · evolución seleccionable tras completar la receta |
| `iteration_16_flow_migration.tscn` | PASS · 61 focused checks |
| `iteration_16_save_safety.gd` (**nueva**) | PASS · 29 safety checks |

Total: 355 comprobaciones en 9 suites, todas en verde. Logs exactos en
`evidence/iteracion-16/corte-20261031/*.verified.log` y `evidence/iteracion-16/baseline-20261031/`.

La sonda de guardado imprime dos líneas `ERROR: Parse JSON failed` de Godot al leer a propósito un archivo
corrupto; son parte del caso, no fallos de la suite.

**Capturas finales** (`evidence/iteracion-16/visual-20261031/`), generadas por
`tests/iteration_16_visual_fixture.gd` sobre la escena real:

- `{hub,battle,pause,choice,result,hub-after-result}-final-{320x568,393x844,844x393,1440x900}.png`
  más su `visual-final-<tamaño>.json` (geometría de la retícula, visibilidad de pausa/carta, disparo tras
  cerrar la elección y problemas detectados — todos vacíos).
- `battle-final-393x844-inrange.png`: apuntado dentro de alcance (97,1 de 105).
- `capture-run-{hub,battle,result}-1440x900.png`: partida completa automática con victoria.

**Exportaciones locales** (Godot 4.7.2, plantillas oficiales):

- `exports/v16-opencode-20261031/web/index.html` (Web, 39,5 MB wasm + 29,2 MB pck) y
  `exports/v16-opencode-20261031/windows/MundoMomoi.exe` (138,4 MB), ambos con salida 0 y registros sin
  errores (`evidence/iteracion-16/corte-20261031-export-{web,windows}.log`).
- Sesión de navegador sobre el paquete web servido por HTTP local, capturas
  `web-export-{hub,battle,battle-aimed,pause,abandon-dialog,hub-after-abandon,hub-purchase-2,hub-persisted,choice}.png`:
  el refugio abrió con 30 luz, la defensa inició, el apuntado dibujó retícula y disparó, espacio abrió la
  pausa, «Abandonar defensa» pidió confirmación y volvió al refugio sin recompensa; una compra del árbol
  dejó el saldo en 25 y siguió en 25 tras recargar la página. Sin excepciones de consola.

El repositorio conserva el informe JSON de cada tamaño y los estados clave; el conjunto completo de capturas
(cinco estados por tamaño, antes/después) queda en la copia local de `evidence/iteracion-16/visual-20261031/`.

## 4. Diagnósticos (no son playtests)

**Presión** (`iteration_16_pressure_probe.gd`): 300 pasos con 60 enemigos → media 1,480 ms, p95 10,821 ms,
máximo 14,241 ms por paso; consulta de estado aislada 0,353 ms. Sólo simulación sin gráficos en esta PC.

**Balance** (`iteration_16_balance_probe.gd`, semilla 42, plantilla Vigía/Tejedor/Paladín):

- Sin apuntar: derrota en 42,9–54,2 s según densidad.
- Política «más cercano»: victoria en claro (99 %, 86 %, 69 % de vida con densidad base, +1 y doble) y en
  otoño (91 %, 91 %, 61 %).
- Política de 1 s de retardo: claro 98/80/54 %; otoño 86/84/25 %.
- Tejedor controlado: claro 77/90/81 %; otoño 43/43/51 %.
- Paladín controlado: claro 96/72/81 %; otoño **16 % base y derrota con +1 y doble**.
- Políticas «alcanzable»: claro 88 % (Tejedor y Paladín); otoño 43 % (Tejedor) y 7 % (Paladín).

Hipótesis abiertas (no aplicadas): otoño castiga al Paladín y al Tejedor mucho más que al Vigía; la
diferencia no se explica sólo por alcance. Antes de mover cifras hace falta una sesión humana y una política
que aísle cartas, equipo y posición.

## 5. Observaciones visuales sin corregir

- En vertical, el guardián colocado arriba del árbol (Paladín por defecto) queda semioculto por la copa.
  Se ve su anillo de selección y su ataque, pero el sprite se confunde con el follaje. Moverlo cambia el
  origen del ataque melee, así que no se tocó sin prueba.
- La carta de mejora a 320×568 exige desplazamiento vertical para ver la tercera opción completa; el botón
  «Omitir mejora» queda fijo y no se solapa. Se probó una variante de cartas autoajustadas y se descartó:
  el `Button` no deriva su altura del contenido y el texto se recortaba.
- El área pintada no llena todo el alto en teléfonos verticales (bandas del color de fondo arriba y abajo).
  Ampliar el encuadre recortaría los frentes laterales; se dejó como está.
- El resultado muestra «La pieza repetida se convirtió en 3 luz» junto a «+18 luz»; es correcto pero puede
  leerse como dos premios distintos.

## 6. Pendientes reales

1. **Sesión humana** del recorrido completo (victoria, derrota, carta, pausa, cambio de guardián) y muestra
   de 4/5 personas nuevas. Nada de este corte sustituye esa evidencia.
2. **Teléfono físico**: no se probó. Las capturas son de un `SubViewport` en esta PC.
3. **Audio**: no se escuchó la mezcla; sólo se verificó que la señal de fallo existe.
4. **Exportaciones**: se generaron localmente en `exports/v16-opencode-20261031/{web,windows}` con Godot
   4.7.2 y plantillas oficiales (salida 0, sin errores en los registros). El paquete web se sirvió por HTTP
   local y se revisó en Chrome: arranque del refugio, inicio de defensa, apuntado con ratón, pausa con
   espacio, abandono confirmado, compra de una mejora del árbol y persistencia del saldo tras recargar.
   No se probaron carta ni resultado dentro del navegador (la pestaña en segundo plano limita el avance del
   juego web); esos estados sí se revisaron en la ejecución de escritorio. No se publicó ni se sustituyó la
   demo. Los ZIP de entrega no se regeneraron.
5. **Rendimiento real** en navegador y móvil; la medición es headless.
6. **Balance de otoño/Paladín** (§4) y visibilidad del guardián tras la copa (§5).
7. **Drive**: esta sesión no tiene conexión autorizada. El apéndice de §7 queda listo para copiar.

## 7. Apéndice para el documento compartido (listo para copiar)

> **Corte técnico 31/10/2026 — Mundo Momoi, ruta Defender**
>
> Alcance: verificación y endurecimiento de la iteración 16 local; sin publicación ni cambio de alojamiento.
>
> Hecho y verificado por código: el diario de recompensa ya no puede bloquear premios futuros si se daña
> (se conserva apartado); los identificadores de partida se validan; el aviso de apuntado y la retícula se
> leen en pantallas estrechas; la emergencia del árbol se distingue de los poderes; el HUD superior tiene
> contraste sobre el mapa; la captura automática vuelve a llegar al resultado. 355 comprobaciones en 9
> suites en verde y capturas de refugio, combate, pausa, carta y resultado en 320×568, 393×844, 844×393 y
> 1440×900.
>
> Observado: una partida automática completa (semilla 42) gana el claro en 152,8 s con 51 bajas y 97 % de
> vida del árbol. Es una política automática, no una persona.
>
> Exportaciones locales Web y Windows con salida 0 y revisión del paquete web en Chrome: arranque, apuntado,
> pausa, abandono y compra del árbol persistente tras recargar. Sin publicación ni cambio de alojamiento.
>
> Pendiente: sesión humana, teléfono real, audio y equilibrio de otoño (el Paladín
> pierde con densidad alta en la simulación). No se declara diversión, equilibrio ni compatibilidad.

## 8. Git

- Se conservaron todos los cambios y archivos previos. El commit de este corte incluye sólo rutas propias:
  los siete scripts modificados, las dos pruebas nuevas, este documento, el estado actualizado y la evidencia
  final seleccionada.
- La rama privada `codex/combate-con-identidad-12` se empuja tras verificar el commit. Sin merge, sin release,
  sin cambio de alojamiento.
