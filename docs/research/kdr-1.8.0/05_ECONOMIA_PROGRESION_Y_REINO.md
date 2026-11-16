# 05 — Economía, progresión y reino (KDR 1.8.0)

> Capítulo de la base de conocimiento de **King Dies Rich 1.8.0** (`com.outlane.kingdiesrich`), por análisis estático del APK (sin ejecutarlo). Complementa `APK_REPORT.md` y `MENU_REPORT_21.md`. Aquí: **monedas, curvas de XP, círculos y desbloqueos, los 72 nodos del reino con sus costes, mercado, forja, asedios, economía offline, dailies y economía de tienda**.
>
> **Certeza**: **A** leído en el bundle y consistente; **B** inferido con evidencia parcial; **C** hipótesis; **D** no hallado. Fuente principal: `work/js/pretty/main-CCS9BKh0.js` (abreviado `main`). Los costes calculados con fórmula se marcan **A/B** (fórmula A, aritmética B).

---

## 0. Resumen ejecutivo

- **Tres monedas duras + un ticket**: **oro** (por asedio, se gasta en mejora/reforge/mercado/taladro), **coronas** (premium, compra packs y atajos), **fragmentos** (forja de legendarios y estrellas de la Hoard) y **tickets de torneo** (race). (A)
- **El oro no se pierde al morir**: el asedio liquida a `pendingSieges` y se cobra con un botón (con opción de **duplicar**). El primer doble es gratis; luego cuesta coronas ancladas a ~**10 coronas por pago de asedio esperado**. (A)
- La **curva de ingresos** del juego es `oi` (`power.hp ×1.95`, `damage ×1.4`, `gold ×2` por círculo, con `runUp 90` y un tramo "calm" tras 6 círculos) y el **pozo de dificultad** `bx` a partir del círculo 4 (56 entradas + cola). (A)
- El **pase de temporada** es la columna de retención semanal/mensual: 30 tiers, `tierCosts` escalonados, XP = **1/min de combate + 10 por boss (5 boss + 5 sala)**, ×2 si el pase está comprado; 30 días por temporada. (A)
- El **reino** son **6 ramas y 72 nodos** con coste exponencial por profundidad (bases 15/40/90/180/400, multiplicador ×2.5 en nodos de desbloqueo), más los "más" (72→86 compras), la **corona** (600.000), el **reino** (600.000) y el **infinito** (3.000·1.1^40…). Tabla completa en §4. (A)
- **Mercado**: 4 puestos, se reengancha solo entre asedios, rareza magic 89 %/rare 11 %, precio `Rh` ≈ 75 % del precio de compra de forja o 35 % de la curva `Sd`, redondeado a 10; **oferta −50 %** cada 3–4 restocks. Gamble a precio fijo `60 + 40·(nivel−1)`. (A)
- **Forja**: mejora `+pluses` con `Sd`; reforge con `max(40·nivel, 0.7·Sd)`; legendario de la Hoard por **100 fragmentos** (70 con la oferta diaria); estrellas `D2` = 20·1.5^n (tope 5) y luego ×1.25. (A)
- **Offline**: la **tesorería** acumula **3,4 minutos de combate** de oro a la profundidad actual y tarda **10 h** en llenarse; duplicar cuesta coronas (`Mn`), adelantar 6 h cuesta `18·2^compras` coronas/día; **Interest** (s13) da `s13%` del oro guardado con tope del 25 % del pago del asedio. (A)
- **Dailies**: 20 coronas por el primer asedio del día; oferta de forja diaria; recordatorio diario opcional («one a day at most», string nativa). (A)

---

## 1. Monedas y flujos

### 1.1 Definición

`q` (`main:945-1030`), modelo (`main:10924-10931`), wallet (`main:52765-52774`).

| Moneda | Persistencia | Fuentes | Sumideros | Nota |
|---|---|---|---|---|
| **oro** | estado del save (`state.gold`) + `pendingSieges` | kills/cofres/boss, ventas, interés (s13), pilas (trofeo/hoard/fama), tesorería, race | mejora, taladro, reforge, mercado (stock y gamble), ofertas de oro? | se conserva al morir |
| **coronas** | `royal.pendingSieges`/wallet | IAP, 20/día, 5 por primer boss de sala, 2 por frame de bestiario, piggybank 20/boss, tiers gratis del pase, race, duplicar? | doblar asedio, revivir 20, duplicar tesorería, adelantar tesorería, acelerar conveniencia, desvelar decreto 30/paso, tickets | moneda premium blanda |
| **fragmentos** | wallet | 2/boss, smelt 10/ítem, 100 regalo de círculo (primer boss), tiers del pase, race, packs, tienda 600 coronas→100 | forjar legendario 100 (70 oferta), estrellas de Hoard | moneda de forja |
| **tickets** | wallet | pase (tiers gratis), crown league? | entrar al torneo | cap 3, límite 30, recarga 8 h |

