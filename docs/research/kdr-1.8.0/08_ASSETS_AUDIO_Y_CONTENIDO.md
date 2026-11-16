# 08 — Assets, audio, fuentes y contenido empaquetado (KDR 1.8.0)

> Capítulo de la base de conocimiento de **King Dies Rich 1.8.0** (`com.outlane.kingdiesrich`), análisis estático del APK. Aquí se inventaría **qué arte, audio, fuentes y datos viajan en el APK, con qué formato y para qué se usan**. No se copian assets ni código: solo se documenta estructura, nombres, tamaños y mecánica de uso.
>
> **Certeza**: A = leído directamente (listados, JSON, código); B = inferido de nombres/imports/estructura; C = hipótesis; D = no hallado.
>
> **Fuentes**: árbol `work/apk/assets/www`, listado completo en `work/out/assets_www_listing.txt`, JSON de sprites (`work/apk/assets/www/assets/sprites/*.json`), `work/js/pretty/main-CCS9BKh0.js` (carga de sprites/audio/worker), `index.html` (preloads), `work/out/native/arsc_strings.txt`.

---

## 0. Resumen ejecutivo

- El APK es un juego **WebView**: prácticamente todo el arte/audio está en `assets/www`; la capa nativa no aporta assets de juego. (A)
- **`assets/www` ≈ 32,3 MB** repartidos en `assets/` (650 archivos, 27,48 MB), `bundle/` (60 archivos, 4,85 MB), `index.html` y `favicon.svg`. (A)
- El **audio es el 91 % del peso**: 319 `.ogg`, 25,03 MB, de los cuales 22,13 MB son las 9 pistas de música. Los SFX (310, ~2,9 MB) están nombrados por mecánica. (A)
- El arte es **pixel art de baja resolución**: arenas 480×270, sprites en tiras horizontales con JSON mínimo (`w/h/anchor/feet/frames/anims`), rey **por capas** (cuerpo/frente/espalda) con 19 cuerpos desbloqueables, y un **atlas de iconos de ítems** de 1402×1122. (A)
- La UI se apoya en **9-slice**: botones de tienda en 3 tiers (gold/muted/royal) × lado (l/m/r) + variantes `laid`, y pergaminos/placas de decretos en 9-slice. (A)
- **No hay JSON de ítems/enemigos/jefes/loot**: todo el contenido vive en `main-CCS9BKh0.js` y en los diccionarios de idioma; los únicos JSON externos son metadatos de sprites (40), `fonts/manifest.json` y `hoard/furniture.json`. (A)
- La localización son **28 chunks JS** (14 idiomas × UI/contenido, ≈1,98 MB) cargados por `import()`; el inglés va inline. (A)
- `race-replay-worker-CahiRMtz.js` (284 KB) es un **Web Worker** que se instancia con `new Worker(new URL("/bundle/race-replay-worker-...", import.meta.url), {type:"module"})` para reproducir/validar carreras. (A la instanciación, B el propósito exacto)
- El motor de audio es propio: **Web Audio** (`AudioContext` + `createBufferSource`) con algún uso de `new Audio(...)` para streaming; no usa Howler. (B)

---

## 1. Estructura y pesos

### 1.1 Árbol bajo `assets/www`

| Ruta | Archivos | Bytes | Contenido |
|---|---:|---:|---|
| `assets/` (total) | 650 | 27.482.932 | arte, audio, fuentes, UI |
| `assets/audio/` | 319 | 25.032.911 | 310 SFX + 9 músicas |
| `assets/sprites/` | 134 | 311.512 | 40 atlas JSON+PNG, king por capas, props |
| `assets/arenas/` | 6 | 299.443 | fondos 480×270 |
| `assets/ui/` | 51 | 126.598 | iconos, muros, logo, cursores |
| `assets/ui/shop/` | 34 | — | botones 9-slice, packs, marcos |
| `assets/fonts/` | 11 | 870.317 | 5 famlias pixel + manifest + licencias |
| `assets/hoard/` | 5 | 79.379 | sala, muebles (atlas+json), King's Stone |
| `assets/race/` | 64 | 60.451 | UI de ligas: muros, marcos, pilas, tickets |
| `assets/decree/` | 57 | 26.130 | pergaminos/placas 9-slice, sellos, varas |
| `assets/items.png` | 1 | 639.577 | atlas de iconos de ítems (1402×1122) |
| `assets/pixel.ttf` | 1 | 32.220 | fuente del inglés (preload en index.html) |
| `bundle/` | 60 | 4.846.624 | JS/CSS emitido por Vite + copias hasheadas de arenas/sprites |
| `index.html` | 1 | 6.058 | shell |
| `favicon.svg` | 1 | 365 | icono web |

