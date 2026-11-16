# 06 — Meta, retención y monetización (KDR 1.8.0)

> Capítulo de la base de conocimiento de **King Dies Rich 1.8.0** (`com.outlane.kingdiesrich`), por análisis estático del APK (sin ejecutarlo). Complementa `APK_REPORT.md` (stack nativo) y `MENU_REPORT_21.md`. Aquí: **bestiario, Hoard, fama, King of Kings semanal, ligas/cloud, race/replay, notificaciones, invitaciones, catálogo de analítica, tienda/IAP, flujo de monetización, retención, anti-cheat y contenido oculto**.
>
> **Certeza**: **A** leído en el bundle/nativos y consistente; **B** inferido con evidencia parcial; **C** hipótesis; **D** no hallado. Fuente principal: `work/js/pretty/main-CCS9BKh0.js` (abreviado `main`), `work/js/pretty/race-replay-worker-CahiRMtz.js`, `work/js/pretty/index-CsJrbsTP.js` y los dumps nativos.

---

## 0. Resumen ejecutivo

- **Meta de colección**: bestiario (20 cartas/4 salas con frames bronce-plata-oro y recompensa en coronas), Hoard (39 objetos legendarios/set con estados found/ancient, sellos y estrellas pagadas con fragmentos) y **fama** (61 plaques con títulos + decretos). (A)
- **King of Kings**: torneo **semanal** (7 días) con 4 ligas (bronze/silver/gold/crown), **30 reyes** por liga, 3 intentos gratis (tope 30), recargas de 8 h, entradas comprables con coronas (10/15/20/30) y recompensas en oro + fragmentos por puesto; los "fantasmas" de otros reyes se validan con un **replay worker** dedicado. (A)
- **Monetización** de 4 capas: **compra única de acceso** (`kdr_wall`, ~$2.99–4.99), **pase de temporada** ($7.99), **packs de coronas** ($1.99–$99.99) y **micro-ofertas** (starter 3 días, piggybank, conveniencia), con precios Android reales distintos del catálogo interno. (A)
- **Retención**: diaria (20 coronas y oferta de forja), semanal (race/King of Kings), mensual (temporada 30 días, 30 tiers) y de largo plazo (círculo 50, sets, legendarios, 8 cabezas, logros ocultos). (A)
- **Anti-cheat**: reloj confiable nativo (`trustedNow`), validación de compras, *journals* de divisas, cola de stats (`kdr-stats-pending.json`) y replay determinista para la race. (A/B)
- **Analítica**: ~45 eventos con propiedades tipadas (`track` normaliza números a 2 decimales y strings a 100 caracteres), evento/propiedad de jugador (`aim_mode`, `haptics`, `sieges`, `payer`, `best_step`). (A)

---

## 1. Bestiario

`nr` (`main:6155-6185`), `$4` (`main:6186-6190`), `Dh`/`rd`/`Ad`/`Tb` (`main:6191-6230`), `Cb` (`main:6231-6236`), entrega (`main:8776-8778`).

### 1.1 Estructura

- **4 salas**: The Throne, The Crypt, The Chapel, The Warrens. (A)
- **20 cartas** (una por enemigo), en orden de aparición:

| # | id | Nombre | Tipo |
|---|---|---|---|
| 1 | skeleton | Soldier | normal |
| 2 | zombie | Brute | normal |
| 3 | bat | Swarm | normal |
| 4 | bone_archer | Archer | normal |
| 5 | marauder | Thief | especial (cofre) |
| 6 | revenant | Boss | boss |
| 7 | rat | Swarm | normal |
| 8 | ghoul_brute | Charger | normal |
| 9 | spitter | Worm | normal |
| 10 | ghoul_mane | Boss | boss |
| 11 | ghoul_chain | Boss | boss |
| 12 | candle_ghost | Swarm | normal |
| 13 | candle_bearer | Keeper | normal |
| 14 | bell | Bell | normal |
| 15 | mourner | Boss | boss |
| 16 | fallen | Swarm | normal |
| 17 | fallen_shaman | Shaman | normal |
| 18 | fallen_leader | Leader | normal |
| 19 | fallen_brute | Hurler | normal |
| 20 | great_shaman | Boss | boss |