- Diario de divisas: `currencyJournal 200` y `purchaseJournal 200` entradas (auditoría/anti-cheat de saldos). (A)
- El **pase "sealed"** (comprado) multiplica la XP ×2 y da la columna paid. (A)

### 1.2 Conversión oro ↔ coronas

`Mn` (`main:8411-8416`), `O6` (`main:8401-8410`).

- `coronas = ceil( oro / oroEsperadoDelAsedio(profundidad) · 10 )`, con `q.exchange.crownsPerSiege = 10`.
- `oroEsperado` se interpola entre dos anclas de `q.exchange.siegeGold`: **círculo 2** `[5369, 9971, 6638, 18154]` y **círculo 10** `[30927, 39912, 46012, 56139]` (por slot de sala), normalizado por la escalera real `sa["journey-depth"]`.
- Uso: duplicar el pago de un asedio, duplicar la tesorería, o valorar ofertas. (A)

---

## 2. Curvas de poder y XP

### 2.1 Curva de ingresos `oi`

`oi` (`main:172-199`), `Pr` (`main:224-240`).

| Parámetro | Valor |
|---|---|
| `power.hp` por círculo | ×1.95 |
| `power.damage` por círculo | ×1.40 |
| `gold` por círculo | ×2.00 |
| `runUp` | 90 s (rampa inicial) |
| `calm` | tras 6 círculos: hp ×1.30, dmg ×1.12, oro ×1.15, `ease 0.7` |
| `crowd` | +1 por círculo, máx 6 |

- El "calm" existe para que el jugador pueda *farmear* sin que la curva explote linealmente: la dificultad efectiva se suaviza un 30 %. (A/B)
- `Ff(círculo, 3) = 1 + (círculo−1)/3` se usa para el easing de daño en los primeros círculos (`a5`, `I0`). (A)
- Los asedios escalan **por paso de escalera**, no por círculo puro: `Yf(step)` (`main:281-330`) interpola 4 salas por círculo y aplica multiplicadores por sala. (A)

### 2.2 Escalera y salas

`of` (`main:5800-5845`), `qd`/`Fd`/`Dd` (`main:5846-5900`), `bx` (`main:5535-5596`).

| Sala | Título | `opensAround` | power hp/dmg | first `{hp,dmg,boss,gold}` | deep `{hp,dmg,boss,gold}` | entry |
|---|---|---|---|---|---|---|
| 1 Throne | "" | — | 1 / 0.90 | 1 / 0.9 / 1 / 1.8 | 4.9 / 2.9 / 3 | 1 / 0.25 |
| 2 Crypt | THE CRYPT | 95 | 1.25 / 1.12 | 1 / 1 / 2.1 / 2.1 | 4 / 2.3 / 2 (+`growth.boss .5`, gold 1.6) | 1 / 0.45 |
| 3 Chapel | THE CHAPEL | 185 | 1.55 / 1.25 | 3.5 / 1 / 6.6 / 3.5 | 3.6 / 1.9 / 1.5 (gold 1.5) | 1 / 0.3 |
| 4 Warrens | THE WARRENS | 255 | 1.9 / 1.35 | 2 / 1.27 / 3 / 1.4 | 3.4 / 1.15 / 2.2 (gold 1.6) | 1 / 0.5 |

- **Boss clock**: `Lh` = primer boss a los **90 s**, luego cada **70 s**, y tras un fallo se reinicia con **45 s**. (A)
- `crowd = min(6, 1 + floor(círculo))`; `Om(sala) = 1/3` en salas ≥4 (el tráfico de enemigos se reduce). (A)
- `Pg = {free 900 s, +1 %/min, máx 1}` (bonus de oro por tiempo); `zg = {free 900 s, +2 %/min, máx 0.8}`; `Nh = {desde círculo 4, mínimo 15 %, free 3, −12 % por caída, máx 1.4}` (alivio tras muertes). (A)
- **Pozo de profundidad `bx`**: desde el círculo 4, 56 entradas `[hp, dmg, oro, boss]` que crecen ~8–12 %/paso (p. ej. hp 22.7 → 4399; boss 0.333 al final) y una cola `{hp 1.111, dmg 1.176, gold 1.19}`. (A)
- Título de pantalla: círculo 0 = nombre de sala; primer slot de círculo = `CIRCLE <romano>`; resto `<sala> <romano>`. (A)

### 2.3 XP del pase

`q.pass` (`main:990-1010`), `Y6` (`main:8752-8784`), `$d` (`main:8506-8510`), `Zs`/`xn` (`main:8600-8640`).

