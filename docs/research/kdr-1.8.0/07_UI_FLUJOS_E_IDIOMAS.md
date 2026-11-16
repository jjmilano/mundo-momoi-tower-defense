# 07 — UI, flujos, idiomas y accesibilidad (KDR 1.8.0)

> Capítulo de la base de conocimiento de **King Dies Rich 1.8.0** (`com.outlane.kingdiesrich`), construida por análisis estático del APK (sin ejecutarlo). Complementa `APK_REPORT.md` (combate) y `MENU_REPORT_21.md` (pantallas/economía) y no repite sus tablas: aquí se documenta **cómo se estructura, navega y se localiza la interfaz**, con la evidencia en el bundle JS.
>
> **Escala de certeza**
> - **A**: leído directamente en el bundle desminificado y consistente con otras fuentes.
> - **B**: inferido de nombres de símbolos, selectores o flujo de llamadas; evidencia parcial.
> - **C**: hipótesis razonable no verificada (no hay runtime).
> - **D**: no hallado en el análisis estático.
>
> **Fuentes**: `work/js/pretty/main-CCS9BKh0.js` (53.975 líneas, todo el juego), `work/js/pretty/index-CsJrbsTP.js` (683 líneas, host/idiomas), `work/js/pretty/race-replay-worker-CahiRMtz.js`, diccionarios `work/js/pretty/<locale>-*.js` (UI y contenido), `work/out/native/AndroidManifest.xml`, `work/out/native/arsc_strings.txt`, y los informes previos. Los números de línea son de los archivos pretty (una línea pretty ≠ una línea del bundle original).

---

## 0. Resumen ejecutivo

- La interfaz es **DOM + CSS a mano** (clases prefijadas `trial-*`, `cw-*`, `hud-*`, `rc-*`) sobre **dos capas Canvas 2D**: la escena de la armería y la batalla. No hay framework (ni React/Vue); el "router" son funciones propias que alternan `hidden`, `body.dataset.screen` y clases de estado. (A)
- Hay **5 pantallas raíz**: Armory (hub con escenas), Kingdom, Bestiary, Hoard, Fame; **Market, Forge y Crowns** no son pantallas independientes: son *hojas* (leaves) de la Armería abiertas desde la barra de navegación con `data-place`. (A)
- La barra `nav.cw-menu-tabs` **oculta pestañas dinámicamente** según progreso y moneda real (oro/coronas/fragmentos): un mismo build sirve para el juego "plain" y para el "royal" comprado. (A)
- El flujo de partida es: **Armería → (selector de nivel/descenso) → Asedio (HUD de batalla) → Resultados (Keep all / Sell junk) → Armería/Kingdom**, con **pausa** en cualquier momento y **oferta de revivir** solo en economía royal. (A)
- La transición pantalla↔pantalla está cuidada: **snapshot de la pantalla saliente** (clona DOM y canvases) durante 200 ms y **splash de apertura** cancelable a los 900 ms. (A)
- **i18n completo de 15 idiomas** con archivos separados UI/contenido, fuentes pixel por bloque de escritura, plurales ICU-lite, contexto de traducción, género/artículos de ítems y un **locale pseudo** para detectar strings sin traducir. El inglés va inline en el bundle. (A)
- Accesibilidad por encima de lo habitual en el género: `aria-*`, `role=status`, focus trap en diálogos, `prefers-reduced-motion`, ajuste propio "Movimiento reducido", tamaños de fuente nativos, safe-areas, exclusión de gestos y hápticas. (A)
- **No verificado** (sin runtime): valores por defecto exactos de ajustes, si cambiar de idioma recarga la página, duración/curvas de animación, comportamiento en Steam y detalles del selector de asedio. (C/D)

---

## 1. Arquitectura de la UI

### 1.1 Dos capas: DOM/CSS + Canvas

| Capa | Qué se dibuja | Evidencia |
|---|---|---|
| DOM/CSS | Menús, barra de navegación, HUD, diálogos, pantallas Kingdom/Bestiary/Hoard/Fame | `main:52742-53530` (nav y pantallas), `main:43118-43412` (HUD), `main:32660-32846` (ajustes/diálogos) (A) |
| Canvas 2D | Escena de la Armería (rey, trono, forja, mercado…) y batalla (mundo 960×540) | `index-CsJrbsTP.js` parchea `getContext` de `HTMLCanvasElement` y `OffscreenCanvas`; el canvas se inserta en el stage (`main:43792`) (A) |