### 1.2 Frames y recompensas

- Umbrales de kills por carta (`Dh`): **enemigo normal 25/100/1.000** (bronce/plata/oro); **boss 3/10/25**. (A)
- `Ad(bestiary)` = total de frames conseguidos (máx. 60); `rd` calcula el frame por contador; `Cb` devuelve `{fresh, raised}` para la UI. (A)
- **Recompensa al descubrir frame**: `q.free.bestiaryFrame = 2` coronas por frame nuevo (`main:8776-8778`). (A)
- **Trofeo**: cada frame aporta oro por kill cuando el nodo **a9 Trophy Hall** está construido (`Tb`; bronce 1, plata 2, oro 3 × `ar.trophyGoldPerFrame`), y una fracción entra en la pila de trofeo del asedio (`main:11979-11991`). (A/B)
- El bestiario es **persistente entre runs** y se guarda en el save (`state.bestiary`), con `frames` recordado en `royal.frames` para no repetir la recompensa. (A)

---

## 2. Hoard (la cámara de trofeos)

`hf` (`main:6455-6470`), `lt`/`ss`/`cf`/`H0` (`main:6516-6520`, `6471-6500`), `q0` (`main:6501-6510`), modelo (`main:8838-8900`).

- **39 objetos**: los **25 legendarios** + **14 piezas de set**. (A)
- Estados: `none` (no encontrado), `found`, `ancient` (variante "Ancient" ×1.3). (A)
- **Sellos** (`q0`): `Sealed` requiere tener **todos** los objetos *found*; `Opened` requiere todos en *ancient*; `Golden` requiere además el estado dorado del cofre. (A)
- **Bonificaciones globales** `H0`: `oro = found × 1` (por mil), `daño = ancient × 1` (por mil); se materializan en las pilas del asedio (`hoard: H0.gold/100`). (A)
- **Estrellas**: cada objeto puede subir de estrella (`starHoardItem`); coste en fragmentos `D2(n)` (20·1.5^min(n,4) y ×1.25 después); multiplica stats/efecto del objeto (`ad`, ×1.08 por estrella tras la 5.ª). (A)
- **Forjar legendario**: `forgeHoardItem(id)` cuesta **100 fragmentos** (70 si es la oferta diaria) y crea el ítem al nivel de la línea de mejora actual. (A)
- **Smelt**: fundir objetos del Hoard da **10 fragmentos** cada uno; sirve para el *pity* de estrellas/forja. (A)
- **Preview**: `hoardPreview(id)` compara el objeto equipado candidato vs. +1 estrella (`jef` score de build) para mostrar el delta. (A)
- Errores: «This Hoard item is already found.», «Find this Hoard item first.», «Choose distinct unworn Hoard items.», «Choose only unworn legendary items or set pieces.» (A)

---

## 3. Fama (Hall of Fame)

`li` (`main:9386-10060`), `getFame` (`main:11186-11199`), `wearTitle` (`main:11200-11220`).

### 3.1 Plaques (61)

| Grupo | Cantidad | Ejemplos (título) | Condición |
|---|---|---|---|
| Bosses | 4 | Giantslayer, Packbreaker, Mourner's Bane, Twice-Slayer | matar el boss de cada sala |
| Circles | 8 | the Gravewalker, the Deep-Delver, Hellbound, Lord of the Deep, Demonbane, the Abyssal, Hell's Landlord, Emperor of the Abyss | alcanzar círculo 2/3/5/10/15/20/30/50 |
| King | 6 | the Brief, Filthy Rich, King of Beggars (oculto), the Unkillable, Self-Crowned, the Many-Faced | muerte, 100.000 oro, morir pobre tras círculo 1, last stand, nombre de rey, 16 cabezas |
| Things | 8 | Relic Hunter, the Legendary, Keeper of Relics, the Dapper, Best-Dressed… | primer legendario, 8 legendarios, todos, primer set, 5 sets… |
| Schools | 8 | títulos por escuela | usar cada escuela |
| Places | 8 | títulos por sala | profundidad por sala |
| Counts | 5 | contadores | kills/sesiones |
| Hidden | 4 | ocultos | condiciones secretas |
| Feats | 10 | proezas | varias |