| Parámetro | Valor |
|---|---|
| tiers | 30 |
| `xpPerTier` (nominal) | 60 |
| `tierCosts` | 0, 10, 15, 20, 25, 30, 35, 40, 45, 50, 52, 54, 56, 58, 60, 62, 64, 66, 68, 70, 72, 74, 76, 78, 80, 82, 84, 86, 88, 90 |
| XP por minuto de combate | 1 |
| XP por boss | 5 (+5 por sala => 10 por boss nuevo) |
| multiplicador pase comprado | ×2 (`sealedXp`) |
| temporada | 30 días (`seasonDays`) |
| `unveil` | 30 coronas/paso; 600 coronas si no hay pase |

- Coste acumulado del tier 30: **Σ tierCosts = 1.690 XP** (≈ 28 h de combate, o ~169 bosses nuevos, para un F2P; la mitad con el pase ×2). (A/B)
- Recompensas por tier (`vn`, `main:8641-8660`): gratis → coronas (mayoría), fragmentos (6, 12), ticket (14, 17, 21, 22, 27, 29), ítem de escuela (4, 9, 10, 19, 20, 26), perdón (24), horas de tesorería (5, 15, 25); pago → coronas, fragmentos (3, 9, 15, 18, 26), oro (2.º→29.º), gema (7, 17, 27), perdón (6, 16, 23), cabeza de rey en el 30. (A)
- `$d` arranca la temporada con la XP del tier 1 ya regalada (`Zs(freeTiers)`). (A)

---

## 3. Círculos, desbloqueos y contenido por hitos

| Hito | Desbloquea / efecto | Evidencia | Certeza |
|---|---|---|---|
| Círculo 1 (sala 2 abierta ~95) | Crypt | `main:5810` | A |
| Círculo 2 (sala 3 ~185) | Chapel | `main:5820` | A |
| Círculo 3 (sala 4 ~255) | Warrens + `great_shaman` | `main:5830` | A |
| Círculo 4 | entra el pozo `bx` y el alivio `Nh` | `main:5535` | A |
| Círculo 6 | tramo "calm" de enemigos | `main:190` | A |
| Círculo 2/3/5/10/15/20/30/50 | plaques de fama (títulos) | `main:9434-9511` | A |
| Círculo 1/3/5/7/9/14/19/29 | cabezas de rey (8) | `main:49120-49135` | A |
| Círculo 14+ | segundo plano del modo journey? | `main:4582` | C |
| Race | se abre tras un círculo (variable en `main:21182`) | `main:21182` | B |
| Moneda | 20 coronas/primer asedio del día | `main:8739` | A |
| Bestiario | 4 salas, 20 cartas, frames → 2 coronas c/u | `main:8776-8778` | A |

- Los **8 nodos de desbloqueo** del reino son la puerta real del sistema: `m1` (bolsa), `a9` (trofeo), `s9` (mercado), `s14` (estatua), `k7` (mejora), `k9` (reforge), `j7`/`j9` (engarces), `c7` (last stand) — `lS` (`main:4149`). (A)
- **Node gate de carrera**: `k11` (lock) se desbloquea con el árbol de forja; `k3`/`k4` son pasivas de loot. (A)

---

## 4. Reino: 6 ramas, 72 nodos

### 4.1 Reglas de coste

`eS` (`main:3896-3915`), `X2` (`main:4166-4179`), `cr` (`main:4180-4200`), `iS` (`main:3925-4068`), `$b` (`main:4073-4106`), `Kg` (`main:4107`).

- **Precio nivel 1** = `firstPrices[id]` si existe; si no, `depthBases[x]` donde `x` es la columna del nodo (0→15, 1→40, 2→90, 3→180, 4→400).
- **Nivel n**: `round(precioNivel1 · growth^(n−1) / 5) · 5`, con `growth` = **2.25** si el nodo tiene ≥10 niveles, **1.8** si ≥5, **2.2** en el resto. Nodos de desbloqueo (flag final) pagan `×2.5` (`unlockMultiplier`).
- **Precios especiales**: `m1 15`, `a1 25`, `j2 200`, `k7 150`, `s9 60`, `k9 750`, `s14 500` (`firstPrices`); `levelPrices`: `j7 [200,1500]`, `j9 [25000,100000]`, `j10 [6000]`.
- **Corona de rama** (nodo 10): 600.000 (`Ao.crown`); **Reino** (nodo 11, nivel 1): 600.000 y niveles siguientes `300.000·2^n`; **"más"** (7.º nivel de un nodo capado): 250.000·1.9^n; **Infinito** (`a10`/`c9`): 3.000·1.1^min(n,40)·1.02^más.
- Nodo con niveles finitos `values.length`; los infinitos (`a10`, `c9`) tienen `levels: Infinity` y bonus `+5 %/nivel` compuesto hasta 40 niveles (`Kg`). (A)