El bundle declara **59 usos de `getContext('2d')` y 0 de WebGL** (informe estático previo). El canvas de la escena de la Armería se clona a una capa fija al cambiar de pantalla (`wM()`, `main:53468-53505`), lo que confirma que la escena es canvas y no DOM. (A)

### 1.2 Shell y contenedores

- `div#app` (armory root, variable `e`), sección `#kingdom`, `#bestiary`, `#hoard`, `#fame`, y el contenedor de batalla `t` con `div.cw-battle.hud-min > .cw-battle-stage > .hud`. (A)
- La barra de navegación se inyecta **antes** de la Armería y las secciones **después** (`main:52808-52884`). El `nav` tiene `aria-label` traducido ("Progression screens") y cada botón `aria-controls`/`data-screen`/`data-place`. (A)
- Veil de carga `.trial-loading` con `role=status` y texto "Preparing the siege…"; en el arranque de asedio aparece con retardo de 900 ms para no parpadear en cargas rápidas. (A)
- Clase `body.in-battle`, `body.dataset.screen`, y en reduced-motion `body.cw-reduced-motion`. (A)

### 1.3 Escalado, unidades y responsividad

- El mundo de juego es 960×540 (informe de combate) y `standRadius 75`; el canvas de batalla se redimensiona con `ResizeObserver` sobre `.cw-battle-stage` (`main:43895`). (A)
- El HUD usa una **unidad de escala** `this.hud.unit` (por defecto 1) para tamaños de tipografía/pips (`main:33075`, `33150`). (A)
- `MainActivity` está fijada a **landscape sensor** (`screenOrientation=6`) y `resizeableActivity=true`; `configChanges` amplio evita recrear la actividad (manifest decodificado). (A)
- Safe-areas: `insets` del puente nativo se aplican como CSS `--safe-top/right/bottom/left` en px (`index-CsJrbsTP.js:466`); el HUD y los botones las respetan. (A)
- No se hallaron media queries de layout de menú (el juego es landscape fijo); el ajuste real es el escalado del canvas y las unidades del HUD. (B)

### 1.4 Splash de apertura y transiciones

- Splash `.cw-opening` con el título "King Dies Rich"; **no se muestra** si `settings.reducedMotion` o `prefers-reduced-motion: reduce`; se marca `sessionStorage["crownward-opened"]` para no repetirlo en la sesión. (`main:53507-53510`). (A)
- Se descarta con `pointerdown`, `gamepad-confirm`, `keydown` o a los 900 ms, con clase `is-passing` de 360 ms antes de retirarse. (A)
- Cambio de pantalla con **snapshot**: `wM()` clona el DOM de la pantalla saliente, copia los canvases (drawImage) a un overlay `position: fixed .cw-leaving` y lo mantiene 200 ms mientras entra la nueva pantalla; además suena `card_flip` con un rate distinto por pantalla (`main:53468-53505`). (A)
- Los renderers exponen `revealed` y respetan reduced-motion (`main:31890`); el flag global `Ir()` combina `matchMedia` y la clase del body (`main:44122`). (A)

### 1.5 Sistema de modales y "back"

- `openModal`/`closeModal` centralizados; todos los diálogos usan clases `trial-dialog`, `trial-btn`, `is-primary`, y un **focus trap** (`main:32818`). (A)
- `back()` (`main:32789`) implementa una **pila lógica**: si hay pausa activa devuelve `false` (no cierra), cierra resultados/cartas/velo, y desde ayuda/reinicio vuelve a ajustes; si no hay modal, cierra tips, objetos fijados (pinned/heldGem) o vuelve a la hoja "bag" de la Armería. (A)
- En Android, `KDRHost.onBack` alimenta ese mismo `back()`; el botón físico/gesto no saca del juego durante la partida (la pausa se maneja primero). (A)

---

## 2. Mapa de pantallas y navegación

### 2.1 Barra de navegación (`ft()`, `main:52808-52884`)

Botones y semántica:

| Botón | Selector | Tipo | Se muestra cuando (gate) |
|---|---|---|---|
| Armory | `[data-screen="armory"]` | pantalla | siempre |
| Kingdom | `[data-screen="kingdom"]` | pantalla | hay nodos construidos o hint `kingdom-open` |
| Bestiary | `[data-screen="bestiary"]` | pantalla | hay al menos una carta conocida |
| Market | `[data-place="market"]` | hoja | `canGamble()` |
| Forge | `[data-place="forge"]` | hoja | `canUpgrade/canReforge` |
| Hoard | `[data-screen="hoard"]` | pantalla | hay objetos guardados, o economía royal con `firstBossAt` |
| Fame | `[data-screen="fame"]` | pantalla | hay fama acumulada y partidas |
| Crowns/Shop | `[data-place="crowns"]` | hoja | economía royal + reino abierto + `firstBossAt` |

