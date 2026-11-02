# MENU_REPORT_21 — Menús y progresión de *King Dies Rich* 1.8.0 (fase 3)

**Fecha:** 2026-11-02 · **Artefacto:** `King+Dies+Rich_1.8.0_APKPure.xapk` (1.8.0, code 22, SHA-256 `5dc80228…ccb6b`)
**Fase:** solo lectura estática de menús/progresión. Sin ejecutar APK, sin instalar, sin tocar Momoi, sin publicar.
**Base:** `scratch/base.apk!/assets/www/bundle/main-CCS9BKh0.js` (1.685.513 bytes) + `index.html`. Sin decompilar `classes.dex`.

> **Nota metodológica:** se aplica el formato de mapa pantalla/estado/flujo de `replica-recon` (inventario, estados, flujos), pero **no** su prohibición de leer bundles: aquí rige la autorización explícita de José para el APK ya aportado. No se ejecutó nada del repo externo ni se instalaron paquetes.

---

## 0. Resumen para el coordinador

- La navegación global es **5 pantallas**: `armory`, `kingdom`, `bestiary`, `hoard`, `fame`. **Mercado y Forja no son pantallas globales**: son *places* (`data-place="market"`, `"forge"`, `"crowns"`) dentro del flujo de la Armería, ocultas hasta desbloquearse.
- **Armería** es el hub real: rey vestido, ranuras, estadísticas, escuelas/afinidades, gemas del trono, inventario, y accesos a Mercado/Forja.
- **Mercado:** 4 puestos, rarezas mágico/raro (88/12 %), precio base 60 + 40/nivel, multiplicador de rareza (raro ×2,5), oferta ocasional a −50 % cada 3–4 reposiciones; se desbloquea con el nodo `s9` (que exige `s1`).
- **Forja:** mejora por “+” hasta nivel 20; reforge solo con `k9`; bloqueo de una línea con `k11`; previsualización explícita (“Will be rerolled”, “Keep this one”) y estados “MAX / It cannot be made stronger / Not enough gold”.
- **Reino:** 72 nodos en 6 ramas (`mint`, `arsenal`, `citadel`, `treasury`, `forge`, `mines`), con requisitos por nodo y precios por profundidad (`depthBases 15/40/90/180/400`, multiplicador de desbloqueo 2,5, crecimientos 2,25/1,8/2,2 y precios fijos para nodos clave).
- **Chatarra:** no se marca a mano item por item; se calcula. Nunca marca `set`, `unique`, `ancient` ni items con efecto; marca duplicados superados y, si no, solo lo claramente peor que lo equipado en esa ranura.
- **Estados cubiertos:** vacío (`None yet`, `Empty slot`), bloqueado (`Build the Royal Market…`, `Unlock Reforging…`), equipado (`Worn`, `Unequip`), sin fondos (`Not enough gold`, `You need N more gold`), máximo (`MAX`, `It cannot be made stronger`, `Fully built`).

---

## 1. Mapa de pantallas y navegación

### 1.1 Nivel global

| ID | Pantalla | Tipo | Desbloqueo | Evidencia |
|---|---|---|---|---|
| S01 | Armería (`armory`) | pantalla raíz, siempre visible | inicio | `data-screen="armory"`, `aria-pressed` |
| S02 | Reino (`kingdom`) | pantalla raíz | inicio | `data-screen="kingdom"` |
| S03 | Bestiario (`bestiary`) | pantalla raíz | oculta (`hidden`) hasta condición | `data-screen="bestiary" hidden` |
| S04 | Tesoro (`hoard`) | pantalla raíz | oculta hasta condición | `data-screen="hoard" hidden` |
| S05 | Fama (`fame`) | pantalla raíz | oculta hasta condición | `data-screen="fame" hidden` |
| S06 | Mercado (`market`) | *place* dentro de Armería | nodo `s9` “Royal Market” (requiere `s1`) | `data-place="market" hidden`; `canGamble()` |
| S07 | Forja (`forge`) | *place* dentro de Armería | nodos `k7` (mejora) / `k9` (reforge) | `data-place="forge" hidden`; `canReforge()` |
| S08 | Coronas (`crowns`) | *place* de tienda | fuera de alcance (monetización) | `data-place="crowns"` |
| S09 | Ajustes | modal | botón de ajustes | `trial-settings` |
| S10 | Pausa | modal en asedio | tecla/menú | `data-act="resume"`, `"abandon"` |
| S11 | Preparación de asedio | estado de Armería | siempre | `levelPicker`, `Start siege`, presets |
| S12 | Asedio | combate | — | fuera de alcance (fase 1/2) |

