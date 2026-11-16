# 09 — Aplicación a Mundo Momoi (KDR → Godot 4)

> Capítulo de la base de conocimiento de **King Dies Rich 1.8.0** (`com.outlane.kingdiesrich`) orientado a **Mundo Momoi** (`C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi`), prototipo propio en Godot 4 / GDScript que adoptó a KDR como **referente mecánico**, no como fuente de código, arte, textos ni nombres.
>
> **Alcance**: qué conocimiento de KDR conviene incorporar a Momoi, cómo traducirlo a Godot 4 (datos, autoloads, escenas, señales, fórmulas), qué tuning proponer y en qué orden; qué NO adoptar y por qué. **No** se modifica ningún archivo de Momoi: todo se leyó en modo lectura y las propuestas son de diseño.
>
> **Método**: (1) lectura del capítulo KDR correspondiente de esta KB (`02`–`08`) y verificación puntual en `work/js/pretty/main-CCS9BKh0.js` cuando el dato era crítico; (2) lectura de Momoi: `AGENTS.md`, `README.md`, `.impeccable.md`, `docs/` (100+ documentos), `data/` (13 JSON + escenarios), `scripts/` (33 GDScript), `scenes/main.tscn`, `tests/` (≈60 suites); (3) contraste número a número y definición de adaptaciones propias. Los valores de KDR se citan; los valores propuestos para Momoi son **propuestas de tuning** (certeza B/C), no hechos de KDR.
>
> **Certeza**: **A** = leído en código/dato (KDR verificado o Momoi leído); **B** = inferencia fuerte (adaptación con evidencia); **C** = hipótesis/propuesta a validar con tests; **D** = no verificado.
>
> **Convenciones**: `main` = `work/js/pretty/main-CCS9BKh0.js` (líneas del bundle embellecido). `momoi:` = ruta relativa a `C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi`. KDR = juego de referencia; sus **nombres de UI, textos y assets no se copian** (§7.3).

---

## 0. Resumen ejecutivo

1. **Momoi ya tiene el núcleo que KDR aporta**: árbol fijo con básico manual de foco circular disparado por reloj, guardianes automáticos simultáneos, selección que solo cambia el destinatario de poderes, héroes sin HP propio, sin brotes pequeños, hub único con places contextuales (Armería/Mercado/Forja) y economía local sin red (`COMBATE_20_DISENO.md`, `README.md`, `ECONOMIA_22.md`). **El valor de KDR ya no está en el loop, sino en las capas de profundidad**: estadísticas con clamps, escalado de dificultad por profundidad, ítems con nivel/calidad/afijos, escuelas con umbrales y transformación, curvas de economía y telemetría de balance (§2).
2. **La brecha principal de Momoi es de *sistema*, no de contenido**: los números viven en scripts y JSON sin una autoridad de balance, los enemigos no escalan por capítulo, el loot tiene 2 rarezas y 13 definiciones, y las afinidades (familias) se cortan en el umbral 4. KDR demuestra que esas cuatro capas se pueden expresar como **tablas + fórmulas** (§3, §5).
3. **Riesgo nº 1: sobreajustar dificultad sin medir.** `PRESION_20.md` muestra que 3 guardianes AFK ganan 3/3 con 90,8 % y 2 guardianes AFK pierden 0/3. El escalado por capítulo y los élites deben entrar con el **mismo arnés determinista** (semillas 17/42/73) y criterios de aceptación explícitos (§6, F1).
4. **Riesgo nº 2: importar la economía de KDR sin reescalar.** Los costes/precios de KDR están anclados a un juego de 14 círculos con oro de millones; Momoi mueve 15 luz por victoria y precios de 5–12. Se adaptan **fórmulas y estructura** (coste por nivel, precio de mercado, chatarra calculada), no magnitudes (§5.7).
5. **No adoptar**: 7 escuelas × 8 ranuras, 72 nodos completos, monetización/coronas, Fama/King of Kings semanal, Hoard, movimiento libre, HP de héroes, brotes pequeños, reroll de clase bloqueada (§3.11, §7.4). El coste de esas capas no cabe en el alcance actual de Momoi (3 héroes, 2–3 guardianes, runs de 180 s).
6. **Traducción a Godot**: mantener JSON como fuente de tuning y **añadir una capa `BalanceDB` (RefCounted) + validadores**, `.tres` solo para contenido referenciable (iconos, sonidos, escenas), autoloads **mínimos y con fallback** porque el arnés de tests corre con `--headless --script` (sin autoloads). Señales nuevas versionadas en `battle.gd`/`run_hud.gd` (§4).
7. **Roadmap propuesto**: F0 contratos y datos → F1 presión/escalado → F2 ítems/loot → F3 afinidades 2/4/6 → F4 refugio/meta → F5 contenido y accesibilidad, con tests headless por fase y criterios medibles (§6).
8. **Decisiones pendientes** al final (§7.4): nivel máximo de ítem, tercera rareza, tercera familia/tercer guardián, i18n, énfasis élites vs jefes, y si se adopta `.tres` para contenido.

**Top 5 recomendaciones accionables** (detalle en §3 y §6):
| # | Recomendación | Por qué | Fase |
|---|---|---|---|
| R1 | **Capa de balance con clamps y fórmulas en datos** (autoridad única) | KDR evita que los stats exploten con clamps duros (`main:14585-14593`); Momoi hoy suma efectos sin techo | F0 |
| R2 | **Escalado por capítulo + variante élite + presupuesto por rol** | Ataca la causa medida de "AFK gana" sin tocar el loop aprobado | F1 |
| R3 | **Ítems con nivel + 3.ª rareza + afijos acotados** | Da profundidad de build sin 8 ranuras; reutiliza catálogo y chatarra ya existentes | F2 |
| R4 | **Tercer umbral de afinidad (6 piezas) con transformación visible** | El máximo real es 6 piezas (3 héroes × 2 ranuras); KDR demuestra que el umbral alto da identidad de build | F3 |
| R5 | **Resultados de run con loot explícito + "vender chatarra" y settings/accesibilidad** | Cierra el ciclo KDR "run → recompensa → hub" sin cambiar el combate | F4 |

---

## 1. Punto de partida verificado de Mundo Momoi

### 1.1 Inventario técnico

| Aspecto | Estado leído | Evidencia (Momoi) | Certeza |
|---|---|---|---|
| Motor / escena | Godot 4.7.2; `project.godot` declara features `"4.5","GL Compatibility"`; escena principal `res://scenes/main.tscn` con un único `Control` + `main.gd` | `project.godot:4-27`, `scenes/main.tscn:1-12` | A |
| Ventana | 1440×900, mín. 320×280, stretch `canvas_items`/`ignore`, mouse desde touch, renderer `gl_compatibility`, clear color (0.035,0.055,0.085) | `project.godot:10-27` | A |
| Autoloads | **No hay sección `[autoload]`**; los stores se instancian desde `main.gd` y las señales se conectan en código | `project.godot` completo; `main.gd:759,860` | A |
| Resources `.tres` | **No hay** `.tres`; todo el contenido vive en `data/*.json` | `data/` (13 JSON + escenarios) | A |
| Scripts | 33 GDScript: `main.gd` (HUD/navegación/resultado), `battle.gd` (simulación paso fijo), `battle_view.gd` (sprites/señales, no decide daño), `refuge_ui.gd` (UI del refugio), `run_hud.gd`, `run_progression.gd`, `expedition_store.gd`, `item_inventory.gd`, `profile_store.gd`, `forge16.gd`, `tree_progression16.gd`, `arena_camera.gd`, `upgrade_choice_panel.gd`, etc. | `scripts/` (ver Evidencia) | A |
| Save | `user://profile.json` (schema 3) + `user://expedition_profile.json` (schema 3) + `user://combat_logs/`; migraciones con `.bak`; versión futura ⇒ `read_only` | `profile_store.gd:4-22,43-62`; `expedition_store.gd:8-21,35` | A |
| Tests | ≈60 suites headless por iteración (`16_*`…`22_*`), ejecutadas con `--headless --script`; fixtures visuales aparte | `tests/` (Evidencia) | A |
| Perfiles | `data/runtime_profiles.json`: `legacy-reference` (2), `squad14` (3, `max_roster_cost 11`), fixtures desktop/mobile | `data/runtime_profiles.json` | A |

### 1.2 Diseño actual (el contrato que NO se toca)

