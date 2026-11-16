# 04 — Ítems, loot y equipo (KDR 1.8.0)

> Capítulo de la base de conocimiento de **King Dies Rich 1.8.0** (`com.outlane.kingdiesrich`), construida por análisis estático del APK (sin ejecutarlo). Complementa `APK_REPORT.md` y `MENU_REPORT_21.md`; aquí se documenta el **modelo de ítem, la generación de loot, el equipo, las gemas y los costes exactos** con los números del bundle JS.
>
> **Escala de certeza**
> - **A**: leído directamente en el bundle desminificado y consistente con otras fuentes.
> - **B**: inferido de nombres de símbolos, selectores o flujo de llamadas; evidencia parcial.
> - **C**: hipótesis razonable no verificada (no hay runtime).
> - **D**: no hallado en el análisis estático.
>
> **Fuentes**: `work/js/pretty/main-CCS9BKh0.js` (53.978 líneas; abreviado `main`), `work/js/pretty/race-replay-worker-CahiRMtz.js`, diccionarios `work/js/pretty/<locale>-*.js`, `work/out/native/*` y los informes previos. Los números de línea son de los archivos pretty (una línea pretty ≠ una línea del bundle original).

---

## 0. Resumen ejecutivo

- El juego tiene **dos sistemas de ítem incompatibles en la práctica**: (a) **plantillas fijas** (`templateId`) para el modo *journey/lab*, con nivel acotado a 20 y escalado simple; (b) **ítems generados** (`origin:"loot"`, con `bonuses[]`, `sockets[]`, `level`, `reforges`) para la economía **royal**, con nivel hasta 9.999 y bonus aleatorios por afijos. (A)
- Hay **8 slots** de equipo en 3 grupos (arma, defensa, joyería) con una regla de aceptación por slot; 2 anillos comparten el tipo `ring`. (A)
- **Rarezas**: normal, magic, rare, set, unique; *ancient* **no es una rareza** sino un flag multiplicador ×1.3 sobre los stats. La rareza máxima está topada por el **récord de nivel de loot** (por debajo de 30 → magic; por debajo de 60 → rare; si no, unique). (A)
- **Afijos**: los ítems magic/rare/unique llevan 1/2/1 bonus aleatorios (`set` lleva 0), de 7 stats posibles con rangos fijos por stat; el valor se interpola por la *calidad* de la rareza (1 / 1.12 / 1.25) y el nodo de reino **k2** recorta el mínimo del rango. (A)
- Hay **25 legendarios** (únicos) con efecto propio y tope numérico declarado, **5 sets** con 14 piezas y umbrales 2/3/5, **5 gemas** en 3 posiciones (arma/defensa/joyería) con 4 rangos (lab) o **6 rangos** (royal), y una **King's Stone** que agrega todas las gemas a rango 3. (A)
- **Loot royal**: 1 ítem cada **90 kills**, ítem garantizado en cada boss, **10 %** de cofre en élites y un marauder con cofre; la rareza se tira con pesos por fuente y los legendarios se planifican con una lista de apertura y un *dry timer*. (A)
- **Bolsa de 60** ítems; herramientas *Mark junk / Sell junk / Sell spares / Keep all / Sort*; la venta solo acepta equipo equipado primero desafilado y devuelve las gemas engarzadas. (A)
- **Costes exactos**: mejora con curva `Sd` (25·1.228^n hasta n=20 y luego anclada al ingreso), reforge con `max(40·nivel, 0.7·Sd)` × rareza × 1.5^reforges × 2 si bloqueas línea, taladro de engarce con `Sd(1+4k)` a pasos de 4. (A)

---

## 1. Modelo de datos del ítem

### 1.1 Campos

Un ítem generado (constructor `Md`, `main:6876-6954`; normalizador `On`, `main:6955-7020`; serialización `Ws`, `main:7074-7097`) tiene:

| Campo | Tipo / valores | Nota | Certeza |
|---|---|---|---|
| `id` | `loot-item-N` | incremental por save | A |
| `legendaryId` / `setPieceId` / `templateId` | id de contenido | excluyentes con `baseId` | A |
| `baseId` | base de arma/armadura | p. ej. `iron_sceptre` | A |
| `slot` | `head/weapon/offhand/mantle/boots/amulet/ring` | el ring se duplica en `ring1`/`ring2` al equipar | A |
| `school` | `fire/frost/poison/lightning/guard/blades/spirits` o `null` | bonus de escuela opcional | A |
| `stats` | dict stat→número | stats finales ya escalados | A |
| `bonuses[]` | `{stat, kind, range:[lo,hi], value, quality}` | afijos; `kind` = `random` \| `school` | A |
| `sockets[]` | array de largo fijo con gema o `null` | tamaño al generar; se agranda con taladro | A |
| `level` | 1..maxLevel | nivel del ítem (define escalado) | A |
| `rarity` | `normal/magic/rare/set/unique` | `ancient` va aparte | A |
| `ancient` | booleano | multiplica stats ×1.3 (`Ex.multiplier`, `main:6516`) | A |
| `origin` | `loot` \| `starter` \| `market` \| `forge` \| `pass` | `starter` no se puede vender | A |
| `source` | `milestone/eliteChest/marauder/boss/market/forge/pass/race` | fuente para telemetría/odds | A |
| `reforges` | entero | tiradas extra; encarece el siguiente reforge | A |
| `effect` | id de efecto legendario | solo uniques | A |
| `name` | string generado | ver §4.4 | A |

