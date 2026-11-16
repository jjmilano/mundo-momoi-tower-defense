# 02 — Loop de combate, mundo, enemigos y asedios

**Alcance.** Modelo completo del combate de *King Dies Rich* 1.8.0: mundo y arenas, estado y orden del `step`, golpe y crítico, daño entrante y mitigación, vida/muerte/drops, controles y apuntado, roster completo de enemigos con stats base, IA y movimiento, spawns/oleadas/topes/élites, estructura de asedios y círculos con curvas de dificultad, jefes, velas de la capilla, eventos y modificadores, telemetría/`report`, worker de replay de carreras y quirks.

**Método.** Lectura del bundle *pretty* del juego (`work/js/pretty/main-CCS9BKh0.js`, 53.978 líneas) y del worker de replay (`work/js/pretty/race-replay-worker-CahiRMtz.js`), contrastando cada valor con el código (no se copian de informes sin verificar). Apoyo: `APK_REPORT.md` (research dir) y `MENU_REPORT_21.md` del workspace como línea base; los desvíos se registran en «Correcciones». Los diccionarios de idioma (`work/js/pretty/xx-*.js`) se usaron sólo para mapear IDs↔nombres.

**Certeza.** A = leído directo en código/dato; B = inferencia fuerte y consistente; C = hipótesis; D = no verificado. Fuente por defecto: `main-CCS9BKh0.js` (se abrevia `main`).

---

## 1. Mundo, trono y arenas

| Dato | Valor | Evidencia | Certeza |
|---|---|---|---|
| Mundo lógico | `960 × 540` px (`pe = Object.freeze({width:960,height:540})`) | main:1266 | A |
| Trono / rey | `J = {x:480, y:292, radius:17}` | main:1485 | A |
| Radio de la zona de combate | `standRadius: 75` en las 4 arenas | main:1272, 1290, 1308, 1326 | A |
| Oscuridad de sala | `gloom: {from:.7, to:.86}` (norma cúbica respecto del centro) | main:1276, 1294, 1312, 1330 | A |
| Imágenes de arena | `throne`, `crypt`, `warrens`, `chapel`, `forge`, `market` | main:1268-1341 y usos de `forge.png`/`market.png` en lugares de menú (main:19076-19081, 27159-27262) | A |

Las **arenas jugables son 4** (`Kn`: `throne`, `crypt`, `warrens`, `chapel`), cada una con `standRadius 75`, color de piso y `gloom` propios. `forge.png` y `market.png` son los fondos de los *places* Forge y Market dentro de la armería, no arenas de combate. `R0(id)` resuelve la arena y cae a `throne` si el id no existe (main:1342-1344). Ver «Correcciones» (§19).

**Regla de luz/oscuridad (A).** `Kh(a,e)` considera que un enemigo está «a la luz» si su centro cae dentro de `gloom.from − 0.03` de la norma cúbica normalizada respecto del centro y su borde inferior también cae dentro de `gloom.from` (main:14027-14030; norma en main:1267). Consecuencias exactas:
- `reachable(e)` devuelve `false` si el enemigo está en vuelo (`heldBy`, `rising`, `downed`, `scattered`) **o** si el modo es `dark` y `Kh` falla (main:15068-15072).
- `lit(e)` exige además estar dentro del rectángulo del mundo (main:15073-15075).
- Los enemigos «no alcanzables» no se pueden golpear ni apuntar; también se excluyen de la IA de varias escuelas (`lit`).

## 2. Estado del run y orden del `step`

`step(e)` (main:14974-15027) corta si el estado no es `running` y clampa `dt` a `[0, 0.1]` (main:14975). Orden exacto:
1. `time += dt`, `presentationTime += dt`, `report.duration`.
2. Envejecen zonas (`zones`), velas (si hay) y cadáveres/desechos.
3. `hooks.tick`, `sack` (botín), regeneración (`heal(hooks.regeneration(...)·dt, "regeneration")`), anuncio de oleada si cambió el índice.
4. `pendingSpawns`, jefe retenido (`heldBoss` vs `bossNotBefore`), `schedule` o `spawnStream`, y `called` (llamadas de pack).
5. **Cadencia de golpe** (ver §3).
6. `echoes` (golpes diferidos de `staff_echo`) → `strike(multiplier, aim, echo=true)`.
7. `updateEnemy` por enemigo vivo → IA (main:14075-14206).
8. Zonas de peligro, proyectiles, hazards, drops, `runMetrics.step`, muerte del jugador (`hp<=0 → finish(false)`), `onStep`.

| Límite | Valor | Evidencia | Certeza |
|---|---|---|---|
| `dt` máximo por paso | `0.1 s` | main:14975 | A |
| Inicio de cadencia | `attackClock = 0.1` | main:14652 | A |
| Clamps del build en la sim | `hp≥1`, `damage≥1`, `attackSpeed∈[0.2,8]`, `radius∈[18,150]` | main:14585-14593 | A |
| Límites de la ficha | `attackSpeed∈[0.25,4]`, `radius∈[18,110]`, `critChance∈[0,0.8]`, `critMultiplier≤6`, `lifesteal≤0.3`, `dodge≤0.6`, `healing≤2` | main:1090-1135 | A |

## 3. El golpe (`strike`)