- Cada plaque guarda `{id, group, name, description, title, hidden, threshold, condition{type,…}}`; el título se puede **vestir** (`wearTitle`). (A)
- Condiciones tipadas: `ladder-step`, `circle{minimum}`, `fall`, `death-purse{minimum|equals,circle}`, `last-stand`, `king-name`, `all-heads`, `legendary-count{minimum|all}`, `worn-set`, `all-sets`, etc. (A)

### 3.2 Fama y decretos

`getFame`: `{won, count, total=61, title, built, decrees, percent}`.

- `percent = count · 0.5 + decrees · 1` (`ar.famePerPlaque = 0.5`, `q.pass.famePerDecree = 1`). (A)
- `decrees` = pases de temporada completados (30 tiers) (`M6`, `main:8314`). (A)
- Con el nodo **s14** construido, cada logro suma **+0.5 % de oro de asedio**; la fama también alimenta la pila `fame` del asedio. (A)
- El "Hall of Fame" también muestra el progreso de títulos y el % total. (A)

---

## 4. King of Kings (torneo semanal)

`q.race` (`main:1000-1015`), `Er` (`main:51417`), `Pi` (`main:51430`), `Xl` (`main:51435`), race UI (`main:16500-16680`), `race-replay-worker`.

### 4.1 Estructura

| Parámetro | Valor |
|---|---|
| Duración | **7 días** (`Pi = 7·864e5`) |
| Ligas | **bronze, silver, gold, crown** (`Er`) |
| Reyes por liga | **30** (`race.size`, `main:16547`) |
| Intentos gratis | **3** (`ticketCap`), tope acumulable **30** (`ticketLimit`) |
| Recarga | 1 ticket cada **8 h** (`refillHours`) |
| Precio de ticket | bronze 10 / silver 15 / gold 20 / crown 30 coronas |
| Corona de coronación | **15 coronas** (`coronationCrowns`) |
| Amigos | `friendCrowns` por defecto **100** |

- **Recompensas por puesto** (oro): bronze `[150, 90, 60, 15]`, silver `[300, 180, 120, 30]`, gold `[450, 300, 180, 45]`, crown `[1000, 600, 300, 90]`. (A)
- **Fragmentos por puesto**: bronze `[30, 20, 10]`, silver `[50, 30, 20]`, gold `[80, 50, 30]`, crown `[150, 100, 60]`. (A)
- **Medallas**: oro/plata/bronce (`XF`). Los 5 primeros suben de liga y los 5 últimos bajan (`MENU_REPORT_21.md`; no se localizó la constante exacta — B).
- La race **se abre** al alcanzar cierto círculo (variable en `main:21182`; el informe previo decía "tras el primer círculo" — B/C).
- **Formato de la run**: un asedio especial (`race:true`) con **fantasmas** de otros reyes; el resultado es el tiempo/score; los replays se validan. (A/B)
- **Amigos**: se pueden añadir reyes amigos y su fantasma aparece en la liga; `kdr_friend_head` regala una cabeza y `kdr_race` da coronas de amigo. (B)

### 4.2 Replay y validación

- `race-replay-worker-CahiRMtz.js` (413 KB) es un **worker** que re-simula el replay de la race de forma determinista. (A)
- El servidor de stats (`https://mcqukkghtdvxymdlzmhx.supabase.co/functions/v1/kdr-stats`) recibe los resultados; el host expone `league`, `report`, `share`, `invite`. (A)
- Los "fantasmas" se generan con semilla por rey/liga (`X0`, `Bv`). (B)

---

## 5. Ligas, cloud y guardado