| Regla de diseño | Implementación | Evidencia (Momoi) | Certeza |
|---|---|---|---|
| **Árbol fijo** con básico manual de foco circular | `attack:tree:basic` kind `focus_circle`: daño 14/enemigo, intervalo 0,70 s, radio 45 (+ radio del enemigo), alcance 300 desde (450,350), origen visual (450,314) | `docs/COMBATE_20_DISENO.md:15-31`; `data/tree_command_20.json`; `docs/COMBATE_20_UI.md:3` | A |
| **Disparo por reloj con objetivo** | El pulso ocurre cuando hay blancos dentro del radio; el jugador decide área y reinicio del reloj | `docs/COMBATE_20_UI.md:3-12`; `battle.gd` (`_process`, árbol) | A/B |
| **Guardianes automáticos simultáneos** | Cada guardián desplegado ejecuta su básico propio; la selección **no** apaga a los demás | `docs/COMBATE_20_DISENO.md:7,17-20`; `AGENTS.md:62-64` | A |
| **Selección para poderes** | `set_selected_guardian(roster_instance_id)`; Q/E, retratos, swipe >32 px; arrastre >13 px apunta sin cambiar selección | `docs/COMBATE_20_DISENO.md:17-20`; `docs/COMBATE_20_UI.md:7-12` | A |
| **Sin HP propio de héroes** | La vida es del árbol (`core`); `battle.gd` no modela HP de guardián | `README.md:3,50`; `battle.gd` (status `core`) | A |
| **Sin brotes pequeños en combate** | Perfil 20 envía `tree_addons:false`, `addon_loadout:[]`; el refugio oculta esa configuración; la mejora permanente «Raíces del árbol» sigue | `docs/COMBATE_20_UI.md:19` | A |
| **2–3 guardianes**, 3 héroes | Vigía (precisión), Tejedor (área/control), Paladín (melee/guardia); capacidad 2–3 | `README.md:36-44`; `main.gd` (capacidad 2 por defecto); `data/units.json` | A |
| **Run de 180 s**, 3 capítulos, jefe | `duration_s 180`, capítulos con `live_enemy_cap` 18/25/40, core 600, boss al segundo 52 del cap. 3 | `data/scenarios/iteration_20_horde.json:8-50` | A |
| **Hub único + 5 destinos** | Defensa, Guardianes, Equipo, Colección, Crecimiento; rail desktop / nav inferior móvil | `docs/ITERACION_21_REFUGIO.md:5-21`; `docs/ESTADO_HANDOFF_22.md:11` | A |
| **Economía local**: luz, chatarra, mercado, forja | 30 luz inicial, 15 por victoria, 2 por capítulo en derrota; mercado 4 ofertas; chatarra con preview/confirmación; forja con mejora/reforge/fusión de gemas | `expedition_store.gd:8-21,1210,1300`; `docs/ECONOMIA_22.md:5-29`; `data/forge_recipes.json` | A |
| **Guardianes por familia de equipo** | 3 familias (`senda`, `raiz`, `amparo`), umbrales 2 y 4 piezas; el conteo se hace por ítems equipados de la escuadrilla desplegada (máx. 3 héroes × 2 ranuras = 6) | `data/items16.json:4-59`; `item_inventory.gd:79-120,792,840-870` | A |
| **Progresión de run** | XP compartida; niveles 1–9; 3 opciones; 12 mejoras + 3 evoluciones + 3 fallbacks; pausa al subir | `data/run_upgrades.json:5-150`; `run_progression.gd:38-198` | A |
| **Economía y persistencia deterministas** | Seed por run; transacciones idempotentes con `transaction_id`; recibos de árbol; log de combate sin datos personales | `expedition_store.gd`, `profile_store.gd`, `README.md` | A |

### 1.3 Números actuales que condicionan el tuning

| Dato | Valor | Evidencia (Momoi) | Certeza |
|---|---|---|---|
| Daño/intervalo/alcance Vigía | 19 / 0,90 s / 270 | `data/units.json` (bloque archer) | A |
| Daño/intervalo/splash Tejedor | 16 / 1,30 s / 55 | `data/units.json` (bloque mage) | A |
| Daño/intervalo/alcance Paladín (melee, cleave 3) | 30 / 1,20 s / 105 | `data/units.json` (bloque sentinel) | A |
| Enemigos base | brote 46 hp/20 vel/8 daño; corredor 28/38/6; demoledor 200/14/38; chamán 60/16/5; élite 180/15/26; jefe 650/13/48 | `data/enemies.json` | A |
| Topes vivos por capítulo | 18 / 25 / 40 | `data/scenarios/iteration_20_horde.json:11,34,44` | A |
| Núcleo | 600 en escenario 180 s (240 en `waves.json`) | `data/scenarios/iteration_20_horde.json:10`; `data/waves.json:6` | A |
| Luz | inicio 30; victoria 15; derrota `clamp(capítulos×2,1,14)` | `expedition_store.gd:11-12,1210,1300` | A |
| Precios actuales | mejora 5/8/12; reforge 6; mercado 6–9; venta `sell_value × rank` (2/3) | `data/forge_recipes.json`; `docs/ECONOMIA_22.md:13-19` | A |
| XP por nivel | `[10,18,28,40,54,70,88,108]` (nivel 1→9) | `data/run_upgrades.json:5-6` | A |
| Árbol permanente | 3 ramas × 3 rangos: vitalidad +5 % core, precisión +3 % daño básico, renuevo −3 % recarga; costes 5/10/15 y 6/12/18 | `data/tree_progress16.json` | A |
| Rendimiento medido | p95 7,67 ms (18 vivos), 10,88 ms (60) a 1440×900; draw calls 329→429 | `docs/RENDIMIENTO_20.md:23-28,47` | A/B |
| Presión medida | 2 AFK 0/3 (pierde ~97,7 s); 3 AFK 3/3 con 90,8 %; 3 con foco 3/3 100 % | `docs/PRESION_20.md:15-33` | A |

> **Lectura clave para el mapeo**: Momoi ya resolvió lo que los informes previos llamaban "P0" de KDR (foco como filtro que dispara el reloj, golpe múltiple sin falloff, selección sin cortar ataques, hub + places, chatarra calculada). Lo que falta es la **profundidad de build** (ítems/afinidades) y la **presión escalable** (curvas/élites), exactamente las capas donde KDR invierte más datos (§2).

---

## 2. Diagnóstico: qué necesita Momoi para incorporar el conocimiento KDR

### 2.1 Brechas priorizadas

| # | Brecha | Estado actual de Momoi | Qué aporta KDR | Prioridad | Certeza |
|---|---|---|---|---|---|
| G1 | **Autoridad de balance** | Números repartidos entre `data/*.json` (bien) y constantes en `battle.gd`, `main.gd`, `refuge_ui.gd`; sin validación de rangos ni clamps | Ficha `ed` con base+rango+clamp (`main:1090-1135`), clamps de simulación (`main:14585-14593`) | **P0** | A |
| G2 | **Escalado de dificultad** | Enemigos con stats fijos; solo suben los topes vivos (18/25/40) | Multiplicadores por círculo (`main:4759-4770`), curva `Pr` (`main:224-240`), élites 45 s/3–10 % (`main:4771-4788`) | **P0** | A |
| G3 | **Presupuesto de entidades** | Tope global por capítulo; los eventos declaran `role`/`priority` pero no hay presupuesto por rol | Topes por tipo + `crowd` + `arrivalsCap` (`main:14776-14799`, cap. 02 §10) | **P0** | A |
| G4 | **Profundidad de ítems** | 13 definiciones, rarezas `common`/`uncommon`, sin nivel de ítem ni afijos; mejora máx. 3 | Rarezas con calidad/venta (`cap. 04 §3.1`), niveles de ítem, afijos (`cap. 04 §4`), escalado `(1+(n-1)·0.22)` | **P1** | A |
| G5 | **Loot como sistema** | Drops atados a `drop_source` de capítulo; sin tabla de probabilidades ni piso de rareza por fuente | Tabla de drops por fuente (`cap. 04 §10`), caps por récord, bolsa 60 | **P1** | A |
| G6 | **Afinidades con techo alto** | 2 umbrales (2 y 4); el máximo real es 6 piezas | Modelo de escuela por piezas `t`, `f=clamp(t,1,3)`, `u=t/f`; Mastery 3 / Dominion 5 (`cap. 03 §2`) | **P1** | A |
| G7 | **Curvas de economía** | Costes planos (5/8/12; reforge 6; mercado 6/9) | `Sd(n)=25·1.228^(n−1)` (precio de forja), `Z4`/`Q4` (mejora), `Rh` (mercado), `IO` (gamble) (`cap. 04 §12`, `cap. 05 §5-6`) | **P2** | A |
| G8 | **Meta entre runs** | Árbol permanente 3 ramas × 3 rangos; sin bestiario/settings/presets completos | Bestiario con marcos por muertes, settings, presets de build, results (cap. 07, MENU_REPORT §5) | **P2** | A |
| G9 | **Telemetría de balance** | `combat_logs/` con semilla/equipo/eventos/métricas; sin `report` agregado ni harness de presión continuo | `report` con samples cada 2 s, `swings/crits/damageBySource/peakAlive/emptySeconds` (`cap. 02 §16`) | **P2** | A |
| G10 | **Localización / accesibilidad** | Textos ES embebidos; reduced-motion declarado en docs, sin página de ajustes | i18n con `ctx`+plurales+15 idiomas, `prefers-reduced-motion`, safe areas, focus/back (cap. 07) | **P3** | A |
| G11 | **Contratos de datos** | Schemas 1/3 sin versión de contrato de combate; autoloads inexistentes | claves `kdr-*-v1` y migraciones (`APK_REPORT`, cap. 01) | **P2** | A |
| G12 | **Anti-AFK / agencia** | 3 guardianes AFK ganan 90,8 % | Dificultad por presión de horda y objetivos urgentes, no por meta | **P0** | A |

### 2.2 Lo que Momoi ya NO debe reimplementar (ahorro de alcance)

| Capacidad KDR | Equivalente Momoi ya implementado | Evidencia (Momoi) |
|---|---|---|
| Foco circular manual + cadencia automática | `attack:tree:basic` `focus_circle` + reloj | `docs/COMBATE_20_DISENO.md:15-31` |
| Golpe múltiple sin falloff | Básico de árbol golpea a todos los alcanzables; Tejedor con splash | `docs/COMBATE_20_DISENO.md:31-36` |
| Selección sin cortar ataques | `set_selected_guardian` + guardianes auto | `docs/COMBATE_20_UI.md:7-12` |
| Hub + places contextuales | Refugio: 5 destinos + Armería con Equipo/Gemas/Forja + Mercado | `docs/ITERACION_21_REFUGIO.md:11-16`; `refuge_ui.gd` |
| Chatarra calculada con preview/confirmación/recibos | `preview_junk_sale`/`sell_junk_items` con transacción idempotente | `docs/ECONOMIA_22.md:5-15`; `expedition_store.gd:977-987` |
| Mercado 4 ofertas determinista | `market_offers` (4, ciclo, compra previa, crédito por victoria) | `docs/ECONOMIA_22.md:17-25`; `expedition_store.gd:187,1055,1149` |
| Umbrales de familia | 2/4 piezas con efectos propios | `data/items16.json:4-59` |
| Guardianes sin HP + vida de núcleo | `core` del árbol; Paladín con guardia/bloqueo | `battle.gd`; `data/units.json` |
| Recompensa al perder / progreso garantizado | Derrota: `clamp(capítulos×2,1,14)` de luz | `expedition_store.gd:1300` |
| Determinismo por seed + tests headless | `run_id`/seed + ~60 suites | `main.gd:759-860`; `tests/` |