Cadencia: `attackClock = max(0, attackClock − dt)` y, sólo cuando llega a 0 **y** hay objetivo válido, se ejecuta `strike()` y se recarga con `1 / (attackSpeed · hooks.attackSpeedMultiplier)` (main:15006-15010). El objetivo válido es: algún enemigo vivo y `reachable` con `dist(enemigo, aim) ≤ build.radius + enemigo.radius`, **o** alguna vela encendida dentro de `build.radius + 9` (main:15008-15009; radio de vela en main:13179-13180).

`strike(multiplier=1, aim, echo=false)` (main:15029-15063):
- **Objetivos**: TODOS los enemigos vivos, alcanzables y dentro de `radius + enemy.radius`, ordenados por distancia al aim (main:15030). No hay falloff ni límite de objetivos.
- **Velas**: si hay velas en el salón, las velas alcanzables se apagan primero (`Ed`) y los enemigos «protegidos» (`shielded`) se resuelven pagando vela en vez de recibir daño (main:15031-15034, 15051-15055).
- **Crítico**: una sola tirada por golpe, `procRng() < clamp(critChance, 0, 0.8)`, sólo si hay al menos un objetivo y no es echo (main:15036). El `rollCrit` de los hooks puede alterarla (main:15038).
- **Daño base**: `build.damage · multiplier · (crítico ? critMultiplier : 1)` (main:15049). Por objetivo se multiplica además por `hooks.hitMultiplier` (main:15058) y, dentro de `hit`, por `damageMultiplier` (main:15100).
- **Contabilidad**: sólo los golpes no-echo incrementan `attackCount`, `report.swings`, `report.crits` y `runMetrics.strike` (main:15039-15042).
- **Lifesteal**: `heal(damageReal · lifesteal, "lifesteal")` por objetivo golpeado (main:15060).
- **Ganchos**: `afterHit` por objetivo y, si hubo objetivos, `crit` (si crítico) + `afterStrike` (main:15060-15062). Los echo no disparan ninguno y no pueden critear (main:15036-15037, 15058-15062).

`hit(enemy, amount, source, {critical, exact, from, showNumber})` (main:15093-15120) es el embudo de todo el daño **a enemigos**: filtra muertos/alcanzables, resuelve velas, aplica `damageMultiplier`, el `courage.ground.taken` del portador de estandarte (main:15101-15102), resta vida, registra `damageDealt`/`bySource`, emite texto de daño (crítico siempre; normal al 13 % y en jefes) y en `hp≤0` llama a `kill(enemy, source, {power, from, over})` con `power = round(min(10, amount/maxHp)·100)/100` y `over = amount − dañoAplicado` (main:15103-15118). Devuelve el daño **real** (para lifesteal, `spirit_rain`, `healOnKill`).

`thickest(radius, exclude)` devuelve el enemigo más «rodeado» (máximo de enemigos a ≤ radius) y más cercano al trono; lo usa `over_speed` para elegir dónde repetir golpes (main:15076-15088).

## 4. Daño entrante y mitigación (`incoming`)

Orden exacto (main:15450-15484):
1. Corta si el estado no es `running`, `hp≤0`, `time < guardUntil` (invulnerabilidad de revive) o `amount≤0`.
2. **Hooks** `incomingMultiplier` (puede anular el golpe: `front_guard` reduce, `iron_wave` puede devolver 0 por piedra) (main:15453).
3. **Esquiva**: `dodgeChance>0 && procRng() < clamp(dodge,0,1)` → texto «DODGE», sonido y 0 daño (main:15454-15459).
4. **Bloqueos** de hooks (`hooks.blocks`) → `spared` y 0 daño (main:15462).
5. **`through`**: el daño se divide por `through` antes de armadura (`n = e/through`; `front_guard` lo incrementa) (main:15460-15461).
6. **Armadura**: `dmgFinal = e · 50 / (50 + max(0, armor))` (main:15463). El excedente respecto de `through` alimenta `spared` (main:15464) — es la vía de acumulación del escudo de rebote.
7. Resta de vida, marca `struckKing` en el atacante (para el feat «jefe sin tocar»), `lastHurt`, `recordIncoming` por nombre de atacante, efecto/sonido, y hooks `lethal` (si muere) o `hurt` (main:15465-15483).

La armadura **no** interviene en el daño que el rey hace a enemigos: es sólo defensa del jugador. `H$` (main:15114) gestiona el `hit` y la fragmentación de escudos enemigos cuando el código de escuela lo requiere.

## 5. Vida, curación y muerte

- **Curación**: `heal(amount, source)` aplica `min(hpMax − hp, amount · (1 + max(0, healing)))`, suma a `report.healing` y muestra texto para curas >2 fuera de regeneración (main:15491-15504).
- **Regeneración**: `hooks.regeneration(this, build.regen) · dt` cada paso (main:14985); el hook `crowd_regen` añade +3/s con ≥3 enemigos a <115 px (main:2949-2959). `siege_mend` devuelve el 25 % del daño recibido repartido en 4 s (main:2961-2982).
- **Muerte del jugador**: `hp≤0` → `finish(false, mode.messages.deathReason)` al final del paso (main:15026). Estados: `ready → running → down → finished`; `down` permite ofrecer revive (`onDown`/`revive`); al revivir se fija `guardUntil = time + t` y `hp = max(1, hpMax·e)` (main:15590).
- **Muerte de enemigo**: `kill()` (main:15124-15200) marca `dead`, corta ataque, dispara `deathSpawn`, rompe velas (`keptByCandles` → apaga todas), cuenta kills (los `extra` no cuentan), registra `killEvents`, resuelve pack/`bereft` y jefes, y encola el cuerpo.