**Regla estructural:** Mercado y Forja se abren **como escenas/hojas de la Armería** (`leaf === "market"`, `this.scene`), no como pestañas globales. Eso mantiene el foco en “vestir al rey” y evita una barra de navegación profunda. Es un patrón directamente aplicable a un hub con árbol fijo.

### 1.2 Subzonas de la Armería

| Subzona | Contenido | Estados |
|---|---|---|
| Rey | canvas del rey con lo equipado | desnudo / equipado / cambiando |
| Ranuras | `cs`: corona, bastón, offhand, manto, botas, amuleto, 2 anillos | vacío, equipado, bloqueado por tipo |
| Números | stats base y derivados | normal, “sin arma” |
| Escuelas | 7 escuelas, contadores de piezas | 0, 1–2, 3 (Mastery), 5 (Dominion) |
| Trono | sockets de gemas + King's Stone | vacío, con gema, Rey de piedra bloqueado |
| Inventario | bolsa + herramientas | vacío, lleno (`maxFoundItems 60`), chatarra marcada |
| Mercado | 4 puestos | comprado, sin fondos, bolsa llena, sin mercado |
| Forja | mejora / reforge | equipado, sin fondos, MAX, línea bloqueada |

**Evidencia:** etiquetas `Armory`, `Equipment`, `Inventory`, `Schools`, `Throne gems`, `Throne socket`, `Empty slot`, `Empty socket`, `Bag full`, `Worn`, `Unequip`.

---

## 2. Reglas por pantalla (estáticas, con referencia)

### 2.1 Armería / rey / stats / afinidades / gemas