(A) para todas las condiciones; los nombres de función `canGamble/canUpgrade/canReforge` son de la economía (capítulo 05).

Detalles:
- Si solo queda Armory, el nav recibe `is-single` y se simplifica. (A)
- Badges `is-new` / `has-news` por pistas persistidas, pilas de trofeos/hoard/fama y ofertas de tienda vigentes. (B, nombres de clase y hints confirmados; la lógica exacta de "news" está repartida)
- Contadores de moneda en el nav: oro (`trial-gold`), coronas (`cw-crowns`) y fragmentos (`cw-shards`); coronas/fragmentos solo visibles en royal. (A)
- Click en `data-place` → `xl(place)` abre la hoja correspondiente **dentro de la Armería** (no cambia de pantalla raíz); click en `data-screen` → `xo(screen)`. (A)

### 2.2 Armory (hub)

- Root `.trial-armory` con `data-pane`/`data-hall` y clases de estado: `is-lab` (build lab / modo dev), `is-bare` (sin equipo), `is-shop` (hoja Crowns), `is-socketing`, `has-loose-gems`, `is-arriving` (drop nuevo), `is-still` (reduced motion). (A)
- **Escenas** (array `au`, "places"): trono, forja, mercado, bolsa, etc. Se navega con pan/zoom de cámara y se abren **hojas** (`xl("bag"|"forge"|"market"|"crowns")`). (A)
- Contenido de la hoja Bag: las **8 ranuras** del rey, sockets del trono (gemas), botín no equipado, presets/build lab; aceptación por ranura (`accepts`) — ver `MENU_REPORT_21.md` S14–S18. (A/B)
- Rey: selector de **nombre y cara** (`showKing`, `main:29310`), y escena del trono con animación `z1` al volver a Armory. (A/B)
- "How to play" (`main:29723`): texto distinto para partida normal ("journey") y para otros modos; incluye instrucciones de apuntado según el ajuste `aim` (arrastrar/tocar). (A)
- El **build lab** (`is-lab`, `state.mode` "lab") permite probar builds aislados; no es parte del flujo del jugador. (B)

### 2.3 Kingdom

- Sección `#kingdom` con tablero propio (DOM/canvas custom, ~1240×790) y 6 ramas: Mint, Arsenal, Citadel, Treasury, Forge, Mines (72 nodos; ver S02/S30–S33). (A para existencia/estructura, B para el tamaño exacto del tablero)
- Al entrar: `wo.point(focus)` centra el tablero en el foco pendiente y `Ld.show` lo presenta. (A)
- Nodos con estados construido/disponible/bloqueado, costes y efectos; la persistencia está en `state.kingdom` (capítulo 05). (A)

### 2.4 Bestiary

- Sección `#bestiary`; 20 cartas en 4 salas, marcos bronce/plata/oro (S03/S34). (A)
- Modal de cartas: `openModal("cards", …)`; al desbloquear una carta aparece "New in the bestiary" / "The bestiary grows" y un porcentaje de "Trophy Hall". (A)
- La pestaña se oculta hasta la primera carta. (A)

### 2.5 Hoard

- Sección `#hoard`; guarda legendarios y sets, y muestra progreso hacia el objeto **Ancient** al completar. (A, detalle en S35)
- Al entrar se marca `hoard`, se comprueba `forge-ready` (fragmentos suficientes) y se dispara la animación de revelado `mM()`. (A)
- Pestaña oculta hasta tener objetos guardados o economía royal con primer jefe. (A)

### 2.6 Fame (King of Kings)

- Sección `#fame`; ranking semanal de 30 reyes, mejor intento propio y flujo de coronación en royal. (A para estructura, B para detalles de ranking)
- Comparte componentes con la UI de carreras (`.rc-*`), reutilizando nombres de reyes y coronas. (B)

### 2.7 Market / Forge / Crowns como hojas de la Armería

- **Market**: hoja `xl("market")`, oculta hasta `canGamble()`; 4 puestos, stock determinístico y ofertas (capítulo 05). (A)
- **Forge**: hoja `xl("forge")`, requiere `canUpgrade/canReforge`; upgrade/reforge/fusión de gemas (capítulo 05). (A)
- **Crowns (tienda)**: hoja `xl("crowns")`, solo royal; ofertas y packs; los botones de compra llaman a `storeBuy(id)` del puente nativo (capítulo 01/06). (A)

