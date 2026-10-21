# Iteración 10 — guardia móvil y una lectura más clara

**21/10/2026 · Publicada.** La iteración 10 está disponible en la misma URL. El historial de la 09 queda preservado en [Oleadas y apoyos](ITERACION_09_OLEADAS.md).

## Motivo y criterio

José describió la iteración 09 como difícil de entender y simplona, con un HUD grande y demasiado texto en Guardianes y Armería. Pidió mejorar el movimiento y sumar shaders. Esta ronda conserva el combate automático y los poderes con objetivo automático, y prueba dos vías para responder a esa devolución: una primera línea que intercepta y retiene amenazas, y una interfaz de refugio más visual y compacta.

La hipótesis es que interceptar a dos enemigos puede hacer que el Paladín tenga una función legible durante la pelea, y que acercar a los guardianes por rol reduzca los momentos en que no llegan al frente. Las tarjetas y métricas compactas buscan reducir lectura antes de entrar al combate. Eso todavía requiere observación con José y otras personas; los números del bot no prueban que la decisión se sienta clara o divertida.

## Encuentros

La iteración cambia el total de 110 a 80 enemigos y redistribuye la presión en tres fases de 40 segundos. El calendario contiene 15 grupos; el último entra 31 segundos después del comienzo de la tercera fase, en el segundo 111 de la partida.

| Fase | Enemigos | Grupos | Composición |
| --- | ---: | ---: | --- |
| Leer y responder | 18 | 4 | 11 Brotes, 7 Corredores |
| Cortar el apoyo | 26 | 5 | 12 Brotes, 10 Corredores, 3 Demoledores, 1 Chamán |
| Sostener el ritual | 36 | 6 | 12 Brotes, 17 Corredores, 5 Demoledores, 2 Chamanes |
| **Total** | **80** | **15** | **35 Brotes, 34 Corredores, 8 Demoledores y 3 Chamanes** |

Llegar al segundo 120 no da la victoria automáticamente: hay que consumir el calendario y eliminar a todos los enemigos vivos. Si el núcleo llega a cero, se pierde. El tiempo restante después de la última entrada es parte de la limpieza, no un cierre automático de la partida. Los grupos, su orden y composición están en [data/waves.json](../data/waves.json).

## Combate y respuesta del jugador

### Guardianes móviles

Al activar la opción en preparación, los guardianes se mueven hacia amenazas próximas y mantienen una distancia de combate según su rol. La velocidad actual es de 145 unidades de mundo por segundo; Vigía y Tejedor tienen un leash de 100 y el Paladín de 155. Los objetivos se conservan mientras sigan siendo válidos. La opción es independiente de los brotes defensores.

### Paladín: melee y guardia

El nombre visible es **Paladín**; se conserva el ID interno sentinel para no romper los perfiles existentes. El ataque básico inflige 32 de daño cada 1,1 s, alcanza 90 unidades y golpea hasta tres objetivos en un cono frontal de 90°. La espada, el escudo y el arco del golpe son procedurales.

El Paladín puede retener hasta dos enemigos que se acerquen a 62 unidades; cada ranura se libera si el objetivo muere, se aleja más de 86 unidades o el Paladín se retira. Los golpes de los enemigos retenidos agotan una guardia de 120 puntos en lugar de dañar el núcleo. Al agotarse, el Paladín se retira seis segundos: durante ese período no ataca ni bloquea; luego vuelve con la guardia completa. Esto introduce una ventana de protección que puede quebrarse. No es una defensa permanente ni garantiza que todos los ataques queden retenidos.

**Amparo** conserva la activación instantánea y protege automáticamente el sector con mayor presión durante 4 s; los ataques de ese sector y los golpes que recibe la guardia bajan al 25 % del daño. El talento de Guardia prolongada suma 2 s. **Savia** también sigue siendo instantánea y prioriza curar 38 puntos al árbol o cristal; si está sano, puede restaurar la guardia dañada y después reparar una muralla viva, sin reconstruir brechas. El talento de emergencia sube la cura a 57 cuando el objetivo aplicable está por debajo de media vida. No se añade un canal nuevo a ninguno de estos poderes.

### Pulso y brotes

El pulso manual del árbol pasa a 16 de daño y 1,8 s de recarga; empuja 14 unidades y puede interrumpir durante 0,35 s. Si corta un windup, se conserva el recovery de 2 s de esa acción. El jugador lo activa manualmente; el pulso no sustituye la selección automática de objetivos de los poderes.

Los dos brotes defensores norte y sur siguen siendo apoyos opcionales, separados del interruptor de guardianes móviles y disponibles en ambos modos de defensa. Cada uno elige al azar entre los enemigos válidos de su semiplano dentro de 220 unidades, causa 10 de daño cada 1,8 s y usa una secuencia aleatoria independiente. Son apoyos sin coste del prototipo, no evidencia de que la configuración esté equilibrada.

## Refugio, HUD y presentación

Guardianes muestra tarjetas seleccionables con retrato y rol breve, el estado del equipo y una acción de añadir/quitar. La ficha expone tres métricas (impacto, ritmo en golpes por minuto y alcance), dos puestos visuales para la pareja, detalles de habilidades plegables, los dos talentos y la selección de frente. Armería compara equipo actual y seleccionado con ilustración, daño por golpe, cadencia, diferencia porcentual y DPS nominal; aclara que alcance, sobre-daño y poderes afectan el resultado real. Entrenar ofrece la prueba gratuita; Incursión exige equipo desbloqueado, y la expedición de solo lectura no guarda ni compra.