- **Ranuras:** 8, definidas en `cs` (corona, bastón, offhand, manto, botas, amuleto, 2 anillos). Las piezas declaran qué ranura aceptan (`accepts`). **Certeza A.**
- **Estadísticas:** tabla `ed` con base y límites (daño 18, velocidad 1,05/s, radio 42, crítico 8 %, vida 180, armadura 0, regen 0,35/s, etc.). La ficha de la Armería muestra el valor efectivo, incluidos bonus de equipo y reino. **A.**
- **Afinidades/escuelas:** 7 (`fire`, `frost`, `poison`, `lightning`, `guard`, `blades`, `spirits`). La UI cuenta piezas por escuela (`counts`); 3 = Mastery, 5 = Dominion (`Ut.masteryAt=3`, `grandAt=5`). El texto de Dominion se muestra en la ficha. **A.**
- **Gemas:** se engarzan en el **trono** (sockets del trono y de items). El “King's Stone” es único y se coloca en el trono (`getKingStone`, `The King's Stone, set in the throne`). **A.**
- **King's Stone:** su bonificación escala con el nodo `j8` (Royal Cut): `1 + Ge(kingdom,"j8")/100`. **A.**
- **Cambio de equipo:** `Equip`/`Unequip`, con confirmación visual; el rey cambia de piel/pose al instante (`watch the king change`). **A.**
- **Presets:** existen kits guardados (`applyPreset`, `preset`), con mensaje “kit equipped. Loot, upgrades and gems kept.” **A.**
- **Build lab:** presets de build (`Xx`), y “Build lab / custom” cuando se edita a mano. **A.**

### 2.2 Inventario y rareza

- **Capacidad:** `maxFoundItems: 60`; al llegar, el mercado y las recompensas fallan con “Sell an item to make room in your bag first.” **A.**
- **Rarezas vistas:** `normal`, `magic`, `rare`, `unique`, `set`, `ancient`. El mercado solo genera `magic`/`rare` (`Gi.odds`), con `unique: 0`. **A.**
- **Nivel de objeto:** cada pieza tiene `level`; el mercado genera niveles cercanos al récord de loot (`levelRecord`) y puede adelantar +2 (`ahead`). **A.**
- **Venta:** solo items con `origin === "loot"`; no se puede vender lo equipado (“Unequip this item before selling it.”); las gemas engarzadas **vuelven a la bolsa de gemas** y no se venden. **A.**
- **Venta agrupada:** `sellItems(ids)` con mensaje “Sold N items for X gold. Socketed gems are kept.” **A.**
- **Orden/herramientas:** “Mark junk”, “Sell junk”, “Sell spares”, “Keep all”, “Sort”. **A** (strings).

### 2.3 Chatarra: cómo se marca y qué excluye

La función `junk(item)` (vista de Armería) decide, no el jugador:

1. `treasure = effect || ancient || rarity ∈ {set, unique}`.
2. Si `outclassed(item)` (ya tienes una copia mejor del mismo legendario/set/template) → **chatarra**.
3. Si `treasure` o el item está protegido (`Ti(item)`) → **nunca** chatarra.
4. Si no, compara con lo equipado en la ranura destino: es chatarra si el veredicto es `weaker`, o si su rareza es ≤ la equipada **y** su nivel es menor.
5. La bolsa excluye lo equipado; la UI excluye lo “offered” (objetos en oferta/trueque de la escena).

**Consecuencia de diseño:** no hay “basura manual” que el jugador deba mantener; el sistema propone y el jugador confirma con “Sell junk”. Es una regla **derivada**, no un flag persistido. **Certeza A** para el cálculo; **B** para el detalle de `Ti` (protección) porque no se leyó su cuerpo.

### 2.4 Mercado

- **Puestos:** `Gi.stockSize = 4`; cada puesto corresponde a un tipo de ranura (`accepts`), elegido de forma determinista por semilla `market-stock` + contador de reposición. **A.**
- **Rareza:** `odds.magic 0,88`, `odds.rare 0,12`; `stockRare 0,11` modula la probabilidad de raro; los únicos no se venden. **A.**
- **Precio:** `priceBase 60 + pricePerLevel 40 × nivel`, por multiplicador de rareza (`magic 1`, `rare 2,5`), redondeo a 10, mínimo 10 (`Rh`). **A.**
- **Oferta:** cada 3–4 reposiciones (`deal.every [3,4]`) un puesto sale con **−50 %** (`deal.cut 0,5`); el stock se genera de forma determinista y se puede “adelantar” +2 niveles (`ahead 2`) si el bolsillo lo permite y la pieza es mágica. **A.**
- **Reposición:** el stock se crea de forma perezosa si no existe (`getMarketStock` → `_restockMarket`), incrementa `restocks` y se guarda; no hay botón de “refresh” pagado visible en las cadenas. **B** (no se localizó costo explícito de refresco).
- **Errores de estado:** “Build the Royal Market in the Kingdom first.”, “You have already bought this.”, “There is no such stall.”, “You need N more gold.”, “Sell an item to make room…”. **A.**
- **Compra:** descuenta oro, añade item, actualiza `market.purchases`, `market.gold`, `byRarity`; guarda con `force` y revierte si falla el guardado. **A.**

### 2.5 Forja: mejora, reforge, fusión, preview y confirmación

- **Desbloqueo:** mejora con `k7` (“Upgrading”); reforge con `k9` (“Reforging”, requiere `k8` ← `k7` ← `k2` ← `k1`). **A.**
- **Mejora (“+”):** `getUpgradeCost`/`getForgeBlow`; nivel máximo `progression.maxLevel = 20`; coste `Vb` con `base 50 + 30/nivel`, `×1,25`, `×2^nivel`, `×0,75` (smith), mínimo 10, redondeo a 10, multiplicado por rareza (`Rh`). **A** para fórmula/constantes; **B** para el orden exacto de aplicación en todos los casos.
- **Botón y estados:** “Tap to upgrade”, “It cannot be made stronger”, “MAX”, “Not enough gold”. **A.**
- **Reforge:** `canReforge()` exige `lootGeneration === "affixes"` y `k9`; `getReforgeLines` lista líneas aleatorias; `getReforgeCost` calcula coste; `canLock()` exige `k11` (“Locksmith”); se puede fijar **una** línea (`Lock this line` / `Unlock this line`) y el resto se re-tira. **A.**
- **Preview:** “Will be rerolled”, “New bonus(es)”, “Keep this one”, “Reforge again”, “Nothing rolled on it to reforge”. **A** (strings de UI).
- **Confirmación:** el reforge se aplica al confirmar; si no hay oro, “You need N more gold.”; si no hay líneas, “This item has no random bonuses to reforge.” **A.**
- **Fusión:** “Merge”, “Merge all”, “Merge three”, “Merge three into one”, “One more gem in this item”; la fusión de gemas depende de `j2`–`j13` (Gem Merging II–VI). **A.**
- **Chatarra/forja:** la forja no acepta items sin ranura (`forgeTakes`), ni items sin coste calculable. **A.**

### 2.6 Reino: árbol, ramas, coste, requisitos y persistencia

- **Estructura:** 72 nodos, 6 ramas: `mint` (6+), `arsenal`, `citadel`, `treasury`, `forge`, `mines` (“Mines & Jeweler”). La UI dibuja el castillo en el centro y las ramas alrededor. **A.**
- **Nodo:** `[id, rama, nombre, icono, [x,y], requisitos, valoresPorNivel, texto, bandera]`. `valoresPorNivel` puede ser un array literal o una progresión `pa(inicio, paso, n)`. **A.**
- **Requisitos:** lista de ids; un nodo solo se puede comprar si todos sus requisitos tienen nivel ≥1. Ejemplos: `s9` (Royal Market) ← `s1`; `k9` (Reforging) ← `k8` ← `k7` ← `k2` ← `k1`; `k11` ← `k10`; `j13` ← `j11`. **A.**
- **Coste:** no está en el tuple; se deriva de la tabla de precios por profundidad: `depthBases [15, 40, 90, 180, 400]`, `unlockMultiplier 2,5`, crecimientos `2,25` (larga), `1,8` (media), `2,2` (corta), con `firstPrices` explícitos (`m1 15`, `a1 25`, `j2 200`, `k7 150`, `s9 60`, `k9 750`, `s14 500`) y `levelPrices` para `j7 [200,1500]`, `j9 [25000,100000]`, `j10 [6000]`. **A** para la tabla; **B** para la fórmula exacta de cada nodo (no se reconstruyó nodo por nodo).
- **Progresión:** los nodos “Crown of…” (`m8`, `a11`, `c10`, `s10`, `k10`, `j11`) cierran ramas y desbloquean la segunda fila (`Endless Might`, `Endless Vigor`, etc.). **A.**
- **Persistencia:** el árbol vive en `state.kingdom` y se guarda con el perfil; sobrevive a la muerte. No hay respec por nodo; “Reset progress” existe como acción global destructiva en Ajustes. **A** (strings) / **B** (no hay evidencia de respec parcial).
- **Estados:** “Built”, “Fully built”, “Needs the whole kingdom built”, “Show in Kingdom”, “Not enough gold”. **A.**

### 2.7 Bestiario, Tesoro y Fama

- **Bestiario:** 20 cartas en 4 salas; contador “{n} cards” y “{n} slain”; cartas bloqueadas “An enemy not met yet”; marcos bronce/plata/oro al acumular muertes (“The bestiary grows”, “New in the bestiary”). **A.**
- **Tesoro (Hoard):** guarda cada legendario/set encontrado; “Crown of the Hoard”, “Crest of the Hoard”, “The gilded skull”, “The golden lion”; al completar, “Seal of the Ancients” desbloquea versiones **Ancient**. **A** (strings + informe oficial previo).
- **Fama:** pantalla de King of Kings; “Hall of Fame”, “The week is over”, “First in the league”, “The first five go up a league”, “The last five go down a league”, “The best try counts”, “A try may not finish”, “No king has tried this week yet”. **A.**
- **Condición de entrada a Fama:** el informe oficial de la fase 1 dice que se abre al pasar el círculo I; el bundle contiene “Circle I” y “The first circle”. **A** (sitio) / **B** (activación exacta en código no aislada).

### 2.8 Ajustes, pausa y retorno

- **Ajustes:** volumen de música y efectos (0–100, paso 5), sensibilidad de apuntado (`aimSensitivity`, “Slow/Fast”), movimiento reducido (`reducedMotion`), vibración (`vibration`), “beauty” (calidad), pantalla completa en escritorio, idioma y “Reset progress”. **A.**
- **Persistencia de ajustes:** `kdr-device-v1` (local) con `music`, `sfx`, `aim`, `haptics`, `analytics`, `notify`, `steam`; el guardado de partida usa `state.settings`. **A.**
- **Pausa:** modal con “Resume” y “Quit game”/abandonar; `pauseCallbacks.onResume` / `onAbandon`; el asedio se pausa al perder foco (informe previo). **A** (callbacks/strings) / **B** (pausa por foco, no verificada en runtime).
- **Retorno a preparación:** al terminar el asedio se vuelve a Armería; el botón vuelve a “Start siege”, con `busy` → “Loading” mientras arranca. **A.**

### 2.9 Inicio de asedio y progresión de sala/círculo

- **Selección de destino:** `levelPicker` en la Armería, junto a “Start siege”; el jugador elige sala/círculo antes de empezar. **A** (componente) / **B** (contenido exacto de cada opción).
- **Presets:** fila de builds (`Xx`) + “Build lab / custom”; el preset activo se marca con `aria-pressed`. **A.**
- **Arranque:** `data-act="start"` → `onStart()`; estado `busy` deshabilita y muestra “Loading”; error “Could not start the siege. Try again.” **A.**
- **Progresión:** el destino se desbloquea al vencer al jefe de la sala; tras la cuarta sala, círculos del infierno con dificultad creciente (informe fase 1, sitio oficial). **A** (oficial) / **B** (mapeo exacto a `levelPicker`).
- **Fin:** “Siege ended”, “The king has fallen”, “Last siege”, retorno a preparación; el loot se conserva. **A.**

---

## 3. Matriz de estados (vacío / bloqueado / equipado / sin fondos / máximo)

| Elemento | Vacío | Bloqueado | Equipado | Sin fondos | Máximo |
|---|---|---|---|---|---|
| Ranura de equipo | “Empty slot” | tipo no aceptado / sin pieza | “Worn”, “Unequip” | — | — |
| Gema del trono | “Empty socket”, “No socket” | “An empty socket of the throne” | “Set in the throne” | — | rango VI |
| Mercado | “No items of it yet” | “Build the Royal Market…” | — | “Not enough gold” | “Bag full” |
| Forja mejora | “The king wears nothing yet.” | sin `k7` | “Tap to upgrade” | “Not enough gold” | “MAX”, “It cannot be made stronger” |
| Reforge | “Nothing rolled on it to reforge” | “Unlock Reforging…” | — | “You need N more gold” | línea bloqueada `k11` |
| Reino | “Not built” | requisitos incompletos | “Built” | “Not enough gold” | “Fully built” |
| Bestiario | “An enemy not met yet” | carta no descubierta | — | — | marco oro |
| Tesoro | “No items of it yet” | — | — | — | “Seal of the Ancients” |
| Fama | “No king has tried this week yet” | “The race starts in…” | — | — | “First in the league” |
| Asedio | — | destino no desbloqueado | — | — | círculo infinito |

---

## 4. Evidencia → regla → certeza (muestra)

| ID | Afirmación | Evidencia (archivo/clave/string) | Certeza |
|---|---|---|---|
| E01 | 5 pantallas globales; mercado/forja son places | `data-screen`, `data-place` en el markup de `main` | A |
| E02 | 8 ranuras y `accepts` por pieza | `cs`, `slot.accepts` | A |
| E03 | 3/5 piezas = Mastery/Dominion | `Ut.masteryAt=3`, `Ut.grandAt=5` | A |
| E04 | Bolsa máxima 60 | `progression.maxFoundItems=60` | A |
| E05 | Mercado: 4 puestos, 88/12, precio 60+40/nivel, raro ×2,5 | `Gi` | A |
| E06 | Oferta −50 % cada 3–4 reposiciones | `Gi.deal.every`, `deal.cut` | A |
| E07 | Mejora hasta nivel 20 y coste exponencial | `maxLevel=20`, `Vb`, `Rh` | A/B |
| E08 | Reforge requiere `k9`; lock requiere `k11` | `canReforge`, `canLock` | A |
| E09 | Chatarra automática con exclusiones | `junk(item)` | A/B |
| E10 | Venta devuelve gemas y exige desequipar | `sellItem` | A |
| E11 | 72 nodos, 6 ramas, requisitos por id | `iS` (72 entradas) | A |
| E12 | Precios por profundidad y overrides | `eS` (`depthBases`, `firstPrices`) | A |
| E13 | Bestiario 20 cartas/4 salas, marcos | strings + informe oficial | A |
| E14 | Hoard completo → Ancient | “Seal of the Ancients” | A |
| E15 | Ajustes de música/SFX/aim/vibración | `trial-settings`, `state.settings` | A |
| E16 | Pausa con resume/abandon | `pauseCallbacks` | A |
| E17 | Destino de asedio en `levelPicker` | componente + “Start siege” | A/B |
| E18 | Sin respec parcial de reino | ausencia de API; solo “Reset progress” | B |

---

## 5. Qué adopta / pospone Momoi

> **Cobertura actual de Momoi: no verificada.** No se recibieron docs locales/públicas de Momoi en esta sesión; no se afirma qué pantallas existen ya. Las decisiones son propuestas de diseño, no un diff.

**Adoptar (P0)**
1. **Hub único + places contextuales:** una sola pantalla base con el elenco visible y hojas para mercado/forja, en vez de 7 pestañas. Encaja con árbol fijo y guardianes visibles alrededor.
2. **Estados explícitos y nombrados** (vacío/bloqueado/equipado/sin fondos/máximo) en cada panel, con el mismo léxico en toda la UI.
3. **Coste y requisito visibles en el nodo** antes de comprar; previsualización de efecto (“Will be rerolled”) y confirmación.
4. **Chatarra calculada, no manual**, con exclusiones duras (sets/únicos/efectos) y venta agrupada que conserva gemas.
5. **Presets de build** (“Build lab”) para probar el árbol fijo sin reasignar a mano.

**Adoptar con cautela (P1)**
6. **Mercado de 4 puestos** con rareza limitada y una oferta periódica; sin depender de refresco pagado.
7. **Umbrales 3/5 visibles** como contadores en la ficha, aunque el árbol sea fijo: sirven de lectura de afinidad.
8. **Bestiario con marcos** como memoria del sistema, sin convertirlo en coleccionable obligatorio.

**Posponer / no copiar (P2)**
9. **72 nodos y 261 mejoras**: incompatible con un árbol fijo manual y con “sin brotes pequeños”; usar pocas ramas con hito cualitativo.
10. **Reforge con bloqueo de línea**: potente, pero añade una pantalla densa; posponer hasta validar el bucle de equipo.
11. **King of Kings / ligas semanales**: fuera del alcance de control/combate y con economía competitiva.
12. **Tienda de coronas y Royal Decree**: monetización, explícitamente fuera.

---

## 6. Gaps que requieren runtime (no inventar)

1. Qué opciones muestra exactamente el `levelPicker` (sala/círculo) y cómo se desbloquean.
2. Si el mercado se repone por asedio, por tiempo o a mano, y si el jugador puede pagar refresco.
3. Texto y orden exactos de las líneas de reforge y del preview (solo se infieren por strings).
4. Condición exacta de aparición de Bestiario/Tesoro/Fama en la barra (probablemente hitos de primera muerte/jefe).
5. Si existe respec de reino y su coste.
6. Diferencia entre `lootGeneration` “affixes” y el modo por plantillas (la fase 2 ya vio ambos).
7. Comportamiento de la pausa al perder foco y del botón “atrás” de Android.

---

## 7. Límites

- Lectura estática de un bundle minificado; los nombres de clase no son estables y algunas fórmulas (coste por nodo, `Ti`, `Gx`) no se reconstruyeron completas.
- No se ejecutó la app: los estados visuales se deducen de markup y strings, no de capturas.
- No se auditó monetización ni cuentas; `data-place="crowns"` se menciona solo como existente.
- No se copiaron textos largos, código ni assets; las citas son etiquetas cortas y claves.
- Sin acceso a docs de Momoi: la columna de cobertura queda como “no verificada”.