Total `assets/www` ≈ **32,34 MB**. (A)

### 1.2 Pesos por extensión (sobre `assets/`, sin bundle)

| Ext | Archivos | Bytes | Nota |
|---|---:|---:|---|
| `.ogg` | 319 | 25.032.911 | música + SFX (Vorbis) |
| `.png` | 303 | 1.889.876 | sprites, arena, UI |
| `.js` | 31 | 3.962.784 | solo en bundle (main, worker, entry, locales) |
| `.ttf` | 6 | 880.572 | pixel.ttf + 5 FusionPixel |
| `.json` | 42 | 62.633 | 40 metadatos de sprite + fonts + furniture |
| `.css` | 2 | 402.141 | ambos en bundle |
| `.txt` | 5 | 22.948 | licencias |
| `.html` | 1 | 6.058 | shell |
| `.md` | 1 | 1.165 | README de fuentes |
| `.svg` | 1 | 365 | favicon |
| `.webp` | 1 | 74.526 | logo |

---

## 2. Pipeline de build (Vite)

- **Entry**: `bundle/index-CsJrbsTP.js` (16.341 B). Instala el polyfill de `modulepreload`, parchea `HTMLCanvasElement/OffscreenCanvas.getContext` para forzar `2d` con `alpha:false`/`desynchronized` (C: opciones exactas), y hace `import()` del juego. (A)
- **Chunks principales**: `main-CCS9BKh0.js` (1.685.513 B, minificado), `race-replay-worker-CahiRMtz.js` (284.131 B). (A)
- **CSS**: `main-B6JLgYaX.css` (285.160 B) para el juego y `index-W-5KWa85.css` (116.981 B) para el host (`.bst-*`, `.cw-*`, HUD, etc.). (A)
- **Assets emitidos**: 27 PNG hasheados en `bundle/` (arenas + sprites usados por imports). Verificado que `bundle/chapel-cIWWX0TJ.png` y `assets/arenas/chapel.png` son **idénticos** (SHA-256 `9A7E6FE9…B140B`): Vite copia al bundle lo que se importa, mientras la copia “fuente” queda en `assets/`. (A)
- **Locales**: 14 idiomas × 2 chunks (`<locale>-<hash1>.js` UI pequeño y `<locale>-<hash2>.js` contenido grande), cargados con `import()` según el idioma activo. (A)
- **Iconos de ítems**: `assets/items.png` se referencia por **URL absoluta** (`/assets/items.png`) y se dibuja con `background-image` + `background-size`/`background-position` calculados por celda (`main:862434`); no pasa por el pipeline de Vite. (A)
- **Worker de carreras**: `new Worker(new URL("/bundle/race-replay-worker-…", import.meta.url), {type:"module"})` (`main:15905`). Sirve para reproducir/verificar intentos de liga (B). El worker es el tercer archivo no-locale del bundle. (A)

Implicación: los **assets de mayor tamaño** (audio, items.png) se sirven por ruta absoluta desde `assets/`; el bundle solo lleva JS/CSS y las copias importadas de arena/sprites. Eso evita duplicar audio y permite precarga selectiva. (B)

---

## 3. Arte de escena: arenas