### 2.3 Anti-objetivos (excluidos explícitamente)

| Sistema KDR | Por qué no | Nota |
|---|---|---|
| 7 escuelas × 8 ranuras | Momoi tiene 3 héroes × 2 ranuras y 3 familias; 8 ranuras rompe la identidad y multiplica UI/save | `docs/ITERACION_21_REFUGIO.md:16` |
| 72 nodos del reino | El árbol fijo de Momoi ya cumple el rol; 72 nodos no caben en el alcance | `MENU_REPORT_21.md §5`; `docs/RESEARCH_21_KDR_MENUS.md` |
| Monetización (coronas, pases, Hoard, Fama) | Sin red, sin backend, sin autorización de José | `HANDOFF_22_OPENCODE.md` (prohibido) |
| Movimiento libre del escuadrón | Sustituido en Dirección 15 por árbol fijo | `AGENTS.md:43-50` |
| HP propio de héroes | Contradice la fantasía de defensa del árbol | `README.md:3,50` |
| Brotes pequeños/add-ons de combate | Eliminados por Dirección 20 | `docs/COMBATE_20_UI.md:19` |
| Reforge con línea bloqueada / gamble de clase | Complejidad sin retorno en 2 ranuras | `docs/RESEARCH_21_KDR_MENUS.md` (duda abierta) |
| 14 círculos / 4 salas | Momoi usa 3 capítulos de 60 s + jefe | `data/scenarios/iteration_20_horde.json` |

---

## 3. Matriz de adopción por mecánica/sistema KDR

Escala de esfuerzo: **S** ≤ 1 día de un agente; **M** 2–4 días; **L** 1 semana o más. Valor/riesgo: **alto/medio/bajo**. Todas las adaptaciones usan nombres y textos propios de Momoi (nunca etiquetas de KDR).

| ID | Sistema KDR (referencia) | Valor | Riesgo | Esfuerzo | Forma adaptada a Momoi | Fase |
|---|---|---|---|---|---|---|
| M01 | Ficha de stats con base, rango y clamp (`main:1090-1135`, `main:14585-14593`) | Alto | Bajo | S | `BalanceDB` con `base`, `min`, `max` por stat y `clamp()` único aplicado a héroes, árbol, ítems y upgrades. Añadir `crit_chance`/`crit_multiplier` **apagados** (0 %) hasta F3 | F0 |
| M02 | Crítico: 1 tirada por golpe, aplica a todos (`main:15036-15049`) | Medio | Bajo | S | Una tirada por pulso de árbol y por golpe de guardián; si crítica, multiplica a todos los alcanzables. Exponer en HUD como número flotante distinto | F1 |
| M03 | Escalado de enemigos por círculo (`main:4759-4770`) | Alto | Medio | M | Multiplicadores por capítulo en JSON (`hp/damage/speed`), aplicados al cargar cada capítulo; jefe con escala propia | F1 |
| M04 | Élites por tiempo/probabilidad con recompensa ×5 (`main:4771-4788`) | Alto | Medio | M | Variante élite en JSON: `hp×2,2`, `damage×1,2`, `speed×0,92`, `luz×2`; desde cap. 2, máx. 1 viva, probabilidad por evento; conservar «Demoledor de corteza» como élite fijo | F1 |
| M05 | Presupuesto de entidades + `crowd` + `arrivalsCap` (`main:14776-14799`) | Alto | Medio | S/M | Presupuesto por rol (`swarm`, `threat`, `front`, `support`) y tope por capítulo; rechazo de spawn si el rol está lleno; el escenario ya declara `role` | F1 |
| M06 | Curva de poder con tramo "calm" (`oi`, `Pr`; `main:172-240`) | Medio | Medio | M | Usar `Pr` solo para **recompensas** de oleada (luz/XP) y para el escalado del capítulo; no duplicar con el árbol permanente | F1 |
| M07 | Rarezas con calidad/venta y caps por récord (`cap. 04 §3.1`) | Alto | Bajo | M | Tercera rareza (`excepcional`) con `quality 1.12`; `unique` diferida; caps por récord de nivel de ítem (30/60 → adaptado) | F2 |
| M08 | Nivel de ítem y escalado `(1+(n−1)·0.22)` (`cap. 04 §3.3`) | Alto | Bajo | M | Nivel 1–12 por pieza; `+22 %` por nivel en daño/barrera, `+10 %` en radios; no escala crítico | F2 |
| M09 | Afijos con rangos por stat (`cap. 04 §4.1`) | Medio | Medio | M | Pool corto (daño, alcance, radio, barrera, regeneración) con 1–2 líneas y valores enteros; preview y reroll acotado en forja | F2 |
| M10 | Tabla de drops por fuente (`cap. 04 §10`) | Alto | Bajo | S | JSON `loot_tables.json` por fuente (`chapter_elite`, `boss`, `market`) con pesos; garantías por fuente | F2 |
| M11 | Bolsa 60 y auto-venta al llenarse (`cap. 04 §11`) | Medio | Bajo | S | Bolsa de 30 (menos contenido); auto-venta del ítem nuevo si llena, con recibo en resultados | F2 |
| M12 | Chatarra heurística + venta agrupada (`cap. 04 §11`) | Alto | Bajo | — | **Ya implementado** en Momoi; solo añadir rarezas/niveles nuevos a la regla de protección | F2 |
| M13 | Mejora `+` con coste por nivel (`Sd`, `Z4`; `cap. 04 §12.2`) | Alto | Bajo | S | Un nivel por pulsación (no "blow" multi-nivel); coste `round(5·1,35^(n−1))`; tope 6 | F2 |
| M14 | Reforge con coste creciente (`cap. 04 §12.4`) | Medio | Medio | S | Reforge = 1 tirada de afijo con coste `max(6, round(0,7·Sd(n)·mult_rareza))`; sin bloqueo de línea ni ×1,5 repetido (simplificar) | F2 |
| M15 | Mercado: 4 puestos, rareza 89/11, oferta −50 % cada 3–4 (`cap. 05 §5`) | Alto | Bajo | M | Conservar `market_offers`; añadir precio por fórmula y descuento determinista cada 3 reposiciones; sin "gamble" | F4 |
| M16 | Escuelas: 3 piezas = maestría, 5 = dominio (`cap. 03 §2`) | Alto | Medio | M | Familias Momoi con **tercer umbral 6** = "dominio de familia" (transformación visible); 2/4 siguen como están | F3 |
| M17 | Escalado de escuela por stats del build (`t`, `f`, `u`; `main:808-869`) | Medio | Medio | S | Magnitud de efectos de familia escala +10 % por pieza sobre el umbral (tope +30 %), no multiplicadores globales | F3 |
| M18 | Escuela portada por ítem (40 %, pesos por rareza) (`cap. 03 §10.1`) | Bajo | Alto | M | **No adoptar como generación aleatoria**: Momoi asigna familia por catálogo; el azar de afijo ya da variedad | — |
| M19 | Selector de nivel/asedio antes de empezar (cap. 07; MENU_REPORT) | Medio | Bajo | M | Panel previo con santuario + dificultad (cap. 1–3) + formación; reutilizar `SANCTUARY_CATALOG` | F4 |
| M20 | Resultados con "Keep all / Sell junk / Continue" (cap. 07) | Alto | Bajo | S | Pantalla de resultado ya existe (`_on_result`): añadir lista de botín, botón "Revisar chatarra" (`preview_junk_sale`) y "Continuar" | F4 |
| M21 | HUD como máquina de estados declarativa (cap. 07) | Medio | Bajo | S | `update_state(status)` ya es el patrón; formalizar `HudState` + snapshot tests y señal `hud_state_changed` | F0/F4 |
| M22 | Persistencia de hints vistos una vez (cap. 07) | Medio | Bajo | S | `_learned_aim`/`_learned_switch` ya existen en memoria; persistir en `profile.json` (`tutorial_flags`) | F4 |
| M23 | Settings con efecto real (audio, reduced motion, sensibilidad, idioma) (`cap. 07`) | Medio | Bajo | M | Página de ajustes existente en refugio: conectar `game_audio`, `viewport_adapter`, reduced motion y ES/EN | F5 |
| M24 | i18n por claves con contexto y plurales (cap. 07) | Bajo | Medio | L | Extraer textos a `data/i18n/es.json`+`en.json` con `tr(ctx,key,n)`; ES primero, EN después | F5 |
| M25 | Safe areas/insets y back lógico (cap. 07) | Medio | Bajo | S | `run_hud.set_safe_insets` ya existe; añadir back con pila en refugio y `ViewportAdapter` | F4 |
| M26 | Telemetría `report` con samples cada 2 s (cap. 02 §16) | Alto | Bajo | M | Extender `combat_logs` con `damage_by_source`, `targets_hit`, `peak_alive`, `empty_seconds`, `first_tree_damage`; harness `iteration_23_pressure.gd` | F1 |
| M27 | Bestiario con marcos por muertes (cap. 06) | Bajo | Bajo | M | Página Colección ya existe: añadir fichas de enemigos con contador de muertes y 3 marcos | F4 |
| M28 | Presets de build (cap. 04 §13) | Medio | Bajo | S | `legacy_presets` de datos ya existe; en refugio, botón "Equipar kit equilibrado/ligero/contundente" por héroe | F4 |
| M29 | Determinismo con RNG separados (cap. 02 §18) | Medio | Bajo | S | Streams `run_rng`, `loot_rng`, `ui_rng` derivados de la semilla; nunca `randf()` global en simulación | F0 |
| M30 | Save versionado y migraciones (`APK_REPORT` claves `kdr-*`) | Medio | Bajo | S | Subir `SCHEMA_VERSION` a 4 al añadir ítems/afinidades; migrador + test `save_safety` | F2 |

