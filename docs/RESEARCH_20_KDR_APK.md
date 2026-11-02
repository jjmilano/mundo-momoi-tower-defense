# APK_REPORT — *King Dies Rich* 1.8.0 (Android), fase estática acotada

**Fecha:** 2026-11-02
**Artefacto analizado:** `King+Dies+Rich_1.8.0_APKPure.xapk` (XAPK, APKPure)
**Instalado/ejecutado:** no · **Decompilado:** no · **Enviado a servicios externos:** no
**Proyecto Momoi:** no modificado.

**Revisión de coordinación:** informe de DeepSeek con lectura independiente de identidad, splits y método `strike` por Codex. Se corrigieron el tamaño del bundle y la afirmación demasiado amplia de ausencia de bibliotecas nativas: un split incluye una biblioteca de almacenamiento, no un motor de juego. Las demás fórmulas son resultados de la lectura estática delegada, no una auditoría exhaustiva ni mediciones de ejecución. La copia original y el scratch quedan fuera del repositorio; aquí se documentan reglas y referencias, sin incorporar el código del juego a Momoi.

---

## 0. Resumen ejecutivo

- El APK **no usa Unity, Godot, Flutter ni un motor de juego nativo**. Es una app Android (Kotlin/AndroidX) que envuelve una **WebView** y sirve el juego desde `assets/www`: **JavaScript + Canvas 2D**. Esto corrige la inferencia del informe anterior: el HTML de Next.js del sitio web no probaba nada sobre el motor; el juego real es un bundle JS local dentro de un contenedor WebView.
- El núcleo del juego es legible, aunque minificado, en `assets/www/bundle/main-CCS9BKh0.js` (**1.685.513 bytes**, SHA-256 `354bd4409eb48117b168a1a980a60c9f0d3949461b4b2519548355e2855abbc8`). Allí se localizaron bucle, apuntado, cadencia, daño, crítico, escalado, topes de spawn y persistencia. No se recuperó el proyecto fuente original ni hizo falta decompilar ese JavaScript.
- Reglas exactas confirmadas: **cadencia = 1 / attackSpeed** (base 1,05 golpes/s), **el golpe se dispara solo si hay un enemigo alcanzable dentro del círculo** (radio base 42), **golpea a todos los enemigos del círculo** sin caída por distancia, **crítico se tira una vez por golpe** (8 % base, ×2), **armadura del rey reduce con 50/(50+armadura)**, **escalado por círculo** con multiplicadores explícitos, **Mastery a 3 piezas y Dominion a 5**.
- Los topes de spawn son **por tipo** (`maxAlive`), con multiplicador de multitud (`crowdCap`, hasta ×6), `arrivalsCap` 180 y `totalAlive` 250 en el caso de los wretches.
- No se halló separación tipo boids: no aparece `separation` ni `overlap`; el movimiento usa distancias/orbitas por tipo. **Queda pendiente** confirmar el empuje entre enemigos y el rendimiento real.

---

## 1. Identidad y cadena de custodia

| Dato | Valor | Cómo se obtuvo |
|---|---|---|
| Archivo | `C:\Users\jjmil\Downloads\King+Dies+Rich_1.8.0_APKPure.xapk` | ruta aportada por el usuario |
| Tamaño | 31.783.299 bytes | `FileInfo.Length` |
| SHA-256 XAPK | `5dc80228f42545b5752ceffeb50fe0705ba96f76018f81be6cbdff8b32cccb6b` | calculado localmente; **coincide** con el aportado por Codex |
| Paquete | `com.outlane.kingdiesrich` | `manifest.json` del XAPK |
| Versión | `1.8.0` (`versionCode` 22) | ídem |
| minSdk / targetSdk | 32 / 36 | ídem |
| Splits | base, `config.arm64_v8a`, `config.en`, `config.mdpi` | ídem |
| SHA-256 APK base | `871c567f650e09f4c8f0716bd627956796df6888d727056e08826a7ecba3f1ef` | calculado localmente |
| Firma | no verificada (no hay `apksigner` disponible); no hay `META-INF/*.RSA/.SF`, compatible con firma v2+ en bloque | listado ZIP |
| Extracción | `scratch_xapk/` en este directorio; 0 entradas con traversal (`..`, rutas absolutas, unidad) | validación previa a extraer |

