# 03 — Escuelas, habilidades y armas

**Alcance.** Las 7 escuelas de *King Dies Rich* 1.8.0 (`fire`, `frost`, `poison`, `lightning`, `guard`, `blades`, `spirits`) con todos sus parámetros base, las tablas de progresión `Mm`, el escalado por piezas (`n`, `f = clamp(t,1,3)`, `u = t/f`), los efectos de Mastery (3+ piezas) y Dominion (5+), las transformaciones de comportamiento y la mecánica exacta de cada efecto (meteoros, cadenas, proyectiles, andanadas, anillos, nubes, escarcha, etc.), más los ítems que portan escuela (probabilidad `0.4`, pesos por rareza) y las sinergias.

**Método.** Lectura del bundle pretty (`work/js/pretty/main-CCS9BKh0.js`; se abrevia `main`) más validación en `work/out/data_gameplay.json`. Los diccionarios de idioma se usaron sólo para mapear IDs↔nombres. No se copian textos largos ni código: se describen reglas y valores. Certeza: **A** leído directo, **B** inferencia fuerte, **C** hipótesis, **D** no verificado.

---

## 1. Modelo general de escuelas

Una **escuela** es una familia de efectos que se activa cuando el *build* equipa piezas de esa escuela. El número de piezas define el nivel: 1–2 piezas = escuela básica; **3–4 = Mastery**; **5+ = Dominion** (`grandWord: "Dominion"`). Los ítems declaran `school` y `effect`; el motor agrupa por `school` y arma los hooks.

| Dato | Valor | Evidencia | Certeza |
|---|---|---|---|
| Escuelas existentes | `fire, frost, poison, lightning, guard, blades, spirits` | main:359-677 (`ee`), main:751-770 (`po`) | A |
| Nombre UI de `blades` | «Blades» (el material de marketing dice «Sword»; **no existe** clave `sword`) | main:571-618 | A |
| `chance` de portar escuela | `0.4` (40 % de los ítems generados) | main:335-344 (`Ut`) | A |
| Rarezas portadoras | `["magic","rare","unique"]` | main:335-344 | A |
| Propiedades de escuela por rareza | `magic: [0.8, 0.2]`; `rare: [0.75, 0.2, 0.05]`; `unique: [0.75, 0.2, 0.05]` = probabilidad de 1/2/3 propiedades | main:335-344 | A |
| Umbral Mastery / Dominion | `masteryAt: 3`, `grandAt: 5` | main:335-344 | A |
| Radio base de la ficha | `baseRadius: 42` | main:335-344 | A |
| Velocidad base de la ficha | `baseSpeed: 1.05` golpes/s | main:335-344 | A |
| Colores | fire `#ff8e46` · frost `#7cc8ff` · poison `#8fd16a` · lightning `#c1a0ff` · guard `#ffd659` · blades `#f4f0ea` · spirits `#2bd9c8` | main:360, 395, 436, 483, 511, 571, 619 | A |
| Efecto/label interno | `fire_hit`, `frost_hit`, `poison_hit`, `storm_crit`, `iron_wave`, `orbit_blades`, `spirit_archers` | ídem | A |
| Nombre de Dominion | Fire «Meteors», Frost «Winter», Poison «Plague», Lightning «Tempest», Guard «Bastion», Blades «Flying Steel», Spirits «Volley» | ídem (`grandName`) | A |
| Palabras de afijo | prefijo/sufijo por escuela (`Burning`/`of Embers`, `Frozen`/`of Frost`, `Venomous`/`of Venom`, `Storming`/`of Thunder`, `Warding`/`of the Guard`, `Bladed`/`of Edges`, `Haunted`/`of Spirits`) | main:360-677 (`words`) | A |

**Cálculo del nivel de escuela por piezas** (`E0`, main:680-690): con `t` = número de piezas de esa escuela, `i = go = 3`:
`n = max(1, floor(1 + (t − 1)/3))` → **n = 1 para 1–3 piezas, 2 para 4–6, 3 para 7–9, 4 para 10–12…** (la fórmula es `Ff(t−1, 3)`, main:280). Mastery se evalúa con `sources >= 3` y Dominion con `sources >= 5` (main:808-869), de modo que un build de 3–4 piezas activa Mastery con nivel de tabla 1, y 5–6 piezas activa Dominion con nivel de tabla 2.

### Tablas `Mm` (multiplicadores por nivel `n`, índices 1..10)

| Escuela | `grand` (Dominion) | `mastery` (Mastery) |
|---|---|---|
| fire | 1, 1, 3.11, 5.86, 7.97, 9.42, 9.99, 10.56, 11.39, 12.53 | 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 |
| frost | 1, 1, 3.37, 13.13, 17.97, 18.36, 22.16, 22.16, 22.16, 22.16 | — |
| poison | 1, 1, 7.08, 27.33, 27.81, 38.58, 48.84, 62.23, 75.13, 87.64 | — |
| lightning | 1, 0.6907207333526414, 4.91, 10.7, 14.34, 14.34, 17.85, 17.85, 17.85, 20.32 | 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 |
| guard | 0.4, 0.3598984481218235, 2.94, 12.22, 15.37, 18.01, 19.03, 19.03, 19.03, 37.34 | — |
| blades | 1, 0.6553600000000003, 5.79, 10.55, 12.15, 14.72, 15.49, 15.49, 15.49, 19.25 | — |
| spirits | 1, 0.5692099788303083, 12.25, 22.46, 24.59, 30.77, 30.79, 30.79, 30.79, 40.51 | — |

Evidencia: main:2-12 (`Mm`). **Certeza A** para los valores; **B** para el detalle de cómo se combinan con los demás parámetros (ver §2).

> Nota de lectura: las filas `[0]` son centinelas (índice 0 no se usa) y los valores del índice 1 no son «1 neutro» en todos los casos (lightning 0.6907, guard 0.4, blades 0.6554, spirits 0.5692), lo que sugiere que la tabla se usa como multiplicador directo sobre el parámetro de daño — no como un delta sobre 1.

## 2. Escalado por piezas

### 2.1 Reglas de `d5` / `E0`

Sea `n` el nivel de tabla (§1), `f = clamp(n, 1, 3)` y `u = n/f` (main:691-750). Entonces:

1. Si la escuela tiene tabla `grand` y hay Dominion (`nivel >= 5`), se parte de `Mm[escuela].grand[n]`; si no hay Dominion pero sí Mastery y la escuela tiene `masteryGrowth`, se parte de `Mm[escuela].mastery[n]`; el resto de las escuelas arranca de la base.
2. Con `n < 1` (sólo posible por llamadas internas) se multiplican **sólo** estos parámetros por `n`:
   - fire `[damage, meteorDamage]`, lightning `[damage, chain, stormDamage]`, guard `[armor, damage, ringBlow, ringBiteBlow, recoilDamage]`, blades `[damage]`, spirits `[damage]`, poison `[layerRot, cloudDamage, waveDamage]`, frost `[shardDamage, beltDamage]`.
3. Con `n >= 2`, cada escuela transforma parámetros así:

| Escuela | Transformación por piezas |
|---|---|
| fire | `meteorEvery /= f`; `meteorDamage *= u`; `damage *= u` |
| frost | `beltDamage *= n` |
| poison | `waveEvery /= f`; `cloudMax *= max(1, min(n,2))`; `waveDamage *= u`; `cloudDamage *= u` |
| lightning | `targets += max(0, n − 2)`; `stormDamage *= n` |
| guard | `g = max(1, min(n, 2, ringEvery/ringStands))`; `ringEvery /= g`; `ringDamage *= n/g`; `ringBlow *= n/g` |
| blades | `throwEvery /= f`; `throwDamage *= u` |
| spirits | `volleyEvery /= f`; `volleyDamage *= u` |

Además, cuando se usa la tabla de **Mastery** en fire/lightning (`masteryGrowth`), el `damage` se multiplica por `n` (y `chain` por `n` en lightning) (main:694-700). Certeza A en las fórmulas; B en la semántica exacta de la tabla `Mm` para el resto.

### 2.2 Escalado por los stats del build (`I2`, main:808-869)

`t = build.radius / 42` y `s = build.attackSpeed / 1.05`. Sobre los parámetros ya escalados por piezas:
- Multiplicados por `t` (alcances/distancias): `spreadRadius, range, radius, spikeReach, explosionRadius, shardReach`.
- Divididos por `s` (frecuencias/cadencias): `stormEvery, throwEvery, volleyEvery`.
- Divididos por `sqrt(s)`: `meteorEvery, waveEvery`.
- `blades` y `spirits`: `count = min(maxCount, count + perItem·(piezas − 1))` (main:808-869).
- Cada parámetro puede recibir `bonuses[param]` sumados del equipo antes de escalar (main:808-869).

### 2.3 Ficha visible (`jh`, main:870-944)

La UI muestra por escuela: fire «Burn/sec, Duration, Spread reach»; frost «Freeze, Slow %, Hits to freeze, Shard»; poison «Rot/sec, …»; lightning «Targets, Damage %, Jump reach, Return a jump»; guard «Wave damage, Every, Radius, Recoil wave»; blades «Blades, Hunting blades, Blade damage, Orbit, Every»; spirits «Spirits, One more after N kills, Shot damage, Every, Reach». Con Dominion se agregan filas: lightning «Bolts/sec», guard «Ring stands», frost «In the blizzard % slower» y «Frozen on entering» (main:870-944). Certeza A.

**Interpretación (B).** La ficha nunca muestra el multiplicador de tabla crudo: convierte los parámetros a *ratios* (p. ej. guard = `armor·armor + damage·damage`), por eso el jugador percibe «daño» y no «×n».

## 3. Escuela — FUEGO (`fire`)

| Identidad | Valor |
|---|---|
| Nombre / color | Fire `#ff8e46` |
| Efecto | `fire_hit` — quema al golpear |
| Dominion | **Meteors** — «un gran meteoro cae entre ellos y el suelo arde» (texto corto) |
| Hook | `b5`, order 10 (main:1187-1344) |

### Parámetros base (main:360-394)

| Par | Valor | Uso |
|---|---|---|
| `damage` | 0.08 | fracción de daño del build por tick de quemadura |
| `duration` | 3 s | duración del burn |
| `tick` | 0.5 s | cadencia del tick |
| `spreadRadius` | 50 | radio de propagación (Mastery) |
| `spreadSpeed` | 240 px/s | velocidad de propagación |
| `maxStacks` | 1 | cap de stacks de burn (6 con `fire_book`) |
| `legendaryStacks` | 6 | cap con el legendario |
| `legendaryLayers` | 3 | capas por golpe con legendario |
| `legendaryDamage` | 0.12 | daño mínimo con legendario |
| `meteorEvery` | 12 s | periodo de meteoros (Dominion) |
| `meteorFall` | 1.5 s | tiempo de caída |
| `meteorRadius` | 150 | radio del impacto |
| `meteorDamage` | 5 × daño | daño del meteoro |
| `groundShare` | 0.7 | fracción de daño que queda como suelo ardiente |
| `groundLife` | 6 s | vida del suelo |
| `groundEvery` | 0.5 s | tick del suelo |
| `groundMax` | 4 | zonas de suelo simultáneas |

`properties` (rangos de afijo): `damage [0.05, 0.11]` con grano 0.01; `duration [1, 2]` con grano 0.1 (main:367).

### Mecánica exacta (certeza A)

- **AfterHit**: `burn = {damage: build.damage·params.damage·stacks, remaining: duration, tick: 0.5, stacks}` con `stacks = min(maxStacks, prev + layers)` (main:1187-1344).
- **Tick del enemigo** (`dI`): cada `tick` (0.5 s) aplica `burn.damage` a la vida (main:14075-14206).
- **Kill**: si Mastery, al morir un enemigo encendido **propaga** el burn a enemigos dentro de `spreadRadius` con retardo `dist/spreadSpeed` (main:1187-1344).
- **Dominion**: cae un meteoro cada `meteorEvery` (mínimo la cadencia del build) sobre un enemigo encendido; `at = time + meteorFall`; impacto de radio `meteorRadius` con `build.damage·meteorDamage`; deja una zona de suelo ardiente (`groundLife`, tick `groundEvery`, hasta `groundMax`), que aplica `groundShare` del daño a quien la pisa (main:1187-1344). Certeza A para la secuencia, B para el uso exacto de `groundShare`.
- **Con `fire_book`**: `maxStacks = legendaryStacks (6)`, `layers = 3`, `damage = max(damage, legendaryDamage 0.12)` (main:808-869).