### 1.2 Dos generaciones

- **Plantillas fijas**: `Qf` (`main:3495-3568`) define 42 plantillas con `{id,name,slot,baseId,school,stats,icon,worn,effect,rarity,sockets:1}`; se instancian con `Jf`/`$c` (`main:7117-7128`). El nivel se acota a `qr.maxLevel` (=20) salvo ítems royal (`ci.maxLevel` = 9999). (A)
- **Ítems generados**: `Md` genera a partir de `baseId`/`setPieceId`/`legendaryId`, aplica stats base + bonus de afijo + bonus de escuela + stats de set + escalado de nivel + multiplicador ancient. (A)

---

## 2. Slots y aceptación

`cs` (`main:3819-3828`), grupo `Sb` (`main:3833-3835`), orden de UI `Mw` (`main:27335`).

| id UI | id interno | Etiqueta EN | Acepta | Grupo | Grupo de gema |
|---|---|---|---|---|---|
| `head` | `head` | Crown | `head` | defensa | coronas/offhands |
| `weapon` | `weapon` | Staff | `weapon` | arma | staff |
| `offhand` | `offhand` | Off hand | `offhand` | defensa | coronas/offhands |
| `mantle` | `mantle` | Mantle | `mantle` | defensa | coronas/offhands |
| `boots` | `boots` | Boots | `boots` | defensa | coronas/offhands |
| `amulet` | `amulet` | Amulet | `amulet` | joyería | anillos/amuletos |
| `ring1` | `ring` | Ring I | `ring` | joyería | anillos/amuletos |
| `ring2` | `ring` | Ring II | `ring` | joyería | anillos/amuletos |

- Base item → slot por `Nm` (`main:3601-3632`): 31 bases (4 mantos, 3 botas, 5 armas, 5 offhands, 5 coronas, 4 amuletos, 4 anillos).
- `_fits` (`main:11547-11551`): el mercado marca con `fits` una escuela que **falta** en el equipo y para la que hay un slot libre; solo hasta `Ut.grandAt` (=5) piezas de la misma escuela.
- Al comprar/auto-equipar: el ítem entra al primer slot vacío que lo acepta (`worn`), y el ring usa `ring1` y luego `ring2`. (A)

---

## 3. Rarezas, stats y escalado

### 3.1 Definición de rarezas

`hl`/`hr`/`D0`/`nd` (`main:6328-6380`), `id` (`main:3730`), `dl.caps` (`main:6543`).

| Rareza | Color | Calidad de stats | Venta base | Bonus aleatorios | Nota |
|---|---|---|---|---|---|
| normal | `#b9aea0` | 1 | 5 (`K4`) | 0 | solo plantillas/starter |
| magic | `#88b5e1` | 1.00 | 12 | 1 | |
| rare | `#e3cb7c` | 1.12 | 20 | 2 | |
| set | `#8fce7a` | 1.00 | 20 (`K4`) + piso | 0 (+2 fijos de set) | |
| unique | `#e4a06c` | 1.25 | 35 | 1 (firma) | "Legendary" en UI |
| *(ancient)* | — | ×1.3 | — | — | flag, no rareza |

- **Cap por récord de loot**: si `lootLevelRecord < 30` la rareza se baja a `magic`; si `< 60`, a `rare` (`dl.caps`), marcando `rarityCapped` en el ítem. (A)
- `set` y `unique` comparten el contador "legendario" (`Db` = 0.6 de las tiradas unique se reservan a legendarios reales, ver §6.2). (A)

### 3.2 Tabla de stats

`ed` (`main:1090-1132`); bases de build por defecto: 18 dmg / 1.05 atk/s / 42 radio / 0.08 crit / 180 HP / 0 armor / 0.35 regen.

| Stat | Base | Rango de build | Escala con nivel de ítem |
|---|---|---|---|
| damage | 18 | — | ×(1+0.22·(nivel−1)) |
| attackSpeed | 1.05 | 0.25–4 | ×0.22 |
| radius | 42 | 18–110 | ×0.10 (excepción `levelGainOf`) |
| critChance | 0.08 | 0–0.8 | **no escala** (`levelFree`) |
| hp | 180 | — | ×0.22 |
| armor | 0 | — | ×0.22 |
| regen | 0.35 | — | ×0.22 |
| critMultiplier | 2 | ≤6 | ×0.22 |
| lifesteal | 0 | ≤0.3 | ×0.22 |
| dodgeChance | 0 | 0–0.6 | ×0.22 |
| healOnKill | 0 | — | ×0.22 |
| healing | 0 | ≤2 | ×0.22 |