### 3.1 Lectura de la matriz

- **F0 (contratos) es requisito de todo lo demás**: sin clamps y validación, los sistemas de F1–F3 se desbalancean entre sí (el error típico es que un afijo de daño compense el escalado de capítulo).
- **El bloque de mayor retorno es F1**: ataca el hallazgo medido de `PRESION_20.md` (3 AFK ganan 90,8 %) sin tocar las reglas aprobadas. El resto (F2/F3) son capas de expresión para el jugador.
- **Lo barato y visible va primero dentro de cada fase**: M20/M22/M28/M25 son horas, no días, y hacen que el refugio "se sienta" KDR sin copiar su contenido.
- **Lo que se descarta es tanto o más importante**: M18 (escuela aleatoria por ítem) y M14 completo (reforge con lock) están fuera porque el sistema de 2 ranuras no lo amortiza.

---

## 4. Traducción concreta a Godot 4

### 4.1 Principio: JSON manda, `.tres` solo referencia

| Capa | Qué contiene | Dónde vive | Por qué |
|---|---|---|---|
| **Datos de tuning** (números, curvas, pesos, textos de balance) | `balance/` JSON versionados | `res://data/balance/*.json` | Editables sin tocar código, validables en tests, diff legible. KDR demuestra que el balance es **un dataset** (`oi`, `Oc`, `Gi`, `hl` en `main:172-240,7102-7114,10164-10176,6329-6332`) |
| **Definiciones de contenido** | ítems, familias, enemigos, árbol | `res://data/*.json` (ya existe) | Ya validado por `item_inventory.gd:79-120`; no duplicar en `.tres` |
| **Recursos referenciables** | iconos/atlas, streams de audio, escenas de UI reutilizables | `.tres`/`.tscn` | Ventaja del editor (previews, dependencias); no son "datos de balance" |
| **Estado de juego** | perfiles, runs, recibos | `user://` JSON (ya existe) | Save local sin red, ya versionado (`profile_store.gd:4-22`) |

> **Recomendación**: **no** migrar los JSON de contenido a `.tres`. Sería un refactor grande sin beneficio de gameplay y rompería los tests que cargan JSON directamente. Sí usar `Resource` para lo que el editor necesita previsualizar (iconos de ítem, tarjetas, audio). KDR también mantiene sus tablas como datos planos en JS, no como assets.

### 4.2 Autoloads propuestos (mínimos y con fallback)

El arnés de Momoi ejecuta `godot --headless --script tests/...`; **en modo `--script` los autoloads no se inicializan**. Por eso la capa de datos debe ser **RefCounted puro** y el autoload solo una fachada para escenas.

```gdscript
# scripts/data/balance_db.gd  (RefCounted, testable sin árbol de escena)
class_name BalanceDB
extends RefCounted

const FILES := {
    "stats": "res://data/balance/stats.json",
    "chapters": "res://data/balance/chapters.json",
    "loot": "res://data/balance/loot_tables.json",
    "economy": "res://data/balance/economy.json",
    "affinities": "res://data/balance/affinities.json",
}
var data: Dictionary = {}
var errors: Array[String] = []

func load_all() -> bool:
    errors.clear()
    for key: String in FILES:
        var parsed: Variant = _read_json(FILES[key])
        if not (parsed is Dictionary):
            errors.append("%s: JSON inválido o ausente" % FILES[key])
            continue
        data[key] = parsed
    return errors.is_empty()

func stat(section: String, id: String, field: String, fallback: float) -> float:
    var row: Variant = data.get(section, {}).get(id, {})
    return float(row.get(field, fallback)) if row is Dictionary else fallback
```

```gdscript
# scripts/data/balance_autoload.gd  (autoload opcional "Balance")
extends Node

var db: BalanceDB  # se crea en _ready; las escenas consultan Balance.db

func _ready() -> void:
    db = BalanceDB.new()
    if not db.load_all():
        push_error("Balance: " + "; ".join(db.errors))
```

`project.godot` (solo si se decide usarlo):

```ini
[autoload]
Balance="*res://scripts/data/balance_autoload.gd"
```

| Autoload | Rol | ¿Necesario ya? |
|---|---|---|
| `Balance` | Cache validada de JSON de tuning | Sí, cuando exista `data/balance/` (F0) |
| `Settings` | Audio, reduced motion, idioma, safe areas | Sí en F5; antes puede vivir en `profile.json` |
| `Telemetry` | Buffer de eventos de run → `user://combat_logs/` | Opcional; `battle.gd` ya registra eventos, mejor mantenerlo inyectado para testear |
| `DataDB`/`Content` | Catálogo de ítems/enemigos | **No**: ya hay `ItemInventory`/`ExpeditionStore` inyectados; un autoload duplicaría estado |

**Regla**: la simulación (`battle.gd`) no debe conocer autoloads. Recibe un `Dictionary` de balance por `configure()`/`set_balance()`; así los tests siguen siendo deterministas y sin árbol de escena.

### 4.3 Escenas: qué extraer y qué no

| Escena | Cuándo | Contenido |
|---|---|---|
| `scenes/components/item_card.tscn` | F2 | Icono (`AtlasTexture`), nombre, rareza (color), nivel, afijo, estado (equipado/compatible) |
| `scenes/components/stat_row.tscn` | F2 | "Etiqueta / valor / delta" para comparación de ítems y árbol |
| `scenes/screens/bestiary_page.tscn` | F4 | Fichas de enemigo + contador + marco por muertes |
| `scenes/screens/settings_page.tscn` | F5 | Sliders/checkboxes con efecto real |
| `scenes/battle/battle.tscn` | **No ahora** | `battle.gd` + `battle_view.gd` ya funcionan con `main.tscn`; extraerlos rompería `start_run()` y los fixtures. Extraer solo si aparece una segunda escena de combate |
| `scenes/refuge/refuge.tscn` | **No ahora** | `refuge_ui.gd` (160 KB) construye la UI en código; convertir a escena es un refactor de semanas sin valor de juego |

> **Riesgo conocido**: `refuge_ui.gd` ya es el archivo más grande del proyecto y concentra páginas. Antes de añadir Bestiario/Settings, extraer **solo los nuevos paneles** a escenas y dejar los existentes; si se toca el refugio, medir el diff y correr la suite `iteration_22_refuge` (29/29) + `iteration_21_refuge` (54/54).

### 4.4 Señales: contrato actual y extensiones

El contrato actual entre simulación, vista y HUD ya es sólido (`battle.gd:3-12`: `battle_finished`, `status_changed`, `feedback`, `threat_started/resolved`, `guardian_state_changed`, `guardian_target_changed`, `signature_cast`, `evolution_unlocked`, `intermission_started`; `run_hud.gd:6-10`: `guardian_selected`, `ability_requested`, `emergency_requested`, `pause_requested`, `menu_requested`).

| Señal nueva | Emisor | Payload | Consumidor |
|---|---|---|---|
| `loot_dropped(reward_id: String, snapshot: Dictionary)` | `battle.gd` | `{definition_id, rarity, level, source}` | `battle_view` (popup), `main` (acumula) |
| `reward_committed(run_id: String, ledger: Dictionary)` | `main.gd` | luces, ítems aceptados, recibos | HUD de resultado |
| `affinity_tier_changed(family: String, count: int, tier: int)` | `battle.gd` | familia, piezas, umbral alcanzado | HUD (contador), feedback |
| `telemetry_sample(sample: Dictionary)` | `battle.gd` | muestras cada 2 s (cap. 02 §16) | `Telemetry`/log |
| `hud_state_changed(state: Dictionary)` | `run_hud.gd` | snapshot mínimo para tests | `main`, fixtures |
| `settings_changed(key: String, value: Variant)` | `Settings` | clave/valor | audio, `viewport_adapter`, `run_hud` |

**Versionado**: añadir al `get_status()` de `battle.gd` (`battle.gd:3917`) la clave `contract_version` (entero). Los fixtures comparan claves requeridas; un test verifica que todas las claves documentadas existan.

### 4.5 Datos JSON/CSV: esquema propuesto

```text
data/balance/
  stats.json        { "hero": {...}, "tree": {...}, "clamps": {...}, "crit": {...} }
  chapters.json     [ { "chapter": 1, "hp_mult": 1.0, "damage_mult": 1.0, "speed_mult": 1.0,
                        "live_cap": 18, "role_budget": {"swarm": 14, "threat": 4, "front": 2, "support": 1} }, ... ]
  elites.json       { "hp_mult": 2.2, "damage_mult": 1.2, "speed_mult": 0.92, "light_mult": 2,
                      "from_chapter": 2, "max_alive": 1, "chance_per_event": 0.06 }
  loot_tables.json  { "chapter_elite": {...}, "boss": {...}, "market": {...} }
  economy.json      { "upgrade": {...}, "reforge": {...}, "market": {...}, "sell": {...} }
  affinities.json   { "senda": {"tiers": [2,4,6], ...}, "raiz": {...}, "amparo": {...} }
```