- 6 fondos de **480×270** (pixel art, escalado nearest): `chapel` (37.244 B), `crypt` (46.156), `forge` (50.699), `market` (68.606), `throne` (55.497), `warrens` (41.241). (A)
- **Solo 4 son arenas jugables**: `throne`, `crypt`, `warrens`, `chapel` (las únicas con escena de combate/`standRadius`). (A, confirmado en el capítulo 02)
- `forge` y `market` **no son arenas de combate**: son los suelos (`floor`) de los places de menú Forja y Mercado (`main:27159`, `27211`, `27262`) y el fallback de suelo es `throne` (`main:51840`). (A)
- El HUD no tapa el fondo: la arena queda detrás del canvas de combate; la Armería usa `throne` como escena del rey. (A)
- Las arenas están duplicadas: original en `assets/arenas/*.png` y copia hasheada en `bundle/` (idénticas). (A)

---

## 4. Sprites de personajes y props

### 4.1 Formato de atlas (propio, minimalista)

Ejemplo `assets/sprites/rat.json` (472 B, A):

```json
{
  "w": 26, "h": 9, "anchor": 13, "feet": 7, "frames": 7,
  "anims": {
    "walk":   { "frames": [0,1,2,3], "durations": [60,60,60,60], "loop": true },
    "windup": { "frames": [2,4],     "durations": [90,400],     "loop": false },
    "strike": { "frames": [5,6],     "durations": [110,110],    "loop": false }
  },
  "walkBox": [0,0,23,9]
}
```

- La imagen es una **tira horizontal**: `rat.png` mide 182×9 = 7 frames de 26×9. (A)
- `anchor` = punto de anclaje horizontal; `feet` = altura de los pies (para sombra/suelo); `frames` = nº de frames; `anims` con `durations` en ms y `loop`; `walkBox` = caja de colisión de caminata. (A)
- El juego compone múltiples sprites por entidad (cuerpo + arma + yelmo + capa) en el renderer pixel. (A)

### 4.2 Inventario de sprites (40 atlas JSON+PNG)

| Categoría | Sprites |
|---|---|
| Esqueletos | `skeleton`, `skeleton_armored1`, `skeleton_armored2` |
| Zombis | `zombie`, `zombie_armored1`, `zombie_armored2` |
| Carroñeros | `rat` (7 frames), `bat`, `bat_armored1`, `bat_armored2`, `ghoul`, `ghoul_chain`, `ghoul_mane`, `wretch`? (sin atlas propio: ver nota) |
| Caídos | `fallen`, `fallen_brute`, `fallen_leader`, `fallen_raised`, `fallen_banner` |
| Casta | `shaman`, `shaman_litter`, `great_shaman`, `mourner`, `bell`, `candle`, `candle_bearer`, `candle_ghost` |
| Varios enemigos | `spitter`, `spirit_archer`, `marauder`, `revenant`, `remains` |
| NPCs/props vivos | `merchant`, `smith`, `treasurer` |
| Rey | `king` (JSON de composición) |
| Efectos/UI | `fx_chest_open`, `gear`, `icons` |

(A). Nota: los enemigos con `armored1/armored2` son variantes de armadura que **se eligen por hall**, no por enemigo: `enemySprite()` usa `getOptional(\`${sprite}_armored${n}\`)` con `n` según `armourHall` (`main:1817977-1818026`). (A)

### 4.3 Rey por capas (customización)

- El rey se compone de capas PNG sin JSON propio, usando el metadato de `king.json`/`king_back` como plantilla (el cargador hace fallback: `l.startsWith("king_") ? r("king") || r("king_back")`). (A)
- **19 cuerpos**: `king_body` (default), `_devil`, `_fire`, `_flat`, `_friend`, `_frost`, `_lich`, `_mane`, `_mask`, `_patch`, `_patron`, `_red`, `_rich`, `_sage`, `_skull`, `_stache`, `_sun`, `_world`, `_young`, `_zombie`. (A)
- **14 frentes**: `king_front`, `_devil`, `_fire`, `_flat`, `_frost`, `_lich`, `_mane`, `_mask`, `_patch`, `_patron`, `_sage`, `_stache`, `_sun`, `_world`, `_zombie`. (A)
- **4 “live” especiales**: `king_live_fire`, `king_live_lich`, `king_live_mask`, `king_live_world`; el renderer los usa con tiempo de frame propio (`s.live`) y frame calculado (`Math.floor(t/live) % frames`). (A)
- **Tronos**: `king_throne`, `king_throne_gold`, `king_throne_silver` (tiers de trono). (A)
- `king_back` y `king_front` estándar cubren el resto de combinaciones. (A)