- **Guardado local** con `saveKey "crownward-royal-v1"` (`main:947`), schema 1, diario de divisas y de compras (`persistence`). (A)
- **Migración Android**: clave `kdr-android-carried-v1` (`main:49086-49160`); importa coronas/cofres/fragmentos de una versión Android previa, calcula `spentUSD`, `patron` y topa el piggybank. (A)
- **Cloud/telemetría**: funciones Supabase `kdr-stats` y `kdr-store`; el host encola stats en `kdr-stats-pending.json` y las envía con `flush`. (A)
- **Store**: `storeQuery/storeBuy/storeConsume` (Play Billing 9.1.0) y `ProxyBillingActivity` en el manifiesto; el servidor `kdr-store` valida recibos. (A)
- **Liga**: el host expone `league` (consulta la liga del rey) y `invite`/`share`. (A)
- Nada de esto se puede probar sin backend/runtime: los payloads exactos son **C/D**.

---

## 6. Notificaciones, decretos e invitaciones

### 6.1 Notificaciones locales

- Canales nativos **Offers** y **Reminders**; `setReminders` recibe el payload del JS. Strings nativas: «The day's tribute, and the throne waiting for its king. One a day at most.» (Reminders) y «An offer of the Royal Treasury on its last day.» (Offers). (A)
- **Recordatorio diario**: máximo 1/día, condicionado a permiso (`askNotifications`); el cliente pide permiso y registra el resultado (`notify_permission {granted|denied}`). (A)
- **Herald** (consejero del rey): `herald_ask {asks.length}` y `herald_answer {yes|later}`; los "decrees" del herald ofrecen misiones/avisos. (B — nombres de eventos A, contenido C)
- **Review prompt**: `askReview` nativo y evento `review_ask {reviews.length}` (se pide tras hitos, no al inicio). (A/B)

### 6.2 Decrees (pase)

- El pase se llama internamente **decree** en analítica (`decree_seal`, `decree_step`, `decree_reward`, `decree_unveil`). (A)
- `unveil`: desvelar pasos con coronas (30/paso; 600 si no hay pase) para *catch-up* de temporada. (A)
- `famePerDecree = 1`: cada temporada completada suma 1 de fama. (A)

### 6.3 Invitaciones y compartir

- Puente nativo: `invite`, `inviteTaken`, `share`, `openLink`; UI «Invite a friend» (`main:52220-52260`). (A)
- `kdr_friend_head` (producto): regala una **cabeza de rey** al amigo; `kdr_race`: coronas de amistad (`friendCrowns 100`). (B)
- Compartir resultados: evento `share {content_type: race, item_id: place}`; `share` nativo abre el sheet de Android. (A)

---

## 7. Catálogo de analítica

`Nq` (`main:48814-49084`), `instrument` (`main:49010-49084`), `royal` (`main:48908-48979`).

### 7.1 Reglas de envío

- `track(nombre, props)`: números redondeados a 2 decimales, booleanos → 1/0, strings recortados a 100 caracteres. (A)
- `property(nombre, valor)`: propiedades de jugador persistentes. (A)
- Si el jugador desactiva la analítica (`settings_change {setting:"analytics"}`), los eventos dejan de emitirse. (A/B)

### 7.2 Eventos (nombre → propiedades)