`ci` (`main:3722-3729`): `maxLevel 9999`, `levelGain 0.22`, `levelGainOf {radius:0.1}`, `levelFree ["critChance"]`, `precision 1e4`.

### 3.3 Escalado

- Stat final ≈ `(base + bonus) · (1 + (nivel−1)·0.22)` (radio 0.10; critChance plano), con el multiplicador de calidad de rareza aplicado en plantillas (`X4`, `main:7116`). (A)
- `ancient` multiplica todo ×1.3 (`Ex.multiplier`). (A)
- Estrellas de la Hoard: `ad(estrellas) = (1 + min(e,5)·0.1) · 1.08^max(0, e−5)` (`main:3732-3736`); afecta stats y efectos (`rf`/`Pm`). (A)

---

## 4. Afijos (bonus aleatorios)

### 4.1 Rangos por stat

`ll` (`main:3679`):

| Stat | Rango |
|---|---|
| damage | 2–6 |
| attackSpeed | 0.04–0.12 |
| radius | 2–6 |
| critChance | 0.02–0.06 |
| hp | 10–30 |
| armor | 2–6 |
| regen | 0.15–0.45 |

### 4.2 Pools por slot

`B2` (`main:3680`):

| Slot | Stats posibles |
|---|---|
| weapon | damage, attackSpeed, radius, critChance |
| head | hp, armor, regen, critChance |
| offhand | hp, armor, radius, damage |
| mantle | hp, armor, regen, radius |
| boots | hp, armor, regen, attackSpeed |
| amulet / ring | los 7 |

### 4.3 Valor del afijo

- `Bx` (`main:6866-6875`): el valor es `lerp(lo, hi; tira)` descontando el piso de calidad: `floor = lo + (hi−lo)·clamp(k2/100; 0,1)`; `value = floor + tira·(hi−floor)`. (A)
- Aproximadamente el nodo **k2 Quality Standards** elimina el peor 10/15/20/25/30 % del rango según nivel. (A)
- El rango se muestra en la UI (`range`), y el `quality` de la rareza ya multiplicó los stats base. (B)

### 4.4 Nombres y palabras de afijo

`B4` (`main:6570`), `Tx` (`main:6584-6600`).

| Stat | Prefijo | Sufijo |
|---|---|---|
| damage | Cruel | of Might |
| attackSpeed | Swift | of Haste |
| radius | Wide | of Reach |
| critChance | Keen | of Aim |
| hp | Stout | of Life |
| armor | Sturdy | of Stone |
| regen | Vital | of Growth |

- Nombres: normal = nombre base; magic = prefijo o sufijo; rare = prefijo+sufijo; unique/set = «Ancient …»; límite de **32 caracteres** con fallback compacto (`z4`). (A)
- Nombres en español/otros idiomas: diccionarios `es-DYFB9ZVA.js` (los prefijos son claves de traducción). (B)

### 4.5 Afijo de escuela

- Probabilidad: `Ut.chance` = **0.4** y solo para rarezas en `Ut.carriers` = `[magic, rare, unique]` (`main:335-342`). (A)
- El ítem recibe **una** propiedad de la escuela elegida, con rango por stat; `masteryAt 3` y `grandAt 5` gobiernan textos («Dominion» al llegar a 5 piezas de la escuela). (A)
- `zx` (`main:6861-6865`) elige propiedad; `_schoolOf` (`main:11536`) resuelve escuela por legendario/set/bonus. (A)

---

## 5. Únicos y legendarios

### 5.1 Catálogo (25)

`Qf` (`main:3495-3568`) + `Lm` (`main:3484-3510`) + `pr` (`main:3689-3719`). El "stat firma" es el segundo entry del dict de stats del template.