## 4. Escuela — ESCARCHA (`frost`)

| Identidad | Valor |
|---|---|
| Nombre / color | Frost `#7cc8ff` |
| Efecto | `frost_hit` — acumula hielo y congela |
| Dominion | **Winter** — «el frío de un golpe alcanza a todo alrededor» / ventisca lejos del trono |
| Hook | `w5`, order 31 (main:1345-1442) |

### Parámetros base (main:395-435)

| Par | Valor | Uso |
|---|---|---|
| `duration` | 1 s | duración del congelamiento |
| `slow` | 0.1 | ralentización por escalón |
| `maxSlow` | 0.6 | cap de ralentización |
| `threshold` | 3 | hits de hielo para congelar (1 con `winter_signet`) |
| `legendaryThreshold` | 1 | threshold con legendario |
| `sealThreshold` | 2 | threshold con `thaw_seal` |
| `shards` | 8 | fragmentos del estallido |
| `shardDamage` | 1.5 × daño | daño de fragmento |
| `shardReach` | 160 | alcance |
| `shardSpeed` | 430 | velocidad |
| `shardWidth` | 13 | ancho angular |
| `thaw` | 3 s | inmunidad al hielo tras el estallido |
| `heirReach` | 150 | alcance del heredero (`heir_of_winter`) |
| `heirSpeed` | 230 | vuelo del hielo heredado |
| `heirThreshold` | 2 | hits para heredar |
| `expiry` | 4 s | vida del chill |
| `bossSlow` | 0.5 | factor de slow en jefes |
| `masteryReach` | 1.2 × radio | radio de la nova de Mastery |
| `coldSpeed` | 420 | velocidad de la nova |
| `beltFrom` | 0.42 | radio normalizado desde el que empieza el cinturón |
| `beltSlow` | 0.4 | slow del cinturón |
| `beltEvery` | 1.2 s | tick del cinturón |
| `beltDamage` | 0.2 × daño | daño del cinturón |
| `beltFreeze` | 0.5 × duration | congelamiento de entrada al cinturón |

`properties`: `duration [0.3, 0.7]` grano 0.1; `slow [0.06, 0.14]` grano 0.01 (main:400-404).

### Mecánica exacta (A)

- **AfterHit**: si `shatter` y el objetivo ya está congelado y no estalló en este golpe → **estallido**; si no, suma hielo (`frost += 1`), fija `chill = slow·(boss ? bossSlow : 1)` y `chillTime = expiry` (main:1345-1442).
- **Congelar**: al llegar a `threshold` (3; 1 con `winter_signet`; 2 con `thaw_seal`) se aplica `freeze = duration` y se limpia el hielo; **los jefes no se congelan** (sólo se ralentizan) (main:1345-1442).
- **Estallido** (`x5`): `shards` (8) radiales con giro inicial pseudoaleatorio (`(id·0.618034 mod 1)·paso`), daño `build.damage·shardDamage`, alcanza a enemigos en `shardReach` y dentro del ancho `shardWidth`; limpia freeze/frost y aplica `frostImmune = thaw` (main:1345-1442).
- **Mastery**: tras el golpe, **nova** de radio `build.radius·masteryReach` (1.2) que viaja a `coldSpeed` y suma hielo a los enemigos no golpeados (main:1345-1442).
- **Dominion**: `gust` acumula y cada `beltEvery` golpea con `build.damage·beltDamage` a los enemigos en el **cinturón exterior** (`ur(x,y) >= beltFrom`, i.e., el 58 % más externo de la sala): el golpe se llama «winter» y congela una vez por enemigo (`caught`) `duration·beltFreeze`; además el cinturón aplica `chill = max(slow·bossSlow, beltSlow)` y ralentiza timers (`cooldown += dt·min(0.6, chill)`, `specialClock`/`attack.remaining` crecen) (main:1345-1442).
- **Con `heir_of_winter`**: al morir un enemigo congelado, el hielo «hereda» al más cercano en `heirReach` (`heirSpeed`), reduciendo `heirThreshold` (main:1345-1442).
- **Con `thaw_seal`**: 2 hits para congelar y el estallido usa `shardDamage` del ítem (main:3489-3568).

## 5. Escuela — VENENO (`poison`)

| Identidad | Valor |
|---|---|
| Nombre / color | Poison `#8fd16a` |
| Efecto | `poison_hit` — veneno acumulativo, nubes y ola de plaga |
| Dominion | **Plague** — nubes al morir y ola lateral cada 8 s |
| Hook | `_5`, order 32 (main:1643-1724) |

### Parámetros base (main:436-482)

| Par | Valor | Uso |
|---|---|---|
| `rotBoost` | 0 | multiplicador de podredumbre (`rotheart`) |
| `layerMax` | 5 | capas de veneno (10 con `rotheart`) |
| `legendaryLayers` | 10 | capas con legendario |
| `legendaryHit` | 2 | capas por golpe con legendario |
| `legendaryRotFactor` | 1.5 | multiplicador de rot con legendario |
| `layerRot` | 0.04 | daño por capa por tick |
| `duration` | 8 s | duración del veneno |
| `rotEvery` | 0.5 s | tick de podredumbre |
| `knotEvery` | 2.5 s | periodo del nudo |
| `knotRadius` | 130 | radio del nudo |
| `knotSpeed` | 520 | velocidad del hilo |
| `knotShare` | 0.25 | fracción de daño del nudo |
| `duelChance` | 0.5 | prob. de duelo (delirium) |
| `duelFar` | 60 | distancia mínima al rey |
| `duelReach` | 90 | alcance para emparejar |
| `duelMost` | 4 | pares máximos |
| `duelEvery` | 0.6 s | cadencia de golpes del duelo |
| `duelBlow` | 1.5 | multiplicador de golpe en duelo |
| `duelTime` | 4 s | duración del duelo |
| `duelCalm` | 3 s | calma tras el duelo |
| `spreadRadius` | 60 | radio de contagio (Mastery) |
| `spreadEvery` | 0.5 s | cadencia de contagio |
| `cloudRadius` | 34 | radio de nube |
| `cloudLife` | 5 s | vida de nube |
| `cloudEvery` | 0.5 s | tick de nube |
| `cloudDamage` | 0.15 × daño | daño de nube |
| `cloudMax` | 12 | nubes simultáneas |
| `waveEvery` | 8 s | periodo de la ola |
| `waveSpeed` | 380 | velocidad de la ola |
| `waveDamage` | 0.4 × daño | daño de la ola |

