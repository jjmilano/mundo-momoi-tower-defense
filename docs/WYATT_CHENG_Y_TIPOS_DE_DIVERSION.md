# Wyatt Cheng, MDA y diseño de Momoi

Consulta: 20 de octubre de 2026, Buenos Aires. Primera investigación documentada; corpus público revisado, no biografía exhaustiva ni visionado de todo el canal.

[Copia de lectura compartida en Drive](https://docs.google.com/document/d/1iqsmr7M3ATar2SjUkcUe_xYnXcWed-5eDMpYZLtypjo/edit). Git conserva el catálogo y las revisiones; Drive facilita la devolución del equipo.

## Resultado que buscamos

Recomendación nuestra: diseñar Momoi para que el jugador sienta **«leí el peligro, elegí una respuesta y mi equipo hizo algo que valió la pena»**. Desafío y expresión de builds como centro, satisfacción sensorial como soporte y momentos de ritmo cómodo entre amenazas. Es una hipótesis para conversar con Carlos y probar con jugadores, no una conclusión del creador ni un cambio automático al juego.

La iteración 03 ya ofrece un laboratorio donde contrastarlo: dos guardianes, cuatro poderes, talentos, cuatro sectores y ritual de tres minutos. Esta investigación no incorpora loot, jefes o nuevas estadísticas al código.

## 1. El reel que compartió José

[Reel exacto de candlesan](https://www.instagram.com/reel/DbysSrxvKu9/).

Se verificó su descripción en la interfaz de Instagram. Cheng presenta Submission como un término del MDA original; para describirlo hoy propone palabras como catártico, grindy o hipnótico. No propone tres categorías nuevas. Presenta MDA como una herramienta posible para explicar por qué un juego divierte. El audio íntegro de ese reel no se transcribió; no se atribuyen afirmaciones adicionales.

## 2. MDA: vocabulario para diseñar una experiencia

El trabajo de **Robin Hunicke, Marc LeBlanc y Robert Zubek** distingue mecánicas —reglas—, dinámicas —comportamientos al jugar— y aesthetics —experiencias emocionales, no solamente estilo gráfico—. Propone ocho categorías no exhaustivas y reconoce que no existe una combinación universal que garantice diversión. Fuente: [MDA, 2004, páginas 1–3](https://users.cs.northwestern.edu/~hunicke/pubs/MDA.pdf).

Las definiciones resumidas siguientes se apoyan en [URF Academy de Riot, módulo 1, página 9](https://www.riotgames.com/en/urf-academy/fun-and-feeling). La columna de Momoi es interpretación nuestra.

| Tipo | Qué placer describe | Posible papel en Momoi |
| --- | --- | --- |
| Sensation / sensación | Disfrute de los sentidos | Impactos, sonidos, animación y cierre del ritual |
| Fantasy / fantasía | Vivir un papel imaginario | Sentirse guardián de un árbol habitado |
| Narrative / narrativa | Vivir una historia | Dar sentido a lo que protegemos y sus habitantes |
| Challenge / desafío | Superar obstáculos y dominar decisiones | Leer un golpe y reservar el poder apropiado |
| Fellowship / vínculo social | Compartir y cooperar | Conversar sobre builds; no exige agregar multijugador ahora |
| Discovery / descubrimiento | Encontrar algo desconocido | Descubrir una interacción útil entre talentos y poderes |
| Expression / expresión | Manifestar elecciones propias | Preferir control, precisión o protección con resultados viables |
| Submission / pasatiempo | Rutina relajada con poca carga mental | Disfrutar el ritmo entre amenazas, sin convertir toda la pelea en automatismo |

Riot plantea diseñar desde sensaciones concretas y reconoce que una misma experiencia puede producir respuestas distintas. Su material es educativo, no una clasificación psicológica definitiva de personas. Aquí lo enlazamos y resumimos; no incorporamos sus materiales docentes o assets al juego. [Módulo y licencia](https://www.riotgames.com/en/urf-academy/fun-and-feeling).

### Submission no equivale a dificultad baja, flow o adicción

Interpretación nuestra: una actividad familiar puede ser satisfactoria por su ritmo aunque no requiera resolver un problema nuevo cada segundo. Eso no obliga a introducir tareas diarias ni farmeo. Tampoco demuestra que alguien esté en flow o tenga una conducta compulsiva: son conceptos diferentes que no medimos aquí.

En Momoi proponemos alternar un tramo legible donde disfrutes cómo responde tu equipo con momentos breves de atención: un Demoledor prepara su golpe mientras aparece un apoyo en otro frente. La frecuencia exacta debe encontrarse jugando. Si todas las amenazas exigen respuesta urgente, fatiga; si ninguna cambia lo que haces, los poderes pueden sentirse decorativos.

## 3. Traducir la emoción a reglas observables

El siguiente ejemplo es nuestro, inspirado en el enfoque MDA:

```mermaid
flowchart LR
    R[Golpe anunciado y habilidades con recarga] --> D[Reservar Amparo o interrumpir]
    D --> E[Sentir que salvé un frente por mi decisión]
    E --> P[Observar y preguntar al jugador]
    P --> R
```

- **Desafío:** mantener una respuesta alternativa si no trajiste Custodio. Si una clase es llave obligatoria, revisar el encuentro antes de sumar estadísticas.
- **Expresión:** dos talentos con nombres distintos no bastan; deberían cambiar cuándo actúas o qué problema prefieres resolver.
- **Descubrimiento:** Raíces + Estallido puede ser una combinación satisfactoria. Si siempre conviene lanzar ambos al recargar, quizá hay una receta fija en lugar de una decisión.
- **Sensación:** la imagen y el sonido confirman lo que ocurre. El daño instantáneo requiere un impacto inmediato; un proyectil con viaje debe resolver al llegar.
- **Fantasía y narrativa:** el ritual debe expresar para quién defendemos. Un texto breve o detalle del entorno puede hacerlo antes de producir una campaña.
- **Ritmo cómodo:** probar respiraciones entre picos. No aprobar pausas largas, enemigos inofensivos ni autojuego por el nombre de una categoría.

No repartir porcentajes inventados entre ocho diversiones ni intentar maximizar todas. Elegir prioridades y observar conflictos sirve más que llenar una ficha con ocho puntuaciones altas.

## 4. Trayectoria: responsabilidades comprobables

- **Diablo III:** Blizzard lo identifica como Senior Technical Game Designer y responsable del rediseño de Thorns of the Invoker. Ayudó a definir objetivos de su Set Dungeon; Alex Sulman lideraba ese proyecto. [Blizzard, 2016](https://news.blizzard.com/en-us/article/19996975/developer-insights-set-dungeons).
- **Sistemas de Diablo III:** ponente de Through the Grinder en GDC 2013. El catálogo oficial enumera iteraciones de recuperación de salud, controles y habilidades. Se verificó ese resumen, no una transcripción oficial completa. [GDC](https://www.gdcvault.com/play/1017794/Through-the-Grinder-Refining-Diablo).
- **Diablo Immortal:** Game Director en la publicación oficial sobre aprendizajes de beta de 2022. El texto tiene secciones de Cheng y de Kris Zierhut; no atribuir todo el diseño de sistemas al primero. [Blizzard](https://news.blizzard.com/en-gb/article/23761596/diablo-immortal-closed-beta-learnings).
- **World of Warcraft: The Burning Crusade:** Additional Design en el texto indexado del manual oficial; la apertura directa del PDF falló. Confirma participación, no dirección ni propiedad exclusiva de sus encuentros. [Manual oficial](https://eu.media.blizzard.com/manuals/wow/eu/bc/wow-bc-manual-enGB.pdf).
- **Second Dinner:** su perfil propio y la página corporativa respaldan el vínculo actual. El cargo Senior Design Director aparece en la captura aportada por José; no se corroboró aquí mediante una ficha corporativa accesible. [Perfil](https://www.linkedin.com/in/wyatt-cheng-4b0b63), [estudio](https://www.linkedin.com/company/seconddinner).
- **Overwatch y StarCraft:** mencionados en su bio de la captura. Responsabilidades y fechas pendientes de contraste primario; no llamarlo director de todos esos juegos.

Los títulos de videos donde narra un diseño propio —por ejemplo Gruul— son pistas primarias para profundizar, no reemplazan revisar lo que cuenta ni acreditan todo el juego.

## 5. También hace juegos pequeños

Su [catálogo personal](https://wyattcheng.com/games/) conecta a Wyatt con candlesan en itch.io y distingue juegos individuales y colaborativos. Entre los casos para estudiar:

- [Amazin' Delivery Service](https://candlesan.itch.io/amazin-delivery-service): juego de colocar paquetes, Godot y física 2D.
- [Feed the Eggheads](https://candlesan.itch.io/feed-the-eggheads): gestionar un ascensor y grupos de comensales, Godot.
- [Deliver Us From Evil](https://candlesan.itch.io/camel): proteger a una sacerdotisa, Unity; el autor describe cómo produjo sus sonidos con objetos cotidianos.
- [Acornville](https://candlesan.itch.io/acornville-fall-harvest-escape-room): escape room con pistas integradas.
- [Seymour on the Sea Floor](https://candlesan.itch.io/seymour): colaboración con Drayzun y Pandan; supervivencia en Unity.
- [Skin Deep](https://www.wyattcheng.com/games/mask/): el catálogo lo presenta como una jam de 2026 con Babylon.js.

No se jugaron estos títulos en esta investigación; las descripciones y motores proceden de las fichas del autor. No implican que tengan código abierto o permiso de reutilizar assets.

En el [postmortem de Zookeeper DJ, 2015](https://wyattcheng.blogspot.com/2015/12/zookeeper-dj-dec-game-jam-ludum-dare-34.html), cuenta que encontró pronto su núcleo y después trabajó contenido y presentación. Explica patrones de aparición para evitar exigir dos posiciones simultáneas, reconoce un selector incómodo y describe un cierre musical ajustado mediante pruebas.

Aplicación nuestra: escribir encuentros que permitan responder, conservar un final reconocible del ritual y no defender una interfaz incómoda por fidelidad al boceto.

## 6. Cuatro videos revisados mediante subtítulos automáticos

Se leyeron transcripciones exportadas desde YouTube, con marcas de tiempo. Son una fuente primaria del contenido publicado, pero pueden contener errores de reconocimiento. No se guardan copias íntegras en Git ni Drive.

### Loot: separar probabilidad y catálogo

[Making an RPG with Loot?](https://www.youtube.com/shorts/HEsdTuOt-Vk), 00:00–02:35.

Cheng explica que una tabla global puede cambiar probabilidades al incorporar o retirar objetos; propone separar rareza y selección del objeto. Su preferencia adicional es una cascada que comprueba primero la categoría más rara. Aclara que sistemas complejos requieren más condiciones.

Análisis nuestro: cascada y tabla por rareza son alternativas, no dogmas. En una cascada las probabilidades posteriores son condicionales. Si queremos 2 % legendario y 18 % raro global, después de fallar legendario la tirada de raro debe ser `0,18 / 0,98 ≈ 18,367 %`. Usar 18 % directamente daría 17,64 % global. Definir y documentar la probabilidad final antes de implementar.

Para Momoi: investigar recompensas que abran builds; implementar loot después de validar que la pelea merece repetirse. No crear un servicio de economía ni tablas anidadas ahora.

### Armadura: mirar supervivencia, no solo el porcentaje

[The Simple Math Hiding in Your Favorite Games](https://www.youtube.com/shorts/IzHAjV8YEW4), especialmente 00:31–01:27 y 02:13–02:58.

Explica cómo una resta fija por golpe afecta de forma diferente ataques rápidos y lentos, y propone interpretar una curva defensiva en supervivencia. Su comparación entre juegos es didáctica; no es una especificación de cada parche.

Análisis matemático nuestro, para un posible modelo futuro:

`mitigación = A / (A + K)`

`daño recibido = daño base × K / (A + K)`

`vida efectiva = vida × (1 + A/K)`

Estas equivalencias suponen A no negativo, K positivo, daño compatible con esa defensa y ausencia de otros sistemas. La mitigación porcentual se aplana, pero la vida efectiva aumenta linealmente con A si lo demás se mantiene. Los golpes discretos generan umbrales y el redondeo también importa.

**Matiz verificado:** Diablo II usa Defense Rating para modificar la probabilidad de recibir un impacto; no reduce el daño de un golpe que conecta. No confundir semejanza algebraica con igualdad de mecánica. [Arreat Summit oficial](https://classic.battle.net/Diablo2exp/basics/characters.shtml).

Momoi todavía no necesita armadura universal. Una protección plana podría ser útil si queremos un contraataque explícito al enjambre; si no buscamos esa asimetría, sería un efecto secundario que deberíamos evitar.

### Elegir K desde una intención

[Armor Formula Part 2](https://www.youtube.com/shorts/HecTqtkoWyg), 01:24–02:18.

Cheng propone fijar mitigación deseada, asignar números legibles al equipo, sumar su presupuesto y resolver la constante. No hay un K universal correcto. Sus ejemplos históricos de juegos no se verificaron como balance actual.

Ejemplo nuestro: A = 30 y mitigación objetivo 25 % implican `K = A × (1-m) / m = 90`. Primero decidir qué supervivencia compramos; después elegir números y presentación. Esta ecuación no autoriza añadir un atributo que no produzca decisiones útiles.

### Tissue test: proteger la primera impresión

[What's a Tissue Test?](https://www.youtube.com/shorts/FgbdQS4pLHA), 00:00–02:24.

Cheng señala que la primera mirada de una persona no puede repetirse. Propone reducir la presión sobre el participante, evitar explicar cada duda, preguntar qué esperaba y registrar la intervención cuando haga falta ayudar. Un moderador distinto del creador puede reducir respuestas complacientes.

Protocolo nuestro: dar el enlace a personas nuevas con una introducción breve, observar dónde dudan, no enseñarles la build y preguntar al terminar qué intentaban resolver. José y Carlos ya conocen demasiado el juego para representar por sí solos a un principiante.

## 7. Otros aprendizajes profesionales contrastados

- [Q&A 2.3.0, Blizzard, 2015](https://news.blizzard.com/en-us/article/19889980/patch-2-3-0-developer-q-a-transcript): distinguir señales útiles para decisiones inmediatas de buffs que solo confirman un estado. Cheng también explica un caso donde velocidad de ataque no debe beneficiar dos veces al mismo efecto. Aplicación nuestra: legibilidad de duración y evitar escalados dobles accidentales.
- [Set Dungeons, 2016](https://news.blizzard.com/en-us/article/19996975/developer-insights-set-dungeons): objetivos que expresan un estilo de juego concreto. Aplicación nuestra: futuros retos de interrupción o defensa por sectores, sin hacer todo una carrera de DPS.
- [Developer Chronicles: Eras, 2016](https://news.blizzard.com/en-gb/article/20304671/developer-chronicles-eras): Cheng revisa una hipótesis de reinicios de clasificaciones cuya emoción resultó poco duradera. Aplicación nuestra: más resets no garantizan ganas de repetir; comparar resultados dentro de la misma versión de balance.

## 8. Catálogo y cobertura

El archivo `CANDLESAN_CATALOGO.json` contiene **53 piezas identificadas** en el canal: títulos, enlaces y estado de revisión. Es una captura de lo accesible durante la consulta, no garantía de agotar toda su producción. Cuatro se revisaron mediante transcripción; no se presenta el resto como visto.

Lecturas siguientes con contenido todavía pendiente:

- [Respuesta de controles](https://www.youtube.com/shorts/jl7OYBo_oIU).
- [Gruul y Musical Chairs](https://www.youtube.com/shorts/LsY3FHxBVgw).
- [Control de aleatoriedad](https://www.youtube.com/shorts/2anY9ICA-Pg).
- [Examen en cámara lenta](https://www.youtube.com/shorts/xiwG4HwW8H0).
- [Magic Find y problema de diseño](https://www.youtube.com/shorts/kJ08SA90Cwg).
- [Grind y alternativas](https://www.youtube.com/watch?v=9UpeKknwayc).

## 9. Qué hacemos con esto en la próxima sesión

1. José y Carlos escriben qué debería sentir alguien en una buena partida y qué experiencia no buscamos. Propuesta inicial: dominio táctico, identidad de equipo y satisfacción al defender.
2. Jugadores nuevos prueban la misma incursión; registrar acciones y expectativas, sin darles las categorías MDA antes de jugar.
3. Buscar momentos concretos: decisión de guardar un poder, sorpresa útil, tramo agradable, confusión y derrota comprendida o injusta.
4. Comparar las tres parejas. Si una opción elimina decisiones o una clase resulta obligatoria, revisar roles y encuentros.
5. Cambiar una hipótesis por versión y documentar efecto. Loot, jefes y progresión deben sostener esa experiencia, no tapar un combate débil.

Preguntas posteriores para Carlos: ¿qué tiene de valioso la ciudad que defendemos?, ¿qué personalidad debe sentirse al jugar cada guardián?, ¿qué costumbres enemigas podemos convertir en señales y decisiones? Sus respuestas ayudan tanto a gameplay como a lore.

## Límites de esta investigación

Se distingue descripción del autor, ficha oficial, texto indexado, transcripción automática y propuesta nuestra. No se verificaron fórmulas actuales de todas las franquicias, no se jugaron los títulos del catálogo, no se transcribió el audio del reel ni se investigó vida privada. Las credenciales del autor no vuelven correcta toda propuesta: cada una debe encajar con nuestro objetivo y admitir crítica.