| Evento | Propiedades / disparador |
|---|---|
| `screen_view` | pantalla actual |
| `level_start` | `level_name {hall_id_circle}`, `step`, `siege`, `race`, `tutorial`, `gold`, `hp`, `damage` |
| `level_end` | `level_name`, `step`, `step_start`, `success`, `outcome left/fell`, `seconds`, `kills`, `gold`, `finds`, `gems`, `surges`, `bosses`, `new_best`, `killed_by`, `boss`, `boss_left` |
| `post_score` | `score` (segundos), `level`, `character:"king"` |
| `earn_virtual_currency` | gold (asedio/venta), crowns, shards (boss/regalo/race) |
| `spend_virtual_currency` | crowns (revivir, doblar, tesorería, desvelar), shards (forja, estrellas) |
| `unlock_achievement` | `hall_*`, `card_*`, `fame_*` |
| `level_up` | tier de pase alcanzado (B) |
| `purchase` | valor, moneda, producto; `payer 1` (excepto race/amigo) |
| `pass_purchase` / `decree_seal` | compra del pase |
| `offer_show` / `offer_purchased` | `item_id` |
| `revive_offer` | `value` (coronas), `pardon` |
| `revive` / `revive_decline` | aceptar/rechazar |
| `siege_double` | `gold`, `value` |
| `siege_gold_offered` / `siege_doubled` / `siege_gold_claimed` | run, oro, coronas |
| `treasury_claim` / `treasury_advance` | `gold`, `double`, `automatic`, `value` |
| `legendary_forge` | `item_name`, `value` (fragmentos), `level` |
| `hoard_star` / `hoard_smelt` / `hoard_chest` | objeto, estrellas, cantidad, valor |
| `topup` | `item_name`, `value` (coronas), `gold` |
| `convenience_buy` | `item_id` |
| `decree_unveil` / `decree_step` / `decree_reward` | temporada, precio, tier, tipo/cantidad |
| `circle_gift` / `circle_gift_open` / `circle_done` | fragmentos, círculo |
| `race_try` | oro, círculo, puesto |
| `share` | `content_type`, `item_id` (puesto) |
| `settings_change` | `setting`, `value` |
| `steam_wishlist` | `first`, `sieges` |
| `kingdom_build` | `building`, `branch`, `level`, `cost` |
| `market_buy` / `market_gamble` | slot, rareza, nivel, precio |
| `item_reforge` / `item_upgrade` / `item_sell` / `item_equip` | slot, rareza, nivel, coste, cantidad, oro |
| `socket_drill` / `gem_sell` / `gem_socket` / `throne_gem` / `gem_combine` | gema, rango, slot, lucky |
| `hall_select` | nivel (selector de asedio) |
| `progress_reset` | `sieges` |
| `notify_permission` / `herald_ask` / `herald_answer` / `review_ask` | permiso/asks/respuesta/reviews |

### 7.3 Propiedades de jugador

`aim_mode` (ratón/touch/pad), `haptics on/off`, `sieges` (buckets 0 / 1 / 2-5 / 6-20 / 21-50 / 51+), `payer 1`, `best_step` (mejor paso), `deck`/`reviews`. (A)

---

## 8. Tienda e IAP

### 8.1 Catálogo

`ao` (`main:1031-1042`), precios Android `jq` (`main:49087-49096`), plantillas `q.walletOffers`.

| producto | tipo | contenido | Precio catálogo | Precio Android |
|---|---|---|---|---|
| kdr_crowns_1 | consumible | 80 coronas | $1.99 | $1.99 |
| kdr_crowns_2 | consumible | 220 coronas | $4.99 | $4.99 |
| kdr_crowns_3 | consumible | 500 coronas | $9.99 | $9.99 |
| kdr_crowns_4 | consumible | 1.100 coronas | $19.99 | $19.99 |
| kdr_crowns_5 | consumible | 2.400 coronas | $39.99 | **$49.99** |
| kdr_crowns_6 | consumible | 6.500 coronas | $99.99 | $99.99 |
| kdr_starter | oferta temporada inicial | 240 coronas + 100 fragmentos | $2.99 | **$1.99** |
| kdr_wall | acceso | 400 coronas + 30 fragmentos | $4.99 | **$2.99** |
| kdr_hoard | piggybank | cofre acumulado | $4.99 | $4.99 |
| kdr_pass | pase | temporada 30 tiers | $7.99 | — |

- **Diferencias catálogo↔Android**: `kdr_crowns_5`, `kdr_starter` y `kdr_wall` tienen *override* `jq`. (A) → ver «Correcciones».
- `walletOffers.usdThresholds = [20, 100, 300]` con packs `[crowns_2, crowns_4, crowns_5, crowns_6]`: la tienda muestra un pack según el gasto acumulado. (A)
- Product IDs adicionales fuera de `ao`: `kdr_friend_head`, `kdr_race` (mencionados en `deliverPurchase`/analítica). (A)

### 8.2 Reglas de compra

- **Starter**: `q.starter.durationDays = 3` — oferta disponible los 3 primeros días. (A/B)
- **Multiplicador de primera compra**: `firstPackMultiplier = 2` (el primer pack duplica su valor). (A/B)
- **Wall**: `q.wall = {combatMinutes 40, perDay 1}` — modo gratuito limitado a **40 minutos de combate/día** hasta comprar el acceso. (A config; B significado)
- **Piggybank**: acumula 20 coronas por boss, mínimo 300, tope 600; comprar el producto lo entrega. (A)
- `deliverPurchase` valida y migra; errores observados en `Yq`: «Purchase unavailable.», «Purchase has no order identity.», «Order product mismatch.», «Starter already purchased.», «Season pass already purchased.», «Piggybank is not ready.» (A)
- Consumibles se **consumen** con `storeConsume`; el saldo se registra en el journal de compras. (A)