`properties`: `rotBoost [0.2, 0.4]` grano 0.01; `layerMax [1, 6]` (tipo counts, main:440-444).

### Mecánica exacta (A)

- **AfterHit**: `venom = min(layerMax, prev + perHit)` y `poison = duration`; si `knot` está listo → **nudo** (`T5`) (main:1643-1724).
- **Tick**: cada `rotEvery` aplica `build.damage·layerRot·venom·rotEvery` al enemigo con veneno; al expirar `poison`, `venom = 0` (main:1643-1724).
- **Mastery**: cada `spreadEvery`, cada envenenado **contagia** a los no envenenados dentro de `spreadRadius` (main:1643-1724).
- **Dominion — nubes**: al morir un enemigo envenenado (o por golpe directo) se crea/reutiliza una zona `poison` de radio `cloudRadius` y vida `cloudLife`, hasta `cloudMax`; cada `cloudEvery` la nube envenena y hace `cloudDamage` a quien la toca (main:1643-1724).
- **Dominion — ola**: cada `waveEvery` aparece una ola lateral (mitad superior o inferior de la sala, lado aleatorio) que cruza a `waveSpeed`; los enemigos que atraviesa reciben `waveDamage` y veneno (main:1643-1724).
- **Nudo (`serpent_knot`)**: el golpe genera hilos hacia otros envenenados en `knotRadius` (`knotSpeed`), con `knotShare` del daño; se reprograma cada `knotEvery` (main:1643-1724).
- **Delirium (`delirium_staff`)**: empareja hasta `duelMost` pares de envenenados (no jefes/élites, a ≥`duelFar` del rey) dentro de `duelReach`; se acercan y se golpean alternadamente cada `duelEvery` con `duelBlow`; al terminar quedan en calma `duelCalm` (main:1643-1724).
- **Con `rotheart`**: `layerRot *= 1 + rotBoost`, capas `legendaryLayers`, `legendaryHit`, `legendaryRotFactor` (main:808-869).

## 6. Escuela — RAYO (`lightning`)

| Identidad | Valor |
|---|---|
| Nombre / color | Lightning `#c1a0ff` |
| Efecto | `storm_crit` — **sólo se dispara con crítico** (no con echo) |
| Dominion | **Tempest** — «los rayos caen sobre el salón, muchos y pequeños» |
| Hook | `s3`, order 50 (main:2399-2531) |

### Parámetros base (main:483-510)

| Par | Valor | Uso |
|---|---|---|
| `masteryGrowth` | 1 | usa tabla `Mm.lightning.mastery` |
| `targets` | 2 | objetivos de la cadena (+ `max(0,n−2)`) |
| `damage` | 0.8 × daño | daño del rayo inicial |
| `chain` | 0.6 | multiplicador por salto de cadena |
| `range` | 145 | alcance de salto |
| `returnAfter` | 0.26 s | retardo del retorno |
| `returnRadius` | 26 | radio del retorno |
| `returnPer` | 0.7 | daño por enemigo golpeado en el retorno |
| `returnMost` | 2.1 | cap del retorno |
| `returnLone` | 0.5 | retorno con un solo golpe |
| `stormEvery` | 0.3 s | periodo de tormenta |
| `stormLeast` | 0.1 s | mínimo de periodo |
| `stormRadius` | 26 | radio del rayo de tormenta |
| `stormDamage` | 0.8 × daño | daño de tormenta |

`properties`: `targets [1, 3]` (counts); `damage [0.25, 0.55]` grano 0.01 (main:487-491).

### Mecánica exacta (A)

- **Disparo**: sólo en `crit` (no echo). Objetivo = primer target del golpe o el más cercano al aim dentro de `range`; `hit(build.damage·damage)`; `shockTime 0.5`; **cadena** a los `targets−1` más cercanos no golpeados dentro de `range` del actual con `build.damage·chain` (main:2399-2531).
- **Mastery**: un segundo rayo a los 0.1 s (main:2399-2531).
- **Dominion**: `storm` acumula y cada `stormEvery` (mínimo `stormLeast`, hasta 12 por frame) cae un rayo en un punto aleatorio de la zona iluminada; radio `stormRadius`, daño `stormDamage` y shock (main:2399-2531).
- **`storm_crown`**: el rayo **retorna**; el retorno golpea en radio `returnRadius` con `min(returnMost, returnPer·h)` donde `h` = enemigos golpeados por el rayo (o `returnLone` con uno solo) a los `returnAfter` (main:2399-2531).
- **Sinergia con `crit`**: al requerir crítico, se combina con `critChance`/`critMultiplier`; `staff_rhythm` fuerza crítico cada 3.er golpe y añade daño de lightning (main:1140-1160).

## 7. Escuela — GUARDIA (`guard`)

| Identidad | Valor |
|---|---|
| Nombre / color | Guard `#ffd659` |
| Efecto | `iron_wave` — contragolpe al recibir daño |
| Dominion | **Bastion** — anillo de hierro alrededor del trono |
| Hook | `u3`, order 80 (main:2647-2912) |

### Parámetros base (main:511-570)

