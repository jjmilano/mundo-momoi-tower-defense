# 00 — Índice y guía de la base de conocimiento — King Dies Rich 1.8.0

**Proyecto**: investigación del APK `com.outlane.kingdiesrich` 1.8.0 para alimentar **Mundo Momoi**.
**Estado**: **completa** (fase de análisis estático cerrada el 2026-11-06).
**Alcance**: cómo funciona el juego por dentro — stack, combate, escuelas, ítems/loot, economía/progresión, meta/retención/monetización, UI/flujos/idiomas, assets/audio y la aplicación concreta a Momoi.
**Reglas del encargo**: análisis estático; no se instaló ni ejecutó el APK; no se modificó Mundo Momoi; no se copiaron código, assets ni textos propietarios; entregables en español.

---

## Cómo leer esta base

- Cada capítulo trae **Evidencia** (archivo:línea o clave del artefacto) y **Gaps** (lo que no se pudo verificar).
- Cada afirmación lleva **certeza**:
  - **A** = leído en el artefacto (código/JSON/manifest/recursos) — hecho.
  - **B** = inferido de nombres, imports, estructura o comportamiento esperado.
  - **C** = hipótesis plausible sin verificación.
  - **D** = no hallado / no verificable en estático.
- Cuando un hallazgo **corrige** a los informes previos (`APK_REPORT.md`, `MENU_REPORT_21.md`), el capítulo correspondiente lo dice en su sección «Correcciones».
- Todos los datos numéricos de combate/economía están también en **`10_DATOS_ESTRUCTURADOS.json`**, consolidado a partir de los `data_*.json` de cada dominio.

---

## Ficha rápida (verificada)

| Dato | Valor | Cap. |
|---|---|---|
| Package / versión | `com.outlane.kingdiesrich` · 1.8.0 (versionCode 22) | 01 |
| Stack | App Android mínima + **WebView** con juego **JS/DOM/Canvas 2D** en `assets/www`; sin Unity/Godot/Flutter/nativo de juego | 01 |
| SDK | minSdk 32, target/compileSdk 36; ~80 splits de idioma | 01 |
| Mundo | 960×540 lógico; 4 arenas **jugables** (`throne`, `crypt`, `warrens`, `chapel`) + 2 fondos de menú (`forge`, `market`) | 02 |
| Loop | `attackClock` a 0 + enemigo dentro de `radius+enemy.radius` → golpe a **todos** los del círculo, sin falloff; 1 crítico por golpe | 02 |
| Stats base | damage 18, attackSpeed 1.05, radius 42, crit 8 %/×2, hp 180, armor 0, regen 0.35/s; clamps 0.2–8 / 18–150 | 02 |
| Enemigos | 24 tipos + 6 jefes, con stats, ataques e IA; élites, oleadas y topes | 02 |
| Escuelas | 7: `fire`, `frost`, `poison`, `lightning`, `guard`, `blades`, `spirits`; Mastery 3 / **Dominion 5** | 03 |
| Ítems | 8 slots; 5 rarezas + `ancient` (flag ×1.3); 25 legendarios; 5 sets/14 piezas; 5 gemas; bolsa 60 | 04 |
| Economía | Oro / coronas / fragmentos / tickets; mejora `Sd=25·1.228^(n-1)`; reforge, mercado, tesorería offline, pase 30 tiers | 05 |
| Reino | 72 nodos, 6 ramas (9/13/13/14/10/13), crecimiento 2.25/1.8/2.2, desbloqueos ×2.5 | 05 |
| Meta | Bestiario 20 cartas/4 salas; Hoard 39 piezas; Fama 61 plaques; King of Kings semanal con 4 ligas | 06 |
| Monetización | Compra de acceso + pase + packs de coronas + micro-ofertas; billing Play 9.1.0 con verificación server-side | 01, 06 |
| UI | 5 pantallas raíz + 3 *leaves* de Armería; nav con gating dinámico; HUD de batalla detallado; accesibilidad real | 07 |
| i18n | 15 idiomas (14 empaquetados + inglés inline) + pseudo-locale; UI/contenido separados; fuente pixel por escritura | 07, 08 |
| Assets | `assets/www` ≈ 32,3 MB; audio 91 % (319 OGG: 9 músicas + 310 SFX); pixel art 480×270; 40 atlases | 08 |
| Nativo | Bridge `KDRNative` 29 métodos + 8 eventos `KDRHost`; storage archivo-por-clave con AtomicFile; PairIP v2 | 01 |
| Backends | Supabase Edge Functions (`kdr-stats`, `kdr-store`) + API propia `kingdiesrich.com/api` (league, cloud) | 01 |
| Aplicación a Momoi | Diagnóstico, matriz M01–M30, traducción Godot 4, tuning y roadmap F0–F5 | 09 |