### 8.3 Conveniencia y atajos

- Acelerar ×2: **1.800 coronas**; autocollect: **120 coronas**. (A)
- Revivir: **20 coronas** (1/asedio, primero gratis). (A)
- Tickets de race: 10/15/20/30 coronas. (A)
- Tesorería: doblar (Mn), adelantar (18·2^n). (A)
- Desvelar pase: 30 coronas/paso. (A)

---

## 9. Flujo de monetización

```
Instalación
  └─ Modo gratuito (journey, 3 días de starter offer, 40 min/día "wall")
       ├─ Starter pack ($1.99–2.99): coronas + fragmentos de arranque
       └─ Wall ($2.99–4.99): acceso completo (royal save)
             ├─ Pase de temporada ($7.99): 30 tiers, ×2 XP, columna paid
             ├─ Piggybank ($4.99): 20 coronas/boss, 300–600 coronas
             ├─ Packs de coronas ($1.99–$99.99 en 6 escalones)
             └─ Ofertas por gasto acumulado ($20/$100/$300)
Coronas → revivir, doblar asedio/tesorería, acelerar, tickets, desvelar pase
Fragmentos → forjar legendarios, estrellas de Hoard
Oro → mejora, reforge, mercado, taladro
```

- **Paywall suave**: el modo gratuito no incluye la economía royal (mercado, reforge, trono, Hoard, race); el evento `offer_show` registra cada impresión. (B)
- **Oferta de último día**: notificación nativa «An offer of the Royal Treasury on its last day.» — FOMO de packs/eventos con vencimiento. (A)

---

## 10. Retención y cadencia

| Cadencia | Gancho | Evidencia | Certeza |
|---|---|---|---|
| Sesión | asedio corto (+90 s por boss), loot cada 90 kills, cofres | `main:4504-4507`, `main:7403` | A |
| Diaria | 20 coronas al primer asedio; oferta de forja; recordatorio | `main:8739`, `main:8811` | A |
| Semanal | **King of Kings**: 7 días, 3 tickets, 4 ligas, 30 reyes | `main:51417-51440` | A |
| Mensual | Temporada 30 días / 30 tiers / pase | `main:990-1010` | A |
| Largo plazo | círculo 50, 5 sets, 25 legendarios, 39 Hoard, 61 plaques, 8 cabezas | `main:9386`, `main:6455`, `main:49120` | A |
| FOMO | ofertas con vencimiento, decreto desvelable, mercado −50 % | `main:10240`, strings nativas | A/B |

- **Curva de gasto**: los precios de conveniencia (1.800 coronas ≈ $8 de pack medio) están calibrados para que el jugador que quiere acelerar compre el pack de $9.99. (B)
- **Doble retención**: la race fuerza volver cada semana (tickets) y el pase cada día (XP de combate). (B)

---

## 11. Anti-cheat y confianza

- **Reloj confiable**: el puente nativo `trustedNow` da la hora "de verdad"; el modelo usa `storeNow()` para economía/tesorería/race, no el reloj del WebView. (A)
- **Save**: validación al cargar (`WO`), *journals* de divisas/compras (200 entradas), sellado con `flush`, claves `kdr-save-writer`/`kdr-install`. (A)
- **Compras**: validación de recibo en el host y en `kdr-store`; errores de identidad/orden/producto. (A)
- **Race**: replay worker determinista + validación en `kdr-stats`; las runs `race:true` no pagan oro normal. (A/B)
- **Detección de manipulación**: el reloj del sistema (offset) se detecta con `trustedNow`; si falla, la tesorería/race se desactivan (`writeBlocked`/`blockedReason`). (B)
- **Datos**: `stats-pending.json` reintenta envíos; el `setAnalytics` permite desactivar tracking. (A)

---