| id | Nombre EN | Slot | Base | Escuela | Firma | Efecto (tope) |
|---|---|---|---|---|---|---|
| storm_crown | Storm Crown | head | sage_circlet | lightning | critChance .06 | storm_crit |
| iron_crown | Iron Crown | head | iron_crown | físico | armor 5 | — (starter journey) |
| living_crown | Living Crown | head | royal_crown | holy | regen .45 | — |
| rhythm_staff | Third Peal | weapon | thunder_rod | lightning | attackSpeed .08 | staff_rhythm |
| echo_staff | Echo Staff | weapon | phoenix_wand | fire | radius 4 | staff_echo (cap 1) |
| center_staff | Deadeye Staff | weapon | iron_sceptre | físico | radius 4 | staff_center |
| fire_book | Ember Tome | offhand | ember_tome | fire | radius 4 | fire_hit |
| iron_shield | Recoil Shield | offhand | tower_shield | físico | hp 25 | iron_wave |
| focus_orb | Focus Orb | offhand | storm_orb | lightning | radius 4 | — |
| haste_amulet | Quick Thought | amulet | storm_pendant | lightning | hp 20 | crit_haste (cap .5) |
| burst_amulet | Last Spark | amulet | sun_pendant | fire | damage 2 | kill_burst |
| crowd_amulet | Siege Heart | amulet | lion_pendant | guard | armor 3 | siege_mend (cap .5) |
| winter_signet | Winter Signet | ring | sapphire_ring | frost | radius 4 | frost_hit (cap 1.5) |
| rotheart | Rotheart | amulet | viper_pendant | poison | hp 25 | poison_hit |
| hunting_cloak | Hunting Cloak | mantle | duelist_cloak | blades | damage 3 | orbit_blades |
| fallen_lantern | Lantern of the Fallen | offhand | spirit_lantern | spirits | critChance .05 | spirit_archers |
| vanguard_boots | Vanguard Boots | boots | iron_boots | físico | hp 30 | front_guard (cap .75) |
| executioner_crown | Executioner's Crown | head | iron_crown | físico | damage 6 | overkill_store (cap 1) |
| thaw_seal | Thaw Seal | ring | gold_ring | frost | critChance .05 | frost_hit |
| reprisal_mantle | Reprisal Mantle | mantle | guard_mantle | guard | regen .4 | iron_wave |
| gargoyle_boots | Gargoyle Boots | boots | royal_boots | guard | armor 6 | iron_wave (cap .3) |
| spiral_treads | Spiral Treads | boots | leather_boots | blades | regen .4 | orbit_blades |
| sawtooth_dagger | Sawtooth Dagger | offhand | parrying_dagger | blades | hp 25 | orbit_blades |
| seer_eye | Seer's Eye | head | seer_circlet | spirits | hp 30 | spirit_archers |
| soulcatcher_mantle | Soulcatcher Mantle | mantle | sage_mantle | spirits | armor 5 | spirit_archers |
| serpent_knot | Serpent's Knot | ring | onyx_ring | poison | radius 4 | poison_hit (cap .75) |
| delirium_staff | Delirium Staff | weapon | serpent_staff | poison | radius 4 | poison_hit |
| heir_of_winter | Heir of Winter | head | rime_circlet | frost | regen .45 | frost_hit (cap 300) |

*(El listado tiene 28 filas porque incluye 3 legendarios-starter/plantilla —`iron_crown`, `living_crown`, `journey_*`— usados por el modo journey; el set `pr` de la Hoard son 25.)* (A/B)

### 5.2 Planificación de legendarios

`Cr` (`main:6521-6530`), `a6`/`Wx`/`r6` (`main:7250-7297`), `Gb` (`main:7298-7304`).

- **Lista de apertura** (7, en orden): `fallen_lantern, rhythm_staff, echo_staff, burst_amulet, winter_signet, spiral_treads, reprisal_mantle`. (A)
- **El primer legendario está garantizado solo con un boss** (`r6`: si no hay ninguno encontrado, se fuerza en boss). (A)
- Ritmo: `soon 0.8`, `step 1.7`, `growth 1`, `jitter [0.7,1.3]`, `spread [0.3,1.7]`, `dry 1200 s`, `repeat 6`. (A)
- *Dry timer*: si el tiempo desde el último legendario supera 1200 s (1800 s en royal tras `earlyDrops`), la próxima tirada unique se convierte en legendario. (A)
- Nodos de reino: **k3** convierte parte de magic→rare; **k4** aumenta la llegada de legendarios (5/10/15 % «antes»). (A)
- El **primer legendario** desbloquea el mercado de únicos (`$O`, `main:10199`); antes, `odds.unique` del mercado es 0. (A)

---

## 6. Sets

### 6.1 Catálogo (5 sets / 14 piezas)

`E4` (`main:6237-6270`), `bn` (`main:6271-6297`), `jm` (`main:3666-3677`).

| Set | Piezas | Bases | Umbrales y bonus |
|---|---|---|---|
| Dawn and Dusk | dawn_ring, dusk_ring | gold_ring, onyx_ring | 2: oro +100 % y profundidad |
| Stormcaller's Garb | stormcaller_mantle/boots/amulet | sage_mantle, leather_boots, storm_pendant | 3: `blade_bolts {share .25, every .3}` + +1 Lightning + profundidad |
| Regalia of the Old King | old_king_crown/mantle/boots/shield/amulet | royal_crown, guard_mantle, royal_boots, tower_shield, lion_pendant | 3: `periodic_guard {cooldown 6, waveMultiplier 0, waveRadius 115}`; 5: `struck_fire {scorch .5}`, +1 Guard, profundidad |
| Rime and Venom | rime_crown, venom_boots | rime_circlet, leather_boots | 2: `venom_ice {every 5, ice 1.5, breath 2, hold 2}` + +1 Frost |
| Oath and Shade | oath_medallion, shade_shroud | lion_pendant, sage_mantle | 2: `oath_volley {shots 8}` + +1 Spirits |

- Los stats de pieza de set usan el "midpoint" de los rangos `ll` con `range [v,v]`; los bonus de set se declaran fijos (`bonus` con `kind:"fixed"`). (A)
- El bonus de set se cuenta sobre piezas **equipadas** (no en bolsa). (B)

### 6.2 Probabilidad de set

`D0` (`main:6328-6339`) — probabilidad de que una tirada no-legendaria sea pieza de set, por fuente:

| Fuente | P(set) |
|---|---|
| milestone (cada N kills) | 0 |
| elite chest | 1.38 % |
| marauder | 1.96 % |
| boss | 9.7 % |
| market | 0 |