| Drop / loot | Valor | Evidencia | Certeza |
|---|---|---|---|
| Radio de recogida | `< 14 px` el drop va directo al rey | main:15446 | A |
| Atracción del loot | velocidad `Hh.speed` + ganancia por `flight` | main:15445-15446 | A |
| Vida del cadáver | `0.25 s` de fundido antes de purgarse | main:15024 (patrón `deathLife`) | B |

## 6. Controles y apuntado

| Dato | Valor | Evidencia | Certeza |
|---|---|---|---|
| Modos de apuntado | `["drag","touch"]` (default `drag`) | `APK_REPORT.md` + `kdr-device-v1` | A |
| Sensibilidad | `aimSensitivity` en `kdr-device-v1` | `APK_REPORT.md` | A |
| `aim` por defecto | posición del rey `(480,292)` | main:1485, `aim` inicial | A |
| Clamp de la mira | `x∈[18,942]`, `y∈[28,518]` | `APK_REPORT.md` (constantes de `strike`) | B |
| El golpe no requiere soltar | el `attackClock` sólo espera objetivo en el círculo | main:15006-15010 | A |

El apuntado es **posicional**: el `aim` es un punto del mundo; el golpe barre un círculo de radio `build.radius` alrededor de ese punto, sin dirección. Por eso `m5` (`staff_center`) añade daño dentro del círculo central y `aimRings` dibuja el círculo interno (0.38×). Los modos `drag`/`touch` sólo cambian cómo se traduce el gesto a `aim` (A para los ids, B para la equivalencia exacta).

## 7. Roster completo de enemigos (24)

Tabla base (hp/damage/speed/radius/cooldown/rol; `unlock` = escalón de desbloqueo; `cd` en segundos). Datos: main:4600-5019 (definiciones `ed` de enemigos y overrides `Eb`); power escalado en §11-12.

| # | id | Nombre | Rol | HP | Daño | Vel | Radio | Cd | Movimiento / rasgo |
|---|---|---|---|---|---|---|---|---|---|
| 1 | `skeleton` | Skeleton | melee | 25 | 6 | 28 | 11 | 1.4 | stopOffset −2 |
| 2 | `zombie` | Zombie | tank | 60 | 9 | 15 | 15 | 1.4 | stopOffset −2 |
| 3 | `bat` | Bat | swarm | 14 | 4 | 50 | 8 | 0.95 | vuela 8, wobble .45/freq 5 |
| 4 | `archer` | Bone Archer | ranged | 24 | 8 | 22 | 11 | 1.4 | preferred 150 |
| 5 | `bone_archer` | Bone Archer | ranged | 26 | 8 | 22 | 11 | 1.4 | preferred 195, spread 18, flatten .7, orbit .7 |
| 6 | `ghoul` | Ghoul | charger | 27 | 8 | 42 | 12 | 1.4 | carga 65–220 |
| 7 | `ghoul_brute` | Ghoul | charger | 90 | 13 | 38 | 20 | 1.6 | heavy; al morir suelta 4 ratas (6 élite) |
| 8 | `rat` | Crypt Rat | swarm | 9 | 3 | 62 | 8 | 0.95 | wobble .3/freq 6 |
| 9 | `revenant` | Bone Giant | knight | 95 | 15 | 21 | 16 | 1.4 | cleave 48 |
| 10 | `shaman` | Grave Shaman | support | 130 | 0 | 22 | 14 | 6 | máximo 2; canta `war_chant` |
| 11 | `spitter` | Spitter | artillery | 190 | 54 | 9 | 20 | 2.4 | heavy; burrow; máximo 2 |
| 12 | `candle_ghost` | Ghost | swarm | 16 | 7 | 78 | 9 | 1.2 | refugio en vela |
| 13 | `bell` | Living Bell | tank | 200 | 15 | 12 | 22 | 2.6 | nunca élite; tañe y suelta ghosts; máximo 3 |
| 14 | `candle_bearer` | Candle Bearer | support | 110 | 0 | 30 | 14 | 9 | nunca élite; enciende velas; máximo 2 |
| 15 | `mourner` | The Mourner | prowler | 400 | 14 | 24 | 24 | 3.4 | vuela 6, keptByCandles, oro ×8 |
| 16 | `marauder` | Grave Marauder | runner | 30 | 0 | 78 | 12 | 1 | cruza el mundo; oro ×10 + cofre |
| 17 | `fallen` | Wretch | melee | 27 | 14 | 56 | 8 | 1.1 | lanzable, pánico, llega ×3 |
| 18 | `fallen_shaman` | Drum Shaman | support | 130 | 0 | 22 | 14 | 2.6 | reza a 250 px para levantar cuerpos; máximo 3 |
| 19 | `fallen_leader` | Banner Wretch | melee | 120 | 12 | 26 | 13 | 1.5 | courage (radio 240) |
| 20 | `fallen_brute` | Hurler | melee | 400 | 20 | 14 | 22 | 2 | heavy; arroja wretches |
| 21 | `great_shaman` | The Great Shaman | melee/jefe | 2600 | 18 | 16 | 24 | 2 | revive ×1, `mass_raise` |
| 22 | `shaman_litter` | The Great Shaman (entrada) | support/jefe | 1700 | 0 | 60 | 38 | 2.5 | `war_drum`, transición a 21 |
| 23 | `ghoul_mane` | Maned Ghoul | prowler | 240 | 6 | 44 | 26 | 0.8 | heavy; pounce/rake |
| 24 | `ghoul_chain` | Chained Ghoul | prowler | 560 | 10 | 30 | 30 | 1.2 | heavy; pounce/rake; llama ratas por umbrales |