---

## 3. Flujo completo de una sesión

### 3.1 Arranque

1. `assets/www/index.html` carga `/bundle/index-CsJrbsTP.js` y su CSS; hay `div#app` y `div#battle` ocultos. (A)
2. El entry inicializa i18n (`ge`/`ot`), espera fuentes y hace `import()` del bundle principal; luego llama `bootGame({devLeague:false, devCloud:undefined})` (index). (A)
3. `main` construye el modelo/estado (`mode:"journey"`, `economy` plain/royal), renderiza el menú y arranca el **splash** y los hints de primera vez. (A/B)

### 3.2 Primera partida y onboarding

- La Armería arranca "vacía" (`is-bare`); el intro "How to play" explica apuntar y el saco; hay tips contextuales de una sola vez (`aimed`, `starter-seen`, `star-told`, etc.). (A para la mecánica de hints, B para la lista completa)
- El texto de journey indica que el rey empieza sin nada, que los primeros hallazgos llegan "tras unos pocos muertos" y que el botín se conserva aunque caiga. (A, texto funcional corto)
- En royal se añade el pack inicial (`kdr_starter`). (B)

### 3.3 Entrar a un asedio

1. El jugador abre la **escalera de asedios** (`getLadder()` → `{halls, record{step,circle}, start}`) y puede abrir el modal **"The way down"** (`data-act="descent"`) para elegir nivel: nota "{n} halls behind you. Pick where your sieges begin.", bandas por círculo con sello, botones `data-act="level"`. (A)
2. Botón de inicio (en Armería/leva; el detalle del `data-act` exacto no se aisló) → `F1()` (`main:53571-53669`):
   - estado `starting`; `.trial-loading` a los 900 ms; stage `inert` + `aria-busy`; oculta pantallas; `body.in-battle`; `dataset.screen="battle"`;
   - `beginEconomySiege()` (salvo carreras); fija el `step` de la escalera;
   - analytics `siegeStart` con `{hall, clock}`;
   - crea el simulador/render (seeds `uint32` propios, `tired`, callbacks de kills/steps/down), el HUD y el bucle;
   - `onDown`: si economy royal, ofrece revivir (coronas o "pardon"); si no, termina;
   - `onFinish`/`onResult` → `bankRun` (ingreso de oro/botín).
3. La batalla corre con `loop Oq` y velocidad según economía; el audio tiene cooldown de 280 ms para "hurt". (A)

### 3.4 Durante el asedio

- HUD permanente (ver §4) con reloj/objetivo, bolsa de oro, kills, pausa, jefe, círculo, vida y hallazgos. (A)
- Pausa: botón `hud-pause` o Esc/back → `O.duck(true)` (baja audio), `I.pause(true)`, `ne.showPause({onResume, onAbandon})` (`main:53834`). reanudar ⇒ `O.resume()`, `$.resume()`. (A)
- Abandonar ⇒ `I.abandon()` (no penaliza botín ya ingresado; el resultado se resuelve con `bankRun`). (A)
- Al perder: secuencia "KING <nombre> DIES" con contador de oro en el HUD (`hud-fall`), y luego resultados. (A)

### 3.5 Resultados y retorno

- Diálogo de resultados (`main:32057`): **Keep all** / **Sell junk** (aria "Sell {value1} marked as junk for {value2} gold and go on") / **Continue**; el "junk" lo decide `junk(item)`/`outclassed` (capítulo 04). (A)
- Cartas de Bestiario nuevas con "New in the bestiary" / "The bestiary grows" y % de Trophy Hall (`main:32233`). (A)
- Botón "Name and face" solo en journey. (A)
- `Continue` cierra el diálogo, ingresa el botín, vuelve a Armería o Kingdom (según `onResult`), y refresca nav/monedas. (A)
- Primera visita vs repetida: `firstVisit` decide si se muestra la explicación larga o se llama `herald.calm()`. (B)

### 3.6 Flujos meta desde el menú

- **Reino**: gastar oro en nodos (72) → desbloquea mercado (s9), forja (k7/k9), sockets, etc. (A)
- **Equipo**: 8 ranuras, presets, venta/chatarra (S14–S21). (A)
- **Forja**: subir nivel hasta 20, reforge con preview, fijar línea, fusionar 3 gemas (S26–S29). (A)
- **Mercado**: 4 puestos, ofertas cada 3–4 reposiciones (S22–S25). (A)
- **Hoard**: guardar legendarios/sets, forjar con fragmentos, Ancient (S35). (A)
- **Fama**: ranking semanal, "King of Kings" (S36). (A)
- **Carreras/liga**: entrada semanal, intentos (`kdr-race-try-lengths {week, ms[]}`), resultado compartible, packs (53000-53063). (A)
- **Nube**: guardar/cargar progreso (email + código 6 cifras). (A)
- **Heraldo**: avisos (tesorería llena / oferta por terminar) — ver §9. (A)
- **Reinicio**: confirmación de borrado de progreso (S09/S40). (A)