- Al calcular odds: `set' = D0[fuente]`; `rare' = rare + unique·0.4 − set'`; `unique' = unique·0.6`. (A)
- Si el jugador ya tiene la pieza, se sustituye por otra disponible (`_recordSetFinds`); `ALL_SETS` (5) es plaque de fama. (A)

---

## 7. Gemas y King's Stone

### 7.1 Tipos y valores base por posición

`ks` (`main:4370-4410`), grupos `bS`/`yS` (`main:4413-4421`).

| Gema | Color | Arma | Defensa | Joyería |
|---|---|---|---|---|
| ruby | `#e77678` | damage +4 | hp +30 | healOnKill +0.5 |
| emerald | `#81c58c` | critMultiplier +0.5 | regen +0.45 | critChance +0.06 |
| topaz | `#e1bd68` | attackSpeed +0.15 | dodgeChance +0.06 | damage +3 |
| sapphire | `#80b5dc` | radius +6 | armor +5 | radius +4 |
| amethyst | `#b695d0` | lifesteal +0.03 | healing +0.20 | hp +20 |

- Valor = base × multiplicador de rango (`Hm`, `main:4410`). (A)
- Alias legacy: topaz→ruby, peridot/onyx→diamond (`Ib`, `main:4331`); en royal solo existen las 5 de arriba. (A)

### 7.2 Rangos

- Lab/legacy: 4 rangos con multiplicadores `gn = [1, 2, 3.5, 6]` (I–IV). (A)
- Royal: 6 rangos con `sg = [1, 1.42, 1.91, 2.55, 3.4, 4.54]` (I–VI). (A)
- Desbloqueo de rango `pn(kingdom)` (`main:4367-4369`): rango 2 con **j2**, 3 con **j3**, 4 con **j4**, 5 con **j10**, 6 con **j13**; en modo trono la escala es j2→2 … j13→6. (A)

### 7.3 Drops de gemas por profundidad

`kS {rankedFrom:120}` (`main:4454`), `sx` (`main:4455-4466`), royal `ix` (`main:4467-4478`).

| Desde (s) | Rango 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| 120 | 75 % | 25 % | — | — | — |
| 240 | 50 % | 35 % | 15 % | — | — |
| 360 | 35 % | 35 % | 20 % | 10 % | — |
| 480 (royal) | 25 % | 35 % | 25 % | 15 % | — |
| 720 (royal) | — | 35 % | 35 % | 22 % | 8 % |

- Antes de 120 s no hay gemas rankeadas (solo rank 1 legacy en lab). `j1` da 10/20/30 % más gemas; `j5` 10/20/30 % de subir un rango; `j6` 10/20/30 % de duplicar. (A)

### 7.4 Fusión

`combineGems(type, rank)` (`main:11405-11440`), `combineAllGems`.

- Requiere **3 gemas libres** (no engarzadas) del mismo tipo y rango; **no cuesta oro**. (A)
- Sube 1 rango; con **j12 Lucky Cut** (5/10/15 %) sube **2** rangos. (A)
- Tope: no se puede fusionar en el rango máximo desbloqueado (`pn`). (A)
- Mensajes: «Combined three {gem} gems into rank N.» / «A lucky cut: three {gem} gems made rank N.»; errores: «Choose a known gem type.», «Choose gems below the maximum rank.», «Unlock rank N in Kingdom first.», «You need three free gems of the same type and rank.» (A)
- Venta de gema: `base 10 + 3·(rango−1)` (`gemSell`, `main:4591`). (A)

### 7.5 Engarces

- Modo royal: **las gemas van al trono**, no a los ítems (`canDrill` exige `!throne`, `main:11820-11840`). (A)
- Trono: `Hu` (`main:4436-4450`) abre 1 engarce y hasta 5 con `opens [(j7,1),(j7,2),(j9,1),(j9,2)]`. (A)
- Modo journey/lab: el ítem tiene 1 engarce al generarse (`jx.born`), y se puede taladrar hasta `socketLimit` con `U4`; coste `Hx`: `Σ Sd(1+4·(nivel+k))` para `k=1..blows`, `blows = max(1, round(0.13·nivel))`, con descuento `(1−k8/100)`. (A)
- Insertar/reemplazar es gratis («Swapping is free»); quitar devuelve la gema a la bolsa. (A)
- Al vender un ítem engarzado, las gemas **se conservan** (mensaje «Socketed gems are kept.»). (A)

### 7.6 King's Stone

- Gema única de 3 rangos (`nf`, `main:4376`), color `#fff3d0`; agrega **todas** las gemas a rango 3 en un solo objeto (`ex()`, `main:4400`). (A)
- Bonuses (`mS`): attackSpeed `[.075,.114,.153,.204,.272,.363]`, hp ×0.08, dodgeChance `+0.029`. (A)
- Escala con el nodo **j8 Royal Cut** (`1 + j8/100`); se puede vender (entra en la economía de gemas). (B)

---

## 8. Nivel de ítem

