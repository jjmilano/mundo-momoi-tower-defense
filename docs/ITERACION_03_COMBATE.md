# Iteración 03 — defender el ritual

Estado: implementación de laboratorio. No es balance final ni validación de diversión.

## Propósito y decisiones

La diversión buscada está en leer amenazas y decidir cuándo y dónde usar poderes. Carlos participa como codiseñador de gameplay, además de desarrollar identidad, arte y lore. Las propuestas de todos se evalúan con el mismo criterio: decisión interesante, claridad y coste de producción.

- Una incursión de 180 segundos de tiempo de juego, dividida en tres fases de 60 segundos. Ganamos si el cristal sigue vivo al terminar el ritual; no hace falta eliminar a todos los enemigos.
- Elegir exactamente dos guardianes distintos entre tres disponibles. Cada uno tiene dos poderes y un talento elegido entre dos alternativas. Las cuatro habilidades equipadas están visibles.
- Posiciones cardinales fijas. Ataques normales automáticos; el jugador elige sector y activa habilidades. Sin movimiento manual de guardianes.
- Un anillo dividido en cuatro segmentos independientes, norte/este/sur/oeste. Una brecha permite atacar al cristal desde ese sector sin destruir los otros segmentos.
- Recargas independientes por habilidad, sin gastar luz. Laboratorio sin desbloqueos, compras ni fortificaciones permanentes que contaminen la comparación de equipos.
- Las fases introducen presión y combinaciones, sin detener el combate para elegir mejoras porcentuales genéricas.
- Perfil de laboratorio separado del progreso anterior. La rama `codex/portabilidad-borrador` conserva la adaptación futura y no se integra aquí.

El temporizador corto es una decisión de experimento: permite repetir y comparar equipos. No determina la duración comercial final. Los nombres de personajes, enemigos y ritual son provisorios hasta trabajarlos con Carlos.

## Guardianes y habilidades

| Guardián | Función | Poder 1 | Poder 2 | Talentos alternativos |
| --- | --- | --- | --- | --- |
| Vigía | Concentrar daño | Descarga sobre el sector | Disparo al enemigo más resistente del sector | Interrumpir con disparo / marcar con descarga para ataques normales |
| Tejedor | Controlar grupos | Raíces que ralentizan e interrumpen | Estallido con beneficio contra enemigos controlados | Raíces más duraderas / estallido que empuja |
| Custodio | Ganar tiempo y recuperar defensa | Protección temporal del sector | Reparación del segmento vivo o del cristal si hay brecha | Protección más duradera / reparación mejorada con poca vida |

Cada pareja debe tener respuestas viables. No introducir inmunidades que vuelvan obligatoria una clase. Proteger, interrumpir y eliminar una amenaza pueden ser soluciones diferentes al mismo ataque anunciado.

## Bestiario inicial

| Rol | Decisión que propone | Regla de lectura |
| --- | --- | --- |
| Básico | Cuánta presión normal podemos dejar pasar | Silueta pequeña, ataque sencillo |
| Corredor | Atender una llegada urgente | Silueta y velocidad distinguibles |
| Rompemuros | Reservar interrupción, eliminarlo o proteger el impacto | Preparación visible antes del golpe fuerte |
| Sanador | Priorizar el apoyo frente al grupo | Preparación de curación y efecto visible |

Primero diferenciar los cuatro enemigos existentes. Un jefe queda como diseño posterior: debe examinar mecánicas aprendidas y tener ventanas comprensibles; no ser solo un enemigo con mucha vida. No se agrega un jefe obligatorio a esta incursión.

## Estadísticas y reglas de balance

Las definiciones editables viven en `data/units.json`, `data/enemies.json` y `data/waves.json`. Son la fuente exacta de valores ejecutables; esta guía explica su intención para no mantener dos tablas divergentes.