### 3.7 Salir

- `showExit()`: "Leave the kingdom?" + "Your gold and loot are saved.", Stay/Quit. (A)
- En Android, `exitApp` del puente sólo se usa tras confirmar; el back no cierra la app directamente. (B)

---

## 4. HUD de batalla

Estructura exacta (`main:43118-43412`), en orden del markup:

| Elemento | Contenido | Estados/lógica | Evidencia |
|---|---|---|---|
| `hud-clock` | reloj de arena + calavera + `MM:SS` | oculto si el objetivo es jefe; `is-due` cuando el reloj llega a 0; `is-near` si quedan ≤10 s | 43216-43219 |
| `hud-purse` | oro (`hud-gold`) + kills (`hud-kills`) | bump al cambiar; formato con separador de miles (`Gr`) | 43222-43223 |
| `hud-pause` | botón pausa | título "Pause"; en desktop "Pause (Esc)" | 43124, 43187 |
| `hud-sack` | saco de oro | aparece cuando el oro acumulado supera el objetivo; relleno de espera (`hud-sack-wait`) sobre 24 s; `is-ready`, `is-refused`, `is-calling`; pips; tecla de atajo | 43125, 43192-43210 |
| `hud-boss` | nombre, barra, escudo/corazón, vidas | `life-spent`, `is-in`, `is-hit`, `is-down`, `is-rising`, `is-kept` | 43253-43273 |
| `hud-pair` | dos jefes | visible solo en combates dobles | 43276-43281 |
| `hud-wave` | texto de oleada | colores `cleared`/`great`/`boss`/hallazgo (`--find`) | 43322-43337 |
| `hud-circle` | numeral + nombre del círculo | `is-in` | 43303-43311 |
| `hud-seal` | nº de círculo | `title` "Circle {n}: {name}" (traducido) | 43315-43319 |
| `hud-target` | objetivos actuales | `is-elite`; nombres unidos por " · " | 43430-43434 |
| `hud-health` | `X / maxHp` y barra b/i/em/u | `is-low`, `is-hit`, `is-heal`; `--trail` de daño reciente | 43228-43243 |
| `hud-loot` | hallazgos recientes | clase `hud-find` con color de rareza (`--loot`) | 43444-43454 |
| `hud-fall` | "KING <nombre> DIES" + oro contado | `is-fallen` en `.hud`; el texto se **reconstruye por idioma** | 43363-43412 |

Notas:
- El HUD se construye como HTML string y se refresca con un despachador `set(clave, valor, aplicador)` que sólo toca el DOM si el valor cambió; los `bump` disparan animaciones cortas. (A)
- El texto del jefe viene de `definition.bossHUD.title` (p.ej. "BONE GIANT", "THE PACK LEADERS", "THE MOURNER", `main:5055-5468`). (A)
- El saco es una **mecánica activa**: el jugador lo lanza para ingresar el oro acumulado; el HUD muestra la espera y los pips, y el juego lo enseña con una lección (`hud-lesson`, `main:43924-43930`). (A para UI; tiempos exactos en capítulo 02)
- El "fall" localiza las palabras por idioma (`localizedFallWords`), porque el orden KING/nombre/DIES cambia. (A)

---

## 5. Inventario de diálogos y acciones

| Modal | Abre desde | Contenido/Ajustes | Acciones (`data-act`) | Evidencia |
|---|---|---|---|---|
| Settings | nav/armería | volúmenes, vibración, apuntar, movimiento, efectos, avisos, estadísticas, idioma, cuenta/nube, nombre, cómo jugar, reiniciar, wishlist, Done | ranges; toggles; botones de idioma; `reset`, `cloud`, `name`, `help`, `done` | 32671-32774 |
| Pause | HUD/Esc | "Paused", volúmenes, nota de guardado | `resume`, `abandon` | 53834, 32057 |
| Exit | settings/back | "Leave the kingdom?" nota de guardado | `stay`, `quit` | 32057 (B) |
| Results | fin de asedio | botín, botones | `keep`, `sell`, `continue` | 32057 |
| Cards (Bestiary) | bestiary | 20 cartas, marcos, Trophy Hall % | `close`, navegación | 32233 |
| Descent / nivel | escalera | "The way down", bandas por círculo, sellos | `level`, `descent`, `close` | 29322-29368 |
| King | armería | nombre y cara del rey | `name`, confirmar | 29310 |
| Cloud | settings | email + código 6 cifras, conflictos | login, keep/play newer, delete | 32057 (B), textos ES |
| Herald | tras resultados | "Shall a herald send word…" | `herald-yes`, `herald-later` | 50324-50346 |
| Help / Reset | settings | instrucciones / confirmación de borrado | `close`, `reset-confirm` | 32789 (B) |
| Veil | carga | spinner + texto | — | 53571 (A) |
| Opening | arranque | splash "King Dies Rich" | dismiss | 53507-53510 |