| Par | Valor | Uso |
|---|---|---|
| `armor` | 0.12 × armadura | componente de daño de la onda |
| `damage` | 0.08 × daño | componente de daño de la onda |
| `multiplier` | 1 | multiplicador general |
| `frequency` | 1 | divisor de cooldowns |
| `cooldown` | 2.5 s | cadencia de la represalia |
| `radius` | 100 | radio de la onda |
| `spikeReach` | 240 | alcance de pinchos |
| `spikeWidth` | 14 | ancho de pinchos |
| `spikes` | 8 | cantidad de pinchos |
| `spikeDamage` | 1 × Vf | daño de pincho |
| `spikeSpeed` | 320 | velocidad de pincho |
| `stun` | 0.6 s | stun al empujar (0.2 en jefes) |
| `bossStun` | 0.2 s | idem |
| `recoilKeeps` | 1 | fracción del daño absorbido que se acumula |
| `recoilFull` | 0.12 × vida | umbral de la onda de rebote |
| `recoilDamage` | 1.5 × daño | daño del rebote |
| `recoilReach` | 300 | alcance del rebote |
| `recoilWidth` | 46 | ancho del abanico |
| `recoilSpeed` | 560 | velocidad del abanico |
| `recoilPush` | 70 | empuje |
| `recoilFly` | 0.35 s | vuelo |
| `waveToss` | 12 | empuje de la onda básica |
| `waveFly` | 0.28 s | vuelo |
| `lanceWidth` | 16 | ancho de lanza |
| `lanceSpeed` | 560 | velocidad de lanza |
| `lanceDamage` | 1.5 × Vf | daño de lanza |
| `lanceBlow` | 0.45 | daño extra de lanza |
| `stoneChance` | 0.15 | prob. de piedra (`gargoyle_boots`) |
| `stoneTime` | 1 s | invulnerabilidad de piedra |
| `stoneRest` | 4 s | descanso entre piedras |
| `ringEvery` | 9 s | periodo del anillo |
| `ringRadius` | 135 | radio del anillo |
| `ringWidth` | 30 | ancho del anillo |
| `ringStands` | 4 s | duración del anillo |
| `ringDamage` | 1.5 × Vf | golpe inicial |
| `ringBlow` | 1.5 × daño | daño extra |
| `ringBite` | 0.5 × Vf | mordida por tick |
| `ringBiteBlow` | 0.5 × daño | daño extra de mordida |
| `ringTick` | 0.5 s | tick de mordida |
| `ringToss` | 40 | arrastre al centro |
| `ringTossTime` | 0.35 s | vuelo del arrastre |
| `ringLanded` | 0.5 s | stun al aterrizar |

`properties`: `multiplier [0.2, 0.4]` y `frequency [0.2, 0.4]`, grano 0.01 (main:515-519).

### Mecánica exacta (A)

- **Onda de represalia** (`p3`, al recibir daño con `cooldown` listo): daño `Vf = build.armor·armor + build.damage·damage`; radio `radius`; golpea `"retaliation"` y empuja (`waveToss`) (main:2647-2912).
- **Lanza** (`reprisal_mantle`): lanza hacia el objetivo/aim, `lanceWidth`, daño `Vf·lanceDamage + build.damage·lanceBlow` (main:2647-2912).
- **Mastery — pinchos**: 8 direcciones; cada pincho golpea al más cercano dentro de su sector en `spikeReach` con `Vf·spikeDamage`, viajando a `spikeSpeed` (main:2647-2912).
- **`iron_shield`**: acumula `store = min(Hg, store + amount·recoilKeeps)` con `Hg = max(1, build.hp·recoilFull)`; al llenarse, abanico hacia el aim (`recoilReach/Width/Speed`) con `recoilDamage`, stun y empuje `recoilPush` (main:2647-2912).
- **`gargoyle_boots`**: `incomingMultiplier` devuelve **0** durante `stoneTime` (bloqueo total) con probabilidad `stoneChance`, y luego `stoneRest` de descanso (main:2647-2912).
- **Dominion — anillo**: cada `ringEvery`, si hay enemigos, crea una zona anillo de radio `ringRadius` y vida `ringStands`; golpe inicial `Vf·ringDamage + build.damage·ringBlow`; arrastra a los enemigos hacia el centro (`ringRadius − ringToss`, stun `ringLanded`); mientras exista, cada `ringTick` «muerde» a quien esté en la banda (`ringWidth/2 + radio`) con stun 0.15 y `Vf·ringBite + build.damage·ringBiteBlow` (main:2647-2912).
- **Nota de diseño**: guard escala con **armadura** y **daño** a la vez (`Vf`), por eso builds defensivas no pierden DPS; la ficha lo muestra como «Wave damage» (main:870-944).

## 8. Escuela — HOJAS (`blades`)

| Identidad | Valor |
|---|---|
| Nombre / color | Blades `#f4f0ea` (marketing: «Sword») |
| Efecto | `orbit_blades` — hojas orbitando alrededor del rey |
| Dominion | **Flying Steel** — espadas arrojadas hacia donde apunta el rey |
| Hook | `N5`, order 91 (main:1849-2143) |

### Parámetros base (main:571-618)

| Par | Valor | Uso |
|---|---|---|
| `count` | 1 | hojas base |
| `perItem` | 1 | hojas por pieza extra |
| `maxCount` | 8 | cap |
| `multiplier` | 1 | multiplicador de daño |
| `haste` | 1 | divisor de period/throwEvery |
| `damage` | 0.085 × daño | daño por contacto |
| `orbit` | 68 | radio de órbita interior |
| `outerOrbit` | 124 | radio de la órbita exterior (Mastery) |
| `legendaryHunters` | 2 | hojas cazadoras con `hunting_cloak` |
| `huntOrbit` | 24 | radio de caza |
| `huntTurns` | 2 | (sin verificar uso) |
| `spiralEvery` | 6 s | periodo de espiral |
| `spiralReach` | 290 | alcance de espiral |
| `spiralOut` | 0.9 s | ida |
| `spiralBack` | 0.9 s | vuelta |
| `spiralTurns` | 5 | vueltas |
| `spiralEdge` | 8 | margen extra de impacto |
| `sawEvery` | 2 s | periodo de sierra |
| `sawReach` | 230 | alcance de sierra |
| `sawSpeed` | 480 | velocidad |
| `sawTime` | 2 s | tiempo cortando |
| `sawDamage` | 3 × daño | daño de sierra |
| `radius` | 14 | radio de la hoja |
| `period` | 2.4 s | vuelta completa |
| `cooldown` | 0.5 s | cooldown de daño por enemigo |
| `throwEvery` | 1.2 s | cadencia de lanzamiento (Dominion) |
| `throwSpeed` | 780 | velocidad de la hoja lanzada |
| `throwDamage` | 1 × daño | daño de la hoja lanzada |
| `throwBounces` | 2 | rebotes en pared |

`properties`: `count` (counts), `multiplier [0.2, 0.4]`, `haste [0.12, 0.24]` (main:575-579).