### 4.2 Tabla — Mint (9 nodos)

| id | Nombre | Col. | Requiere | Niveles (coste 1.º) | Efecto |
|---|---|---|---|---|---|
| m1 | Royal Purse | 0 | — | 1 (15) 🔓 | abre la bolsa; el rey lanza oro donde apunta |
| m2 | Heavy Coin | 1 | m1 | 3 (40/90/195) | daño del saco +10/20/30 % |
| m3 | Quick Hands | 1 | m1 | 3 (40/90/195) | saco listo 1/2/5 % antes |
| m4 | Wide Swing | 1 | m1 | 3 (40/90/195) | alcance +10/20/30 |
| m5 | Golden Buckshot | 2 | m2 | 3 (90/200/435) | +6/9/12 monedas |
| m6 | Scatter | 2 | m4 | 2 (90/426) | dispersión +25/50/75 |
| m7 | Daze | 3 | m6 | 3 (180/400/875) | aturde 0.3/0.6/0.9 s |
| m8 | Crown of the Mint | 4 | m7 | 1 (400×2.5=1.000) 🔓 | abre Second Sack |
| m9 | Second Sack | 5 | m8 | 1 (400×2.5=1.000) | segunda bolsa |

### 4.3 Tabla — Arsenal (13 nodos)

| id | Nombre | Col. | Requiere | Niveles (coste 1.º) | Efecto |
|---|---|---|---|---|---|
| a1 | Royal Armament | 0 | — | 3 (25/55/120) | daño global +15/15/10 % |
| a2 | Hunting Lodge | 1 | a1 | 3 (40/90/195) | +10/20/30 % élites |
| a3 | Siege Works | 2 | a2 | 3 (90/200/435) | +10/20/30 % bosses |
| a4 | Breach | 1 | a1 | 3 (40/90/195) | +5/10/15 % a enemigos >75 % HP |
| a5 | No Mercy | 2 | a4 | 3 (90/200/435) | +5/10/15 % a <25 % HP |
| a6 | Royal Executioner | 3 | a5 | 1 (180) 🔓 | ejecuta ≤5 % HP |
| a7 | Throne Defense | 1 | a1 | 3 (40/90/195) | +5/10/15 % cerca del trono |
| a8 | Grand Arsenal | 4 | a3, a6 | 1 (400×2.5=1.000) 🔓 | daño ×1.25 |
| a9 | Trophy Hall | 4 | a3 | 1 (400×2.5=1.000) 🔓 | frames → oro (bronce 1, plata 2, oro 3) |
| a10 | Endless Might | 4 | a8 | ∞ (400) | +5 %/nivel (compuesto 40) |
| a11 | Crown of Arms | 5 | a10 | 1 (400×2.5=1.000) 🔓 | abre banners + hacha |
| a12 | War Banners | 5 | a11 | 3 (1.000/2.250/5.060) | +5/10/15 % daño de escuela |
| a13 | Executioner's Axe | 5 | a12 | 1 (1.000) | ejecuta ≤10 % (élites 5 %) |

### 4.4 Tabla — Citadel (13 nodos)

| id | Nombre | Col. | Requiere | Niveles (coste 1.º) | Efecto |
|---|---|---|---|---|---|
| c1 | Strong Foundation | 0 | — | 3 (15/33/73) | HP máx +15/15/10 % |
| c2 | Infirmary | 1 | c1 | 3 (40/90/195) | regen +0.2/0.2/0.5 %/s |
| c5 | Emergency Aid | 2 | c2 | 1 (90) | regen ×2 bajo 30 % HP |
| c7 | Last Stand | 3 | c4,c5 | 1 (180) 🔓 | 1 golpe fatal →25 % HP + 2 s invuln |
| c8 | Spare Supplies | 4 | c7 | 3 (400/880/1.940) | cura 35/45/55 % |
| c4 | Fortifications | 1 | c1 | 3 (40/90/195) | −5/10/15 % daño de élite/boss |
| c3 | Field Medics | 1 | c1 | 3 (40/90/195) | +3/6/9 % cura al matar élite |
| c6 | Victor's Respite | 2 | c3 | 1 (90) | +50 % cura al matar boss |
| c9 | Endless Vigor | 4 | c8 | ∞ (400) | +5 %/nivel (compuesto 40) |
| c10 | Crown of Walls | 5 | c9 | 1 (1.000) 🔓 | abre second stand/iron skin/thorns |
| c11 | Second Stand | 5 | c10 | 1 (1.000) | Last Stand 2 veces |
| c12 | Iron Skin | 5 | c10 | 1 (1.000) | un golpe "glancing" cada 5 s |
| c13 | Throne Thorns | 4 | c12 | 3 (400/880/1.940) | refleja 5/10/15 % |