`P4` (`main:6560-6563`), `dl` (`main:6540-6549`).

`nivel = min(maxLevel, 1 + floor(segundosAjustados / 30) + levelBonus[fuente])`

| Parámetro | Valor |
|---|---|
| segundos por nivel (`stageSeconds`) | **30** |
| bonus por fuente | milestone 0, eliteChest 1, marauder 1, boss **2** |
| maxLevel | journey/lab **20**; royal **9999** |
| nivel inicial de loot | journey 1; lab 2 |
| `q.loot` | `earlyDrops 4`, `multiplier 0.75`, `drySeconds 1800` |

- `Sm(segundos, hall)` ajusta el reloj por profundidad (las salas profundas "valen" más segundos por segundo real). (B)
- Los primeros 4 ítems tras el arranque usan el multiplicador 0.75 (aceleran el early game). (A)
- `getUpgradeLine()` (`main:11774`): en royal el "techo de mejora" del ítem = `lootLevelRecord` actual (el ítem puede subir hasta el nivel del último loot); en journey/lab = 20. (A)
- `firstFinds` (journey): `force_ring` magic, `living_crown` rare, `fire_book` unique — regalo guiado de las 3 primeras rarezas. (A)

---

## 9. Pipeline de generación de loot

`n6` (`main:7305-7402`), `l6` (`main:7403-7470`), `Rnd`/`runRewards`.

1. **¿toca ítem?** `l6` cuenta kills contra `progression.itemEvery` (royal 90, journey 50, lab 25), con bonus del nodo **k1** (`k1/100`); boss fuerza ítem; élite tira cofre (`chance` 10 %, mejorable con **s5**/s6).
2. **rareza**: `N4(fuente, tirada)` con `dl.odds`; cap por récord de nivel (`Km`), posible "downgrade" a set según `D0`.
3. **base/slot**: base aleatoria del pool del slot o del pool recomendado por escuela (`main:32853-32951`); uniques restringidos a `pr`; sets solo piezas que falten.
4. **afijos**: `Bx` (1/2/1 según rareza); escuela con 40 % en magic/rare/unique; firma para uniques.
5. **nivel**: `P4`.
6. **ancient**: si `relics.second` (modo), flag y ×1.3.
7. **engarces**: array de `sockets` (1 por defecto; 0 en trono royal).
8. **normalización**: `On` recalcula stats, nombre, descripción, valida conteo de bonus y sockets.
9. **bag**: si la bolsa está llena (>60), **auto-venta** con `Gx` y mensaje de bolsa llena al intentar comprar/recibir más.

---

## 10. Tabla de drops por fuente

Probabilidades calculadas desde `dl.odds` (`main:6531-6549`) — `set` y `unique` ya redistribuidos:

| Fuente | normal | magic | rare | set | unique | nivel + | notas |
|---|---|---|---|---|---|---|---|
| milestone (cada 90 kills royal) | 73 % | 19 % | **7.4 %** | 0 % | **0.6 %** | 0 | garantiza 1 ítem |
| elite chest (élite) | 0 % | 70 % | **26.22 %** | **1.38 %** | **2.4 %** | +1 | 10 % base de cofre (s5/s6) |
| marauder | 0 % | 63 % | **30.84 %** | **1.96 %** | **4.2 %** | +1 | cofre garantizado, oro ×10 |
| boss | 0 % | 0 % | **81.3 %** | **9.7 %** | **9 %** | +2 | ítem garantizado; s7 añade 1 (Rare+); primer legendario |
| mercado (stock) | — | 89 % | 11 % | 0 % | 0 % | +2 | 4 puestos; ver §12 |
| mercado (gamble) | — | 88 % | 12 % | 0 % | 0 % | 0 | `vv`; precio fijo 60+40·(nivel−1) |
| forja (Hoard) | — | — | — | set | unique | — | 100 fragmentos (70 en oferta diaria) |
| pase (freeSchoolTiers) | — | — | — | — | — | — | ítem de escuela garantizado por tier |

- `db` (0.6) reparte el tramo unique entre legendarios (`Db`), y el **primer legendario** solo puede caer en boss. (A)
- `earlyFinds` royal: `[[6,18],[6,24],[24]]` → ítems extra scriptados en los primeros asedios (días 6 y 24). (A)
- `firstFinds` royal: `iron_crown` normal, `iron_sceptre` normal, `magic + ruby tier1`. (A)

---

## 11. Bolsa, chatarra y venta