Todos los diálogos: focus trap, cierre con back/scape cuando procede, y `aria-*` en botones. (A)

---

## 6. Ajustes, input y accesibilidad

### 6.1 Ajustes expuestos al jugador (S09)

| Ajuste | Control | Valores | Persistencia | Certeza |
|---|---|---|---|---|
| Música | range | 0–100, step 5 | `state.settings` (B) | A (control), B (clave) |
| Sonidos | range | 0–100, step 5 | idem | A/B |
| Vibración | toggle | on/off | pref `haptics` en `kdr-device-v1` | A (control), B (clave) |
| Apuntar | selector | `drag` / `touch` (solo si touch) | pref `aim` | A (control), A (valores, informe previo) |
| Movimiento | selector | `full` / `reduced` | `settings.reducedMotion` | A |
| Efectos | selector | `auto` / `full` | `settings.beauty` | A |
| Avisos | toggle | on/off | pref `notify` | A |
| Estadísticas | toggle | on/off | pref `analytics` | A |
| Idioma | 15 botones | códigos de la lista | `kdr-language` | A |
| Nube | botón | — | cuenta/estado | A |
| Nombre y cara | botón (journey) | — | `state.king` (B) | A |
| Reiniciar | botón | — | borra estado | A |

### 6.2 Input

- **Touch**: apuntar arrastrando o tocando según `aim`; el tutorial lo explica en "How to play". (A)
- **Teclado/desktop**: `Esc` pausa/reanuda (`Pause (Esc)`), atajo para lanzar el saco (`Zv()`), `gamepad-confirm` para descartar el splash, foco atrapado en diálogos. (A)
- **Botones físicos Android**: `onBack` → `back()` lógico; el `BackHandler` moderno está habilitado (`enableOnBackInvokedCallback=true`). (A)
- **Hápticas**: `haptic` del puente en eventos; respeta el toggle. (B)

### 6.3 Accesibilidad

- `aria-label` en botones e iconos, `aria-pressed` en switches, `role=status` en el velo, `aria-busy`/`inert` en el stage durante el arranque. (A)
- `prefers-reduced-motion: reduce` y el ajuste propio se combinan: animaciones de escena, splash, transiciones y efectos. (A)
- Texto escalable: tamaño pixel nativo 12 px para idiomas no ingleses (los glifos CJK/latinos necesitan otro tamaño); el inglés usa el tamaño del sistema. (A)
- Zonas seguras (notch) vía insets nativos; exclusión de gestos del sistema para el área de juego. (A)
- No se hallaron etiquetas de "screen reader" más allá de aria y `role`; no hay modo de alto contraste dedicado. (C/D)

---

## 7. Internacionalización (i18n)

### 7.1 Idiomas y archivos

- 15 idiomas: `en`, `zh-Hans`, `zh-Hant`, `ru`, `es`, `es-419`, `pt-BR`, `de`, `ja`, `fr`, `ko`, `pl`, `tr`, `it`, `id`. (A)
- **Inglés inline** en el bundle principal; el resto en **dos módulos por idioma** (UI pequeño ~10 KB y contenido ~120–170 KB), cargados con `import()` dinámico. (A)
- Fuentes pixel por bloque: `TrialPixel` (en), `FusionPixelLatin` (latinos), `FusionPixelJa`, `FusionPixelKo`, `FusionPixelZhHans`, `FusionPixelZhHant`; el CSS aplica `--i18n-font`. (A)
- Locale **pseudo** (`code:"pseudo"`) para QA de traducciones: transforma acentos/mayúsculas y añade relleno ~40 % para detectar cortes. (A)

### 7.2 Detección y cambio