### 4.5 Tabla — Treasury (14 nodos)

| id | Nombre | Col. | Requiere | Niveles (coste 1.º) | Efecto |
|---|---|---|---|---|---|
| s1 | Royal Tax | 0 | — | 3 (15/33/73) | +5/5/5 % oro |
| s2 | Bounties | 1 | s1 | 3 (40/90/195) | +10/20/30 % oro de élites |
| s3 | War Trophies | 2 | s2 | 3 (90/200/435) | +15/30/45 % oro de bosses |
| s7 | Gift of the Fallen | 3 | s3 | 1 (180) 🔓 | cada boss suelta 1 ítem Rare+ extra |
| s4 | Lucky Coin | 2 | s9 | 5 (90/200/435/950/2.080) | 1–5 % de ×5 oro |
| s8 | Royal Buyers | 3 | s4 | 3 (180/400/875) | +10/20/30 % venta |
| s9 | Royal Market | 1 | s1 | 1 (60) 🔓 | abre el mercado |
| s5 | Royal Chests | 1 | s1 | 1 (40) 🔓 | élites 10 % cofre (oro + ítem o gema) |
| s6 | Treasure Hunters | 2 | s5 | 3 (90/200/435) | +15/20/25 % cofre |
| s14 | Golden Statue | 2 | s6 | 1 (500) 🔓 | +0.5 % oro por logro |
| s10 | Crown of Coin | 4 | s8 | 1 (400×2.5=1.000) 🔓 | abre tithe/marauder/interest |
| s11 | Boss Tithe | 5 | s10 | 1 (1.000) | bosses ×2 oro + segundo cofre |
| s12 | Golden Marauder | 5 | s10 | 1 (1.000) | marauder más lento, oro ×3 |
| s13 | Interest | 5 | s10 | 3 (1.000/2.250/5.060) | 1/2/3 % del oro guardado → interés (tope 25 %) |

### 4.6 Tabla — Forge (10 nodos)

| id | Nombre | Col. | Requiere | Niveles (coste 1.º) | Efecto |
|---|---|---|---|---|---|
| k1 | Supply Convoys | 0 | — | 3 (15/33/73) | +5/5/5 % drops |
| k2 | Quality Standards | 1 | k1 | 3 (40/90/195) | recorta el peor 10/15/20/25/30 % del rango |
| k7 | Upgrading | 2 | k2 | 1 (150) 🔓 | abre mejora de ítems |
| k8 | Thrifty Forging | 3 | k7 | 3 (180/400/875) | mejora −10/20/30 % |
| k9 | Reforging | 4 | k8 | 1 (750) 🔓 | abre reforge |
| k3 | Seasoned Smiths | 1 | k1 | 3 (40/90/195) | +5/10/15 % magic→rare |
| k4 | Masters of Legend | 2 | k3 | 3 (90/200/435) | legendarios 10/20/30 % antes |
| k10 | Crown of the Anvil | 5 | k9 | 1 (1.000) 🔓 | abre locksmith/hammer |
| k11 | Locksmith | 5 | k10 | 1 (1.000) | bloquea 1 línea en reforge |
| k12 | Master's Hammer | 5 | k10 | 1 (1.000) | 5/10/15 % doble plus por un precio |

### 4.7 Tabla — Mines & Jeweler (13 nodos)

| id | Nombre | Col. | Requiere | Niveles (coste 1.º) | Efecto |
|---|---|---|---|---|---|
| j1 | Gem Mining | 0 | — | 3 (15/33/73) | +10/10/5 % gemas |
| j2 | Gem Merging II | 1 | j1 | 1 (200) 🔓 | desbloquea rango II (fusionar 3→II) |
| j3 | Merging III | 2 | j2 | 1 (90) | rango III |
| j4 | Merging IV | 3 | j3 | 1 (180) | rango IV |
| j10 | Merging V | 4 | j4 | 1 (6.000) | rango V |
| j8 | Royal Cut | 4 | j4,j6 | 3 (400/880/1.940) | gemas del trono +5/10/15 % |
| j5 | Deep Veins | 2 | j2 | 3 (90/200/435) | +10/20/30 % gema de rango +1 |
| j6 | Double Vein | 3 | j5 | 3 (180/400/875) | +10/20/30 % copia extra |
| j7 | Throne Setting / Drilling | 1 | j1 | 2 (200/1.500) | +1 engarce de trono (o taladro en journey) |
| j9 | Royal Jeweler / Master Jeweler | 2 | j7 | 2 (25.000/100.000) | +1 engarce (o taladro) |
| j11 | Crown of the Deep | 5 | j10 | 1 (1.000) 🔓 | abre lucky cut + merging VI |
| j12 | Lucky Cut | 5 | j11 | 3 (1.000/2.250/5.060) | +5/10/15 % fusión +2 rangos |
| j13 | Merging VI | 5 | j11 | 1 (1.000) | rango VI |