- **CSV**: solo para curvas editables por un humano (p. ej. `data/balance/tables/enemy_curve_ch1.csv`), con script de import → JSON; **nunca** leer CSV en runtime (riesgo de parseo y de `.gdignore`).
- **Validación**: cada JSON con `schema_version`; `BalanceDB.validate()` devuelve lista de errores con ruta y clave. El arranque en `--headless --script` de un test `iteration_23_balance_data.gd` falla si un rango es inválido (mismo espíritu que `item_inventory.gd:79-120`).

### 4.6 Fórmulas en GDScript (listas para portar)

```gdscript
# Escalado de capítulo (adaptación de MS.scale, main:4759-4770)
func enemy_stats(base: Dictionary, chapter_row: Dictionary) -> Dictionary:
    return {
        "max_hp": roundi(float(base["max_hp"]) * float(chapter_row.get("hp_mult", 1.0))),
        "damage": roundi(float(base["damage"]) * float(chapter_row.get("damage_mult", 1.0))),
        "speed": float(base["speed"]) * float(chapter_row.get("speed_mult", 1.0)),
    }

# Curva de recompensa con tramo "calm" (adaptación de Pr, main:224-240, para luz/XP por oleada)
func progression_curve(base: float, calm: float, ease: float, after: int, n: int) -> float:
    var value: float = base
    for i in range(1, n + 1):
        if i < after:
            value = base ** i if i <= after else value
        else:
            value *= calm + (base - calm) * pow(ease, i - after + 1) / base
    return value

# Stat final de ítem (adaptación de cap. 04 §3.3)
func item_stat(base: float, level: int, quality: float, gain: float = 0.22) -> float:
    return base * quality * (1.0 + float(level - 1) * gain)

# Coste de mejora de 1 nivel (adaptación de Z4, main:7169-7173, reescalado a luz)
func upgrade_cost(level: int, discount: float = 0.0) -> int:
    return maxi(1, roundi(5.0 * pow(1.35, level - 1) * (1.0 - discount)))

# Precio de mercado (estructura de Rh, main:10210-10214, reescalado)
func market_price(level: int, rarity_mult: float, sell_value: int) -> int:
    var structural: float = maxf(3.0 * sell_value, 2.0 * 5.0 * pow(1.35, level - 1))
    return maxi(6, int(round(structural * rarity_mult / 2.0)) * 2)

# Umbral de familia: 0 = nada, 1 = 2 piezas, 2 = 4 piezas, 3 = 6 piezas (dominio)
func affinity_tier(pieces: int) -> int:
    return 3 if pieces >= 6 else (2 if pieces >= 4 else (1 if pieces >= 2 else 0))
```

> Las tres primeras fórmulas son **adaptaciones estructurales** de KDR con números reescalados a Momoi (**B**); las magnitudes concretas son propuestas a validar en F1/F2/F3.

### 4.7 Determinismo y save

- **RNG por stream**: `run_rng` (director), `loot_rng` (drops), `ui_rng` (cosmético). Derivar con `hash(seed, "loot")`; jamás `randf()` global dentro de la simulación. KDR separa `playRng`/`procRng` (cap. 02 §18).
- **Save v4 (F2)**: al añadir `level`/`rarity`/`affixes` a instancias de ítem hay que migrar `expedition_profile.json` (schema 3 → 4) con migrador idempotente y test `save_safety` (ya existe, 29/29). Mantener `.bak`, versión futura ⇒ `read_only`, y recibos por `transaction_id` (ya implementado).
- **Contrato de combate**: `result` y `status` son consumidos por `battle_view`, `run_hud`, `main` y ~60 tests; cualquier clave nueva es aditiva, nunca se renombra en la misma iteración.

---

## 5. Fórmulas y tablas clave reutilizables, con tuning propuesto para Momoi

> **Cómo leer esta sección**: cada bloque trae (a) el dato/fórmula de KDR con su referencia y certeza; (b) la traducción propuesta a Momoi con valores iniciales **B/C**; (c) el criterio de validación. Los valores de Momoi son el punto de partida, no una verdad: se ajustan con el arnés de `PRESION_20.md`.

### 5.1 Estadísticas base y clamps (adaptación de M01/M02)

| Stat (KDR) | KDR base / rango (A) | Evidencia | Propuesta Momoi (B) | Nota |
|---|---|---|---|---|
| damage | 18 / sin tope | `main:1090-1135` | Daño por héroe ya definido (19/16/30) + bonus de ítems; tope por stat `+200 %` del base | Evitar "stacking" infinito de mejoras de run + equipo |
| attackSpeed | 1,05 / [0,25, 4] golpes/s | `main:1090-1135` | Intervalo del héroe con clamp `[0,35 s, 2,0 s]` | Momoi expresa intervalo, no velocidad |
| radius / splash | 42 / [18, 110] | `main:1090-1135` | Radio base del básico; clamp `[20, 120]` | El árbol usa 45; no permitir que un ítem lo duplique |
| range | — (derivado del radio en KDR) | `main:808-869` | Alcance por héroe (270/250/105), clamp `[60, 320]` | En KDR el radio del build escala áreas; en Momoi el alcance es stat propia |
| critChance | 0,08 / [0, 0,8] | `main:1090-1135` | **Apagado (0)**; activar en F1 solo como mejora de run (`+5 %` por elección, máx. 25 %) | Si se enciende, 1 tirada por pulso aplica a todos (A de `main:15036-15049`) |
| critMultiplier | 2 / ≤ 6 | `main:1090-1135` | Fijo 1,75; no escalable por ítems | Menos varianza en runs de 180 s |
| hp | 180 / sin tope | `main:1090-1135` | No aplica a héroes (sin HP); sí al árbol (600 en escenario) | Mantener la regla de diseño |
| armor | 0 / sin tope, `dmg·50/(50+armor)` | `main:15450-15484` | No aplica a héroes; el Paladín ya tiene guardia/bloqueo propios | No introducir armadura sin HP |
| regen | 0,35/s | `main:1090-1135` | Regeneración de barrera del árbol, no de héroe | — |

**Criterio de validación**: el daño efectivo de una run no debe variar más del ±15 % con/sin la capa nueva (test de regresión numérica sobre semilla fija).

### 5.2 Escalado de enemigos por profundidad (M03)

**KDR (A)**: `hp = (boss ? 960 : maxHp·4) · (1 + círculo/110)`; `damage = base · ((boss ? 2,4 : 1,8) · (1 + círculo/80))`; `speed = base · ((boss ? 1,5 : 1,22) · (1 + min(0,5, círculo/300)))` (`main:4759-4770`). El ×4 de HP no es un error: el `maxHp` de enemigo está en otra escala y el multiplicador lo normaliza (cap. 02 §12).

**Propuesta Momoi (B)**: como Momoi tiene 3 capítulos de 60 s (no 14 círculos), aplicar multiplicadores por capítulo, no por círculo:

| Capítulo | hp_mult | damage_mult | speed_mult | live_cap | Rol del capítulo |
|---|---|---|---|---|---|
| 1 — aproximación | 1,00 | 1,00 | 1,00 | 18 | Enseñar foco y selección; presión baja |
| 2 — cruce | 1,55 | 1,28 | 1,06 | 25 | Mezcla corredores + apoyo (chamán) |
| 3 — raíz | 2,40 | 1,64 | 1,12 | 40 | Demoledores, élite y jefe |
| Jefe | ×1,0 sobre su base (650) + fase 2 | — | — | 1 | Fase 2: velocidad ×1,2, daño ×1,15 (ya en `enemies.json`) |

- Efecto sobre valores concretos: brote 46 → 71 → 110 hp; demoledor 200 → 310 → 480; chamán 60 → 93 → 144. El jefe conserva 650 y gana fase 2.
- **Por qué estos números**: el DPS aproximado del árbol + 3 guardianes es ≈86 (árbol 20 + Vigía 21 + Tejedor 12 + Paladín 25, sin críticos); un brote de 110 hp tarda ≈1,3 s, sostenible con 40 vivos y AoE. Un ×1,95/capítulo (como KDR) daría 175 hp y rompería el ritmo de 60 s.
- **Validación**: con el harness de presión, 3 AFK deben bajar de 90,8 % de daño al núcleo a ≤60 % y no ganar más de 1 de 3 semillas; 2 jugadores activos deben mantener 2/3–3/3.

### 5.3 Curva de poder con tramo "calm" (M06)

**KDR (A)**: `oi = {power: {hp 1.95, damage 1.4}, gold 2, calm: {after 6, hp 1.3, damage 1.12, gold 1.15, ease 0.7}, runUp 90, crowd {perCircle 1, max 6}}` (`main:172-199`); `Pr(a,e,t)` aplica `a^min(t,after−1)` y luego `∏(e+(a−e)·ease^c)` (`main:224-240`).

**Propuesta Momoi (B)**: usar la **forma** de la curva solo para recompensas de oleada y no para la dificultad (la dificultad ya la fija §5.2):

| Tramo | Regla propuesta |
|---|---|
| Cap. 1, oleadas 1–3 | Recompensa base (luz/XP) ×1,0 |
| Cap. 2 | ×1,35 (no ×1,95: runoff corto) |
| Cap. 3 + jefe | ×1,7; jefe garantiza 1 ítem de rareza ≥ rara y +3 luz |
| Tope de recompensa | La luz total por run no supera 20 (victoria) — mantener economía pequeña |

**Criterio**: tras 3 victorias, el jugador debe poder comprar 1 oferta de mercado (6–12 luz) y 1 mejora de forja (5–10 luz) sin farmear más de 4 runs.