### 4.4 Props y detalles

- **Forja**: `forge_air`, `forge_fire`, `forge_glow`, `forge_logs`, `forge_rack`. (A)
- **Mercado**: `market_air`, `market_cat`, `market_crates`, `merchant`. (A)
- **Tesorero**: `treasurer`, `treasurer_chest`, `treasurer_pouches`. (A)
- **Herrero**: `smith`, `smith_over`. (A)
- Otros: `remains` (restos), `fallen_banner`, `fx_chest_open`, `gear` (tira 1071×35), `icons` (atlas 128×256), `bell`, `candle*`. (A)

---

## 5. UI art

### 5.1 Iconos y piezas (`assets/ui/`, 17 archivos raíz)

`coin.png`, `crown-coin.png`, `crown-shop.png`, `cursor-arrow.png`, `cursor-hand.png`, `face-marks.png` (marcas del selector de cara), `fame-hall.png`, `fame-wall.png`, `fame-wall-laid.png`, `logo.webp` (74,5 KB), `patron-medal.png`, `plaques.png`, `set-ribbon.png`, `shard.png`, `slot-ghosts.png` (fantasmas de ranuras vacías), `star.png`, `treasury-chest.png`. (A)

### 5.2 Tienda (`assets/ui/shop/`, 34 archivos)

- **Botones 9-slice** en 3 tiers × 2 tamaños × 3 lados + variante “laid”: `btn-{gold|muted|royal}-{l|m|r}.png`, `btn-{gold|muted|royal}-big-{l|m|r}.png`, y `…-m-laid.png` para estado pulsado/hundido. (A)
- Packs de tienda `pack-1.png` … `pack-6.png`, `hero-frame.png`, `ribbon-x3.png`, `gold.png`, `shards.png`. (A)
- Se dibujan con `image-rendering: pixelated` y composición CSS (borders). (A)

---

## 6. Assets de sistemas meta

| Sistema | Archivos | Función |
|---|---|---|
| Hoard (5) | `room.png`, `room-wide.png`, `furniture.json` (3.632 B), `furniture.png`, `kingstone.png` | sala del tesoro, muebles como atlas con metadatos, King's Stone |
| Race (64) | `frame-{1,2,3}`, `wall-{1,2,3}`, `card-wall-{1,2,3}`, `heap-{1..5}{,-back,-front,-grow}`, `hoard-{0..3}`, `hourglass`, `leagues`, `mini-crown-{1,2,3}`, `plate{-locked,-glint}`, `ticket{,-body,-stub}`, `trumpet`, `emblem`, `emblem-grey`, `world-mark`, `world-tab`, `tab-world`, `fame-banner*`, `halo-win`, `friend-mark`, `slash`, `slash-wide` | tarjetas de liga, muros de fama, pilas de oro animadas (back/front/grow), tickets, trofeos |
| Decree (57) | `parchment*` (9-slice: tl/top/tr/left/mid/right/bl/bottom/br + `parchment.png` completo), `plaque-free`, `plaque-royal*` (9-slice), `plate*`, `seal*`, `rod-left/right/turn`, `runner*`, `rays`, `rewards`, `prize-frame`, `sparkle`, `taken`, `velvet*`, `curl*`, `frame`, `halo`, `knot`, `lock`, `motes*`, `medals`, `fame-banner*` | decretos reales (pantalla de compra/royal), pergaminos desplegables, sellos |

(A) para existencia y nombres; B para el uso exacto de cada pieza en la UI.

---

## 7. Audio

### 7.1 Música (9 pistas, 22,13 MB)