Rasgos por enemigo (valores exactos en `work/out/data_gameplay.json → enemies`): `spitter.burrow` (`near 165`, `far 215`, `rise 1.06`, `duck 0.5`, `under 2.6–4 s`, `flinch 25 %`, `toll 34 %`, `apart 1.3`, `burst {at 6 %, radius 170, heavyDamage .5, bossDamage .04}`); `candle_ghost.refuge` (`speed 760`, `rest 1`, 2 huidas, luego `rush` +60 % 4 s); `bell.knell` (radio 250, stun 1.5/0.5, suelta `candle_ghost`); `marauder.movement.traverse` (escala 3, `berth 190`, `above .86`, weave 32/150+30/400) y `rewards {gold ×10, chest}`; `fallen.body` (cadáver 10 s, máx 30, techo 120, `raisedHp .5`); `fallen.panic` (radio 110, 0.7 s, ×1.5 velocidad, giro 60°, recovery 6); `fallen_leader.courage` (radio 240, `panic 1.4`, estandarte 6 s, `ground.taken .5`); `fallen_brute.hurl` (conjura `fallen`, golpe ×4, intervalo 5 s, vuelo 0.6 s); `great_shaman.revive` (`delay 1.5`, `times 1`, `anger {speed ×1.4, cooldown ×0.75, special +10}`), `special mass_raise` (`windup 2.6`, radio 1000, cada 14 s); `shaman_litter.transition` (4 cuerpos, `delay .23`, `flight .7`, `landing 110`, `stun 2.5`).

## 8. IA y movimiento

`updateEnemy → pI(a,e,dt)` (main:14075-14206). Orden funcional:
1. **Interrupciones**: si hay `freeze`/`stun`, se corta `hurl` y el ataque en curso (`statusInterrupt`); la resolución de estado (`dI`) decrementa duraciones (`hit`, `stun`, `freeze`, `chillTime`, `shockTime`, `darkStun`, `shieldBroken`, `warded`, `panicRecovery`) y aplica el tick de burn (0.5 s, daño = `burn.damage · 0.5`).
2. **Caído/revive** (`downed`): temporizador de revive; al terminar vuelve con vida completa, `rising`, y sube a cada cadáver del suelo; aplica `anger` (velocidad) y modificadores `fury`/`haste` si la definición los tiene.
3. **Estados físicos**: trayectorias de lanzado (`scattered`), `heldBy`, `rising`, `landingStun`; `Wu` empuja al enemigo fuera de `standRadius` (no puede quedar sobre el trono).
4. **Huida a vela** del ghost (`flight`), y corte si no es `reachable` (oscuridad) o está congelado/aturdido.
5. **Pánico** (si `panicRecovery`), **enterramiento** del spitter (`rI`), **travesía** del marauder (waypoints + `escape()` al final = escapado).
6. **Timers**: `cooldown` (× `fury`) y `specialClock` (× `haste`) bajan; estados `airborne/recovering/awed/engaged`.
7. **Llamadas por umbral de vida** (`calls`): telegrafía un «howl» la primera vez por umbral (p. ej. `ghoul_chain` 75/50/25 %).
8. **Ataque**: si hay ataque pendiente se descuenta `remaining`; al llegar a 0 se ejecuta `resolveAttack` y se resetea `cooldown`; el hurl del `fallen_brute` se gestiona aparte.
9. **Especial**: cuando `specialClock≤0` (algunos exigen cercanía `own`).
10. **Elección de ataque** (`uI`, main:14031-14041): descarta `alternate` si el pack ya saltó, `unlit` sin velas apagadas, `raise` sin cadáveres, `requiresReady` con cooldown >0, `after` si repite el último tipo, `special` con clock >0; y filtra por `reach`/`min`/`max` de distancia.
11. **Movimiento** (main:14150-14206): radio preferido `preferred ?? standRadius + radius + 7`; `flatten` aplana la elipse en Y (÷ `g`); `spread` desfasa la oscilación entre enemigos; `minimum` impide acercarse demasiado; `lit` exige luz; `avoidAim` rodea el círculo para no quedar bajo la mira; `retreat` se aleja si está demasiado cerca; `orbit` gira alrededor del trono; `ahead` orienta la marcha; `wobble·sin(age·frequency + phase)` desvía el rumbo.
12. **Separación suave** (main:14198-14204): para `id % 3 == floor(time·30) % 3`, los enemigos a <28 px en X/Y se repelen con fuerza `min(30, r1+r2)·0.7`. **No hay boids completos**: la reacción es local y por turnos. (Corrige el gap de `APK_REPORT.md`.)

## 9. Ataques enemigos (tabla `gr`)

Multiplicador sobre el daño del enemigo y parámetros de ejecución (main:12947-13002 y definiciones de ataque en las clases):

