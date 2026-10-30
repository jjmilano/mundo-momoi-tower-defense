# Investigación 15 — King Dies Rich

**Corte de consulta:** 30/10/2026. **Uso:** referencia de mecánicas para Iteración 15 de Mundo Momoi. **Estado:** investigación documental y visual; no es una especificación de copia ni una validación integral del juego.

## Recomendación de diseño

Tomar de King Dies Rich el principio de **apuntado espacial con ataque automático**: el jugador mueve un foco al lugar o amenaza que le importa y el básico se resuelve sin pedir un botón por golpe. En la Iteración 15 de Momoi, aplicar este foco solo al básico del guardián seleccionado; los brotes/add-ons conservan el ataque automático que ya tienen. Así el apuntado agrega una decisión de prioridad, y el cambio de héroe decide qué guardián recibe ese foco. Momoi mantiene la identidad del árbol, el escuadrón, las señales de peligro y las ventanas de timing que King Dies Rich no documenta como interacción manual.

Las siete escuelas y sus umbrales se documentan aquí como una referencia completa de builds por afinidad. Si ese principio resulta útil más adelante, Momoi puede desarrollarlo desde sus guardianes y su árbol, con nombres y efectos propios. En esta etapa, probar el núcleo de foco y cambio de héroe; evaluar un árbol persistente, equipo, gemas, comercio o torneos en decisiones posteriores. El árbol de mejoras permanente de King Dies Rich es distinto al árbol/santuario central de Mundo Momoi.

## Alcance y límites de evidencia

Revisé las páginas oficiales de King Dies Rich y sus fichas de Google Play y Steam, y observé el video que compartió José. Los textos de tienda y del sitio describen el producto anunciado; por sí solos no certifican todos los comportamientos de cada build. El video prueba lo visible en esa captura, no sus reglas internas. No inspeccioné binarios, datos privados, compras ni servicios del servidor; no ejecuté una partida completa ni probé el flujo de monetización. No hay observación con jugadores.

### Fuentes