### 5.4 Afinidades de familia: 2/4/6 y transformación (M16/M17)

**KDR (A)**: cada ítem puede portar escuela (prob. 0,4); con `t` piezas: `f = clamp(t,1,3)`, `u = t/f`; con `t ≥ 3` se activa *mastery*, con `t ≥ 5` *grand/dominion*, que **transforman** el efecto (no solo escalan) (`cap. 03 §2`, `main:335-343,808-869`; ejemplo Fuego: Dominion = meteoros + suelo ardiente; Maestría = los moribundos propagan fuego, `main:367-386`).

**Estado Momoi (A)**: 3 familias con umbrales 2 y 4; el conteo suma ítems equipados por los héroes desplegados; máximo real 6 (3 héroes × 2 ranuras) (`data/items16.json:4-59`; `item_inventory.gd:792,840-870`).

**Propuesta Momoi (B/C)**:

| Familia | 2 piezas (ya existe, A) | 4 piezas (ya existe, A) | **6 piezas — "dominio de familia" (propuesta)** | Tema propio |
|---|---|---|---|---|
| Senda (precisión) | +1 perforación | cada 3.º básico lanza rama lateral 40 % | **Línea de tiro**: cada 3.º básico atraviesa en línea hasta 3 enemigos con 60 % de daño (sin cambiar el objetivo elegido) | "El bosque apunta por ti" |
| Raíz (control) | raíz 0,6 s al impactar | la raíz se propaga a 1 vecino al morir | **Marea de raíces**: al lanzar una habilidad de área, todos los enemigos dentro del splash quedan enraizados 0,35 s | "El suelo recuerda" |
| Amparo (protección) | el primer básico del Paladín interrumpe | interrupción confirmada → barrera 18 al árbol | **Amparo mayor**: la barrera del árbol no baja de 6 mientras haya un guardián en guardia; +50 % a la barrera concedida | "Nada entra sin permiso" |

- **Escalado por piezas (M17)**: además de los umbrales, cada pieza por encima del umbral 2 aumenta la magnitud del efecto de familia **+10 %** hasta **+30 %** (3 piezas extra × 10 %). Fórmula: `escala = 1 + 0,10 · clamp(piezas − 2, 0, 3)`.
- **UI**: el refugio ya muestra contadores de familia por héroe (`item_affinity_state`); añadir un indicador agregado de escuadrilla ("4/6 Raíz") y el estado del tercer umbral.
- **Criterio**: una escuadrilla completa de una familia (6 piezas) debe cambiar el estilo de juego de forma perceptible pero no trivial (test de daño/control: ≥10 % de mejora medible en el rol, sin superar +25 % de daño total).

### 5.5 Ítems: rarezas, calidad y nivel (M07/M08)

**KDR (A)**: rarezas con `quality` y `sell`: normal 1,00/5; magic 1,00/12; rare 1,12/20; unique 1,25/35; `set` 20; `ancient` = flag ×1,3 (no rareza) (cap. 04 §3.1). Nivel de ítem: stats `× (1 + (nivel−1)·0,22)` (radio ×0,10; crítico no escala) (cap. 04 §3.3).

**Propuesta Momoi (B)** — 4 escalones de calidad, nivel 1–12:

| Rareza propuesta | Calidad | Venta base (luz) | Afijos | Nota |
|---|---|---|---|---|
| común | 1,00 | 2 | 0 | starter y drops frecuentes |
| poco común | 1,08 | 3 | 1 | actual `uncommon` |
| **excepcional** (nueva) | 1,16 | 5 | 2 | introduce build; drop desde cap. 2 |
| único | 1,25 | 8 | 1 firma + 1 afijo | solo jefe/cap. 3; nombre propio |

- Nivel: 1–12; `stat = base · calidad · (1 + (nivel−1)·0,22)`; radios ×0,10; el nivel sube por mejora de forja (F2) o drop de capítulos altos.
- **Tope de mejora**: 6 niveles por pieza (hoy 3) — `data/forge_recipes.json` se migra con fórmula §5.7.
- **Bag**: 30 piezas (KDR 60; Momoi tiene menos contenido). Al llenarse, auto-venta con recibo en resultados.

### 5.6 Loot: tablas por fuente (M10)

**KDR (A, cap. 04 §10)**: milestone 19/7,4/0,6 (magic/rare/unique), elite chest 70/26,22/1,38/2,4 (magic/rare/set/unique), boss 0/81,3/9,7/9, mercado 89/11; ítem cada 25 kills, gema cada 100; bolsa 60 (`cap. 04 §10-11`).

**Propuesta Momoi (B)**:

| Fuente | Común | Poco común | Excepcional | Único | Garantía |
|---|---|---|---|---|---|
| Enemigo normal (cap. 2+) | 65 % | 28 % | 7 % | 0 % | — |
| Élite (nueva variante, M04) | 0 % | 55 % | 38 % | 7 % | 1 ítem |
| Jefe de capítulo | 0 % | 20 % | 62 % | 18 % | 1 ítem + 3 luz |
| Mercado (4 ofertas) | 0 % | 89 % | 11 % | 0 % | refresco por victoria |
| Gema | — | — | — | — | cada 30 kills o 1 por capítulo |

- Drops de ítem: `chapter_elite` garantiza 1; normales con probabilidad acumulada por kills (`itemEvery` adaptado: 2 ítems por run de 180 s, no 7).
- Determinismo: tirada con `loot_rng`; el mismo seed y las mismas decisiones ⇒ mismo loot (test).

### 5.7 Economía (M13/M14/M15): fórmulas y reescalado

**KDR (A)**: `Sd(n) = 25·1,228^(n−1)` para n ≤ 20 (curva de valor de forja); mejora de 1 nivel `Z4 = round((50 + 30·(nivel−1))·(1−k8/100))`; precio de mercado `Rh = max(10, round10(max(0,75·Vb, 0,35·Sd)·mult_rareza))`; reforge `round(max(40·nivel, 0,7·Sd)·mult_rareza·1,5^reforges)`; gamble `IO(nivel)=60+40·(nivel−1)` (`main:7136-7173,10203-10214`; cap. 04 §12; cap. 05 §5-6).

**Propuesta Momoi (B)** — reescalada a luz (victoria 15):

| Concepto | Fórmula propuesta | Ejemplo (nivel 1 / 6) |
|---|---|---|
| `Sd_momoi(n)` (valor de forja) | `5 · 1,35^(n−1)` | 5 / 22,3 |
| Mejora de 1 nivel | `round(5 · 1,35^(n−1) · (1 − descuento))` | 5 / 22 |
| Reforge | `max(6, round(0,7 · Sd_momoi(n) · mult_rareza))`, `mult`: común 1, poco común 1,25, excepcional 1,5, único 2 | 6 / 16 (excepcional) |
| Precio de mercado | `max(6, 2·round((max(3·venta, 2·Sd_momoi(n)) · mult)/2))` | 6–10 típico; 24–34 con excepcional nivel alto |
| Venta de chatarra | `(venta_base[rareza] + nivel) · rank` | común n1 r1 = 3; excepcional n6 r2 = 22 |
| Descuento de oferta | −50 % cada 3.ª reposición (como KDR `deal.every [3,4]`) | — |

- **Regla de oro**: ninguna mejora individual debe costar más de 2 victorias (30 luz) en F2; si la fórmula lo supera, se recorta la curva, no se sube la recompensa.
- **Crédito de refresco**: mantener la regla existente (solo tras defensa aceptada; `refresh_market` consume crédito) — es una buena decisión de Momoi que KDR resuelve gratis porque no tiene mercado offline.
- **Validación**: test de economía extendido: tras 4 runs simuladas (3 victorias, 1 derrota) el saldo debe permitir 1 mejora + 1 oferta y no superar 60 luz.

### 5.8 Curvas de XP y progresión de run

**KDR (A)**: la progresión de run usa "steps" de nivel de equipamiento y curva de oro (`oi`, `Sd`), no una XP de personaje por run (cap. 05 §2).

**Momoi (A)**: XP compartida por nivel 1→9 con costes `[10,18,28,40,54,70,88,108]` (`data/run_upgrades.json:5-6`). La secuencia cumple exactamente `xp(n) = 10 + 8(n−1) + (n−1)(n−2)` (A, verificado por diferencias +2).

**Propuesta (C)**: extender a nivel 12 con la misma fórmula: costes 130, 154, 180, 208; mantener 3 opciones y las 3 evoluciones. No introducir niveles de personaje fuera de la run (KDR no los tiene y rompería el scope).

### 5.9 UI/UX: patrones de KDR trasladables (M20–M25)

| Patrón KDR (cap. 07) | Estado Momoi | Acción concreta | Esfuerzo |
|---|---|---|---|
| HUD declarativo con estados/bumps (`hud-health`, `hud-boss`, `hud-wave`) | `run_hud.update_state(status)` con ~90 claves | Formalizar `HudState` (diccionario documentado) + test de snapshot; añadir bumps visuales con `Tween` y respetar reduced motion | S |
| Amenaza prioritaria única | Ya existe `priority_threat`/`threats` | Mantener; añadir icono de "preparación interrumpible" (ya hay `threat_started/resolved`) | S |
| Resultados con acciones (Keep all / Sell junk / Continue) | `_on_result` existe; loot aplicado sin pantalla de detalle | Lista de botín + "Revisar chatarra" (`preview_junk_sale`) + "Continuar" | S |
| Selector de nivel ("The way down") | Santuario elegido en refugio; dificultad única | Panel previo: santuario + dificultad 1–3 + formación; muestra recompensa esperada | M |
| Settings con efecto real | Página existe; pocos efectos conectados | Audio, reduced motion, sensibilidad de apuntado, idioma, vibración (móvil) | M |
| Hints una vez por sistema | `_learned_aim`/`_learned_switch` en memoria | Persistir en `profile.json` (`tutorial_flags`) y mostrar una sola vez | S |
| Focus trap / back lógico / `aria` | Navegación por páginas con botón atrás implícito | Pila de navegación explícita en refugio; foco inicial por página; `ui_back` | S/M |
| i18n con contexto y plurales | Textos ES embebidos | `data/i18n/es.json` + `tr(ctx, key, n)`; ES y EN en F5 | L |
| Reduced motion de primera clase | Docs lo mencionan; HUD/arena con animaciones | Opción global que apaga anticipación/recoil/sacudidas (cap. 07) | S |
| Safe areas | `run_hud.set_safe_insets` | Conectar insets reales y probar 320×568 / 393×844 / 1440×900 | S |