> Nota: los nodos `j7`/`j9` cambian de nombre y efecto en el árbol alternativo (`oS`, `main:4131-4148`): en vez de engarces de trono, son «Drilling Workshop» / «Master Jeweler» y taladran engarces en ítems. El juego elige un árbol u otro según el modo. (A)

### 4.8 Nodos "más" (7.º nivel) y corona

- Los 30 nodos capados pueden comprar un 7.º nivel "más" con `250.000·1.9^n` y un valor mejorado (`$b`, `main:4073-4106`; p. ej. m2 da +120 % en vez de +30 %). (A)
- La **corona de rama** (a11, c10, s10, k10, j11, m8) habilita el tramo 11-13 y el "más" de la rama. (A)
- Coste total del árbol completo estimado: >**30 M de oro** (A/B); el interés del 3 % y el ×2 de Boss Tithe son la vía de escalado tardío. (B)

---

## 5. Mercado

`Gi` (`main:10164-10188`), `TO` (`main:10229-10260`), `Rh` (`main:10210-10216`), `vv`/`$O` (`main:10189-10209`), modelo (`main:11478-11615`).

### 5.1 Stock

- **4 puestos** por restock (`stockSize 4`), uno por "tipo" de slot; el tipo se sortea determinísticamente con semilla `market-stock` + contador de restock (`Kt`). (A)
- Rareza: `stockRare = 0.11` → **89 % magic / 11 % rare**; únicos solo tras el primer legendario encontrado (`$O`). (A)
- El nivel del ítem es el del jugador **+2** (`ahead 2`) si puede pagarlo; si no, se baja el nivel (bucle de downgrade) hasta que el precio quepa en la bolsa. (A)
- Se **reengancha solo** al terminar cada asedio (`finishRun` → `_restockMarket`, `main:11996`). (A)
- **Oferta**: cada 3–4 restocks (gap aleatorio) un puesto sale con `was` y **−50 %** (`deal.cut 0.5`); el precio mínimo es 1 oro. (A)
- Compra: si el slot está vacío, se auto-equipa; si no, va a la bolsa. La compra no se puede repetir (`sold`). (A)

### 5.2 Fórmula de precio

`Rh(nivel, rareza, t)`:

`precio = max(10, round( max( 0.75·Vb(nivel−1, 1 ó t), 0.35·Σ Sd(nivel+i) ) · rarityPrice / 10 ) · 10)`

- `Vb` = precio de compra de la forja/smith: `Σ (50 + 30·(nivel+n−1))·1.25·2^n` (`smithPricing`, `main:10188-10198`). (A)
- `rarityPrice`: magic **1**, rare **2.5**. (A)
- `deep 0.35` es el peso de la curva `Sd`. (A)
- **Gamble** (`gamble`): precio fijo `IO(nivel−1) = 60 + 40·(nivel−1)`; ítem generado con `CO`, rareza `vv` (88 % magic / 12 % rare), mismo nivel −1. (A)

### 5.3 Costes y errores

- Errores vistos: «The Royal Market is available between sieges.», «Build the Royal Market in the Kingdom first.», «Choose a valid equipment slot.», «You need N more gold.», «This item cannot be bought.», «There is no such stall.», «You have already bought this.», «Sell an item to make room in your bag first.» (A)
- Mensaje de compra: «Bought {name} for {price} gold.» (A)
- Fallo de guardado: «Could not save this purchase. Your gold has been kept.» (A)

---

## 6. Forja (economía de fragmentos y oro)

| Acción | Coste | Fórmula | Evidencia | Certeza |
|---|---|---|---|---|
| Mejora (+pluses) | oro | `Σ Sd(nivel+i)·(1−k8/100)`, `i = 1..max(1,round(0.13·nivel))` | `main:7147-7154`, `11789-11850` | A |
| Taladro de engarce | oro | `Σ Sd(1+4·(nivel+k))·(1−k8/100)`, `k = 1..blows` | `main:7156-7165` | A |
| Reforge | oro | `max(40·nivel, 0.7·Sd(nivel)) · rareza(1/1.5/2.5) · 1.5^reforges · (lock?2:1)` | `main:10290-10305` | A |
| Legendario de Hoard | fragmentos | **100** (70 con oferta diaria del día) | `main:8838-8854`, `main:8811-8822` | A |
| Fusión de gemas | gratis | 3 gemas mismo tipo/rango → +1 (o +2 con j12) | `main:11405-11440` | A |
| Estrella de Hoard | fragmentos | `D2(n)`: `ceil(20·1.5^min(n,4))` y luego `×1.25` por estrella extra | `main:3738-3744` | A |
| Smelt de Hoard | — | 10 fragmentos por ítem fundido | `q.forge.smeltShards` | A |
| Venta de gema | oro | `10 + 3·(rango−1)` | `main:4591` | A |