| ID | Fuente primaria / evidencia | Alcance útil |
|---|---|---|
| **W** | [Sitio oficial](https://kingdiesrich.com/) — [Gameplay](https://kingdiesrich.com/#gameplay), [escuelas](https://kingdiesrich.com/#schools), [bestiario](https://kingdiesrich.com/#bestiary), [salas](https://kingdiesrich.com/#halls), [reino](https://kingdiesrich.com/#kingdom), [King of Kings](https://kingdiesrich.com/#king-of-kings), [plataformas y controles](https://kingdiesrich.com/#platforms), [FAQ](https://kingdiesrich.com/#faq). | Descripción más extensa del navegador: combate, sistemas, progresión, economía, modos y FAQ. Consultado 30/10/2026. |
| **P** | [Google Play — King Dies Rich, Outlane, Inc.](https://play.google.com/store/apps/details?id=com.outlane.kingdiesrich) | Ficha móvil y descripción del desarrollador. Indica actualización del 27/10/2026, juego en paisaje, control táctil, soporte offline, ausencia de anuncios y compras dentro de la app. |
| **S** | [Steam — King Dies Rich, app 5377410](https://store.steampowered.com/app/5377410/King_Dies_Rich/) | Ficha oficial del desarrollador/editor Outlane. Al 30/10/2026 indica salida planeada para el 12/11/2026; por tanto no la traté como build jugable disponible. |
| **V** | Video recibido: `C:\Users\jjmil\Downloads\WhatsApp Video 2026-10-30 at 10.18.27 AM.mp4`; hoja de contacto [contact.jpg](media/research15/contact.jpg). | Captura de gameplay y menús en español. No aparece versión/build identificable en los cuadros inspeccionados. |

## Inventario por mecánica

### 1. Núcleo de combate y apuntado — prioridad alta

**Documentado por W/P/S:** el rey permanece sentado en el trono. El jugador coloca una zona/círculo de ataque sobre la horda; el rey golpea automáticamente dentro de esa zona. El control táctil admite arrastrar y, según Google Play, también apuntado por toque directo. En escritorio, el sitio menciona ratón o gamepad. Las mejoras pueden aumentar la velocidad de ataque. La decisión activa descrita consiste en decidir **dónde concentrar los golpes y qué amenaza atender**.

**Visible en V:** el trono permanece en el centro mientras los enemigos entran desde los bordes. Un círculo de foco grande con punto de mira se mueve por el campo y aparecen flechas/efectos de ataque sin un botón de ataque por golpe. También se ven la vida del rey, el tiempo de asedio, monedas y bajas. En algunos cuadros se solapan un círculo grande y otro menor alrededor del blanco; la función exacta de cada anillo no queda demostrada solo por la captura.

**Límite:** no hay timing manual de cada golpe descrito en W/P/S ni visible como una orden separada en V. Las fuentes tampoco detallan cadencia base, alcance, daño, prioridad automática si el foco queda vacío, tolerancia de apuntado, interacción con jefes ni qué ocurre al cambiar de dispositivo de entrada. No asumir que el jugador mueve al rey ni que cada golpe se sincroniza con una ventana.

### 2. Siete escuelas y umbrales de equipo

**Confirmado por W/P/S:** las escuelas son Fuego, Hielo, Veneno, Rayo, Guardia, Hojas y Espíritus. El equipo tiene afinidad de escuela. La descripción pública marca **1–2 piezas** como efecto base, **3** para Mastery y **5** para Dominion. La promoción de Steam resume la combinación como equipar varias piezas de una escuela; Google Play confirma ambos umbrales.

**Ejemplos descritos:** Fuego prende fuego a enemigos; con tres piezas, los enemigos que mueren propagan el fuego; con cinco, caen meteoros y queda el suelo ardiendo. Las fuentes citan congelar grupos, encadenar rayos, rodear el trono con hojas y desplegar arqueros espirituales. El sitio menciona una andanada de flechas espectrales como poder de escuela. No ofrece una tabla completa de habilidades para las siete escuelas.

**Pendiente:** efecto exacto de cada nivel de Hielo, Veneno, Rayo, Guardia, Hojas y Espíritus; si todos tienen el mismo patrón base/3/5; y números, tiempos, escalado y restricciones. La palabra “set” también se usa para piezas de equipo de colección. No está aclarado si esos conjuntos son la misma regla que reunir piezas de una escuela; mantener ambos conceptos separados en el inventario.

### 3. Botín, equipo, armería y forja

**Confirmado por W/P/S:** el juego ofrece ocho espacios descritos como corona, báculo, mano secundaria, manto, botas, amuleto y dos anillos. El botín incluye piezas raras, legendarias y de conjunto, con bonos y efectos de escuela; las piezas más raras aparecen más profundo. Entre asedios se puede comparar/equipar, vender objetos, visitar el mercado y usar al herrero para mejorar equipo o reformar propiedades. El sitio dice que cada pieza visible cambia el aspecto del rey.

La **Horda** conserva cada legendario y pieza de conjunto encontrada. Hallar un legendario repetido permite fusionarlo y aumentar su rango; el sitio también describe forjar copias con fragmentos. Completar la colección abre la búsqueda de versiones Ancient y la colección concede bonos permanentes conforme crece. No se publican probabilidades de caída, tablas completas de atributos, precios de reforge ni reglas de conversión de todos los objetos.

**Visible en V:** la Armería agrupa equipo por escuela y muestra la ficha de los objetos; la Forja tiene controles separados de “Mejorar” y “Reforjar”. Un panel de mejora compara valores como daño, aguante, alcance y armadura e indica un coste en oro. En el resultado de un asedio se ofrece vender chatarra. Son estados de una captura, no una especificación de los costes o rangos.

### 4. Gemas y ranuras

**Confirmado por W/P/S:** las gemas se colocan en el trono; se pueden retirar/cambiar libremente según el sitio. Combinar **tres gemas iguales** produce una más fuerte. El árbol del reino permite desbloquear más gemas, más ranuras y fusión hasta rango VI; se mencionan engastes de oro para gemas legendarias. El sitio nombra Rubí, Zafiro, Esmeralda, Amatista y Diamante.

**Visible en V:** la pestaña de gemas separa las gemas del trono de las gemas sueltas y muestra acciones de fusionar y vender sobrantes. El cuadro presenta cinco posiciones del trono, con cuatro gemas de color y una posición tipo castillo; no interpreto esa imagen como capacidad máxima ni como disponibilidad universal.

**Pendiente:** efecto estadístico de cada color/rango, tasas de caída, reglas de gemas legendarias y costes/condiciones de cada ranura. La captura no basta para reconstruir esas fórmulas.

### 5. Árbol permanente del Reino

**Anunciado por W:** el sitio presenta 261 mejoras permanentes y 53 edificios repartidos en seis ramas. Al completar esa parte se abren seis coronas, trece edificios más y una segunda fila de niveles para los antiguos. Las ramas descritas son:

| Rama | Efectos que declara el sitio |
|---|---|
| Arsenal | Daño/ventaja contra élites y jefes, además de ejecución de enemigos rezagados. |
| Ciudadela | Más vida, curación más rápida y una última resistencia contra la muerte. |
| Tesoro | Más oro, monedas afortunadas, cofres reales, mercado y una bóveda que llena oro durante la ausencia. |
| Forja | Más botín, mejores tiradas, legendarios más pronto; acceso al herrero. |
| Minas y Joyero | Más gemas, rangos de fusión, ranuras del trono y engastes de oro. |
| Ceca | Saco de oro que se lanza al punto apuntado; la mejora lo hace más pesado, rápido y amplio, y lo hace estallar en monedas. |

**Visible en V:** la pestaña Reino muestra un árbol grande alrededor de un castillo, nodos conectados y ramas identificadas como Arsenal, Hacienda/Tesoro, Ciudadela, Minas, Ceca y otras. El contador visible marca “150/152 construidos” en ese estado de cuenta. Lo registro como progreso visible de esa captura; no lo equiparo al total de 261 mejoras del texto web porque las fuentes no explican la diferencia de conteo/desbloqueo.

**Diferencia de ficha:** Google Play enumera Arsenal, Ciudadela, Tesoro, Forja y Minas; esa lista resumida no menciona Ceca ni Joyero. No prueba que falten en la build móvil: el video sí muestra Ceca y la ficha puede abreviar las ramas.

### 6. Salas, círculos, jefes y enemigos

**W describe cuatro salas por progresión:** Sala del Trono, Cripta, Capilla y Madriguera (Warrens). Cada una termina en un jefe; derrotarlo abre la siguiente. Tras la cuarta, la progresión sigue por círculos infernales con nombres de pecados —por ejemplo Avaricia, Orgullo e Ira— y dificultad creciente. No hay una última sala anunciada. El sitio anuncia 20 tipos de enemigos en cuatro salas, pero el texto público no nombra con detalle los veinte. Steam confirma el descenso por círculos al derrotar jefes, sin enumerar cuatro salas.

| Sala | Jefe | Respuesta que describe W |
|---|---|---|
| Sala del Trono | Gigante de Hueso | Enemigo acorazado con golpes lentos y pesados; atacar entre golpes. |
| Cripta | Líderes de la Manada | Rodean el trono, saltan, golpean al aterrizar y llaman ratas. |
| Capilla | La Lamentadora | Las velas la mantienen con vida; apagar todas. |
| Madriguera | Gran Chamán | Romper la litera; cae y revive una vez junto con los muertos. |

El sitio también describe esqueletos soldados, zombis, arqueros de hueso, ladrones que huyen con cofres, gules que cargan, gusanos que escupen, fantasmas que vuelan a velas, portadores de velas, hordas de wretches, abanderados, lanzadores y chamanes de tambor. Ejemplos de contrajuego: atrapar al ladrón para obtener el cofre, atacar al gusano cuando se hincha y priorizar al chamán que reanima.

**Diferencia importante:** la ficha oficial de Google Play enumera solo Trono, Cripta y Capilla, y menciona al Gigante de Hueso, gules melenudos/encadenados y la Lamentadora; no incluye Madriguera ni Gran Chamán. El sitio y Steam anuncian una progresión de cuatro salas. Al 30/10/2026 la ficha móvil estaba actualizada el 27/10, pero no publica allí un número de versión verificable. Tratarlo como diferencia de contenido documentado por plataforma/corte, no como una sola lista cerrada.

**Visible en V:** la pantalla de descenso informa ocho salas superadas y muestra dos círculos/etapas: El Castillo y Avaricia. Cada uno ofrece cuatro escenarios: Sala del Trono, Cripta, Capilla y Madriguera. La pantalla dice que se elige dónde empieza el asedio, lo que sugiere inicio desde una sala desbloqueada; no se probó el efecto real de elegir cada opción. Esto cuadra visualmente con cuatro salas por círculo, sin demostrar que todas las etapas estén completas en todas las builds.

### 7. Economía y final de asedio

**Gold/oro:** W dice que los enemigos sueltan monedas, equipo y gemas, y que el botín queda guardado al caer; también afirma que todo lo conseguido en el asedio ya quedó bancado antes de la derrota. Google Play confirma que oro, equipo, gemas y progreso del Reino se conservan cuando termina un asedio. El Tesoro puede aumentar el oro de cada asedio y ofrecer cofres/mercado; la bóveda se llena mientras el jugador está ausente.

**Coronas:** W describe una moneda premium que también se gana jugando. Se puede gastar en fragmentos para forjar copias de legendarios, oro, una segunda oportunidad ante un jefe y más intentos de King of Kings. El sitio anuncia compras opcionales y dice que los paquetes indican su contenido. No consulté precios ni realicé compras.

**Royal Decree:** W presenta una temporada de 30 días y 30 pasos. La fila gratuita es para todos; una compra única habilita la fila real y progresa al doble, sin renovación automática. La ficha móvil no describe este pase; no asumir que está disponible en todos los clientes.

**Lo que muestra V:** la pantalla posterior a un asedio indica 1:05 sobrevivido, 2 oleadas, 95 bajas y +271 oro. Ofrece “Duplicar oro” con icono de corona y número 2, “Conservar todo” y vender chatarra por oro. La captura no demuestra si el botón duplica por gasto, compra o recompensa, ni si “conservar todo” confirma el banco o conserva solo los objetos. Esto queda pendiente porque la interfaz del clip no se reconcilia por sí sola con la banca instantánea que promete W.

En las pantallas del clip también se ven tres contadores con iconos distintos; puedo identificar oro y coronas por la descripción oficial, pero no asignar con seguridad el contador restante ni sus reglas.

La página web dice que no se vende nada aleatorio. Google Play, a la vez, muestra la clasificación “compras integradas (incluye elementos aleatorios)”. Es una discrepancia entre el texto de compra y la etiqueta de clasificación: no alcanza para afirmar que existan cajas pagas ni para descartarlas. Debe verificarse en el cliente antes de modelar cualquier economía.

### 8. Retención y colección — observar sin inventar “dailies”

**Retención confirmada por W:** la muerte no borra oro, equipo, gemas ni progreso del Reino; cada caída financia mejoras para empezar más profundo. Hay profundidad infinita anunciada, un bestiario que sube de marco bronce a plata y oro al derrotar suficientes enemigos de un tipo, y una Horda que guarda coleccionables y desbloquea rangos/Ancient.

**King of Kings, torneo semanal (W):** abre después de superar Círculo I. Cada intento es un asedio que continúa hacia abajo hasta morir; la puntuación es el oro que lleva el rey al final, y solo cuenta el mejor intento semanal. El sitio habla de un ticket gratuito cada ocho horas, treinta reyes por grupo, ligas Bronce/Plata/Oro/Corona, ascenso de los cinco primeros y descenso de los cinco últimos. Los primeros diez reciben coronas; los tres primeros además obtienen fragmentos y un cuadro en el Salón de la Fama. El ganador de la liga más alta es “King of the World”; el sitio dice que el servidor reproduce cada intento con las reglas del juego.

**Social:** el enlace de invitación concede una cabeza cosmética a ambos jugadores cuando la persona invitada supera el Círculo I.

**Pantalla de V:** además de la selección de salas, el clip muestra una pestaña titulada “Salón de la Fama”, progreso 24/61, un texto de bonificación porcentual al oro de cada asedio y un botón “Recoger” con una cantidad. No hay suficiente contexto para afirmar que sea la misma función que la recompensa/cuadro del torneo King of Kings. Mantener la observación separada.

No encontré en las fuentes primarias consultadas una recompensa diaria de inicio de sesión. El ticket cada ocho horas corresponde a intentos de un torneo semanal, no debe describirse como “premio diario”.

### 9. UX, guardado y plataformas

| Cliente | Comportamiento documentado |
|---|---|
| Navegador (W) | Gratis en navegador; el sitio dice que salas, escuelas y edificios están abiertos y que las compras son opcionales. Sin descarga/tienda ni cuenta requerida para iniciar; ratón o gamepad en escritorio, arrastre táctil en móvil/tablet y orientación horizontal. El sitio habla de guardado local tras asedios/compras, copia en servidor y sincronización entre dispositivos con correo y código de un solo uso. Anuncia 15 idiomas. |
| Android (P) | Teléfono/tablet en horizontal, toque, ajustes de sonido y vibración opcional; juego offline, sin anuncios ni cuenta requerida. Tiene compras integradas. El texto de versión móvil enumera tres salas. |
| Steam (S) | Windows, macOS y Linux anunciados; single-player, Steam Cloud y soporte de mando. Salida planeada 12/11/2026, posterior a este corte. |

Los alcances de guardado y red difieren: torneo y sincronización web requieren servicios online, mientras que la ficha Android declara juego offline. No asumir que funciones online funcionan offline ni que el progreso local se sincroniza sin iniciar sesión.

## Diferencias y preguntas abiertas

| Tema | Evidencia disponible | Qué sigue abierto |
|---|---|---|
| Salas | W: cuatro; P: tres; S: círculos sin enumerar salas; V: selector con cuatro por círculo y ocho salas superadas. | Si es diferencia entre build móvil/browser o ficha abreviada; versión exacta del clip/app. |
| Banco de botín | W/P dicen que el valor persiste; V muestra una pantalla con conservar/duplicar/vender. | Qué confirma cada botón y si la pérdida puede descartar un objeto. |
| Monedas/compra aleatoria | W: compras transparentes, no aleatorias; P: etiqueta de compras incluye elementos aleatorios; V muestra tres contadores distintos. | Identidad/uso de las monedas del video, mecanismo real señalado por la clasificación y costes. |
| Árbol | W: 261 mejoras, 53 edificios en seis ramas; V: 150/152 construidos en una cuenta. | Semántica de contadores, desbloqueos y relación entre contenido total y disponible. |
| Salón de la Fama | W: galería del torneo semanal con premios; V: otra pantalla 24/61 y bonificación de oro. | Si comparten datos o son dos sistemas diferentes. |
| Builds de escuela/equipo | Nombres, umbrales 3/5 y algunos ejemplos, sin tablas. | Bonos numéricos, seis escuelas con efecto completo, probabilidades y sets de equipo. |
| Balance y diversión | Descripción oficial y una captura. | Ritmo real, dificultad, claridad y agencia con jugadores; las fuentes no lo prueban. |

## Adaptación viable a Mundo Momoi

> Propuestas históricas de la investigación15. El contrato vigente es PLAN_MAESTRO_16_REEMPLAZO.md: apuntado directo de trayectoria/área y cadencia automática, sin retorno a blancos automáticos al perder el foco. Las propuestas de asistencia de esta sección no describen el comportamiento implementado ni deben usarse para reintroducirlo.

El proyecto ya tiene un núcleo diferente: árbol como objetivo, dos/tres guardianes con puestos, ataques básicos y selección automática de blancos, poderes activados por el jugador y señales de timing. En Iteración 14 se cambia el héroe enfocado tocando su retrato y con Q/E. En la Iteración 15 acordada, el nuevo foco modifica solo el básico del héroe seleccionado y los brotes/add-ons siguen automáticos. Por eso la mejora apropiada no es reemplazarlo por un rey estático ni llevar un cursor que mande a todos.

| Referencia KDR | Estado del baseline Momoi 14 documentado | Lectura para Iteración 15 |
|---|---|---|
| Zona de apuntado y ataque automático dentro del foco | No documentado todavía: los básicos eligen blancos automáticamente; los poderes son manuales. | Trabajo nuevo acotado al héroe activo; no atribuirlo al runtime existente antes de integrarlo y verificarlo. |
| Cambio de héroe | Ya disponible tocando retrato y con Q/E. Un gesto swipe específico no está documentado. | Mejorar acceso/lectura sin quitar toque y teclado. |
| Árbol permanente de Reino y economía de 261 mejoras | No hay paridad documentada. El árbol/santuario de Momoi es objetivo del combate y las mejoras de Iteración 14 duran la incursión. | No llamar “metaprogresión de Reino” a la progresión de Momoi ni asumir persistencia entre partidas. |
| Siete escuelas, umbrales 3/5, equipo por afinidad | No implementado/documentado como sistema de Momoi. Armería ya existe para elegir equipo y amuletos, con otra función. | No añadir el catálogo de escuelas para hacer viable el apuntado. |
| Botín persistente, herrero, reforge, Horda/Ancient, gemas 3:1 | No implementado/documentado en Iteración 14 como loop de KDR. | Dejarlo fuera de P0; el inventario y su economía necesitan decisión propia. |
| Mercado, monedas de compra, torneo semanal, Royal Decree | No implementado/documentado como parte del baseline actual. | Fuera de Iteración 15; requieren definir persistencia, economía y operación online. |
| Cuatro salas/círculos de KDR y su bestiario | No es el modelo de encuentros de Momoi 14, que conserva sus oleadas y amenazas. | No migrar contenido o nombres; comparar solo el principio de control que sirva al combate. |

**Propuesta P0 — Iteración 15, foco de ataque y cambio de héroe.**

1. El foco táctil/mouse se asigna primero al guardián activo; el jugador puede arrastrarlo a un blanco o zona prioritaria. La orden sesga el blanco automático del activo, limitada por alcance, puesto y reglas de combate ya existentes. Si el foco se vuelve inválido, el guardián retoma su selección automática.
2. Cambiar de guardián debe ser inmediato y explícito. Mantener toque de retrato y Q/E; permitir swipe entre retratos si el HUD lo soporta, con selección visible y alternativa accesible de toque/teclado. No usar swipe en el campo de batalla como única forma de cambiar héroe.
3. El foco no imparte órdenes de movimiento al escuadrón completo. Los brotes/add-ons continúan atacando automáticamente; no cambiar el comportamiento de los demás guardianes más allá del contrato acordado para Iteración 15. Las habilidades firma/manuales siguen separadas del apuntado básico.
4. Conservar la lectura de cargas, curaciones, interrupciones y ventanas de timing de Momoi. El apuntado añade **a quién priorizar**, no un minijuego de precisión o ritmo que la referencia no documenta.

**Criterios de aceptación propuestos para P0:** se ve qué héroe está activo y cuál es su foco; cambiar de héroe no lanza una habilidad ni pausa el combate; marcar una amenaza cambia de forma perceptible el blanco del activo sin arrastrar a todo el escuadrón; al morir o salir de alcance el blanco, hay retorno claro a la lógica automática; las señales de timing siguen legibles con mouse y toque. Validar en el encuentro existente con las mismas semillas/oleadas antes de tocar daño, composición o dificultad.

**P1 — árbol/progresión, solo después de observar P0.** Reutilizar el árbol y las decisiones temporales ya existentes en Mundo Momoi; separar explícitamente mejora de esta partida y progreso permanente. Si las pruebas muestran una decisión estratégica entre partidas, diseñar una rama pequeña que exprese identidades/roles de guardianes. No copiar el catálogo de 261 mejoras, las seis ramas o la economía de King Dies Rich.

**P2 — capas de contenido solo si se justifican.** Inventario persistente, equipo por afinidad, reforge, gemas, moneda premium, torneos, pase de temporada y sincronización online multiplican UI, balance, guardado y operación. Ninguno es requisito para comprobar si apuntar y alternar héroes mejora las decisiones del combate de Momoi. No afirmar que merchant, siete escuelas o metaprogresión económica ya existan en Mundo Momoi.

**Cómo evaluar:** comparar una sesión con el sistema actual y otra con foco+switch sobre el mismo calendario y composición; observar cambios de blanco, amenazas interrumpidas, tiempo de reacción, uso de poderes y si el jugador puede explicar por qué cambió de héroe. Una simulación prueba reglas reproducibles, no diversión. La preferencia por una variante requiere prueba con jugadores.

## Evidencia visual local

Los tiempos son segundos del archivo de WhatsApp, no marcas del reloj del juego.

| Evidencia | Imagen derivada | Observación limitada |
|---|---|---|
| Hoja de contacto completa | [contact.jpg](media/research15/contact.jpg) | Selector con “8 salas superadas”; Castillo y Avaricia; cuatro botones de sala por círculo. Combate con rey fijo y foco circular. |
| Combate | [frame_18.jpg](media/research15/frame_18.jpg), [frame_57.jpg](media/research15/frame_57.jpg) | Rey y barra de vida centrados; retícula/círculo de ataque lejos del trono; proyectiles/efectos automáticos; en frame 57 hay un efecto circular grande alrededor del objetivo. |
| Resultado de asedio | [frame_74.jpg](media/research15/frame_74.jpg) | Tiempo, oleadas, bajas, oro y controles de resultado/venta/duplicación. |
| Reino | [frame_84.jpg](media/research15/frame_84.jpg) | Árbol de mejoras y contador de construcción de esa cuenta. |
| Tesoro | [frame_92.jpg](media/research15/frame_92.jpg) | Colección 13/39 y +13% de oro por asedio; botón para recoger una cantidad. |
| Forja | [frame_96.jpg](media/research15/frame_96.jpg) | Comparación de atributos, precio y botones de mejorar/reforjar. |
| Armería y gemas | [frame_100.jpg](media/research15/frame_100.jpg), [frame_104.jpg](media/research15/frame_104.jpg) | Equipo agrupado por afinidad; pestaña de ranuras y gemas sueltas, fusionar/vender. |

Las capturas extraídas se guardaron en `artifacts/research15/frames/`. Los archivos y la imagen de contacto son evidencia visual secundaria; las reglas se atribuyen a las páginas oficiales indicadas arriba.