- **Capacidad**: `maxFoundItems 60` (`main:8639`, `main:11483`); al llenarse, auto-venta del ítem nuevo en el pipeline (`l6`). Error de compra: «Sell an item to make room in your bag first.» (A)
- **Herramientas de UI** (`main:29536`, `main:32057`): `Mark junk`, `Sell junk`, `Sell spares`, `Keep all`, `Sort`. (A)
- **Heurística de junk** (`junk(item)`, reportada en `MENU_REPORT_21.md` y visible en la UI de resultados): nunca marca *treasure* (efecto, ancient, rareza set/unique); un ítem de escuela (`Ti` ≠ null) se protege; marca si es peor que el equipado, o si su rareza ≤ la equipada y su nivel es menor. (B)
- **Solo se vende equipo del inventario** (`origin:loot`/`market`/`forge`), no el equipado: «Unequip this item before selling it.»; el equipo inicial no se puede vender («Unequip this item before selling it.» para equipado, y `starterSale` para starter). (A)
- **Precio de venta** `Gx` (`main:7129-7135`):
  `precio = (base[rareza] ?? 0) + nivel·(generado ? 1 : 4)`; base: normal 5, magic 12, rare 20, set 20, unique 35.
  Pisos para únicos/sets generados: `unique 12·Sd(nivel)`, `set 15·Sd(nivel)`; luego `×(1 + s8/100)` (nodo Royal Buyers). (A)
- Mensajes: «Sold {name} for {gold} gold. Socketed gems are kept.» / «Sold {n} items for {gold} gold. Socketed gems are kept.»; errores: «Select items to sell.», «Select sellable items.», «Unequip these items before selling them.» (A)

---

## 12. Mejora, engarce y reforge

### 12.1 Curva de precio de forja `Sd(n)`

`Sd` (`main:7136-7146`), `Oc` (`main:7102-7114`):

- Para `n ≤ 20`: `Sd(n) = 25 · 1.228^(n−1)` (25, 30.7, 37.7, 46.3, 56.8, … 1.237 al nivel 20) — **sin redondear** en la fórmula; el coste final se redondea al sumar. (A)
- Para `n > 20`: anclaje al ingreso:
  `t = 4 + (n−12)/2.36`; `s = floor(t/4)`; `i = t−4s`; `r = Pr(oi.gold, oi.calm.gold, s−1)`; `c = Pr(..., s)`; `Sd = 0.3 · 1910 · r · (c/r)^((i+1)/4)`. (A)

### 12.2 Mejora (+)

`Q4`/`J4` (`main:7147-7168`), `upgradeItem` (`main:11789`), `Z4` fallback (`main:7169`).

- Desbloqueo: nodo **k7 Upgrading** (`canUpgrade`, mensaje «Build Upgrading in the Kingdom to upgrade items.»). (A)
- **Pluses por pulsación**: `levels = min(maxLevel−nivel, max(1, round(0.13·nivel)))` → nivel 1→+1, 8→+1, 10→+1, 16→+2, 24→+3, 40→+5, 80→+10. (A)
- **Coste**: `round( Σ_{i=nivel+1..nivel+levels} Sd(i) · (1 − k8/100) )`; k8 Thrifty Forging reduce 10/20/30 %. (A)
- Tope: `getUpgradeLine()` (royal: `lootLevelRecord`; journey/lab: 20). Mensajes: «This item is at its maximum supported level.», «The next blow costs more gold than this purse can hold.», «You need N more gold.» (A)
- **k12 Master's Hammer**: 5/10/15 % de que una mejora añada **dos** pluses por un precio. (A)
- Fallback de precio si no hay modelo: `round((50 + 30·(nivel−1)) · (1−k8/100))` (`Z4`). (A)

### 12.3 Taladro de engarce

`Hx` (`main:7156-7165`), `getForgeBlow` (`main:11771-11773`).

- `blows = max(1, round(0.13·nivel))`; `coste = round( Σ_{k=1..blows} Sd(1 + 4·(nivel+k)) · (1−k8/100) )`. (A)
- El precio usa la curva de forja desplazada 4 niveles por engarce (más caro que mejorar). (A)
- Requiere `!throne` (royal usa trono) y `canDrill`; mensajes: «Sockets can be drilled between sieges.», «Unlock socket drilling in the Kingdom first.», «This item cannot receive another socket.», «Added a socket to {name}.» (A)

### 12.4 Reforge

`Qc` (`main:10290-10295`), `Mv` (`main:10296-10305`), `canReforge`/`reforgeItem` (`main:11840-11910`).

- Desbloqueo: nodo **k9 Reforging** («Unlock Reforging in the Kingdom first.»). (A)
- Requiere ítem generado con afijos (`lootGeneration === 'affixes'`) y al menos un bonus aleatorio/escuela. (A)
- **Coste**: `round( max(40·nivel, 0.7·Sd(nivel)) · rarezaMult · 1.5^reforges · (lock ? 2 : 1) )`
  con `rarezaMult`: magic 1, rare 1.5, unique 2.5. (A)
- **Bloqueo de línea**: nodo **k11 Locksmith**; solo una línea (`lock`), cuesta ×2 y esa línea no se re-tira. (A)
- Cada reforge incrementa `reforges` y encarece el siguiente ×1.5. (A)
- Mensajes: «That line cannot be kept.», «This item has no random bonuses to reforge.», «You need N more gold.», «Reforged {name}.» (A)

### 12.5 Ejemplo numérico de costes (nivel 1–10, sin nodos)