- Vida en puntos; daño en puntos por impacto; intervalo, preparación, recuperación, duración y recarga en segundos de simulación; alcance y velocidad en unidades del tablero y unidades/segundo.
- Estimar `DPS nominal = daño / intervalo`. El DPS efectivo depende también de alcance, selección de blanco, trayecto, área y tiempo sin objetivo.
- Para golpes iguales, `impactos = ceil(vida / daño efectivo)`. Cambiar de 62 a 66 puntos cruza el umbral de una descarga de 65: no es un ajuste inocuo aunque sea un porcentaje pequeño. Este ejemplo corresponde a la versión anterior, no fija los valores nuevos.
- Estimar llegada mediante `distancia / velocidad`; agregar preparación para conocer la ventana hasta el primer impacto. El aviso debe dar tiempo para entender, seleccionar sector y actuar.
- Amparo reduce un 75 % el daño recibido desde el sector mientras dura; no tiene una reserva de puntos absorbibles. No apilar armadura, resistencias, crítico, esquiva y penetración hasta que produzcan decisiones que esta versión necesite.
- Los estados de control tienen duración explícita; las repeticiones no deben multiplicar duraciones o daño accidentalmente. Una interrupción cancela la acción anunciada, sin volver inmortal al objetivo.
- Curar no resucita segmentos destruidos. El escudo compra tiempo; no repara vida por sí mismo. Los poderes no consumen recarga si no existe un objetivo válido.
- Un proyectil normal aplica daño al llegar, no antes de que su animación alcance al enemigo. Si su blanco murió, no debe dañar otra entidad por reutilización de índices.
- Las estadísticas de héroes se calibran por función. El Custodio no necesita igual DPS al Vigía; comparar también daño evitado y tiempo ganado.

## Arquitectura y contratos

Usamos Godot y GDScript, señales, JSON editables y el renderer existente. No se incorpora un motor propio, ECS ni framework de habilidades externo.

```mermaid
flowchart LR
    D[JSON de contenido] --> B[Estado de combate]
    P[Equipo, formación y talentos] --> B
    U[Sector y cuatro poderes] --> B
    B -->|status_changed| H[HUD]
    B -->|feedback| V[Renderer y audio]
    B -->|battle_finished| R[Resultado del laboratorio]
```

- `setup(config)` valida dos identificadores únicos conocidos y recibe formación, semilla y talentos. Las definiciones son compartidas e inmutables; la vida y temporizadores pertenecen a instancias.
- `cast_ability(index)` usa índice plano `slot * 2 + habilidad`, entre 0 y 3. `cooldowns` y `cooldown_max` respetan ese mismo orden. El HUD deriva nombres y descripciones de `skills`.
- `rings` y `ring_max` cambian su semántica: cuatro segmentos N/E/S/O, no tres anillos concéntricos. Renderer, barras y curación se actualizan juntos.
- El tiempo del ritual y las recargas avanzan solo durante combate activo. Pausa congela reglas y efectos; velocidad altera tiempo de juego, no las reglas.
- El resultado se emite una vez e incluye diagnóstico de la incursión. No otorga moneda ni altera el perfil anterior.
- La incursión del laboratorio usa semilla 42 para repetir condiciones. El último resultado se conserva localmente en `user://lab_last_result.json`, con equipo, formación y talentos. No se envían estadísticas a servidores.

## Investigación aplicada

Las fuentes siguientes explican decisiones de sus autores, no prueban por sí mismas retención ni diversión de Momoi. Los documentos antiguos se usan como historia de diseño, no como balance vigente.