---

## Capítulos

### [01_STACK_Y_APP_NATIVA.md](01_STACK_Y_APP_NATIVA.md) — la app, el puente y los backends
Cómo está empaquetada y arrancada la app: Manifest (permisos, componentes, metas), `MainActivity` única, WebView con `WebViewAssetLoader` en `appassets.androidplatform.net`, bridge `KDRNative` (29 métodos con firma y quién los llama), eventos `KDRHost`, storage de saves (un JSON por clave, `AtomicFile`+`fsync`, hilo escritor, `flush` 1500 ms), notificaciones (canales Offers/Reminders, máx. 8, ventana 09–22 h), billing Play 9.1.0 con verificación server-side y catálogo de SKUs, analytics Firebase con señales publicitarias apagadas, licencia **PairIP v2** (no confundir con el modo `trial-*` de la UI), y los dos backends (Supabase + API REST propia). Incluye las 14 correcciones al informe estático previo. **63,6 KB · 15 secciones + Evidencia + Gaps.**

### [02_LOOP_DE_COMBATE.md](02_LOOP_DE_COMBATE.md) — el combate, en detalle
Mundo y arenas; estado del run y orden exacto del `step`; cadencia y `strike` (golpe múltiple sin falloff, crítico único por golpe, ganchos de escuela); embudo de daño entrante (`incomingMultiplier → dodge → blocks → through → armor 50/(50+armor) → spared`); muerte/drops; aim y controles; **roster completo de 24 enemigos** con stats base; tabla de ataques `gr`; IA/movimiento y separación local; spawns, oleadas (30 s), topes/crowd/arrivals, élites (45 s, 3→10 %); ladder de círculos y curvas; 6 jefes; velas de capilla; eventos; telemetría y worker de replay; quirks. **35,1 KB · 21 secciones.**

### [03_ESCUELAS_HABILIDADES_Y_ARMAS.md](03_ESCUELAS_HABILIDADES_Y_ARMAS.md) — las 7 escuelas y sus armas
Parámetros base de cada escuela; escalado por piezas (`f=clamp(t,1,3)`, `u=t/f`); Mastery 3 y **Dominion 5**; mecánica exacta de los 7 hooks (meteoros, escarcha, veneno/nubes/ola/nudo/duelos, cadenas/retorno/tormenta, ondas/pinchos/lanza/rebote/piedra/anillo, órbitas/espiral/sierra/arrojadizas, espíritus/perforante/almas/andanada/lluvia); transformaciones y sinergias; los **19 únicos con escuela**; probabilidad 0.4 y pesos por rareza; caps por ítem. **40,0 KB · 14 secciones.**

### [04_ITEMS_LOOT_Y_EQUIPO.md](04_ITEMS_LOOT_Y_EQUIPO.md) — ítems, loot y equipo
Dos modelos de ítem (plantillas fijas journey/lab vs ítems generados royal), 8 slots con reglas de aceptación, rarezas (`ancient` = flag ×1.3, no rareza), afijos y rangos, **25 legendarios con efectos y caps**, 5 sets/14 piezas con umbrales 2/3/5, gemas (4 o 6 rangos), King's Stone, nivel de ítem y escalado, pipeline de generación, **tabla de odds por fuente**, bolsa 60, chatarra/venta, mejora/taladro/reforge con fórmulas y ejemplos, presets. **31,9 KB · 17 secciones.**

### [05_ECONOMIA_PROGRESION_Y_REINO.md](05_ECONOMIA_PROGRESION_Y_REINO.md) — economía y progresión
4 monedas/ticket; conversión oro→coronas; curvas de ingreso y profundidad (`bx`, 56 filas) y tramo *calm*; pase de 30 tiers (Σ=1690 XP); desbloqueos por círculo; **reino de 72 nodos/6 ramas** con coste, prerequisito y efecto; mercado (4 puestos, 11 % rare, `Rh`, restock, ofertas −50 %); forja (mejora, reforge, legendario por fragmentos, estrellas); asedios/selector/recompensas; tesorería offline (3,4 min, 10 h); dailies; resumen de tienda. **28,1 KB · 14 secciones.**