**Permisos declarados en el XAPK:** `INTERNET`, `VIBRATE`, `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `com.android.vending.BILLING`, `ACCESS_NETWORK_STATE`, `WAKE_LOCK`, `BIND_GET_INSTALL_REFERRER_SERVICE`, `CHECK_LICENSE`.

**Lectura:** el permiso `INTERNET` no implica juego online: el contenido es local; se explica por guardado en nube, analytics y compras. `WAKE_LOCK`/`VIBRATE` encajan con sesiones largas y háptica. No se auditó tráfico ni SDKs en profundidad (fuera de alcance).

**Contenido del APK base:** no existe `lib/` en el APK base, que contiene un `classes.dex`, `assets/www/index.html`, `assets/www/bundle/*.js|css` y `assets/www/assets/**`. Al revisar los splits, Codex encontró `lib/arm64-v8a/libdatastore_shared_counter.so` en `config.arm64_v8a.apk`. Por eso no corresponde afirmar «cero código nativo» para el paquete completo. La lógica gráfica examinada sigue siendo JavaScript empaquetado con un contenedor Android.

---

## 2. Motor y stack — evidencia real

| Evidencia | Archivo / clave | Certeza |
|---|---|---|
| Activity Android con WebView y `JavascriptInterface` | `classes.dex`: 47 apariciones de `WebView`, 3 de `JavascriptInterface`, `WebViewAssetLoader` | **A** |
| Puente nativo | `index.html`: `window.KDRNative.getItem(...)`, `KDRNative.gameReady()` | **A** |
| Juego servido localmente | `index.html`: `<script type="module" src="/bundle/index-CsJrbsTP.js">`, `<div id="battle" hidden>` | **A** |
| Render 2D | bundle principal: 59 × `getContext("2d")`, 0 × `webgl` | **A** |
| Sin motores conocidos | ausencia de `libunity.so`, `libgodot*`, `libflutter.so`, `index.android.bundle`, `.pck` | **A** |
| Lógica de juego | `assets/www/bundle/main-CCS9BKh0.js`, 1.685.513 bytes | **A** |

**Corrección explícita:** el informe previo decía "motor propio sobre canvas, no Unity/Godot" basándose en el HTML de Next.js. Eso era una inferencia débil. La evidencia del APK dice: **contenedor WebView + juego JS sobre Canvas 2D**, con un bridge nativo mínimo (`KDRNative`) para ajustes, guardado y háptica.

**Consecuencia para la fase 5 del informe anterior:** no hay que extraer assets de un motor ni decompilar IL2CPP; el "código" es JS minificado y los datos están en el mismo bundle. Aun así, **no se copia** nada: solo se citan archivos, claves y reglas.

---

## 3. Dónde vive el loop

En `main-CCS9BKh0.js`, la simulación es una clase con estado:

- Campos: `time`, `presentationTime`, `hp`, `state`, `aim{x,y}`, `attackClock`, `attackCount`, `enemies`, `candles`, `effects`, `report`.
- `step(dt, ...)`: avanza spawns programados, descuenta `attackClock`, resuelve el golpe, actualiza enemigos/efectos y métricas; al final `finish(false, ...)` si `hp<=0`.
- `strike(count=1, aim=this.aim, echo=false)`: resuelve el golpe.
- Telemetría propia: `report.swings`, `report.crits`, `targetsHit`, `longestStrikeGap`, `readyWithoutAimSeconds`, muestras cada 2 s (`samples`), lo que confirma que el equipo mide **tiempo listo sin objetivo** y **huecos entre golpes**.

No hace falta ejecutar nada para reconstruir la regla: el orden es `spawn → attackClock → strike → hit → finish`.

---

## 4. Círculo de foco y selección de blancos (pregunta 1)

**Regla exacta leída en `strike()`:**

1. Candidatos = enemigos `!dead`, `reachable(enemy)` y `distance(enemy, aim) <= build.radius + enemy.radius`.
2. Se ordenan por distancia al centro del círculo (`sort` ascendente).
3. Se golpea **a todos** los candidatos del círculo en ese golpe (bucle `for (const h of i)`), no a uno solo.
4. También entran las velas encendidas dentro de `radius + candle.radius`, con su propia resolución.
5. Si no hay candidatos ni velas, `strike()` retorna sin hacer nada.

**Condición de disparo (en `step`):**

```
attackClock = max(0, attackClock - dt)
if (attackClock === 0 && (hay enemigo alcanzable dentro del círculo || hay vela))
    strike(); attackClock = 1 / (attackSpeed * multiplicadorDeBuild)
```

Por lo tanto:

- **No hay golpes "al aire"**: si no hay nadie en el círculo, el reloj queda en 0 y el golpe sale en cuanto entra un objetivo. Eso explica la métrica `readyWithoutAimSeconds`.
- **La cadencia no depende del jugador**: solo de `attackSpeed` y multiplicadores. Apuntar decide **qué** recibe el golpe y **cuándo** se reanuda el reloj (al haber objetivo), no la frecuencia.
- **El círculo es la unidad de daño**: no hay selección individual ni *auto-aim* a un enemigo; el jugador elige un área.

**Modos de apuntado:** `Bk = ["drag","touch"]`, por defecto `"drag"`, guardado en `kdr-device-v1` junto con `haptics`, `analytics`, `notify`, `steam`. La sensibilidad existe (`aimSensitivity`), pero no se auditó su curva.

**Geometría:** mundo `960×540`; `standRadius` 75 en las cuatro arenas; el rey está en el trono y el círculo es independiente (`aim` se inicializa en la posición del rey y luego se mueve).

**Contraste con la observación externa de Codex:** en el video, el cursor circular grande aparece separado del trono a 12 s y 48 s, y hay fuego dentro del círculo a 66 s. Eso es **consistente** con el código (apuntado independiente + hechizo de escuela resuelto en `aim`), pero es observación externa, no prueba del código.

---

## 5. Cadencia, áreas y proyectiles (pregunta 2)

**Estadísticas base (`ed` en el bundle):**

| Stat | Base | Límites | Nota |
|---|---:|---|---|
| `damage` | 18 | sin tope | daño por golpe |
| `attackSpeed` | 1,05 | 0,25–4 | **golpes por segundo**; intervalo = 1/attackSpeed |
| `radius` | 42 | 18–110 | crece el círculo **y el alcance de todas las escuelas** |
| `critChance` | 0,08 | 0–0,8 | probabilidad por golpe |
| `hp` | 180 | sin tope | fin del asedio al llegar a 0 |
| `armor` | 0 | sin tope | reduce daño entrante |
| `regen` | 0,35/s | — | vida por segundo |
| `critMultiplier` | 2 | 0–6 | ×2 = 200 % |
| `lifesteal` | 0 | 0–0,3 | solo golpes de bastón; efectos extra no roban vida |
| `dodgeChance` | 0 | 0–0,6 | esquiva total |
| `healOnKill` | 0 | — | vida por muerte |
| `healing` | 0 | 0–2 | multiplica toda curación |

Además, en la construcción del combate hay un clamp interno `attackSpeed` entre **0,2 y 8** y `radius` entre **18 y 150**, distinto de los límites de la ficha (0,25–4 / 18–110). Se reportan ambos tal como están en el código; no se interpreta cuál gana en cada flujo.

**Escalado de escuela por cantidad de piezas** (`t` = piezas de la escuela):

- `f = clamp(t, 1, 3)`, `u = t/f`.
- Por debajo de 3, varios parámetros se multiplican por `t` (fuego: `damage`, `meteorDamage`).
- Con 5+ (Dominion), se aplican transformaciones: fuego divide `meteorEvery` por `f` y multiplica `meteorDamage`/`damage` por `u`; rayos suma objetivos; espadas reduce `throwEvery`; espíritus reduce `volleyEvery`; guardia reduce `ringEvery`; veneno reduce `waveEvery` y amplía nubes; escarcha multiplica `beltDamage`.
- **El radio de la build escala áreas de escuela**: `t = radius/baseRadius` multiplica `spreadRadius`, `range`, `radius`, `spikeReach`, `explosionRadius`, `shardReach`; y `attackSpeed/baseSpeed` escala frecuencias (`stormEvery`, `throwEvery`, `volleyEvery`).

**Ejemplo exacto de Fuego (`ee.fire.base`):** `damage 0,08`, `duration 3 s`, `tick 0,5 s`, `spreadRadius 50`, `maxStacks 1`, `legendaryStacks 6`, `meteorEvery 12 s`, `meteorFall 1,5 s`, `meteorRadius 150`, `meteorDamage 5`, `groundShare 0,7`, `groundLife 6 s`, `groundEvery 0,5 s`, `groundMax 4`. **Dominion = Meteoros**: meteoro periódico + suelo que arde. **Mastery**: los moribundos propagan el fuego.

**Proyectiles:** hay proyectiles de escuela (p. ej. espíritus con `pierce`, `soulMark`, `volleyDamage`) y ataques enemigos a distancia. No se reconstruyó la física de cada proyectil; el alcance de escuela se deriva de `range`/`radius` escalados.

---

## 6. Daño, armadura y crítico (pregunta 3)

**Salida (rey → enemigo), en `hit()`:**

- Daño = `build.damage × multiplicadores` (`damageMultiplier`, hooks por fuente/objetivo) × `critMultiplier` si el golpe es crítico.
- **Sin armadura de enemigo**: no se encontró `definition.armor` ni una reducción por armadura en `hit()`. Los sprites `*_armored1/2` existen, pero **no se afirma** que sean solo cosméticos: no se verificó su rol.
- **Sin caída por distancia**: todos los objetivos del círculo reciben el mismo daño base.
- El crítico se decide **una vez por golpe** (`l.critical`) y se aplica a todos los objetivos; no se tira por enemigo.
- `lifesteal` se aplica por golpe acertado; los efectos extra no roban vida (texto del stat).

**Entrada (enemigo → rey), en `hurt()`:**

1. Tiro de esquiva (`dodgeChance`); si esquiva, 0.
2. Divisor `through`.
3. Hook de bloqueo (`blocks`); si bloquea, 0.
4. Reducción: **`daño × 50 / (50 + max(0, armor))`**.
5. Se registra `damageTaken` y la fuente; si `hp<=0`, `lethal`.

**Escalado enemigo por círculo/profundidad** (claves `hp`, `damage`, `speed`):

- HP: `(boss ? 960 : maxHp × 4) × (1 + circle/110)`.
- Daño: `× (boss ? 2,4 : 1,8) × (1 + circle/80)`.
- Velocidad: `× (boss ? 1,5 : 1,22) × (1 + min(0,5, circle/300))`.

**Élites:** `maxAlive 3`, aparecen desde 45 s, probabilidad 3 % → 10 % a los 180 s, HP ×4, daño ×1,5, velocidad ×0,9, oro ×5.

Esto explica mecanismos de mejora: daño base, frecuencia y radio pueden cambiar efectos diferentes. El radio influye en área y parámetros de escuela a la vez. No se compararon sus costes ni retornos en partida, así que no se concluye cuál es más rentable por unidad invertida.

---

## 7. Spawn, director, topes y separación (pregunta 4)

**Topes por tipo (`maxAlive`):** bruto/chamán 2–3, spittern 2, portavelas 2, campana 3, manada de ratas 40, élites 3, wretches 45 con `crowdCap: true`, `arrivalsCap: 180`, `totalAlive: 250`.

**Multiplicador de multitud:** `crowd = min(6, 1 + 1 × floor(n))` (`oi.crowd`), usado para elevar el tope cuando la build tiene `crowdCap`. Es decir, el juego **sube la presión con la profundidad/curva**, no con un número fijo de enemigos.

**Regla de admisión:** el spawner devuelve `null` si:
- ya hay un jefe único vivo,
- se alcanzó `maxAlive × crowd` (si `crowdCap`),
- se alcanzó `arrivalsCap`,
- se alcanzó `totalAlive`.

Los muertos no cuentan; los "sepultados" sí cuentan para el tope del tipo.

**Director:** los encuentros usan un `schedule`/`spawnStream` con `nextSpawn`, `pendingSpawns`, `called`, y un `encounterSeed`; el escalado por sala/círculo se aplica al crear cada enemigo. Hay telemetría de `spawned`, `peakAlive`, `emptySeconds`, `eliteKills`.

**Separación:** **no confirmada**. No hay `separation`, `overlap` ni `boids`; el movimiento por tipo usa `preferred`, `minimum`, `spread`, `orbit`, `wobble`, `flatten` y `burrow`. No se puede afirmar que los enemigos se empujen entre sí; queda como pendiente de observación/ejecución.

**Rendimiento:** con Canvas 2D, sin WebGL, el coste depende de sprites y número de entidades. No se midió FPS ni memoria; sería parte de la fase dinámica.

---

## 8. Upgrades que transforman ataques y persistencia (pregunta 5)

- **Umbrales de escuela:** `masteryAt: 3`, `grandAt: 5`, `grandWord: "Dominion"`. Se aplican por cantidad de piezas de la escuela (`sources`), y el efecto `mastery`/`grand` se marca en los parámetros de la escuela.
- **Rarezas:** probabilidad de portar escuela = 0,4; pesos mágico `[0,8, 0,2]`, raro `[0,75, 0,2, 0,05]`, único `[0,75, 0,2, 0,05]`. Son tiradas declaradas en el bundle, no marketing.
- **Transformaciones:** cada escuela tiene `base`, `mastery`, `grand` y textos; el Dominion cambia el comportamiento (meteoros, tormenta, blizzard, plaga, bastión, acero volador, salva). Los parámetros escalan con piezas y con `radius`/`attackSpeed`.
- **Persistencia:** claves `kdr-device-v1` (ajustes y progreso local), `kdr-cloud-v1`, `kdr-cloud-device-v1`, `kdr-alive-v1`, `kdr-stats-v1`, `kdr-analytics-v1`, `kdr-league-v1`, `kdr-league-unsent-v1`, `kdr-herald-v1`, `kdr-android-carried-v1`, `kdr-race-try-lengths`, `kdr-language`. El bridge `KDRNative` se usa para leer/escribir; hay copia en nube.
- **Consecuencia:** el guardado es **local primero** y sincronizable; no hay dependencia de red para jugar.

---

## 9. Tabla de hallazgos útiles para el gameplay de Momoi

| # | Hallazgo (regla exacta) | Implicación para Momoi | Certeza |
|---|---|---|---|
| 1 | El golpe sale solo si hay objetivo dentro de `radius + enemy.radius`; el reloj queda en 0 hasta que entra | El "foco" puede ser la única entrada y no hay casts al aire; el jugador siente intención, no spam | **A** |
| 2 | Cadencia = `1/attackSpeed` (base 1,05/s) y solo la modifican build/hooks | Separar frecuencia (build) de puntería (input) evita el clicker y permite una mano | **A** |
| 3 | El golpe daña a **todos** los del círculo, sin falloff | El skill es agrupar/priorizar, no precisar; el radio es la palanca de AoE | **A** |
| 4 | Crítico se tira una vez por golpe y se aplica a todo el área | Con muchos guardianes, el crítico por golpe genera picos legibles; el crítico por objetivo genera ruido | **A** |
| 5 | `radius` base 42 escala el círculo **y** el alcance de todas las escuelas | Un solo stat puede unificar área y rango de poderes; cuidado con doble beneficio si hay muchas fuentes | **A** |
| 6 | Armadura entrante usa `50/(50+armor)` | Curva suave sin invulnerabilidad; fácil de comunicar y de testear | **A** |
| 7 | Base de HP normal `maxHp ×4` y daño `×1,8`, con factores de profundidad adicionales descritos en §6; no son multiplicadores repetidos exponencialmente en cada círculo | La dificultad se puede expresar con factores explícitos por profundidad | **A**, lectura delegada |
| 8 | Topes por tipo + `crowdCap` hasta ×6 + `arrivalsCap` 180 + `totalAlive` 250 | Presupuesto de entidades por rol, no un cap global ciego; evita picos de rendimiento y de lectura | **A** |
| 9 | Élites desde 45 s, 3 %→10 %, máx. 3, HP ×4/oro ×5 | Un "evento" periódico con recompensa clara crea ritmo sin oleadas scriptadas | **A** |
| 10 | Mastery 3 / Dominion 5 con transformación cualitativa | Umbrales contables y visibles; la build se memoriza por fantasía, no por porcentaje | **A** |
| 11 | El radio/ataque de escuela escala con `radius` y `attackSpeed` de la build | Los poderes seleccionables pueden compartir stats globales sin perder identidad | **A** |
| 12 | Guardado local + nube con claves versionadas (`kdr-device-v1`, …) | Persistencia barata y migrable; el progreso no depende de sesión | **A** |
| 13 | Modos de apuntado `drag`/`touch` con sensibilidad y háptica opcional | Accesibilidad de control: dos esquemas, no uno "correcto" | **A** |
| 14 | No hay separación/boids evidente; el movimiento es por distancias/orbitas | No copiar "enjambre físico" a ciegas; si Momoi agrupa guardianes, la separación hay que diseñarla aparte | **D** (no hallado) |

---

## 10. Cinco recomendaciones priorizadas para Momoi

1. **P0 — Un solo "foco" que filtre blancos y dispare el reloj, no la cadencia.** Implementar el círculo como filtro (`dist <= foco + radioEnemigo`), con golpe múltiple y sin falloff; la cadencia sale del árbol. Verificación: con el foco vacío no hay golpes; al entrar un enemigo, el primer golpe sale en ≤1 frame.
2. **P0 — Presupuesto de entidades por rol, no cap global.** Copiar el patrón `maxAlive` por tipo + multiplicador de multitud + topes de llegada; en Momoi, sumar un tope de **telegrafías simultáneas** (el equivalente a `arrivalsCap`, pero visual). Verificación: 4–6 guardianes sin amenazas letales no vistas.
3. **P1 — Umbrales 2/4/6 (o 3/5) con transformación visible del guardián**, no solo stats. El Dominion debe cambiar el ataque y la pose; el jugador tiene que nombrar su build sin abrir la ficha.
4. **P1 — Un stat de "alcance" que afecte a todos los poderes**, separado del daño, para que la selección de poderes no exija stats por poder. Cuidado con el doble beneficio: si el stat también amplía el círculo, limitar la sinergia (como KDR hace con clamps).
5. **P2 — Curva de profundidad con multiplicadores explícitos y eventos elites** (tiempo + probabilidad + recompensa), en lugar de escalado oculto. Verificación: el jugador puede predecir que "más abajo pega más fuerte" y ve el porqué.

**No recomendado:** replicar 7 escuelas × 8 ranuras + 261 nodos. Con árbol fijo manual y varios guardianes automáticos, esa combinatoria multiplica la lectura sin mejorar el control (coherente con el informe documental).

---

## 11. Límites, pendientes y notas de método

- **No se ejecutó** el APK ni la build web: todas las reglas son lectura estática del bundle. El comportamiento en runtime (orden de hooks, clamps efectivos, FPS) no está verificado.
- **No se decompiló** `classes.dex`; solo se leyeron cadenas para identificar WebView/bridge. No se instalaron herramientas globales.
- **No se verificó la firma** (sin `apksigner`): no se afirma que el APK sea original de Outlane, solo que el hash coincide con el aportado.
- **Nombres minificados:** las referencias son a archivos, claves y funciones legibles (`strike`, `hit`, `attackClock`, `masteryAt`), no a nombres de clase estables.
- **Cifras:** todas provienen del bundle de esta versión; no se derivaron números de píxeles del video. El contador de skulls del HUD **no** equivale a enemigos simultáneos (es un contador de kills).
- **No se copiaron** assets, textos ni código a Momoi; el `scratch_xapk/` queda solo en este directorio y no se redistribuye.
- **Pendiente dinámico:** separación/empuje entre enemigos, latencia de input táctil, FPS con Canvas 2D en móvil, y si los sprites `armored` cambian stats o solo piel.

---

## 12. Veredicto

La versión **1.8.0 (code 22)** confirma, con código legible, el diseño que el informe documental solo infería: **apuntado por área, cadencia de build, daño masivo dentro del círculo, crítico por golpe, umbrales 3/5 y escalado explícito por profundidad**. La corrección importante es de **stack**: no hay motor de juego nativo, sino **WebView + JavaScript + Canvas 2D**. Para Momoi, lo transferible es el **contrato de control** (foco → objetivo → cadencia) y el **presupuesto de legibilidad**, no la combinatoria de escuelas ni el volumen de nodos.