| Archivo | Bytes | Uso (B) |
|---|---:|---|
| `menu.ogg` | 2.609.808 | menú/Armería |
| `siege.ogg` | 2.040.479 | asedio genérico |
| `boss.ogg` | 2.508.436 | jefe genérico |
| `chapel-siege.ogg` | 2.048.578 | asedio en Capilla |
| `chapel-boss.ogg` | 1.636.519 | jefe en Capilla |
| `crypt-siege.ogg` | 1.992.740 | asedio en Cripta |
| `crypt-boss.ogg` | 4.983.858 | jefe en Cripta (pista más pesada) |
| `warrens-siege.ogg` | 2.227.974 | asedio en Madrigueras |
| `warrens-boss.ogg` | 2.077.422 | jefe en Madrigueras |

- Solo **chapel, crypt y warrens** tienen música propia; el resto de arenas usan `siege`/`boss` genéricos. (B, coherente con los nombres y con las 6 arenas)
- Formato `.ogg` Vorbis; no hay `.mp3`/`.wav`. (A)

### 7.2 SFX (310 archivos, ≈2,9 MB)

Naming por **mecánica_enemigo_variante** (guion bajo), sin hash. Grupos principales (A para los nombres, B para la correspondencia exacta con eventos):

| Grupo | Ejemplos |
|---|---|
| Enemigos por tipo | `skeleton_attack_1/2`, `zombie_attack_1/2`, `rat_attack_1/2`, `bat_attack_1/2`, `wretch_bite_1/2`, `brute_attack_1/2`, `leader_attack_1/2`, `shaman_attack_1/2`, `marauder_attack_1/2`, `spitter_spit_1/2`, `spirit_attack`, `fallen_panic_1/2` |
| Muertes por tipo | `*_death`, `*_down`, `flesh_death_*`, `bone_death_*`, `pack_down`, `mourner_down`, `plague_down` |
| Jefes | `boss_mourner`, `boss_shaman`, `bone_slam`, `bone_summon`, `bone_warn`, `pack_howl`, `pack_leap`, `pack_rake`, `mourner_wail`, `great_shaman`? (usa `boss_shaman`), `mass_raise*`, `charge*` |
| Escuelas | `fire_1/2/3`, `fire_spread`, `frost_1/2`, `freeze`, `ice_bloom`, `ice_shatter_1/2`, `lightning_1/2`, `holy_1/2`, `poison`, `venom_1/2`, `venom_spread`, `guard_1/2/3`, `blades_1/2`, `blade_throw_1`, `blade_wall`, `spirits_1/2`, `echo_1/2`, `meteor`, `meteor_fall`, `meteor_land` |
| Combate/impactos | `hurt_1/2/3`, `block_1/2`, `dodge`, `crit`, `impact_1/2/3`, `execution_1/2`, `death`, `heartbeat`, `last_stand`, `interrupt`, `charge`, `shield_break` |
| Escuela de armas | `bolt_1/2`, `arrow`, `arrow_draw`, `arrow_hit`, `volley_draw`, `volley_loose`, `blades_*`, `scepter_1/2/3`, `spikes`, `ward_1/2` |
| Saco/oro | `sack_coins`, `sack_land`, `sack_ready`, `sack_throw`, `coin_1/2/3`, `coin_big`, `coin_drop_1/2` |
| Meta/progresión | `collect_item`, `collect_rare`, `collect_legendary`, `collect_gem`, `loot`, `loot_magic`, `loot_set`, `rare`, `legendary`, `gem`, `gem_drop`, `gem_master`, `gem_tick_low/mid/high`, `mastery_gain`, `mastery_lost`, `dominion_gain`, `school_open`, `reforge`, `forge`, `chest`, `equip_1/2`, `unequip`, `sell`, `purchase`, `sort` |
| Reino/decretos | `build_arsenal`, `build_citadel`, `build_forge`, `build_mines`, `build_treasury`, `build_unlock`, `castle_grow`, `node_reveal`, `decree_close`, `decree_fly`, `decree_fulfil`, `decree_light`, `decree_lock_1/2`, `decree_seal`, `decree_stamp_1/2`, `decree_unroll`, `stamp` |
| Círculos/jefes de campana | `knell_1/2/3`, `peal_1/2`, `toll_1/2/3`, `toll_warn_*`, `circle_crack`, `circle_fall`, `circle_land`, `circle_toll`, `banner_fall` |
| UI/feedback | `click_1/2/3`, `hover`, `open`, `close`, `deny`, `card_flip_1/2`, `card_new`, `lesson`, `goal_done`, `ticket_tear`, `race_fanfare`, `victory`, `revive`, `skill`, `drum`? (`war_drum_1/2`) |
| NPC/ambiente | `merchant`, `smith_glad_1/2`, `smith_sour_1/2`, `treasurer_greet_1/2`, `treasurer_glad_1/2`, `treasurer_tut_1/2`, `market_greet_1/2`, `market_joy_1/2`, `chapel_air`, `cemetery_air`, `court_air`, `forge_air`, `market_air`, `warrens_air` |