| Ataque | Mult | Extras | Interrupción |
|---|---|---|---|
| `melee` | 1.0 | alcance 29 | — |
| `cleave` | 1.4 | radio 48 (bone giant / jefe) | — |
| `arrow` | 0.8 | velocidad 155, vida 4, radio 5 | — |
| `charge` | 1.35 | vida 0.36, windup .85, radio +14, resetSpecial 5 | — |
| `pounce` | 1.6 | vida .42, recover .34, radio +16/+18, alternate | `fraction .03`, cd 1.2, stun .9 |
| `rake` | 0.8 | recover .32, sólo tras pounce | — |
| `howl` | 0 | radio 120 | — |
| `toll` | 1.7 | radio 40 | — |
| `tear` | 1.0 | velocidad 120, vida 4, radio 6, max 260 | — |
| `spit` | 1.0 | velocidad 190, vida 3, radio 9, `ripe .5` | revienta (ver §7) |
| `shriek` | 1.35 | radio 105; telegrafía | `fraction .08`, cd 1.5 |
| `chant` | — | `war_chant` 5 s: +40 % velocidad, +25 % daño | — |
| `war_drum` | — | radio 1200, `war_chant` 2 s | — |
| `raise` | — | 6 haces, radio 250 (levantar cuerpos) | `fraction .3`, cd 2.6 |
| `mass_raise` | — | radio 1000 | no interrumpible |
| `rite` | — | 1 vela, desde (0,−64) | — |
| `kindle` | — | desde (26,−22), enciende vela | `fraction .2`, cd 4 |

**Proyectiles** (`vI`, main:14561-14600): impacto por distancia punto‑segmento contra `enemigo.radius + proyectil.radius`; respetan `pierce`; se descartan al salir del mundo con margen ±30 px. **Hazards** (`AI`, main:14552-14560): tick cada 0.5 s con mitad de daño; los hostiles dañan al rey si `dist < radius + 17`, los no hostiles dañan enemigos.

## 10. Spawns, oleadas y topes

| Parámetro | Valor | Evidencia | Certeza |
|---|---|---|---|
| Bordes de aparición | x 8/952 o 35–890; y 22/530 o 35–505 (4 bordes aleatorios) | main:14781-14784 | A |
| Empuje de entrada (asedio) | `entry = [76,76,56,96]`; `entryBoss = [92,92,64,100]` (fuera de pantalla) | main:5672-5674 | A |
| Rechazo de spawn | si vivos ≥ `enemyLimit` (salvo corpse/boss/revival) o la clase llegó a `maxAlive·Vo()` o `arrivalsCap` | main:14776-14799 | A |
| `arrivalCount` / `crowd` | emiten copias `extra: true` (no cuentan kill) con patrón 0.618034 | main:5622-5657 | A |
| Topes | `fallen {maxAlive 45, crowdCap, arrivalsCap 180, totalAlive 250}`; `shaman 2`; `fallen_shaman 3`; `spitter 2`; `bell 3`; `candle_bearer 2`; ratas por muerte ≤40 | main:5378+, main:4600-5019 | A |
| Ciclo de oleada | `interval 30 s`, `pause 2 s`, `gap .4 s`, `firstScale .6`, `growth .1`, salt `2002876005` | main:4789-4792 | A |
| Escala de conteo | `round(count · min(1, .6 + .1·waveIndex))` | main:4792 | A |
| Refuerzos por sala | crypt `spitter` a 70 s cada 16; chapel `candle_bearer` a 70 s cada 12; warrens `fallen_shaman` a 10 s cada 10; marauder 30–45 s luego 60–90 | main:4800-5020 | A |

`IS(t)` devuelve `{index: floor(t/30), start, end, title}`; durante los primeros 2 s de cada bloque la horda «pausa» (main:4800-4816). `_S` genera la oleada según `pattern`: `ring` reparte en círculo desde 2π, `side` en línea, `pack` agrupado; `leader` se coloca al frente si la definición lo pide. `ES` inserta oleadas en la línea temporal respetando `preserve/unpaused/boss`. La progresión de tipos del laboratorio (`AS`/`cx`, main:4733-4757) habilita zombies a 12 s, bats a 25 s, archers a 45 s, ghouls a 60 s y revenant como jefe cada 45 s; el intervalo entre spawns baja como `max(.9, 3.5/(1+t/90))`.

## 11. Élites

| Parámetro | Valor | Evidencia | Certeza |
|---|---|---|---|
| HP / daño / velocidad / oro | ×4 / ×1.5 / ×0.9 / ×5 | main:4771-4788 | A |
| Máximo simultáneo | 3 | main:4771-4788 | A |
| Primera aparición | 45 s, clase `skeleton` | main:4771-4788 | A |
| Probabilidad | 3 % → 10 % interpolado hasta 180 s | main:4779-4787 | A |
| Salt | `5366142` | main:4771-4788 | A |

Un élite que cae suelta moneda grande y efecto `pickup` (main:15180-15184); no cambia el comportamiento de IA (`elite` sólo afecta stats, oro y telemetría).

## 12. Asedios y círculos (ladder)

`Yf(step)` (main:281-321) construye un escalón a partir del **step global**:
- `place = step % 4` (índice de sala: throne/crypt/chapel/warrens según `halls`), `circle = floor(step / 4)`.
- `n = Ff(circle, 3) = 1 + (circle − 1)/3`.
- Poder: `hall.power × deep[sala] × first[sala] × Pr(oi.power, oi.calm, n) × entry[sala]`. `oi = {power:{hp 1.95, damage 1.4}, gold 2, calm:{after 6, hp 1.3, damage 1.12, gold 1.15, ease .7}, runUp 90, crowd:{perCircle 1, max 6}}` (main:172-188).
  - `deep` (por círculo): hp 4.9/4/3.6/3.4 (throne, crypt, chapel, warrens), damage 2.9/2.3/1.9/1.15, con crecimiento por círculo (`growth {hp 2, boss .9}` en throne, etc.).
  - `first` (primer círculo de cada sala): hp 1/1/3.5/2, damage .9/1/1/1.27, boss 1/2.1/1.8857/3, gold 1.8/2.1/1.4143/1.4.
  - `entry` (asedio): damage multiplicado por .25/.45/.3/.5.