### 5.10 Rendimiento y presupuesto de contenido (M04/M05)

**KDR (A)**: topes por tipo y `totalAlive 250`, `arrivalsCap 180` (cap. 02 §10); separación local cada 3 frames (corrección cap. 02 §19). **Momoi (A)**: caps 18/25/40; p95 7,67/8,94/10,77/10,88 ms (`docs/RENDIMIENTO_20.md:23-28`).

**Propuesta**:
- Mantener caps 18/25/40 y añadir **élite máx. 1 viva** por capítulo (M04).
- Presupuesto de efectos: ≤40 proyectiles/sprites de habilidad vivos; si se supera, agrupar visualmente (no recortar daño).
- **Criterio**: p95 ≤16,6 ms en 1440×900 con 40 vivos + élite + jefe (medido con el método de `RENDIMIENTO_20.md`, no con el promedio).
- No subir cap a 60 sin medir en GPU integrada: la baseline es una RTX 3070 laptop.

---

## 6. Roadmap por fases

> Cada fase es **entregable y reversible**, con archivos declarados, tests y criterios de aceptación. Los tests nuevos viven en `tests/iteration_23_*.gd` (mismo patrón que `--headless --script`). Los criterios numéricos de F1/F2 son propuestas (B/C) a calibrar con `PRESION_20.md`.

### F0 — Contratos, datos y clamps (0,5–1 día)

**Alcance**: `scripts/data/balance_db.gd` (RefCounted, sin autoload), `data/balance/stats.json`, `data/balance/chapters.json` (valores de §5.2), `RNG` por stream, clave `contract_version` en `get_status()`, documentar `HudState`.
**Archivos**: nuevos en `scripts/data/`, `data/balance/`; aditivo en `battle.gd`/`run_hud.gd`; ningún cambio visual.
**Tests**: `iteration_23_balance_data.gd` (carga, rangos, clamps, errores con mensaje), `iteration_23_contract.gd` (claves requeridas de `status`/`result`), regresión: suites 16–22 existentes.
**Aceptación**: todas las suites previas verdes; `BalanceDB` rechaza un JSON inválido con error legible; mismo seed ⇒ mismo resultado (delta 0 en 3 semillas).

### F1 — Presión y escalado (2–3 días)

**Alcance**: multiplicadores por capítulo (M03), variante élite (M04), presupuesto por rol (M05), telemetría ampliada (M26), harness `iteration_23_pressure.gd` con semillas 17/42/73 y brazos AFK/activo (reutilizar el método de `docs/PRESION_20.md`).
**Aceptación**:
- 3 guardianes AFK: ≤1/3 victorias y ≤60 % de daño al núcleo (hoy 3/3 y 90,8 %).
- 3 guardianes activos: 2/3–3/3 victorias.
- 2 guardianes activos: ≥1/3 victorias (hoy desempeño a medir; no debe empeorar).
- `first_tree_damage` ≥ 60 s en cap. 1; `empty_seconds` ≤ 5 s por run.
- p95 ≤16,6 ms a 1440×900 con 40 vivos (F1 no debe costar más de +1 ms frente a baseline).

### F2 — Ítems, loot y economía (3–5 días)

**Alcance**: rareza `excepcional` (M07), nivel de ítem 1–12 y escalado (M08), afijos acotados (M09), tablas de loot (M10), bolsa 30 (M11), costes de mejora/reforge (M13/M14), save v4 con migración (M30).
**Aceptación**:
- `iteration_22_economy` (55/55) y `iteration_16_save_safety` (29/29) verdes con schema 4; un perfil schema 3 migra sin pérdida y es idempotente.
- Preview de chatarra respeta rarezas/niveles nuevos (nunca vende equipado/único/favorito/starter).
- Tras 4 runs simuladas el jugador puede pagar 1 mejora + 1 oferta (≤60 luz de saldo).
- Loot determinista: mismo seed ⇒ mismas rarezas/niveles.

### F3 — Afinidades 2/4/6 (2–3 días)

**Alcance**: tercer umbral (M16), escalado +10 %/pieza (M17), transformaciones de §5.4, indicador de escuadrilla en refugio y HUD, efecto en batalla.
**Aceptación**:
- `affinity_tier()` y contadores testeados con 0–6 piezas (matriz 7×3 familias).
- Con 6 piezas de una familia, el rol mejora ≥10 % y el daño total ≤+25 % (test numérico por semilla).
- UI muestra "4/6 Raíz" y el estado del dominio; sin texto nuevo copiado de KDR.

### F4 — Refugio y meta (3–5 días)

**Alcance**: resultados con loot y "Revisar chatarra" (M20), selector de dificultad previo (M19), presets de kit (M28), bestiario mínimo (M27), hints persistidos (M22), back/foco/safe areas (M25).
**Aceptación**: `iteration_21_refuge` (54/54) + `iteration_22_refuge` (29/29) verdes; navegación completa con teclado/ratón/touch; 320×568 sin recortes (P0 de `ESTADO_HANDOFF_22.md:24-34`); un run completo desde el hub en ≤3 clics hasta Defender.

### F5 — Contenido, accesibilidad y publicación (≥1 semana)

**Alcance**: settings con efecto real (M23), i18n ES/EN (M24), reduced motion, audio, pulido visual; gate de publicación con checklist humano.
**Aceptación**: no hay afirmaciones de "diversión" o "belleza" por tests (regla de honestidad de `HANDOFF_22_OPENCODE.md`); capturas 393×844/1440×900 revisadas; save export/import probado; suite completa verde.

**Orden justificado**: F0 desbloquea todo; F1 ataca el riesgo medido; F2/F3 dan profundidad sin UI nueva pesada; F4 explota lo construido; F5 cierra. No invertir el orden: introducir ítems antes de los clamps de F0 multiplica el rebalanceo.

---

## 7. Riesgos, licencias y decisiones pendientes

### 7.1 Riesgos técnicos

| Riesgo | Prob. | Impacto | Mitigación |
|---|---|---|---|
| Los autoloads rompen el arnés `--headless --script` | Alta | Alto | Capa de datos RefCounted; autoload solo fachada con `_ready()` tolerante; tests de datos sin autoload |
| `refuge_ui.gd` (160 KB) crece y se vuelve inmantenible | Media | Alto | Extraer solo paneles nuevos a escenas; no reescribir el existente; medir diff y correr suites 21/22 |
| Migración de save v3→v4 pierde ítems/afinidades | Media | Alto | Migrador idempotente + `.bak` + tests de save safety + `read_only` en versión futura |
| Determinismo roto por `randf()` en simulación | Media | Medio | Streams por seed; test de repetición; lint de `randf` en `battle.gd` |
| Curvas de §5 sobre-ajustadas a una sola semilla | Alta | Medio | Semillas 17/42/73; informes de presión por fase; no confiar en una corrida |
| Picos de frame con élites + 40 vivos | Media | Medio | Presupuesto de FX; medir p95 no promedio; GPU integrada pendiente (D) |
| Godot 4.5 vs 4.7.2 (`project.godot:7`) | Baja | Medio | Fijar versión del equipo y correr suite completa en la versión de CI antes de publicar |

### 7.2 Riesgos de producto / alcance

- **Sobreajuste al referente**: el riesgo real no es copiar, es **pasar de "defensa con 3 guardianes" a "KDR con otro arte"**. Cada fase debe preguntar "¿esto mejora una decisión del jugador en 180 s?"; si no, se pospone (M18 y M14 completo ya están fuera).
- **Dificultad frustrante**: 2 guardianes ya pierden 3/3; F1 debe revisar la curva de 2 antes de subir la de 3 (el criterio "no empeorar 2" es duro a propósito).
- **Economía inflacionada**: fórmulas de §5.7 pueden dar saltos; regla "ninguna mejora >2 victorias" y tests de saldo.
- **UI creciente**: Bestiario/Settings/Market/Presets en un refugio que ya tiene 10 P0 visuales abiertos (`ESTADO_HANDOFF_22.md:24-34`); no publicar F4 sin cerrar esa deuda.

### 7.3 Licencias y propiedad

| Tema | Estado | Regla para Momoi |
|---|---|---|
| Código de KDR | Propietario, bundle ofuscado | **No copiar** código ni traducirlo línea a línea. Se usan **ideas, fórmulas y valores factuales** (permitido por el encargo: "números, claves, IDs, fórmulas y listas factuales cortas") |
| Nombres propios / textos de KDR | Marca y contenido | No usar "King Dies Rich", ni etiquetas de UI de KDR (*Mastery/Dominion*, etc.) en pantalla; Momoi usa sus propios nombres (Senda, Raíz, Amparo, dominio de familia) |
| Assets de KDR | 40 atlas, audio, fuentes | **No reutilizar**. Momoi: Kenney CC0 + Pixelify Sans OFL (ya usados), y los nuevos assets propios de iter22 |
| Fuentes y licencias de terceros | Kenney CC0, Pixelify OFL | Mantener atribución/licencia al distribuir (itch) |
| Mecánicas de juego | Las ideas no son copyright; la expresión sí | Documentar la decisión: se adoptan **estructuras y números**, no presentación |