Orden (`index-CsJrbsTP.js`): `?lang=` (con `allowPseudo`) → `localStorage["kdr-language"]` → `steam.language()` → `navigator.languages` → `"en"`. Se valida contra `readyLanguages`; si no, `"en"`. (A)
- `setLanguage(code, {persist})` actualiza estado, guarda clave y aplica `lang`/`data-language`/`data-font`/clase `lang-xx` en `<html>`. (A)
- Al cambiar de idioma se recarga la tabla y se re-renderizan textos; no confirmado si hay recarga completa de página. (B/C)

### 7.3 Motor de traducción

- `t(key, opts)` acepta **contexto** `ctx`: la clave real es `${ctx}|${key}` (permite traducir la misma palabra distinto en cada pantalla). (A)
- Plurales: tabla `{one, other}` + `Intl.PluralRules(locale)` con `opts.n`; fallback `other`. (A)
- Interpolación `{nombre}` simple; en keys con contexto se ignora el ctx en la sustitución. (A)
- Clave ausente → devuelve la propia key (detección de gaps). (A)
- `getItemNameGrammar()` expone `itemNames` (género/artículos por idioma) para nombres de ítems y concordancias (`index:349,358`). (A)
- Formato de números/oro con separador (`Gr`) y de cantidades en HUD; probablemente ligado al locale. (B)

### 7.4 Cobertura y ejemplos

- EL diccionario ES de UI (`es-C8RZWfHG.js`, 151 líneas) incluye ajustes, tutoriales, nube, errores de compra/almacenamiento, herald, wishlist. (A)
- El diccionario ES de contenido (`es-DYFB9ZVA.js`, 2.373 líneas) cubre nombres de jefes/círculos/objetos/escuelas ("Señor de las espadas", "Jefes", "Círculos", "Amatista"). (A)
- Los textos se escriben con claves cortas en inglés y se traducen; **el inglés no tiene archivo** (inline en main). (A)

---

## 8. Onboarding, hints y coaching

- **Splash** de arranque (omitible / auto-cerrado) (§1.4). (A)
- **How to play**: instrucciones de apuntado según `aim`, mecánica del saco, economía, primer descenso; texto distinto en journey y en otros modos (`main:29723`). (A)
- **Hints persistidos** (claves tipo `kingdom-open`, `bestiary`, `hoard`, `fame`, `market`, `forge`, `reforge`, `crowns`, `race-told`, `hoard-taught-*`, `star-told`, `starter-seen`, `aimed`): cada sistema avisa una vez y recuerda que ya se explicó. (A para el mecanismo, B para la lista completa)
- **Lecciones en combate**: la del saco (`hud-sack.is-taught`, `hud-lesson`) aparece en la primera partida. (A)
- **Estados de coach** en el selector de nivel (`is-coach`) y en la escalera (`is-start`/`is-deepest`). (B)
- **Modo build lab** (`is-lab`, `state.mode="lab"`): entorno de pruebas de builds, separado del progreso. (B)

---

## 9. Notificaciones, retención y monetización (UX)

- **Heraldo real** (`herald`): diálogo único que pregunta si puede enviar avisos; registra `kdr-herald-v1` (preguntas/estado), analytics `herald_ask`/`herald_answer`, y activa la preferencia `notify`. (A)
- **Notificaciones nativas**: canales `Reminders` ("tributo diario", una al día como máximo) y `Offers` ("oferta de la Tesorería en su último día"); textos en `arsc` (§ nativo). El puente expone `setReminders`, `notifications`, `askNotifications`. (A)
- **Tesorería/ofertas**: la UI avisa cuando la tesorería está llena o una oferta va a terminar (canal Offers). (A para el texto del canal, B para el disparador exacto)
- **Tienda Crowns** (hoja `crowns`): `store.price(id)`, `available`, `note`, `buy(product, contexto|race,hoard,revive)`; estado `pending` con callback. (A para API, B para catálogo/precios — capítulo 06)
- **Revivir** en royal: oferta con coronas o "pardon" tras caer (`onDown`). (A)
- **Review ask**: `askReview` desde el puente, disparado por la UI en momento no determinado. (A para API, C para trigger)
- **Invitaciones/compartir**: `invite`/`inviteTaken`, `share` (JSON + PNG base64), `shareEnvironment`; se usan en Fame/carreras. (A)
- **Steam**: `steam.language()`, wishlist en ajustes; botón sólo si el entorno lo soporta. (B)
- **Cuenta/nube**: login por email + código 6 cifras, conflictos multi-dispositivo ("Newer progress found", "Play the newer one"/"Play here instead", "Your kingdom moved"), borrar cuenta. (A)
- **Publicidad/analytics**: toggles de privacidad (`analytics`, `notify`) y flags del manifest desactivando Ad ID/SSAID/personalización (capítulo 01); no hay SDK de anuncios (los "Offers" son de la tienda real). (A)