- `Pr(a,e,t)` = `a^min(t,5)` y, pasados 6 pasos, interpola hacia el valor de calma con ease .7 (main:250-280).
- **Jefes**: `boss = deep.boss × hall.boss × first.boss`. `Lh = {first:90, every:70, rest:45}` (main:189): primer jefe a 90 s, luego cada 70 s, y 45 s de descanso al cambiar de sala (`bossNotBefore`).
- **Multitud**: `crowd = min(6, 1 + 1·floor(n))` (main:172-188) — `Vo()` la consulta sólo si el modo tiene `crowd` (main:1175).
- **Títulos**: `circle>0` → «CIRCLE <romano>» o «<sala> <romano>»; salas con `opensAround` 0/95/185/255 y `leadIn` 0/40/45/45 (main:5812-5843). `Yf` también calcula `beginsAt` (main:303-304).
- **Tabla absoluta `bx`**: existe una tabla de balance con `from:4` y 56 filas (4 salas × 14 círculos) con `boss` decreciente (0.6667 / 0.5 / 0.4 / 0.3333 por tramo) y multiplicador `tail` por vuelta (`hp 1.111`, `damage 1.176`, `gold 1.19`). El juego real la usa para los primeros 14 círculos; las potencias de arriba son el respaldo (A estructura; B valores de fila — no se enumeran aquí).

Salas (main:5800-5950): `throne` sin título/subtítulo ni jefe propio; `crypt` («The floor gives way to the graves below», jefe `ghoul_mane`, poder hp 1.25/dmg 1.12); `chapel` («Candles burn where no one prays», jefe `mourner`, velas, hp 1.55/dmg 1.25); `warrens` («Drums answer from below», jefe `shaman_litter`, `clearBossId great_shaman`, soporte `fallen_shaman`, `pay 1.97`, hp 1.9/dmg 1.35).

## 13. Jefes

| id (pack) | Nombre | Base | HP | Daño | Vel | Radio | Cd | Especial |
|---|---|---|---|---|---|---|---|---|
| `bone_king` | Bone Giant | `revenant` | 520 | 8 | 18 | 29 | 1.7 | `shriek` (windup 1.8, radio 105, first 4 s, cada 5.5 s) |
| `pack_leaders` (A) | THE PACK LEADERS | `ghoul_mane` | 1200 | 6 | 44 | 26 | 0.8 | `firstSpecial 9`; pareja `ghoul_chain`; `bereft` si muere el otro |
| `pack_leaders` (B) | THE PACK LEADERS | `ghoul_chain` | 2800 | 10 | 30 | 30 | 1.2 | `firstSpecial 11.5`; llama ratas a 75/50/25 % |
| `mourner` | THE MOURNER | propio | 2000 | 14 | 24 | 24 | 3.4 | `rite` (velas), `tear`; `keptByCandles`; llamadas de `bell` a 66/33 % |
| `great_shaman` | The Great Shaman | `great_shaman` | 2600 | 18 | 16 | 24 | 2 | revive ×1; `mass_raise` |
| `shaman_litter` | The Great Shaman (entrada) | `shaman_litter` | 1700 | 0 | 60 | 38 | 2.5 | `war_drum` (radio 1200), transición a `great_shaman` |

Los jefes usan `bossHUD` (p. ej. «BONE GIANT»), `specialHealthMult 1.3`, `specialGold 8`, sonidos propios (`hy`) y tipo de cadáver (`O$`: heap/thrown/wisps). Al morir: `report.bossKilled`, `bossKillNumbers`, feat «boss untouched» / «by a hair», ruptura del asedio y avance de sala (`enterHall(beganIn + bossKills)`) con `bossNotBefore = time + rest` (main:15163-15178). `pack_leaders` aplica `bereft` al superviviente (+25 % velocidad/daño, haste ×1.6) cuando cae su pareja.

## 14. Velas de la capilla

| Parámetro | Valor | Evidencia | Certeza |
|---|---|---|---|
| Sólo en capilla | sí (`candles: true`) | main:5825-5826 | A |
| Vela | `{light:70, kindle:.6, fade:.4}` | main:13179-13180 | A |
| Reglas de golpe | radio 9; `pays ["strike","echo","spirit","spirit_answer"]`; `wardEvery .25`; `wardFlash .2`; chispa `speed 420`, `least .35`, `most 1` | main:13181-13185 | A |
| 12 posiciones | relativas al rey: (0,−104), (±116,−65), (±144,23), (±64,94), (−262,−92), (262,−92), (±286,74), (0,142) | main:13186-13200 | A |
| Encendidas | primer círculo: índices [1,3,4,6,7,10]; luego [1,4,7,10] | main:13186-13200 | B |