### [06_META_RETENCION_Y_MONETIZACION.md](06_META_RETENCION_Y_MONETIZACION.md) — meta, retención y dinero
Bestiario (20 cartas/4 salas, frames, recompensas), Hoard (39 piezas, sellos, estrellas), Fama (61 plaques + decretos), **King of Kings** (semanal, 4 ligas, 30 reyes, tickets, premios), ligas/cloud/replay, notificaciones/decretos/invitaciones, **catálogo de ~55 eventos de analítica**, IAP (catálogo vs precios Android), flujo de monetización en 4 capas, retención diaria/semanal/mensual, anti-cheat (`trustedNow`, journals, replay). **24,0 KB · 16 secciones.**

### [07_UI_FLUJOS_E_IDIOMAS.md](07_UI_FLUJOS_E_IDIOMAS.md) — interfaz, flujos e idiomas
DOM+CSS a mano sobre dos canvas; shell, transiciones y splash; **5 pantallas raíz** + Market/Forge/Crowns como *leaves*; gating del nav por progreso/moneda; flujo completo Armería → selector de nivel → asedio → pausa → resultados → meta; HUD de combate elemento por elemento; inventario de diálogos; ajustes/input/accesibilidad; **i18n de 15 idiomas** (detección, `t()`, plurales, contexto, pseudo, género de ítems, fuentes); onboarding y hints; notificaciones/retención; persistencia de UI; gaps. **30,9 KB.**

### [08_ASSETS_AUDIO_Y_CONTENIDO.md](08_ASSETS_AUDIO_Y_CONTENIDO.md) — assets, audio, fuentes y contenido
Estructura y pesos de `assets/www` (~32,3 MB; audio 91 %), pipeline Vite (entry/main/worker/CSS/locales; arenas duplicadas idénticas), arenas 480×270 (4 jugables + 2 fondos de menú), **esquema de atlas propio** y 40 atlases, rey por capas (19 cuerpos/14 frentes/4 “live”/3 tronos), props, UI art y botones 9-slice, hoard/race/decree, audio (9 músicas + 310 SFX por mecánica, motor WebAudio), fuentes (pixel.ttf + 5 FusionPixel, manifest, OFL), localización empaquetada, dónde vive el contenido, recomendaciones y gaps. **22,2 KB.**

### [09_APLICACION_A_MUNDO_MOMOI.md](09_APLICACION_A_MUNDO_MOMOI.md) — el puente hacia Momoi
Punto de partida verificado de Momoi (árbol fijo, guardianes automáticos, selección sin HP propio); diagnóstico G1–G12; **matriz de adopción M01–M30** (valor, riesgo, esfuerzo, forma adaptada, fase); traducción Godot 4 (capa `BalanceDB`, autoloads mínimos, escenas, 6 señales, determinismo, save v4); fórmulas/tuning propuestos (escalado por capítulo, élites, afinidades 2/4/6, ítems, economía, XP, rendimiento); **roadmap F0–F5 con aceptación numérica**; riesgos/licencias y decisiones D1–D10; correcciones. **64,5 KB.**

### [10_DATOS_ESTRUCTURADOS.json](10_DATOS_ESTRUCTURADOS.json) — datos máquina-legibles
Consolida los cuatro `work/out/data_*.json` (native, gameplay, content, momoi) con `meta` (versión, fuentes, leyenda de certeza) y `datasets` íntegros. **273 KB · JSON válido.**

### [KDR_KB_STATUS.json](KDR_KB_STATUS.json) — estado de la base
Estado, fases, entregables con tamaños, resumen de certeza, gaps agregados, método y próximos pasos.

---

## Correcciones importantes a los informes previos

Estas correcciones provienen de la lectura directa del bundle/DEX (no de los informes anteriores). Afectan a cómo se interpreta el juego:

1. **Arenas**: son 6 imágenes, pero **solo 4 son jugables** (`throne`, `crypt`, `warrens`, `chapel`); `forge.png`/`market.png` son los fondos de los *places* Forja y Mercado. (02 §19, 08 §3)
2. **Separación de enemigos**: sí existe, local y periódica (cada 3 frames, <28 px); no son boids completos. Corrige el gap «no hallado» de `APK_REPORT.md`. (02 §19)
3. **Escuela `blades`**: el id real es `blades` (UI «Blades»); **no existe** `sword`. (03)
4. **`ancient`** no es una rareza: es un flag ×1.3 sobre stats; la rareza máxima la limita el récord de nivel de loot. (04)
5. **Mercado vs gamble**: el stock del mercado es **11 % rare**; el 12 % de `Gi.odds` pertenece al *gamble*. El precio de mercado es `Rh`, no `60+40·nivel` (eso es el gamble). (05 §11)
6. **Mejora vs precio smith**: la mejora usa la curva `Sd` (25·1.228^(n-1)); `Vb` (50+30/nivel) es precio del herrero/venta, no el coste de mejora. (04, 05)
7. **`maxLevel 20`** aplica solo a journey/lab; la economía royal permite hasta 9999. (04)
8. **Clamp 0.2–8** es del stat `attackSpeed`, no del `attackClock`. (02)
9. **Modo `trial-*`** de la UI no es la licencia PairIP: es una variante visual/save. (01)
10. **~80 splits de idioma** (no solo `en`); el inglés va inline y los otros 14 se cargan por chunks. (01, 08)
11. **Storage** es un archivo JSON por clave (no un blob ni localStorage); escritor único con `AtomicFile`+`fsync`. (01)
12. **Dos backends**: Supabase (`kdr-stats`, `kdr-store`) y API propia (`kingdiesrich.com/api`), no uno solo. (01)
13. **Pase**: Σ de XP de los 30 tiers = **1690** (el informe previo decía 1514). (05)
14. **Fama** = 0.5×plaques + 1×decrees; **Hoard** = 39 piezas = 25 legendarios + 14 piezas de set; **bestiario** = 20 cartas. (06)

---

## Gaps principales (agregados)

- **Sin runtime** (no se ejecutó el APK): FPS reales, latencias, comportamiento de WebView, `PairIP` en ejecución, concesión real de compras, entrega a Firebase, auth de `kingdiesrich.com` — todo C/D. (01)
- **Balance**: valores fila a fila de la tabla `bx` (estructura A, números D); semántica numérica final de las tablas `Mm` por hook (B); selección de escuela en ítems generados (C). (02, 03)
- **Loot**: topes de loot simultáneo/auto-recogida (D); pesos de selección de gema (D); `junk()` heurístico de chatarra (B). (04)
- **Economía**: `Px.goldPerLevel` del taladro (D); tabla `bx` completa (D); precios Android vs catálogo (A, difieren). (05)
- **UI**: valores por defecto exactos de ajustes, si cambiar idioma recarga, curvas de animación, comportamiento en Steam (C/D). (07)
- **Assets**: mapa de celdas de `items.png` (C), protocolo del replay worker (D), mapa completo `anims` por sprite (D), licencias de arte/audio (D). (08)
- **Momoi**: tuning propuesto sin medir (C); móvil/web y GPU integrada (D); Godot 4.5 vs 4.7.2 (D); migración de `refuge_ui.gd` a escenas (C); precio de mercado final tras recalibrar (C). (09)

---

## Cómo usar esto con Mundo Momoi

1. **Empezar por el capítulo 09** (es el puente: diagnóstico, matriz M01–M30 y roadmap F0–F5). El capítulo 07 (UI/flujos) y el 02 (loop) son el contexto que más se reutiliza.
2. **F0 primero**: capa de balance en datos + clamps + RNG por stream + save v4, antes de añadir ítems o afinidades.
3. **F1**: escalado por capítulo + élites + presupuesto por rol, validado con el arnés `iteration_23_pressure` (semillas 17/42/73; criterio: 3 AFK ≤1/3 victorias y ≤60 % daño al núcleo).
4. **Adaptar estructura, no magnitudes**: KDR está anclado a 14 círculos y oro de millones; Momoi mueve 15 luz por victoria.
5. **No copiar** nombres, textos, assets ni código de KDR: la KB documenta mecanismos, no materiales.

---

## Método y límites

- **Fuentes primarias**: `work/apk` (base.apk extraída), `work/js/pretty` (bundle reformateado con prettier), `work/out/native` (DEX, manifest AXML y resources.arsc parseados con herramientas propias en Python), `index.html`, y los informes previos `APK_REPORT.md` / `MENU_REPORT_21.md`.
- **Sin herramientas de terceros** (no apktool/jadx); parsers propios: `work/tools/dex.py`, `axml.py`, `arsc.py`, `jsslice.py`, `merge_data.py`.
- **Sin runtime**: no se instaló ni ejecutó el APK; todo el análisis es estático. Las afirmaciones de tiempo de ejecución llevan B/C/D.
- **Uso**: material de investigación para diseñar el juego propio; no redistribuir assets ni textos de KDR.