### Mecánica exacta (A)

- **Órbita**: velocidad angular `2π/period · attackSpeedMultiplier`; cada hoja dibuja un radio (`orbit` o `outerOrbit`, expandido por la espiral) y golpea a los enemigos que corta (`|dist − radio| <= radius + enemy.radius + spiralEdge`), con daño `build.damage·damage·multiplier` (×`huntDamage` si caza, ×`spiralDamage` si espiral) y cooldown 0.5 s por enemigo (main:1849-2143).
- **Mastery**: +1 hoja y una **órbita exterior** extra (main:1849-2143).
- **Dominion**: lanza hojas hacia donde apunta el rey; viajan a `throwSpeed` hasta la pared, **rebotan** `throwBounces` veces y vuelven (main:1849-2143).
- **`hunting_cloak`**: 2 hojas «cazadoras» que orbitan cerca del **aim** (`huntOrbit`) en vez del rey (main:1849-2143).
- **`spiral_treads`**: cada `spiralEvery` la espiral expande el radio hasta `spiralReach` y vuelve, con `spiralTurns` (main:1849-2143).
- **`sawtooth_dagger`**: cada `sawEvery` una sierra viaja a un enemigo (uno de los ≤3 más cercanos a `sawReach`), corta con `sawDamage` y salta a otro (`sawJump`), hasta `sawTime` o 5 s de ausencia (main:1849-2143).
- **Constantes internas**: `B5=5`, `mb=7`, `bb=8`, `yb=14`, `D5=12`, `G5=0.75`, `H5=3` (main:2137-2143).

## 9. Escuela — ESPÍRITUS (`spirits`)

| Identidad | Valor |
|---|---|
| Nombre / color | Spirits `#2bd9c8` |
| Efecto | `spirit_archers` — arqueros espíritu que disparan solos |
| Dominion | **Volley** — andanada de flechas en área |
| Hook | `U5`, order 92 (main:2144-2378) |

### Parámetros base (main:619-676)

| Par | Valor | Uso |
|---|---|---|
| `count` | 1 | espíritus base |
| `perItem` | 1 | +1 por pieza |
| `maxCount` | 8 | cap |
| `multiplier` | 1 | daño |
| `haste` | 1 | divisor de intervalos |
| `damage` | 0.2 × daño | daño por disparo |
| `orbit` | 120 | radio alrededor del rey |
| `interval` | 3 s | recarga por espíritu |
| `range` | 120 | alcance de disparo (básico) |
| `explosionRadius` | 50 | radio de explosión (Mastery) |
| `explosionDamage` | 1 × daño | daño de explosión |
| `explosionEvery` | 2 s | cada 2 disparos |
| `legendaryRaise` | 6 | muertes para el 1.er espíritu (`fallen_lantern`) |
| `raiseGrowth` | 2 | crecimiento de la siguiente muerte |
| `glide` | 240 | velocidad de reposicionamiento |
| `pierceReach` | 300 | alcance del rayo perforante (`seer_eye`) |
| `pierceWidth` | 10 | ancho del rayo |
| `pierceFall` | 0.85 | caída de daño por enemigo |
| `soulReach` | 170 | alcance del alma (`soulcatcher_mantle`) |
| `soulMark` | 3 s | marca de alma |
| `soulRise` | 0.3 s | retardo |
| `soulSpeed` | 150 | velocidad |
| `soulDamage` | 2.5 × daño | daño del alma |
| `volleyEvery` | 7 s | periodo de andanada |
| `volleyRadius` | 80 | radio de la andanada |
| `volleyWidth` | 12 | ancho |
| `volleyDamage` | 1 × daño | daño |
| `volleyCharge` | 1 s | carga |
| `volleyFar` | 150 | (sin verificar) |
| `volleyNear` | 140 | (sin verificar) |
| `volleyShift` | 0.3 | desplazamiento |
| `volleyPierce` | 0.25 | perforación |
| `volleyBoss` | 0.67 | factor en jefes |
| `rainDelay` | 0.8 s | retardo de la lluvia |
| `rainPer` | 10 | flechas por espíritu |
| `rainSpread` | 0.9 s | dispersión temporal |
| `rainShare` | 3 × daño | daño por flecha de lluvia |
| `rainRadius` | 28 | radio de impacto |
| `stagger` | 0.3 | desfase de disparos |

`properties`: `count` (counts), `multiplier`, `haste` (main:623-627).

### Mecánica exacta (A)

- **Disparo normal**: cada espíritu tiene su recarga `interval·(i+1)/count`; dispara al enemigo más cercano dentro de `range` (con Dominion, a cualquier `lit+reachable`); sin objetivo no dispara y aplica un desfase pseudoaleatorio (`stagger`) (main:2144-2378).
- **Mastery**: cada `explosionEvery` (2) disparos provoca explosión de radio 50 (main:2144-2378).
- **Dominion — andanada**: cada `volleyEvery` carga 1 s y dispara `count·rainPer` (10 por espíritu) flechas que caen esparcidas por el campo con atraso `rainSpread`, daño `rainShare` (×`volleyBoss` en jefes), radio `rainRadius` (main:2144-2378).
- **`fallen_lantern`**: `raiseAfter`: el primer espíritu aparece tras `legendaryRaise` (6) muertes y el siguiente requiere `raiseGrowth` (2) más cada vez (6, 18, 42…) (main:2144-2378).
- **`seer_eye`**: disparo **perforante**: rayo de hasta `pierceReach` que golpea a todos los de la línea con daño decreciente `pierceFall^idx` (main:2144-2378).
- **`soulcatcher_mantle`**: al morir un enemigo marcado, un alma golpea al más cercano con `soulDamage`, máximo 3 enlaces (main:2144-2378).
- **Reposicionamiento**: los espíritus se reparten alrededor del rey a `orbit` y planean a `glide` (main:2144-2378).

## 10. Ítems que portan escuela

### 10.1 Regla de generación

Cada ítem generado tira **`chance 0.4`** de portar escuela si su rareza es `magic|rare|unique`; si la porta, el número de propiedades de escuela sigue los pesos de §1 (`Ut.counts`). `po` (main:751-770) fija qué ítem base pertenece a qué escuela; `Qf` (main:3525-3568) define los ítems únicos con `school`, `effect`, `stats`, `itemLevel`, `sockets: 1`, `rarity: "unique"` los portadores, `"rare"` el resto.