**Mecánica (A).** `T$` instancia las velas del salón y apaga las que no están en `lit`. `Z0` enciende una vela apagada (catch = `min(most, max(least, dist/speed))` o `kindle` fijo); `Ed` la apaga y suma `candlesSnuffed`. `L$`/`Hv` declaran «protegido» (`warded`) a un enemigo si hay una vela encendida dentro de su `light`; con `keptByCandles` (mourner) basta que quede **alguna** vela encendida. `fy` = vela encendida más cercana; `tp`/`gy` emiten el efecto y **pagan**: el golpe contra un protegido apaga una vela (`candlesPaid`, `candlesPaidBy`) en vez de hacer daño. `my` resuelve la huida del ghost hacia la vela (le baja la vida a `max(.05, 1 − 1/3·fled)`, vuela, descansa 1 s, 2 huidas y luego `rush` +60 % 4 s). `z$` avanza el encendido (`lighting → burning`). Al morir el `mourner`/`keptByCandles`, `C$` apaga todas.

## 15. Eventos y modificadores

- **Oleadas**: las 4 plantillas base («ENCIRCLEMENT», «THE MARCHING DEAD», «NIGHT SWARM», «BONE VOLLEY») y variantes por sala (rats, ghosts, horde, wretches, dark wings); cada una con `title/subtitle` y anuncio de 3 s (`waveAnnouncement`) — main:4800-5020, 14986-14987.
- **Modificadores de enemigo** (`applyEnemyModifier`, main:15515-15540): buffs temporizados con `id`, `expiresAt` y multiplicadores `speedMultiplier`/`damageMultiplier`. Los usados: `war_chant` (chant 5 s / war_drum 2 s; +40 % vel, +25 % daño con marcador «EMPOWERED») y `bereft` (pack leader huérfano). `buff(t)` multiplica por `[t]Multiplier` sumados (main:15535).
- **Courage** (`fallen_leader`): estandarte 6 s, radio 240, `panic 1.4`; el suelo bajo el aura reduce el daño de golpes (`ground.taken .5`, main:15102).
- **Pánico**: al morir un líder/cadáver cercano, wretches huyen 0.7 s a ×1.5 velocidad (main:4600-5019).
- **Llamadas/enrage**: umbrales de vida de `ghoul_chain` y `mourner` (tabla §13).
- **Transiciones**: muerte de `shaman_litter` → 4 cuerpos vuelan y se fusionan en `great_shaman` (stun 2.5, `wreck` 8 s).
- **Sin eventos de temporada/globales**: no se halló un sistema de modificadores de run (clima, mutadores) más allá de las oleadas, los soportes por sala y el ladder. (Certeza B.)

## 16. Telemetría y `report`

`A$` (main:12836-12946) mantiene `runMetrics`: muestras cada 2 s (máx 900) con `targetsHit`, `firstStrikeAt`, `firstLootAt`, `longestStrikeGap`, `peakAlive`, `readyWithoutAimSeconds` (golpe listo sin objetivo en el círculo), `emptySeconds`, en ventana `first30` y `entire`. El `report` incluye: `id, night, victory, duration, kills, eliteKills, reachedStage, killedBy, chests, killEvents, gold, items, damageDealt, damageTaken, healing, bySource, incomingBySource, reason, bossKilled, bossKills, bossKillNumbers, endless, school, trial, trialLabel, buildId, swings, crits, storms, retaliations, hpLeft, hpMax, enemyCount, maraudersCaught, maraudersEscaped, candlesSnuffed, candlesPaid, revives, itemsByRarity, itemsBySource, rarityCaps, ancientFinds, bossPhases, extras`. `$$.top` devuelve las fuentes máximas de daño recibido en los últimos segundos → `killedBy`. Snapshot v1 (build completo + efectos + métricas) para comparar builds (main:12836-12946).

## 17. Worker de replay de carreras

- Se instancia `new Worker("/bundle/race-replay-worker-CahiRMtz.js", {type:"module"})` (main:15905); protocolo `postMessage({record, ticket, receivedAt})` → `{ok:true, result}` o `{ok:false, message}`; el worker se termina tras la respuesta y si falla el arranque se devuelve `null` (main:15899-15918).
- El worker contiene **copia completa de la simulación y de los 7 hooks** y re-simula la carrera de forma determinista.
- Validaciones (worker:10099-10171): permit del servidor (`seed`, `circle`, `tryId`, semana canónica de 7 días desplazada −3 días), rey reconstruido desde el loadout con **exactamente** los mismos números, ítems forjados canónicos (base/rarity/bonuses dentro de rango, `itemSchema 1`), equipo coherente (slots, equipados existentes, nada sin equipar), trono ≤5 gemas con sockets desbloqueados, `kingStone` sólo con cofre, y ventana de envío: si el último input es `bell`, `receivedAt` dentro de la semana + 10 min y `step·1000 ≤ 120·(finDeSemana − issuedAt)`; si no hay `bell` y la semana cerró, «expiró». Falla si la carrera supera 60 minutos de pasos.
- Implicación de diseño: el servidor no confía en el cliente; el cliente manda un récord reproducible y el worker verifica que el resultado sea alcanzable (anti-cheat de carrera).

## 18. Quirks y rarezas relevantes