| Nivel actual | Mejora (+1..+3) | Coste |
|---|---|---|
| 1 | +1 | 30.7 → redondeo 31 |
| 5 | +1 | 56.8 → 57 |
| 10 | +1 | 194.8 → 195 |
| 12 | +2 | 293.8+360.8 = 654.6 → 655 |
| 16 | +3 | 538+660+809 = 2.007 |
| 20 | +3 | 992+1.216+1.492 ≈ 3.700 |

*(redondeo final `Math.round`; los valores intermedios no se redondean — A/B)*

---

## 13. Presets de equipo

- `ld` define kits; el modo lab arranca con `initialPreset:"storm"` (build eléctrico con `rhythm_staff`, `storm_crown`, `focus_orb`, `haste_amulet`, `keen_ring`, `vital_ring`; gemas ruby/emerald/sapphire/topaz/topaz/emerald). (A)
- El modo journey **no** tiene presets (`presets:false`, `initialPreset:null`). (A)
- `applyPreset(id)` (`main:11713-11720`): equipa el kit **conservando loot, mejoras y gemas**; mensaje «{name} kit equipped. Loot, upgrades and gems kept.»; errores: «Find equipment during sieges to build your king.», «Build not found.» (A)

---

## 14. Correcciones respecto a informes previos

1. **Mercado: 11 %, no 12 %.** `Gi.odds` declara magic .88 / rare .12, pero el stock real usa `stockRare = 0.11` (`main:10189`, `main:10235`): 89 % magic / 11 % rare. El gamble sí usa `.12`. (A)
2. **"Ancient" no es una rareza**: es un flag booleano con multiplicador ×1.3 (`Ex.multiplier`) y su propio estado de Hoard (`lt`). `MENU_REPORT_21.md` lo lista como rareza; en el modelo `id`/`hl`/`hr` no existe. (A)
3. **El precio base 50+30·nivel de `Vb` no es la mejora**: `Vb` es la tabla de precios del *smith* (mercado de compra) y se usa en `Rh`; la mejora del jugador usa `Sd` (25·1.228^n). (A)
4. **`maxLevel 20` no es global**: solo journey/lab; royal admite 9.999 y sube con `lootLevelRecord`. (A)
5. **Rarezas con bonus**: `set` tiene **0** bonus aleatorios (lleva 2 fijos de pieza), `unique` lleva 1 (firma). El informe decía 1/2/1 genérico. (A)
6. **Bolsa 60**: confirmado en `qr/sc/ic.maxFoundItems` y en los guardas del modelo, no solo en la UI. (A)

---

## Evidencia

| Afirmación | Evidencia | Certeza |
|---|---|---|
| 8 slots y aceptación | `main:3819-3828`, `main:3833-3835`, `main:11547-11551` | A |
| 42 plantillas y 25 legendarios | `main:3495-3568`, `main:3689-3719`, `main:3484-3510` | A |
| Rarezas y cap 30/60 | `main:6328-6380`, `main:6543`, `main:6550-6558` | A |
| Stats base y escalado | `main:1090-1132`, `main:3722-3729`, `main:6955-7020` | A |
| Afijos (rangos/pools) | `main:3679-3680`, `main:6866-6875` | A |
| Escuela 40 % | `main:335-342`, `main:6861-6865` | A |
| Sets y bonus | `main:6237-6297`, `main:3666-3677` | A |
| Gemas/valores/rangos | `main:4370-4410`, `main:4413-4421`, `main:4454-4478` | A |
| Fusión 3→1 | `main:11405-11440` | A |
| Trono/engarces | `main:4436-4450`, `main:11820-11840` | A |
| Nivel de ítem | `main:6540-6563` | A |
| Pipeline de loot | `main:7305-7470` | A |
| Odds por fuente | `main:6531-6549` | A |
| Bolsa 60 y auto-venta | `main:8639`, `main:11483`, `main:7403` | A |
| Venta y precios | `main:7129-7135`, `main:11720-11760` | A |
| Upgrade/reforge/taladro | `main:7102-7174`, `main:10290-10305`, `main:11789-11910` | A |
| Presets | `main:11713-11720`, `main:4582-4650` | A |

## Gaps / no verificado

- **UI de la bolsa en español** y textos exactos de las herramientas de junk: el bundle los compone desde el diccionario `es-DYFB9ZVA.js`; no se verificó la cadena traducida final (B/C).
- **Heurística exacta de `junk()`**: reconstruida desde el informe de menús y selectores; no se leyó la función minificada completa (B).
- **Redondeos intermedios de `Sd`/mejora**: las fórmulas son A; los ejemplos de coste son aproximados al `Math.round` final (B).
- **Precio de taladro**: `Px(...)` (goldPerLevel) no se localizó definido con valor numérico; el coste usa `Hx` con `Sd` (A) pero el factor `Px.sockets.goldPerLevel` es D.
- **King's Stone**: el objeto `nf`/`mS` está (A), pero su adquisición exacta (drop, evento, trono) no se rastreó; `getKingStone` aparece en el informe previo (B).
- **Drops de cofres del bestiario y de la race**: no hay tabla de ítems propia; se asume que reutilizan el pipeline `l6` (C).
- **Nombres de ítems localizados** (es): no se mapearon todas las plantillas a los diccionarios (C).