En combate, el dock se reduce de 228 a 176 px en vertical y de 144 a 108 px en escritorio. La cámara móvil usa un ancho objetivo de alrededor de 680 unidades de mundo; su encuadre se adapta a la relación de aspecto. En el refugio móvil, Guardianes y Armería ocupan alrededor del 77 % del alto de pantalla para que no queden tarjetas cortadas; en escritorio el panel mantiene 368 px. Es una concesión de espacio para mostrar el contenido y aún falta comprobar si la lectura resulta cómoda.

Los shaders propios de [assets/shaders/forest_light.gdshader](../assets/shaders/forest_light.gdshader) y [assets/shaders/heart_oak.gdshader](../assets/shaders/heart_oak.gdshader) agregan luz moteada al terreno y una respuesta cálida al estado/daño del árbol. Están asignados a sprites del mundo, no a un pase de pantalla completa ni a la interfaz. La hora llega desde el reloj de la vista —se detiene en pausa— y el ajuste de movimiento reducido elimina la animación del shader. El código usa shaders CanvasItem; la documentación oficial de Godot explica su uso para elementos 2D y que la variable global TIME no se detiene al pausar, por lo que aquí se controla el tiempo con un parámetro propio: [CanvasItem shaders, Godot 4.6](https://docs.godotengine.org/en/4.6/tutorials/shaders/shader_reference/canvas_item_shader.html).

## Corrida automatizada

El artefacto [balance de la iteración 10](evidence/iteracion-10-balance.json) registra nueve casos deterministas: tres parejas de guardianes por tres políticas, con semilla 42, modo Árbol sin muros, equipo equilibrado, talentos predeterminados, guardianes móviles y brotes defensores activados. La primera política no activa poderes ni pulso. La segunda intenta activar los cuatro poderes cada 0,2 s y respeta sus recargas. La tercera suma el pulso al enemigo de menor distancia al árbol cada frame; la recarga del pulso limita los disparos efectivos.

| Pareja | Sin poderes ni pulso | Poderes automáticos | Poderes + pulso cada recarga |
| --- | --- | --- | --- |
| Vigía + Tejedor | Derrota · 127,4 s · 71 bajas | Victoria · 121,2 s · 600 de núcleo | Victoria · 119,9 s · 600 de núcleo · 396 de daño del pulso |
| Vigía + Paladín | Derrota · 113,9 s · 61 bajas | Victoria · 122,3 s · 600 de núcleo | Victoria · 121,2 s · 600 de núcleo · 526 de daño del pulso |
| Tejedor + Paladín | Derrota · 112,4 s · 60 bajas | Victoria · 138,2 s · 308,5 de núcleo | Victoria · 125,7 s · 600 de núcleo · 582 de daño del pulso |

En estos nueve casos, las tres políticas pasivas pierden; las tres que usan poderes automáticos ganan, aunque Tejedor + Paladín termina con menos núcleo; al sumar el pulso las tres parejas conservan el núcleo completo. El pico simultáneo varía entre 9 y 23 enemigos. Es un cambio respecto del corte anterior: en esta semilla el bot ya no necesita pulsar para ganar, aunque el pulso amplía el margen de una combinación. No permite afirmar que el combate esté balanceado ni que la acción manual tenga buen timing para personas.

La medición representa tres parejas, una semilla, una formación y acciones programadas. El bot intenta los poderes a intervalos fijos y elige un blanco de pulso por distancia; no reproduce criterio humano, lectura visual ni fatiga. Tampoco es una tasa de victoria. Falta evaluar timing real, control físico, comprensión de los objetivos de bloqueo y si la presión es interesante sin pulsar continuamente.

La misma corrida registra bloqueo efectivo: las seis combinaciones con Paladín alcanzan dos enemigos retenidos. En las políticas pasivas su guardia se rompe una vez; con poderes, recibe 82,75 o 114 puntos de daño real de guardia y no se retira. El contador `guard_absorbed` mide daño recibido por la guardia, no una estimación de daño que necesariamente habría recibido el árbol.

## Estado y pendientes

La importación del corte terminó sin errores y una captura con GLES3 en GPU NVIDIA no registró errores de shader. Root revisó capturas de Guardianes y Armería en escritorio, y de combate móvil vertical y horizontal. La recaptura final del refugio móvil muestra sus paneles ampliados; el botón Entrenar queda fijo. La acción Preparar prueba gratis equipa Ligero sin gastar la luz del perfil de captura (30). Estas comprobaciones acotadas no equivalen a un playtest ni a pruebas táctiles o de rendimiento en dispositivos reales; tampoco certifican todas las orientaciones y tamaños. Falta confirmar que el espacio adicional del refugio ayude a elegir sin volver a abrumar con información, y que el HUD deje ver suficiente campo en cada orientación.

La iteración reemplaza la demo pública con la misma audiencia autorizada. El resultado a observar con personas es si la intercepción, el pulso y las señales visuales hacen más comprensibles los momentos de riesgo y ofrecen decisiones útiles sin convertir la pelea en una secuencia de botones.

## Publicación final

Disponible en la [demo pública](https://mundo-momoi-demo.tempestsouthern.chatgpt.site/), misma audiencia autorizada. Ronda 10, Sites 11 (corrección de un glifo del separador de daño): despliegue `appgdep_6ad916dda5888191bec55827ab373415`, `succeeded`. Código `c59aae0a6f366de237c973a1ea6445db3542fb6c`; fuente Sites `07cb2cfa0c695009967b42b99d99aec86731ba6b`.

Web y Windows release compilados sin errores de script/exportación; licencias y ZIP actualizados. [Armería pública vertical](media/iteracion-10-web-armeria.jpg) revisada; título 10 y registro consultado sin errores/advertencias. Git privado y Drive actualizados sin merge ni comunicaciones externas. Las capturas y la simulación siguen sin sustituir un playtest físico/humano.