### 7.4 Decisiones pendientes (para José/Lead)

| ID | Decisión | Opciones | Recomendación |
|---|---|---|---|
| D1 | Nivel máximo de ítem y de mejora | 12/6 vs 20/10 | 12/6 (contenido de Momoi) |
| D2 | ¿Tercera rareza ahora o después? | añadir `excepcional` en F2 vs F3 | F2: es la que hace útil la forja |
| D3 | ¿Tercer guardián desbloqueable? | no vs nuevo héroe | No: 3 héroes ya cubren roles; la 3.ª familia/afinidad ya da profundidad |
| D4 | ¿Adoptar `.tres` para contenido? | migrar vs solo referencias | Solo referencias (no migrar JSON) |
| D5 | ¿Activar crítico? | off vs mejora de run | Off en F1; opción de run en F2 si el test de varianza lo permite |
| D6 | Énfasis de dificultad | élites vs jefe | Élites en cap. 2 y jefe en cap. 3 (variedad y picos legibles) |
| D7 | i18n | solo ES vs ES+EN | ES + EN en F5; es/en ya hay costumbre en docs |
| D8 | ¿Selector de dificultad? | fijo vs 3 niveles | 3 niveles tras la primera victoria (F4) |
| D9 | ¿Bestiario? | sí/no | Sí mínimo (3 marcos) en F4; es el único sistema KDR de colección que cabe |
| D10 | ¿Curva "calm" en recompensas o también en dificultad? | recompensas vs ambas | Solo recompensas (la dificultad ya escala por capítulo) |

---

## 8. Correcciones y notas sobre informes previos

| Afirmación previa | Verificación | Impacto en Momoi | Certeza |
|---|---|---|---|
| `MENU_REPORT_21.md`: precio de mercado `60+40·nivel` × rareza | `IO(nivel)=60+40·nivel` es el precio de **gamble/reforge** (`main:10203,11461-11465`); el precio de mercado es `Rh` (`main:10210-10214`) y el stock es 89/11, no 12 % | Reescalar `Rh` (estructura) y no el gamble. Cap. 04 §14 ya lo corrigió | A |
| `MENU_REPORT_21.md`: coste de mejora `Vb ×0,75 smith` | `Vb` es precio mayorista del mercado; la mejora del jugador usa `Sd` (`main:7136-7146`) y `Z4` (`main:7169-7173`) | Usar `Sd` para mejora y `Rh` para mercado (§5.7) | A |
| `APK_REPORT.md` §5 "no hay separación de enemigos (D)" | Existe separación local cada 3 frames (cap. 02 §19, `main:14198-14204`) | No hace falta añadir boids a Momoi; los guardianes usan posts y el árbol repele | A |
| `APK_REPORT.md` "6 arenas" | 4 jugables (throne/crypt/chapel/warrens) + 2 variantes (cap. 02 §19) | Santuarios de Momoi: 2 escenarios propios, no replicar arenas | A |
| `APK_REPORT.md` "7 escuelas × 8 ranuras + 261 nodos" vs `MENU_REPORT_21.md` "72 nodos" | El reino verificado son 72 nodos, 6 ramas (cap. 05 §4); 261 no se sostiene | Refuerza el anti-objetivo de no replicar el reino | A |
| `RESEARCH_21_KDR_MENUS.md` (Momoi): "72 nodos no es incompatible con centro fijo; se pospone por coste" | De acuerdo; el coste es F4+ y no cabe en 3 niveles de dificultad | Mantener pospuesto | B |
| `RESEARCH_21_KDR_MENUS.md` (Momoi): "reforge sí aplica porque ya existe" | Confirmado: Momoi tiene `reforge` con 3 opciones (`data/forge_recipes.json`) | F2: convertir a afijo + coste, sin lock | A |
| `APK_REPORT.md`: élites 3 %→10 % a 180 s, hp ×4 | Verificado (`main:4771-4788`) | El ×4 de HP no es trasladable tal cual: Momoi ya tiene élite fija; usar variante ×2,2 y conservar la fija | A |

---

## Evidencia

### KDR (source del mapeo)

| Afirmación usada | Evidencia | Certeza |
|---|---|---|
| Stats base, rangos y clamps | `work/js/pretty/main-CCS9BKh0.js:1090-1135`, `14585-14593` | A |
| Crítico 1 tirada por golpe | `main:15036-15049` | A |
| Escalado enemigo por círculo | `main:4759-4770` | A |
| Élites | `main:4771-4788` | A |
| Topes/spawn/crowd | `main:14776-14799`; cap. 02 §10 | A |
| Curva `oi`/`Pr` | `main:172-199`, `224-240` | A |
| Escalera `Yf`/salas | `main:281-330`; cap. 02 §12 | A |
| Escuelas: piezas, mastery/dominion, escalado | `main:335-343`, `680-700`, `808-869`; cap. 03 §2 | A |
| Fuego/Frost base | `main:360-435`; cap. 03 §3-4 | A |
| Rarezas y calidad/venta | `main:6329-6332`; cap. 04 §3.1 | A |
| Nivel de ítem y escalado | cap. 04 §3.3 (`ci`, `main:3722-3729`) | A |
| Afijos | `main:3679`; cap. 04 §4 | A |
| Tabla de drops por fuente | `main:6531-6549`; cap. 04 §10 | A |
| Chatarra/venta/bolsa | `main:7129-7135`; cap. 04 §11 | A |
| Forja `Sd`/`Z4`/`Q4` | `main:7136-7173`; cap. 04 §12 | A |
| Reforge | cap. 04 §12.4 | A |
| Mercado `Gi`/`Rh`/restock/deal | `main:10164-10214`, `10229-10260`; cap. 05 §5 | A |
| Curva de precios de forja y reescalado | cap. 04 §12.1 | A |
| HUD, flujos, dialogs, i18n, reduced motion | cap. 07 §2-8 | A |
| Telemetría `report` | cap. 02 §16 | A |
| Determinismo RNG | cap. 02 §18 | A/B |

### Momoi (lectura)

| Afirmación | Evidencia | Certeza |
|---|---|---|
| Motor, ventana, renderer, escena | `project.godot:1-27`; `scenes/main.tscn:1-12` | A |
| Sin autoloads, sin `.tres` | `project.godot`; inventario de `data/` y `scripts/` | A |
| Contrato de combate | `scenes/main.tscn` + `main.gd:759,860`; `docs/COMBATE_20_DISENO.md:15-46`; `docs/COMBATE_20_UI.md:3-25` | A |
| Básico circular y cifras | `docs/COMBATE_20_DISENO.md:29-46`; `data/tree_command_20.json` | A |
| Guardianes, héroes, roles | `README.md:36-50`; `data/units.json` | A |
| Enemigos base | `data/enemies.json` | A |
| Escenario y capítulos | `data/scenarios/iteration_20_horde.json:8-50` | A |
| Señales actuales | `battle.gd:3-12`; `run_hud.gd:6-10` | A |
| Progresión de run | `data/run_upgrades.json:5-150`; `run_progression.gd:38-198` | A |
| Economía y chatarra | `docs/ECONOMIA_22.md:5-29`; `expedition_store.gd:187,977-1210,1300-1402` | A |
| Save y migraciones | `profile_store.gd:4-62`; `expedition_store.gd:8-35` | A |
| Familias/umbrales y conteo | `data/items16.json:4-59`; `item_inventory.gd:79-120,792,840-870` | A |
| Árbol permanente | `data/tree_progress16.json` | A |
| Presión medida y rendimiento | `docs/PRESION_20.md:15-33`; `docs/RENDIMIENTO_20.md:23-28,47` | A |
| Diseño de refugio y estado visual | `docs/ITERACION_21_REFUGIO.md:5-33`; `docs/ESTADO_HANDOFF_22.md:11,24-49` | A |
| HUD/inputs y controles | `docs/COMBATE_20_UI.md:7-19`; `run_hud.gd:12-16,200-296` | A |
| Reglas de dirección | `AGENTS.md:22-24,43-64` | A |

---

## Gaps / no verificado

| Gap | Por qué queda abierto | Certeza |
|---|---|---|
| Valores de tuning propuestos (capítulos, élites, precios, XP) | Son propuestas de diseño; requieren harness y decisión humana | C |
| Curva de escalado de élite y jefe en Momoi | No medida todavía; la variante élite es nueva | C |
| Efecto real de la variante "dominio de familia" en diversión | Ningún test puede probar diversión; solo medir rol/daño | C |
| Impacto de nuevos sistemas en rendimiento (afijos/UI) | Sin medir; baseline es RTX 3070 laptop, no móvil/web | D |
| Compatibilidad Godot 4.5 vs 4.7.2 | `project.godot:7` declara 4.5; se trabajó con 4.7.2 | D |
| Nidos de save reales con datos de jugadores | No hay perfiles de producción accesibles | D |
| Catálogo KDR de textos/idiomas exactos para comparación de UI | Solo se usó cap. 07; no se copian textos | A/D |
| Si conviene un tercer héroe/familia | Decisión de producto pendiente (D3) | C |
| Migración de `refuge_ui.gd` a escenas | Estimación no validada con un refactor real | C |
| Precio de mercado exacto que verá el jugador tras reescalar | Depende de saldo y rarezas; calibrar en F2 | C |