- **Fuentes de fragmentos**: 2/boss, 10/smelt, 100 por el regalo del primer boss (`circleGiftShards`), tiers del pase, tienda `600 coronas → 100 fragmentos` (`q.forge.shopShards/shopCrowns`), packs. (A)
- Precio de estrellas por nivel (fragmentos): 20, 30, 45, 68, 101, 127, 159, 199… (A/B)
- El legendario forjado aparece con el **nivel de la línea de mejora** actual (`getUpgradeLine`) y `source:"forge"`. (A)

---

## 7. Asedios, selector de nivel y recompensas

- **Selector**: la escalera es continua (`getLadder`); el jugador puede bajar a un paso ya alcanzado (`hall_select`). El paso actual lo marca `record.step`; hay `bossMarks` por sala que guardan el mejor `left` de vida del boss. (A)
- **Recompensa por kill** (`Eh`, `main:7176-7202`): `oroPorKill` (1) · `stepGold` · `(1 + s1/100 + enemyGoldBonus)` · `(1+s3/100 si boss)` · `×2 si boss y s11` · `(1+s2/100 si élite)` · multiplicador de oro del modo · `×Om(sala)` si crowd/boss.
- **Cofre** (`bf`, `main:7175`): 10 % de drop en élite → `qx(stepGold) = floor(10·stepGold·(1+s1/100))` de oro + 50 % de ítem o gema. (A)
- **Liquidación**: el oro del asedio queda en `pendingSieges[id]` con `{gold, settled, doubleUsed, step}`; se cobra con `claimSiegeGold` (`main:8793-8809`). **Duplicar**: primer doble gratis (`firstDoubleUsed`), después `Mn(gold, step)` coronas. Errores: «Siege gold already collected or unavailable.», «This siege was already doubled.» (A)
- **Pilas** (`main:11979-11991`): al cerrar el asedio, un % del oro base se convierte en pilas de **trofeo** (`Tb` = frames/100), **hoard** (`H0.gold/100`) y **fama** (`fame.percent/100`); se recogen en el asedio (cap `df`). (A)
- **Botín de asedio**: ver capítulo 04 §10 (ítem cada 90 kills, cofres, boss). (A)
- **Historial**: se guardan las últimas **12** runs (`state.runs`) y hasta 7 reliquias por semana para la race. (B)

---

## 8. Economía offline: tesorería e interés

`q.treasury` (`main:965-985`), `Pc`/`_6`/`E6` (`main:8417-8505`), interés (`main:11973-11978`).

- **Acumulación**: `oro/min = cg(profundidad)`, donde `cg` usa `q.income`:
  - profundidades 0–3: `[2022/15.9, 10388/18.5, 29470/14.1, 45504/16.9]` ≈ **127 / 561 / 2.090 / 2.693 oro/min**;
  - desde 4: `1910 · Pr(oi.gold, calm; círculo)`.
- **Capacidad** = `oro/min · 3.4` (minutos de combate) y la tasa de llenado es `capacidad/10h` → **10 h para llenar**. (A)
- **Cobro**: oro exacto (floor); con **doble** cuesta `Mn(gold)` coronas y da ×2 (`doubleMultiplier 2`). (A)
- **Adelantar**: 6 h de producción por `18 · 2^comprasDelDía` coronas (tope diario implícito). (A)
- **Interest (s13)**: `min( floor(oroGuardado · s13/100), floor(oroDelAsedio · 0.25) )` → 1/2/3 % del oro guardado, con tope del **25 %** del pago del asedio. (A)
- **Edificios opcionales** (`optionalBuildings`): +25 % de tasa por 5 asedios; +12 h de capacidad por 10 asedios. (B: están en config, no se localizó el flujo de compra)
- La tesorería se **arma** al salir de partida (`leaveGame`) y se congela al entrar (`enterGame`); no acumula en asedio activo. (A)

---

## 9. Dailies, ofertas y cadencia