- **Motor**: Web Audio propio (`AudioContext` + `createBufferSource`), con un uso de `new Audio(...)` (probablemente música en streaming). No Howler. (B)
- Muchos SFX tienen variantes `_1/_2/_3` para **evitar repetición mecánica**; los `_warn` avisan de ataques (telegrafía sonora) y son importantes para accesibilidad. (A nombres, B uso)
- Hay sonidos dedicados a **cada escuela** y a **cada fase del saco**, lo que permite que la escuela equipada cambie el feedback sin cambiar el HUD. (A)

---

## 8. Fuentes

- `assets/pixel.ttf` (32.220 B): fuente del idioma inglés, **preload** en `index.html` línea 10 (`<link rel="preload" href="/assets/pixel.ttf" as="font" …>`). (A)
- 5 subconjuntos pixel para otros idiomas, en `assets/fonts/`:

| Archivo | Bytes | Idioma |
|---|---:|---|
| `FusionPixelLatin.ttf` | 92.136 | es, es-419, pt-BR, fr, de, it, pl, tr, id (y pseudo) |
| `FusionPixelJa.ttf` | 194.892 | ja |
| `FusionPixelKo.ttf` | 93.176 | ko |
| `FusionPixelZhHans.ttf` | 225.636 | zh-Hans |
| `FusionPixelZhHant.ttf` | 242.512 | zh-Hant |

- `assets/fonts/manifest.json` (2.246 B) declara familia/archivo por idioma; `README.md` documenta que son **subconjuntos deterministas** de las variantes proporcionales de 12 px y que el inglés conserva `../pixel.ttf`. (A)
- Licencias: `FONT_LICENSE.txt` (4.394 B) y `assets/fonts/fusion-pixel/LICENSES/{ark-pixel,cubic-11,galmuri}/` con OFL. (A)
- El CSS aplica `font-size: 12px` para idiomas no ingleses (los glifos necesitan tamaño nativo distinto). (A, visto en i18n)

---

## 9. Localización empaquetada

- 28 chunks JS: por idioma, uno de **UI** (~9,6–13,1 KB) y uno de **contenido** (~118,9–168,8 KB). (A)
- Ejemplos (bytes): es UI 10.033 / contenido 131.193; ru UI 13.075 / contenido **168.750** (el mayor); ja 10.750 / 129.542; ko 10.567 / 130.949; zh-Hans 9.629 / 118.928; zh-Hant 9.646 / 119.078; fr 10.309 / 131.250; de 10.617 / 131.116; it 10.067 / 131.264; pl 10.110 / 129.850; tr 10.126 / 126.539; pt-BR 9.893 / 127.567; id 9.894 / 124.918; es-419 10.037 / 131.102. (A)
- Total localización ≈ **1,98 MB** (28 chunks). (A)
- No hay archivos para `en` (inline en main) ni para `pseudo` (se genera en runtime). (A)

---

## 10. Dónde vive el contenido del juego