### 10.2 Únicos con escuela (19)

| Ítem | Nombre | Slot | Escuela | stats | iLvl | Efecto |
|---|---|---|---|---|---|---|
| `storm_crown` | Storm Crown | head | lightning | hp 30, crit 0.06 | 11 | `storm_crit` |
| `rhythm_staff` | Third Peal | weapon | lightning | dmg 12, atkSpd 0.08 | 3 | `staff_rhythm` |
| `echo_staff` | Echo Staff | weapon | fire | dmg 7, radius 4 | 1 | `staff_echo` |
| `fire_book` | Ember Tome | offhand | fire | hp 25, radius 4 | 6 | `fire_hit` |
| `iron_shield` | Recoil Shield | offhand | guard | armor 10, hp 25 | 4 | `iron_wave` |
| `winter_signet` | Winter Signet | ring | frost | atkSpd 0.1, radius 4 | 33 | `frost_hit` |
| `rotheart` | Rotheart | amulet | poison | dmg 6, hp 25 | 30 | `poison_hit` |
| `hunting_cloak` | Hunting Cloak | mantle | blades | atkSpd 0.1, dmg 3 | 14 | `orbit_blades` |
| `fallen_lantern` | Lantern of the Fallen | offhand | spirits | dmg 8, crit 0.05 | 7 | `spirit_archers` |
| `thaw_seal` | Thaw Seal | ring | frost | radius 6, crit 0.05 | 33 | `frost_hit` |
| `reprisal_mantle` | Reprisal Mantle | mantle | guard | hp 30, regen 0.4 | 14 | `iron_wave` |
| `gargoyle_boots` | Gargoyle Boots | boots | guard | hp 25, armor 6 | 24 | `iron_wave` |
| `spiral_treads` | Spiral Treads | boots | blades | hp 25, regen 0.4 | 24 | `orbit_blades` |
| `sawtooth_dagger` | Sawtooth Dagger | offhand | blades | dmg 5, hp 25 | 7 | `orbit_blades` |
| `seer_eye` | Seer's Eye | head | spirits | armor 5, hp 30 | 11 | `spirit_archers` |
| `soulcatcher_mantle` | Soulcatcher Mantle | mantle | spirits | hp 30, armor 5 | 14 | `spirit_archers` |
| `serpent_knot` | Serpent's Knot | ring | poison | dmg 4, radius 4 | 33 | `poison_hit` |
| `delirium_staff` | Delirium Staff | weapon | poison | dmg 12, radius 4 | 0 | `poison_hit` |
| `heir_of_winter` | Heir of Winter | head | frost | hp 30, regen 0.45 | 11 | `frost_hit` |

Evidencia: main:3525-3568 y `work/out/data_gameplay.json → schoolItems.uniqueSchoolItems`. Certeza A.

### 10.3 Parámetro/cap que modifica cada ítem de escuela

Mapa de `main:3489-3510` (A): `iron_shield.recoilDamage` · `haste_amulet.amount` (cap 0.5) · `burst_amulet.damage` · `crowd_amulet.share` (cap 0.5) · `winter_signet.duration` (cap 1.5) · `rotheart.layerRot` · `hunting_cloak.huntDamage` · `fallen_lantern.fallenDamage` · `vanguard_boots.cut` (cap 0.75) · `executioner_crown.keeps` (cap 1) · `thaw_seal.shardDamage` · `reprisal_mantle.lanceDamage` · `gargoyle_boots.stoneChance` (cap 0.3) · `spiral_treads.spiralDamage` · `sawtooth_dagger.sawDamage` · `seer_eye.pierceDamage` · `soulcatcher_mantle.soulDamage` · `serpent_knot.knotShare` (cap 0.75) · `delirium_staff.duelBlow`.

Los 6 ítems no-escuela con parámetros de escuela (`haste_amulet`, `burst_amulet`, `crowd_amulet`, `vanguard_boots`, `executioner_crown` y los genéricos con `Ph`) demuestran que el sistema **no** exige pertenecer a la escuela: cualquier ítem puede aportar `bonuses` de un parámetro de escuela y el hook lo consume (main:808-869). Certeza B.

### 10.4 Textos legendarios (transformaciones por ítem)

`Kf` (main:771-785) describe 8 legendarios: `thaw_seal` (2 hits congelan y el estallido libera 8 fragmentos), `heir_of_winter` (el hielo vuela al más cercano), `reprisal_mantle` (hilera de pinchos), `gargoyle_boots` (petrifica 1 s), `spiral_treads` (cada 6 s), `sawtooth_dagger` (cada 2 s), `seer_eye` (atraviesa), `soulcatcher_mantle` (el alma golpea al más cercano), `serpent_knot` (cada 2.5 s salta a otros envenenados), `delirium_staff` (los envenenados se pelean). Certeza A.

## 11. Sinergias y transformaciones

| Combo / transformación | Efecto combinado | Evidencia | Certeza |
|---|---|---|---|
| fire + `fire_book` | stack 6, capas 3, daño mín. 0.12 → quemaduras masivas con meteoros | main:808-869 | A |
| fire + `staff_echo` | el echo **no** dispara ganchos: no aplica burn dos veces (diseño anti-doble-dip) | main:15036-15062, `r3` | A |
| frost + `winter_signet` + `thaw_seal` | threshold 1 → congelar casi cada golpe; el estallido se dispara más | main:808-869 | A |
| frost + `heir_of_winter` | el hielo se hereda al morir congelados (cadena de congelaciones) | main:1345-1442 | A |
| poison + `rotheart` + `serpent_knot` + `delirium_staff` | capas 10, nudo amplificado, duelos forzados entre envenenados | main:808-869, 1643-1724 | A |
| lightning + `storm_crown` + `crit_haste` | retorno del rayo + críticos → cadenas con retorno frecuente | main:2399-2531, `t3` | B |
| lightning + `staff_rhythm` | crítico garantizado cada 3.er golpe alimenta `storm_crit` | main:1140-1160 | A |
| guard + `iron_shield` + `gargoyle_boots` | escudo de rebote + bloqueo de piedra = muro (el bloqueo alimenta `spared` sólo con `recoilKeeps`) | main:2647-2912, 15450-15484 | A |
| guard + `reprisal_mantle` | lanza extra en cada onda de represalia | main:2647-2912 | A |
| blades + `hunting_cloak` + `spiral_treads` + `sawtooth_dagger` | hojas cazadoras junto al aim + espiral periódica + sierra que persigue | main:1849-2143 | A |
| spirits + `fallen_lantern` + `seer_eye` + `soulcatcher_mantle` | más espíritus, disparos perforantes y almas automáticas | main:2144-2378 | A |
| Mastery→Dominion | el 5.º ítem **no** cambia de hook: transforma el efecto (meteoro, cinturón, nube+ola, tormenta, anillo, arrojadizas, andanada) | main:1187-2378 | A |
| `over_speed`/`over_reach`/`overkill_store` (no-escuela) | son ganchos generales de arma que se combinan con cualquier escuela | main:1140-1160 | B |