---

## 10. Estado y persistencia relevantes para la UI

| Clave/estado | Uso | Certeza |
|---|---|---|
| `kdr-language` | idioma elegido | A |
| `kdr-herald-v1` | registro/herald (preguntas, respuestas) | A |
| `kdr-race-try-lengths` | `{week, ms[]}` últimos 12 intentos de carrera | A |
| `kdr-device-v1` | prefs: `aim`, `haptics`, `notify`, `analytics`, `steam` (B) | A/B |
| `state.settings` | volúmenes, `reducedMotion`, `beauty` | B |
| `state.king` | nombre/cara (B) | B |
| `sessionStorage["crownward-opened"]` | splash ya visto en la sesión | A |
| `body.dataset.screen` / `body.in-battle` / `.cw-reduced-motion` | estado visual global | A |
| `data-screen`, `data-place`, `data-act`, `data-level`, `data-pane`, `data-hall` | hooks de la UI | A |

Eventos del host (`window.KDRHost`): `pause`, `resume`, `audioFocus`, `back`, `insets`, `store`, `notifications`, `league`. (A)

---

## 11. Hallazgos para Mundo Momoi (resumen; detalle en capítulo 09)

1. **Un solo build para "plain" y "royal"**: los sistemas caros (Crowns, Hoard, Fame, Revive, mercado/forja) se **ocultan con gates** en vez de tener dos versiones. Aplicable a Momoi si se quiere una versión gratuita/ampliada.
2. **HUD como máquina de estados declarativa** (`set(clave, valor, aplicador)` + bumps): patrón barato de portar a Godot con señales.
3. **i18n con contexto y plurales**: el sistema de claves `ctx|key` evita ambigüedades; el pseudo-locale es una idea directamente reutilizable.
4. **Reduced-motion como ajuste de primera clase** y splash omitible: coste bajo, accesibilidad alta.
5. **Transición por snapshot** y velo con retardo de 900 ms: percepción de fluidez sin assets.
6. **Onboarding por hints persistidos** (una vez por sistema) en vez de un tutorial lineal.
7. **Diálogos con foco atrapado + back lógico**: imprescindible en móvil.

---

## 12. Gaps y verificaciones pendientes

- **D**: valores por defecto exactos de música/sfx/haptics/notify/analytics (no se aisló el objeto de defaults).
- **C**: si `setLanguage` recarga la página o sólo re-renderiza; comportamiento del `?lang=` en producción.
- **C**: trigger exacto del `askReview`, del aviso de tesorería llena y del recap de oferta.
- **C**: lista completa de hints y sus textos.
- **C**: animaciones/duraciones exactas de CSS (sólo se identificaron clases y tiempos del splash/transición).
- **D**: comportamiento con gamepad más allá de `gamepad-confirm`; mapeo completo de teclas.
- **D**: si el HUD escala por densidad de pantalla o sólo por tamaño del stage.
- **B**: el tamaño "1240×790" del tablero de Kingdom es una estimación de layout; verificar en runtime o en CSS.

---

## Anexo — Evidencia principal

- `work/js/pretty/main-CCS9BKh0.js`: 32057 (resultados), 32660-32846 (ajustes/pausa/back/toast), 29310-29368 (rey, escalera), 29026-29459 y 31200-31800 (armería), 43118-43412 (HUD), 43315-43319 (círculo/seal), 43780-43940 (montaje de batalla/HUD), 50324-50346 (herald), 52742-53530 (nav/pantallas/cambio de pantalla), 53507-53510 (splash), 53571-53669 (arranque de asedio), 53834 (pausa), 53883 (back en batalla).
- `work/js/pretty/index-CsJrbsTP.js`: 1-350 (idiomas, t(), plurales, pseudo, detección), 349/358 (`getItemNameGrammar`), 466 (`--safe-*`).
- `work/js/pretty/es-C8RZWfHG.js` (UI ES, 151 líneas), `work/js/pretty/es-DYFB9ZVA.js` (contenido ES, 2.373 líneas).
- `work/out/native/AndroidManifest.xml` (landscape, singleTask, configChanges, back handler), `work/out/native/arsc_strings.txt` (canales de notificación, WebView).
- Informes previos: `MENU_REPORT_21.md` (S01–S40), `APK_REPORT.md` (stack y combate).