- **Definiciones de enemigos, jefes, ítems, escuelas, nodos del reino, precios, loot, textos**: todas en `main-CCS9BKh0.js`. Evidencia: escuelas en `main:360-520`, ítems `fire_book`, `iron_shield`, `winter_signet`, `thaw_seal`, `rotheart`, `reprisal_mantle`, `gargoyle_boots`, `serpent_knot`, `delirium_staff`, `heir_of_winter` en `main:750-770`. (A)
- **Únicos JSON externos**: 40 metadatos de sprites, `fonts/manifest.json`, `hoard/furniture.json`. (A)
- Consecuencia: para documentar contenido hay que leer el bundle (capítulos 02–06); no hay base de datos de contenido separada. (A)
- El `race-replay-worker` contiene probablemente la lógica de replay/validación de carreras (B); no se ha decompilado su protocolo (D).

---

## 11. Implicaciones y recomendaciones para Mundo Momoi

**Adoptar**
1. **Atlas propio barato**: tira horizontal + JSON mínimo (`w,h,anchor,feet,frames,anims{loop,durations}`) es suficiente para Godot (`AtlasTexture`/`SpriteFrames`) y mucho más simple que TexturePacker.
2. **Rey por capas**: cuerpo + frente + trono por separado y variantes desbloqueables; permite customización y “live” sin multiplicar hojas.
3. **9-slice** para pergaminos, placas y botones por tier (en Godot `StyleBoxTexture`); reduce arte y da consistencia.
4. **Música por arena y por jefe**, con genéricos para el resto; SFX con prefijo mecánica y variantes `_1/_2/_3`.
5. **Separar UI/contenido en i18n** (dos archivos por idioma) y dejar inglés inline; el pseudo-locale es barato y detecta cortes.
6. **Preload selectivo**: `index.html` precarga solo la fuente del idioma base; el resto se carga por `import()`.

**Evitar**
1. **Duplicar assets**: en KDR las arenas existen a la vez en `assets/arenas/` y `bundle/` hasheadas (idénticas). En Godot importar una sola ruta.
2. **Audio como 91 % del peso**: 22 MB de música en 9 pistas; para Momoi conviene OGG de menor bitrate, streaming y reutilizar genéricos.
3. **Un `items.png` de 640 KB** si solo se usa parte del atlas: recortar al subconjunto o usar varios atlas.
4. **Depender de un solo bundle de 1,7 MB**: en Godot es natural, pero para web conviene trocear (KDR ya trocea locales y worker).

---

## 12. Gaps y verificaciones pendientes

- **C**: mapa exacto de celdas de `items.png` (1402×1122) — hay tabla de rectángulos en el código, no extraída.
- **B**: motor de audio (Web Audio vs `new Audio` para música); volúmenes/flujo de decodificación.
- **D**: protocolo del `race-replay-worker` (mensajes y validación).
- **D**: qué sprites son animación real (frames>1) y cuáles estáticos; mapa completo `anims` por sprite.
- **B**: si `bundle/*.png` se usan siempre o solo como copia de seguridad (imports); verificado que son idénticas a las de `assets/`.
- **C**: correspondencia exacta SFX↔evento en todos los casos (se documentaron los grupos y varios usos confirmados: `card_flip`, `deny`, `hurt`, `giant_step`, `race_fanfare`).
- **D**: licencias de arte/audio (no hay manifiesto más allá de fuentes); antes de reutilizar assets de KDR en Mundo Momoi **no hacerlo** (son propietarios).

---

## Anexo — Evidencia principal

- `work/out/assets_www_listing.txt` (listado completo 650 archivos).
- `work/apk/assets/www/index.html` línea 10 (preload `pixel.ttf`); `bundle/index-CsJrbsTP.js` (entry/loader).
- `work/js/pretty/main-CCS9BKh0.js`: 15905 (Worker de carreras), 1817977-1818026 (`enemySprite`, variantes armored por hall), 1962618-1962727 (carga de hoard: room/furniture/icons), 2178754/2193289/2241491 (`king_body_*.png` como background CSS), 862434 (`items.png` como background), 360-520 (escuelas), 750-770 (ítems).
- `work/apk/assets/www/assets/sprites/rat.json` (esquema de atlas), `assets/fonts/manifest.json`, `assets/fonts/README.md`, `assets/hoard/furniture.json`.
- `work/out/native/arsc_strings.txt` (canales de notificación, WebView).