- **Primer asedio del día**: +20 coronas (`ov`, `main:8735-8740`); `dailyDay` guarda el día.
- **Oferta diaria de forja**: un legendario aleatorio a **70 fragmentos** en vez de 100 (`lv`, `main:8811-8822`), semilla `forge-deal` del día.
- **Restock del mercado**: 1 por asedio terminado, con oferta −50 % cada 3–4.
- **Recordatorios**: notificación diaria opcional («The day's tribute, and the throne waiting for its king. One a day at most.», string nativa) + ofertas en el último día («An offer of the Royal Treasury on its last day.»). (A)
- **Temporada**: 30 días; el pase se reinicia y los "decretos" (pases completados) suman fama (+1 cada uno). (A)
- **Race semanal**: ventana de 7 días (`Pi = 7·864e5`), 3 intentos gratis, recarga 8 h. (A)

---

## 10. Economía de tienda (resumen; detalle en 06)

- Packs: 80 / 220 / 500 / 1.100 / 2.400 / 6.500 coronas a $1.99 / 4.99 / 9.99 / 19.99 / 39.99 / 99.99 (`ao`, `main:1031-1042`). (A)
- Ofertas: Starter $2.99 (240 coronas + 100 fragmentos; 3 días), Wall $4.99 (400 coronas + 30 fragmentos), Piggybank $4.99, Pass $7.99. (A)
- Precios Android reales (`jq`, `main:49087-49096`) difieren del catálogo interno: `kdr_crowns_1` 1.99, `_2` 4.99, `_3` 9.99, `_4` 19.99, `_5` **49.99**, `_6` 99.99, starter **1.99**, wall **2.99**, hoard 4.99. (A) → ver «Correcciones».
- Atajos de conveniencia: acelerar ×2 por **1.800 coronas**; autocollect por **120 coronas**. (A)
- Revivir: **20 coronas** (1 por asedio, el primero gratis), cura 50 %, inmunidad 3 s, radio 150. (A)

---

## 11. Correcciones respecto a informes previos

1. **`Vb` no es la mejora**: el informe atribuía a la mejora la fórmula 50+30·nivel ×1.25 ×2^n; eso es el **precio de compra de la forja/mercado** (`smithPricing`), usado por `Rh`. La mejora usa `Sd` (`25·1.228^(n−1)` hasta 20). (A)
2. **Precio del mercado**: no es "60+40·nivel" para el stock, sino `Rh` (≈75 % de `Vb` o 35 % de `Sd`, ×2.5 rare, redondeo a 10). `60+40·nivel` es el **gamble**. (A)
3. **Rareza del stock**: 89/11 (no 88/12); el 88/12 es el gamble. (A)
4. **`maxLevel 20`**: solo journey/lab; en royal el techo de mejora es `lootLevelRecord`. (A)
5. **Oro del asedio**: no se acredita directo; pasa por `pendingSieges` y el doble es gratis solo la primera vez. (A)
6. **Interés (s13)**: 1/2/3 % del oro guardado, tope 25 % del pago del asedio — el informe decía solo "crece %". (A)

---

## Evidencia

| Afirmación | Evidencia | Certeza |
|---|---|---|
| Monedas y diario | `main:945-1030`, `main:10924-10931`, `main:52765-52774` | A |
| Conversión oro↔coronas | `main:8401-8416` | A |
| Curva `oi` y `Pr` | `main:172-240` | A |
| Escalera y salas | `main:281-330`, `main:5800-5900` | A |
| Pozo de dificultad | `main:5535-5596` | A |
| XP del pase y tiers | `main:990-1010`, `main:8506-8510`, `main:8752-8784` | A |
| Precios y nodos del reino | `main:3896-4200`, `main:3925-4068`, `main:4073-4106` | A |
| Mercado (stock, precio, oferta) | `main:10164-10260`, `main:11478-11615` | A |
| Reforge/mejora/taladro | `main:7102-7174`, `main:10290-10305` | A |
| Tesorería/interés | `main:8417-8505`, `main:11973-11978` | A |
| Asedios y pilas | `main:7176-7202`, `main:8793-8809`, `main:11979-11991` | A |
| Dailies/oferta diaria | `main:8735-8740`, `main:8811-8822` | A |

## Gaps / no verificado

- **Costes totales del reino**: la tabla da precio de nivel 1 y la regla de crecimiento; los costes de niveles 2-3 se calcularon a mano (B). El redondeo exacto (`round(price/5)*5`) puede variar ±5 en nodos con `growth` fraccionario.
- **Compras de niveles "más"** y desbloqueo de la corona: los precios base están (A), pero la UI/condición exacta para mostrar el botón no se leyó (B).
- **Duración real de una temporada vs. 30 días**: `seasonDays = 30` (A); el reinicio y la migración de XP (`Wf`) no se probaron (C).
- **`at[0]`/columna**: se infirió que la columna del nodo es la coordenada X de su posición; consistente con los precios observados (`m2` 40, `m5` 90, `m7` 180) pero no hay una lectura literal de `X2` (B).
- **Flujo de compra de edificios opcionales de tesorería**: config presente; UI/condición no localizada (C/D).
- **Race/torneo**: recompensas y economía en el capítulo 06; `q.race` está (A).
- **Textos localizados (es)** de nodos/pantallas: no mapeados por completo (C).