**Transformaciones de estadística (B).** Además del efecto, Dominion reemplaza el multiplicador base por `Mm.grand[n]`, y como `Mm` no es monótono en `n=1` (lightning 0.69, guard 0.4), activar Dominion en nivel 2 (5–6 piezas) puede **bajar** el parámetro respecto de una build de 1–2 piezas; a partir de `n=3` (7+ piezas) la tabla siempre crece. Esto explica por qué las builds de 5–6 piezas son «transicionales».

## 12. Resumen de mecánicas por tipo

- **Meteoros** (fire Dominion): `meteorEvery`/`meteorFall`/`meteorRadius`/`meteorDamage` + suelo `groundLife`/`groundEvery`/`groundMax`/`groundShare`.
- **Cadenas** (lightning): `targets` objetivos, `chain` por salto, `range`; retorno `returnAfter`/`returnMost`/`returnPer`/`returnLone`; tormenta `stormEvery`/`stormLeast`/`stormRadius`/`stormDamage`.
- **Proyectiles** (spirits, blades, guard): velocidad + radio + vida; colisión por segmento (main:14561-14600).
- **Andanadas** (spirits Dominion): `volleyCharge`/`rainDelay`/`rainPer`/`rainSpread`/`rainShare`/`rainRadius` + `volleyBoss`.
- **Anillos** (guard Dominion): `ringEvery`/`ringRadius`/`ringWidth`/`ringStands`/`ringTick` + `ringBite`/`ringToss`.
- **Nubes** (poison Dominion): `cloudRadius`/`cloudLife`/`cloudEvery`/`cloudDamage`/`cloudMax`.
- **Escarcha** (frost): `threshold`/`freeze`/`slow`/`maxSlow`/`bossSlow`/`beltFrom`/`beltEvery`/`beltFreeze`/`shards`/`shard*`/`thaw`.
- **Quemadura** (fire): `damage`/`duration`/`tick`/`maxStacks`/`spreadRadius`/`spreadSpeed`.
- **Veneno** (poison): `layerRot`/`layerMax`/`rotEvery`/`duration`/`knot*`/`duel*`/`spread*`/`wave*`.
- **Escudo/rebote** (guard): `cooldown`/`radius`/`recoil*`/`spike*`/`lance*`/`stone*`.

## 13. Evidencia

- `main-CCS9BKh0.js:2-12` — tablas `Mm` (grand/mastery por escuela y nivel).
- `main:280` — `Ff(a,e)=1+(a−1)/e`. `main:335-344` — `Ut` (chance, carriers, counts, masteryAt/grandAt, baseRadius, baseSpeed).
- `main:359-677` — `ee` (7 escuelas: nombres, colores, `base`, `properties`, `mastery`, `dominion`, `words`).
- `main:680-750` — `E0`/`d5` (escalado por piezas: `f=clamp(t,1,3)`, `u=t/f`, reglas por escuela). `main:808-869` — `I2` (escalado por stats/build y `bonuses`). `main:870-944` — `jh` (ficha visible).
- `main:1140-1160` — `Ph` y `staff_rhythm`. `main:1187-1344` — hook fire. `main:1345-1442` — hook frost.
- `main:1643-1724` — hook poison. `main:1849-2143` — hook blades. `main:2144-2378` — hook spirits. `main:2399-2531` — hook lightning. `main:2647-2912` — hook guard.
- `main:3489-3510` — parámetro/cap por ítem de escuela. `main:3525-3568` — `Qf` (ítems, incluidos los 19 únicos con escuela). `main:751-785` — `po` y `Kf` (escuela por ítem y textos legendarios).
- `main:15029-15063` / `:15093-15200` — `strike`/`hit` (contexto de cómo los hooks consumen daño y crítico).
- `work/js/pretty/race-replay-worker-CahiRMtz.js` — copia de los hooks usada en la verificación de carreras (mismos parámetros).

## 14. Gaps / no verificado

- **Semántica exacta de `Mm`**: los valores están leídos (A) pero no se verificó numéricamente qué parámetro final producen en cada uno de los 7 hooks (B). El caso fire/lightning con tabla de Mastery (`damage *= n`) está leído (A) pero su interacción con `Mm[x].mastery[n]` no se ejecutó (B).
- **Parámetros sin uso confirmado**: `blades.huntTurns` (2), `spirits.volleyFar` (150), `spirits.volleyNear` (140), `spirits.volleyShift` (0.3), `spirits.volleyPierce` (0.25), `poison.duelChance` (¿convive con `delirium`?), `frost.sealThreshold`/`heirThreshold` (¿umbrales o etiquetas?), `fire.groundShare` (fracción exacta del daño) — **C/D**.
- **Distribución de escuela en ítems generados**: se conoce `chance 0.4` y los counts por rareza, pero no si la escuela se sortea uniforme entre las 7 (no se halló la función de selección) — **C**.
- **Interacción de afijos con `bonuses`**: el mapa `param→cap` está leído (A), pero no se verificó el orden exacto de aplicación de `bonuses` respecto del escalado por piezas (B).
- **Nombres de escuela en UI de armas**: «Sword» del material de marketing corresponde a `blades`; no existe id `sword` (A) — se deja constancia para no confundir con un arma concreta.
- **Sonidos/VFX por escuela**: ids relevados, inventario completo no verificado (B).