## 12. Contenido oculto tras hitos

- **Plaques ocultas (4)**: no se muestran hasta cumplirse; p. ej. «King of Beggars» (morir con 0 oro tras el círculo 1) y otras condiciones secretas. (A)
- **Cabezas de rey (8)**: se desbloquean por círculo (`skull 1, zombie 3, frost 5, sun 7, devil 9, lich 14, fire 19, mask 29`, más 4 iniciales); el logro «the Many-Faced» pide 16 (todas). (A)
- **Hoard**: sellos `Sealed`/`Opened`/`Golden` al completar found/ancient; contenido Ancient (×1.3) no visible hasta el sello. (A)
- **Bestiario**: cartas de jefes de salas profundas (revenant, ghoul_mane, ghoul_chain, mourner, great_shaman) requieren llegar a esas salas. (A)
- **Race**: se abre con progreso; liga `crown` solo para los mejores. (B)
- **Decretos**: la columna paid del pase solo existe con el pase comprado. (A)
- **Modo royal**: mercado/reforge/trono/Hoard/race quedan fuera del modo gratuito. (B)

---

## 13. Correcciones respecto a informes previos

1. **Precios Android**: `kdr_crowns_5` es $49.99 (no $39.99), `kdr_starter` $1.99 (no $2.99) y `kdr_wall` $2.99 (no $4.99) en el catálogo Android (`jq`). El catálogo interno `ao` mantiene los otros valores. (A)
2. **La race no es "liga de 5"**: son **4 ligas** (bronze/silver/gold/crown) y **30 reyes** por liga; la promoción/descenso es top-5/bottom-5 (B).
3. **La fama no es "solo títulos"**: `percent` combina 0.5 por plaque + 1 por decreto completado. (A)
4. **`ancient` no es una rareza** (ver capítulo 04). (A)
5. **El "wall" no es un muro de pago duro**: hay 40 min de combate/día gratis; el producto quita el límite (B).
6. **Analítica**: no hay eventos de Firebase hardcodeados aparte del catálogo `Nq`; los nombres de la tabla son la fuente de verdad. (A)

---

## Evidencia

| Afirmación | Evidencia | Certeza |
|---|---|---|
| Bestiario (20 cartas, 4 salas, frames) | `main:6155-6236` | A |
| Recompensas de frames | `main:8776-8778`, `main:943-960` | A |
| Hoard (39, sellos, estrellas) | `main:6455-6520`, `main:8838-8900` | A |
| Fama (61 plaques, % y decretos) | `main:9386-10060`, `main:11186-11220` | A |
| King of Kings (ligas, tickets, premios) | `main:1000-1015`, `main:51417-51440`, `main:16500-16680` | A |
| Cloud/stats/store | manifiesto + `classes.json`, strings nativas | A |
| Notificaciones | strings nativas, `setReminders`, `ReminderReceiver` | A |
| Analítica (eventos) | `main:48814-49084` | A |
| IAP y precios | `main:1031-1042`, `main:49087-49096` | A |
| Wall/starter/piggybank | `main:945-1030`, `main:49086-49160` | A |
| Anti-cheat/trustedNow | `index-CsJrbsTP.js` + manifiesto | A/B |

## Gaps / no verificado

- **Backend real**: endpoints `kdr-stats`/`kdr-store` están en el manifiesto (A), pero payloads, autenticación y respuesta son **C/D** (no hay ejecución ni captura de red).
- **Promoción/descenso exactos** (top/bottom 5): sólo en `MENU_REPORT_21.md`; no se localizó la constante — B.
- **Race**: el círculo mínimo de apertura no se leyó con valor literal — B. La validación del replay no se probó — C.
- **Herald/decrees**: los eventos existen (A), pero el contenido de las misiones y su cadencia son C.
- **Contenido de ofertas por umbral de gasto**: `walletOffers` (A), pero la UI/condición exacta de cada oferta es B.
- **Detección anti-reloj**: inferida por `trustedNow` + `blockedReason`; el comportamiento exacto de degradación es B.
- **Precios en EUR/regiones**: sólo hay tabla USD (A) y override Android USD; el precio final lo pone Play (D).