1. **`retreat` no es «huir»**: es un alejamiento táctico cuando el enemigo está demasiado cerca del trono; se combina con `orbit` (ghouls/jefes giran alrededor del rey).
2. **El golpe golpea a todos los del círculo**, sin prioridad ni límite; el orden sólo afecta a efectos/velas (main:15030).
3. **Los críticos se tiran una vez por golpe**, no por objetivo: un crítico daña crítico a todo el círculo (main:15036, 15049).
4. **El burn también golpea enemigos con `lit`/`reachable`**: si el enemigo huye a la oscuridad, el tick se saltea (hook fire, tick).
5. **La armadura nunca reduce el daño que el rey inflige**, sólo el recibido; los enemigos no tienen armadura propia (A).
6. **`playRng` vs `procRng`**: la simulación usa RNG de proceso determinista (semilla por run) y un RNG visual separado para partículas/textos; por eso los replays coinciden (B).
7. **`pile` de cadáveres**: los cuerpos son entidades de 10 s (máx 30, techo 120) que alimentan `raise`/`mass_raise`; al morir el shaman se limpian (A, main:4600-5019).
8. **El `spitter` no muere por daño normal si no se lo interrumpe bien**: si recibe un golpe estando «ripe» explota (daño masivo) y si sólo lo rozan se entierra y se cura el toll (`hp` topado) (A, main:13857-13878).
9. **El `marauder` no ataca**: su objetivo es cruzar el mundo para que lo mates antes de que escape (oro ×10 + cofre) (A).
10. **`great_shaman` revive una vez con `mass_raise`**: todo el daño de área posterior a la resurrección es contra cuerpos levantados (A).
11. **Modo `dark`**: la oscuridad es una restricción de *reachability*, no un debuff visual; un enemigo fuera de luz es inmune y no puede ser apuntado (A).

## 19. Correcciones a los informes previos

| Afirmación previa | Lo que muestra el código | Certeza |
|---|---|---|
| «6 arenas» | Hay 6 imágenes de arena, pero **4 arenas jugables** (`throne/crypt/warrens/chapel`); `forge.png` y `market.png` son fondos de lugares del menú | A |
| «separación/boids no hallada» (`APK_REPORT.md`) | Hay separación **local y periódica** (cada 3 frames por `id`) con fuerza `min(30, r1+r2)·0.7` a <28 px (main:14198-14204) | A |
| «`attackClock` clamp 0,2–8» | El clamp 0.2–8 es del **stat `attackSpeed` del build** (main:14585-14593); la cadencia resultante (`1/attackSpeed`) puede bajar de 0.2 s porque no se clampa | A |
| «armadura entrante `50/(50+armor)`» | Correcto, pero el orden real es `incomingMultiplier → dodge → blocks → through → armadura` (main:15453-15464); `through` divide antes de armadura | A |
| «crítico 8 %» | Correcto como base; el clamp efectivo es `[0, 0.8]` (main:15036) | A |
| «élites desde 45 s, 3→10 % a 180 s» | Correcto (main:4771-4788); además HP ×4, daño ×1.5, velocidad ×0.9, oro ×5, máx 3 | A |

## 20. Evidencia

- `main-CCS9BKh0.js:1266` — `pe` (960×540). `:1268-1341` — arenas `Kn` (4), `standRadius`, `gloom`.
- `main:1485` — trono `J`. `:172-189` — `oi`, `Lh`. `:281-321` — `Yf` (ladder), `opensAround`, `beginsAt`.
- `main:1090-1135` — ficha de stats `ed` y límites. `:1140` — `Ph` (over_speed/over_reach).
- `main:14585-14593` — clamps del build. `:14652` — `attackClock` inicial.
- `main:14974-15027` — `step`. `:15029-15063` — `strike`. `:15065-15088` — `shielded`, `reachable`, `lit`, `thickest`.
- `main:15093-15120` — `hit`. `:15124-15200` — `kill` y jefes. `:15450-15484` — `incoming`. `:15491-15504` — `heal`. `:15590` — revive/invulnerabilidad.
- `main:14027-14206` — IA `pI`, luz `Kh`, `uI`, movimiento y separación. `:14552-14600` — hazards y proyectiles.
- `main:4771-4792` — élites y ciclo de oleadas. `:5378+` — `arrivalsCap`. `:5622-5674` — entradas de asedio. `:14776-14799` — `spawn` y rechazos. `:14781-14784` — bordes.
- `main:5800-5950` — salas, jefes por sala, `bossClock`. `main:12836-12946` — métricas/snapshot. `main:13179-13200` — velas.
- `main:12947-13002` — tabla de ataques `gr` y sonidos. `main:15899-15918` — worker de replay.
- `race-replay-worker-CahiRMtz.js:10099-10171` — validaciones y protocolo del replay.

## 21. Gaps / no verificado

- **Valores fila a fila de la tabla `bx`** (56 filas de 4 salas × 14 círculos): estructura A, contenido numérico no volcado (D).
- **`aimSensitivity`**: existe la clave y los modos, pero no se localizó la curva exacta de sensibilidad ni el clamp final de `aim` (C/D).
- **`maxFoundItems`/loot**: los topes exactos de drops simultáneos y auto-recogida no quedaron fijados con línea (no se halló el nombre del constante); sólo el radio 14 px de recogida (A) y la atracción (A).
- **Semilla/determinismo**: se infiere RNG determinista por run (B); no se verificó el algoritmo exacto de siembra para replays.
- **Sonidos**: mapa `cy`/`$f`/`hy` relevado pero no inventariado completo (B).
- **Balance del ladder para círculos >14**: la tabla `bx` cubre 14; más allá se usa respaldo `Pr`/`deep`, no verificado en ejecución real (D).
- **Sprites `*_armored`** (rol no verificado, heredado de APK_REPORT) siguen sin confirmar (D).
- **FPS/runtime**: no verificados (no se ejecutó el APK por reglas del briefing) (D).