| Fuente primaria | Evidencia relevante | Aplicación e hipótesis nuestra |
| --- | --- | --- |
| [Lars Doucet, TD para pensar y concentrarse, 2014](https://www.fortressofdoors.com/optimizing-tower-defense-for-focus-and-thinking-defenders-quest/) | Claridad y funciones distintas en Defender's Quest | Tablero completo, amenazas distinguibles y varias respuestas viables; no copiar automáticamente su control del tiempo |
| [Doucet, Distilling DQ2, 2022](https://www.fortressofdoors.com/distilling-dq2-progress-report-for-december-2021/) | Revisión de mejoras para que su efecto sea perceptible | Talentos que cambian comportamiento; evitar menús de aumentos pequeños sin decisión |
| [Doucet, Rebalancing DQ2, 2022](https://www.fortressofdoors.com/rebalancing-dq2-progress-report-for-september-2022/) | Pruebas detectaron dificultad e introducción de personajes demasiado rápidas | Introducir problemas antes de combinarlos, y medir aprendizaje con jugadores nuevos |
| [Soren Johnson, Sid's Rules, 2009](https://www.designer-notes.com/game-developer-column-5-sids-rules/) | Elecciones informadas y consecuencias perceptibles | Describir habilidades y dejar experimentar sin coste persistente |
| [Johnson, selección de unidades, 2016](https://www.designer-notes.com/otc-designer-notes-1-unit-selection/) | Automatización para liberar atención en Offworld | Autoataque y cuatro poderes visibles; navegación no debe competir con timing |
| [Mihir Sheth, God of War, GDC 2019](https://media.gdcvault.com/gdc2019/presentations/Sheth_Mihir_EvolvingCombat.pdf) | Amenazas legibles y control de presión simultánea | Combinar avisos y ventanas de respuesta; no trasladar cámara o combate 3D |
| [Candace Thomas, familias de Diablo IV, 2020](https://news.blizzard.com/en-us/article/23308274/diablo-iv-quarterly-updatefebruary-2020) | Arquetipos, siluetas y combinaciones dentro de familias | Enjambre, corredor, rompemuros y apoyo; vida extra sola no define un rol |
| [Jason Bentley, World Bosses, 2023](https://blog.playstation.com/2023/03/15/how-blizzard-crafts-diablo-ivs-menacing-world-bosses-beta-details/) | Prototipos y ajuste de avisos, tiempos y daño | Futuro jefe con señales y varias soluciones, sin exigir una clase |
| [Riot, cambio a ability haste, 2020](https://www.leagueoflegends.com/en-us/news/game-updates/patch-10-23-notes/) | Reducir porcentualmente recargas tiene crecimiento no lineal en frecuencia | Recargas claras y limitadas; no copiar su sistema de objetos |
| [Tom Cadwell, Counterplay and Teamplay, GDC 2013](https://media.gdcvault.com/gdc2013/slides/822829%20Cadwell_Thomas_Counterplay%20and%20Teamplay.pdf) | Respuestas posibles, claras e interesantes | Ataques anunciados que permitan proteger, interrumpir o concentrar daño |

No se atribuyen lecciones detalladas a videos de Sakurai cuyas transcripciones no pudieron consultarse. No se usan sprites, personajes o música de los referentes comerciales. Continúan assets Kenney CC0 y Pixelify Sans OFL, con avisos incluidos.

## Evaluación de gameplay pendiente

No confundir compilación o simulación con diversión. Este protocolo queda preparado para una sesión de pruebas, no declara pruebas realizadas:

1. Jugadores nuevos identifican objetivo, sector amenazado y habilidades disponibles sin explicación oral.
2. Repetir la misma incursión con cada una de las tres parejas; cambiar una variable por comparación.
3. Comparar uso inmediato de poderes con reservarlos para amenazas anunciadas. Registrar motivo y resultado, no solo cantidad de pulsaciones.
4. Observar si una brecha se entiende y si queda una posibilidad real de recuperación.
5. Preguntar qué cambiarían en la siguiente partida antes de sugerir respuestas.

Diagnósticos útiles: vida perdida por sector/cristal, enemigos que llegan, daño causado/evitado, poderes usados, tiempo en recarga y causas de derrota. Una muestra pequeña es exploratoria; no permite afirmar causalidad sobre retención.

## Documentación y entrega

- Git privado: fuente técnica, investigación con URLs, cambios y evidencia de compilación. Los documentos v1/v2 se preservan como históricos.
- Drive del estudio: documento de diseño de esta iteración y devolución del equipo, enlazado al código. El Doc original de Carlos se conserva.
- [Documento compartido de la iteración 03](https://docs.google.com/document/d/14pZSUZiE1NG-6zjCDnwcarFsnBpqseqlqJCeEjyAzQQ/edit), dentro de la carpeta del estudio.
- Discord: preparar resumen con versión, cambios y enlaces. Enviarlo solo con autorización explícita para publicar el mensaje.
- Demo pública existente: actualizar con el mismo público autorizado y señalar qué versión está publicada. No afirmar compatibilidad móvil mientras siga pendiente.

Pendientes de producción: arte definitivo, lore, economía comercial, loot, campaña, jefes y portabilidad. La investigación sobre ellos no implica aprobar su implementación inmediata.
