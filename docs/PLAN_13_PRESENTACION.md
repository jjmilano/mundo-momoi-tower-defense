# Iteración 13 — Arena y presentación del escuadrón

**Estado:** anexo visual y de interacción para el plan 13; no implementa ni publica cambios de juego.
**Fecha:** 22/10/2026.
**Dirección recomendada:** el jugador asigna puestos antes de la incursión; durante la batalla, cada guardián se mueve de forma automática y local para defender su zona. Cada retrato activa directamente la única habilidad firma manual de ese guardián. El árbol sagrado permanece en el centro de una arena legible desde cuatro frentes.

## Contrato visual de esta variante

El plan integrado 13 y los anexos de combate/tecnología prevalecen si hay diferencias. La base 12.2 conserva dos guardianes estáticos, cuatro poderes manuales visibles y sus perfiles; el experimento 13 es reversible y no convierte sus decisiones en canon.

- Antes de la incursión se asigna cada guardián a un puesto seguro alrededor del árbol. La formación determina su zona y subpuesto; no hay órdenes manuales de movimiento ni selección de destinos durante el combate.
- Durante la incursión los guardianes adquieren amenazas locales, se aproximan, atacan, vuelven a su ancla y se recuperan automáticamente. La pantalla informa de quién se mueve, el blanco fijado, la zona a la que vuelve y los estados reales de la simulación. Una ruta dibujada representa movimiento real; nunca una orden del jugador.
- Cada héroe tiene una signature_ability_id configurable. Su propio retrato es el botón directo de esa firma. No se exige seleccionar primero al héroe. Mantener/foco muestra una vista previa del blanco automático; soltar dentro activa; soltar fuera cancela. El poder secundario queda preservado en datos/legacy, sin botón jugable en esta variante. La emergencia del árbol sigue siendo un control separado.
- Los ataques básicos y add-ons equipados continúan automáticos. La vista no calcula daño ni escoge blancos.
- La capacidad desplegada es N, un entero validado contra puestos/subpuestos, integrantes elegibles o fixture y presupuesto de rendimiento. 2/4/6 son pruebas de densidad, no un enum ni el límite final. Para más de seis, reserva fuera del combate o formación por escuadras son propuestas futuras; no ocultar firmas ni reducir controles para resolverlo.
- No se producen seis personajes finales para el fixture. Los sintéticos se distinguen como laboratorio y solo prueban distribución, lectura y rendimiento.

La hipótesis visual es que el jugador pueda explicar por qué se desplazó un guardián, qué está enfrentando, cuándo regresa a su puesto y cuándo conviene activar una firma, sin confundir autonomía con órdenes tácticas directas.

**Principio de referencia:** Plausible Concept explicó que en Bad North el jugador posiciona escuadras y sus unidades resuelven cuándo/cómo atacar; también describió la legibilidad como valor central del arte y los resultados de combate como algo que debe verse y entenderse. Momoi adapta esa relación entre formación, autonomía local y lectura a sus propios puestos, árbol central y cuatro frentes; no copia la grilla, islas, personajes ni estética. Ver la [entrevista oficial de Nintendo UK](https://www.nintendo.com/en-gb/News/2018/April/Interview-Taking-on-hordes-of-invading-Vikings-in-Bad-North-1368315.html).

## Arena, estado y cámara

El árbol es el ancla visual y narrativa, con cuatro accesos cardinales. Mantener despejado el suelo jugable central, las siluetas y las aproximaciones; la vegetación y decoración bajan en contraste hacia el perímetro. Las señales de peligro deben corresponder a la amenaza, su dirección, animación y efecto real sobre árbol o guardián.

| Estado de combate | Señal en el mundo | Confirmación compacta en retrato/HUD |
| --- | --- | --- |
| GUARD | El guardián reposa cerca del puesto asignado y puede atender amenazas en alcance. | Marca de puesto/protección. |
| APPROACH | Movimiento hacia el punto de ataque del blanco local fijado; una línea breve muestra el trayecto real. | Flecha de avance y blanco identificable. |
| ENGAGE | Orientación hacia el enemigo y ataque automático con alcance legible. | Marca de combate y disponibilidad de firma. |
| RETURN | Movimiento de vuelta al ancla de su puesto, sin cruzar el centro para perseguir otro sector. | Símbolo de regreso y puesto de referencia. |
| STALLED | Falta de progreso en el movimiento; indicar guardián y blanco implicados. | Bloqueo con motivo breve; no depender solo de color. |
| GUARD_BROKEN | El Paladín deja de bloquear y vuelve al ancla durante su recuperación. | Escudo roto y recuperación restante. |

ACQUIRE puede tener una señal breve de búsqueda, si llega como estado de combate, sin añadir un nuevo panel persistente. La vista solo representa los eventos confirmados por simulación; no dibuja un trayecto planificado que el juego no haya calculado.

Las alertas de amenaza fuera de campo identifican norte/este/sur/oeste, tipo prioritario y cantidad cuando exista acumulación. Una carga o sanación peligrosa debe anticiparse cerca del enemigo y tener una señal complementaria en el HUD. El árbol informa visualmente tres condiciones comprensibles —sano, herido, en peligro—; la emergencia conserva su control propio.

**Invariantes de cámara:** todos los viewports comparten geometría, puestos, posiciones de mundo, distancias, alcance y tiempos. Cambiar orientación puede mostrar un recorte o una región distinta mediante pan/encuadre; no estira el mundo, cambia coordenadas o rango, reubica guardianes ni rediseña la arena. La cámara y la UI se transforman por separado; safe areas y tamaño de controles se miden en viewport. Cámara y pinch (si está disponible) nunca activan poderes. Rotar o reconstruir UI conserva semilla, reloj, formación, estados, blanco, cooldowns y cámara.

## Composición adaptable

Prioridad de lectura: amenaza y árbol; luego guardianes/estado de movimiento; finalmente firmas y datos secundarios. Evitar una grilla de tarjetas y paneles redondeados. Integrar el HUD en una cinta superior y una banda inferior compacta con bordes de raíz/madera/pergamino, divisores escasos y acentos de cristal/oro envejecido. El ornamento queda en el perímetro.

La acción de habilidad usa el retrato como control directo. El aro de cooldown, un glifo de firma y una señal de disponibilidad permiten reconocer preparación sin abrir una ficha. Una vista previa enfocada o mantenida explica el objetivo automático antes de soltar. La emergencia del árbol queda separada visual y espacialmente.

| Fixture de roster | Retratos-firma siempre visibles | Diseño y costo |
| --- | --- | --- |
| N=2 | Dos controles directos en una fila. | Mucho espacio de campo; estado/puesto claro y emergencia separada. |
| N=4 | Cuatro controles directos en una fila si caben con blancos de 44 px o más. | Lenguaje del concepto actual; todos los estados y cooldowns siguen a la vista. |
| N=6, móvil 320 px | Dos filas de tres; seis controles completos, sin scroll. | Cada celda conserva un blanco de al menos 44×44 px; abreviar etiqueta, no quitar firma ni estado esencial. |
| N=6, móvil 393 px | Una fila de seis si safe area y separación dejan controles de al menos 44 px; de lo contrario, dos filas de tres. | El layout decide por ancho seguro real, no por orientación asumida. |
| N=6, apaisado/escritorio | Una fila inferior compacta si el viewport lo permite; todas las firmas visibles. | Evitar un rail lateral alto que quite campo a la arena. |

### Retrato móvil

- Cinta superior orientativa de 40–48 px para vida/condición del árbol, ola o urgencia principal. La emergencia del árbol tiene botón independiente, con área táctil suficiente, integrado cerca de la cinta o el extremo de la banda inferior.
- Banda inferior orientativa de 80–140 px, dependiente de safe areas y densidad. N=2/4 normalmente requiere una fila; N=6 en 320×568 usa dos filas de tres y puede ocupar cerca de 108–124 px. Conservar como máximo una línea secundaria de información; no volver a los 200–220 px del HUD anterior.
- La arena ocupa el espacio restante. No poner fichas flotantes encima del árbol, blanco activo, señal de carga o estado de guardia. Recompensas e información secundaria se muestran después de la acción o en un panel temporal fuera del combate.
- Las seis firmas nunca dependen de un gesto de scroll ni de seleccionar héroe y luego buscar otro botón. A 320 px, el coste visual es una segunda fila, no un control oculto.

### Escritorio y móvil apaisado

- Escritorio 1440×900: arena dominante; cinta superior fina y banda inferior directa con los retratos-firma, estado abreviado y emergencia independiente. Los atajos de teclado complementan el ratón; hover amplía detalle, no es requisito.
- Móvil apaisado 844×393: controles en banda inferior compacta, no en rail lateral de 240–260 px. Seis firmas caben en una fila con mínimo 44 px por blanco; reservar la arena central y el árbol. Si algún viewport menor no permite esa fila, usar dos filas compactas antes de ocultar poderes.
- En ambas orientaciones el jugador puede ver simultáneamente todos los accesos de la capacidad activa. Los estados no críticos se amplían con foco, no mediante una tarjeta fija que consuma el campo.

## Arbitraje de entrada

La formación se decide antes de empezar. Durante el combate los toques al suelo no dan órdenes. Un toque a un actor puede mostrar/centrar información si esa acción se añade de forma explícita; no cambia el puesto ni mueve a un guardián.

1. **Retrato-firma:** el botón recibe el contacto completo y lo consume. Mantener/foco presenta el objetivo automático y resultado probable; soltar dentro ejecuta una sola firma; arrastrar fuera y soltar cancela. En teclado, la tecla directa activa la firma; ignorar auto-repeat. La vista previa por foco es opcional.
2. **Cámara:** arrastrar la arena desplaza solo la cámara una vez superado el umbral inicial de 12–14 px de viewport. La pinza, si se implementa, es cámara solamente. Soltar después de pan nunca activa firma ni altera formación.
3. **Arena/actores:** tocar no genera órdenes de movimiento; tocar un actor no se interpreta como una habilidad; drag empieza en arena se asigna a cámara. El estado lógico de selección de puestos pertenece a la formación previa, no a la batalla.
4. **Emergencia del árbol:** mantener el control separado y conservar su contrato actual en esta variante. No reutilizar tocar el árbol ni el mismo contacto que acaba de lanzar otra firma.
5. **Cancelación/overlay:** perder foco cancela pulsación y gesto pendiente. La UI no propaga eventos al mundo que queda debajo, ni un evento de ratón emulado duplica un toque.

Registrar intención, objetivo previo, ejecución/cancelación y cambios de estado con IDs estables de guardián/firma, no por índice visual. Así reordenar retratos no transfiere cooldowns ni dueño de una habilidad.

## Dirección de arte, movimiento y ataques

La fantasía es de bosque vivo y defensa comunitaria. Usar raíces, corteza, pergamino cálido y cristal ámbar como vocabulario; el árbol manda la composición, pero su brillo no compite permanentemente con enemigos y rutas. Las siluetas humanas/humanoides y sus posturas difieren; la primera prueba puede usar arte provisional claramente señalado. No fijar lore o personajes nuevos sin Carlos.

La animación de ataque mantiene una lectura común: **anticipación → ejecución → impacto → recuperación**. Diferenciar ataque básico, firma, control y protección con forma/dirección, no solo color. Proyectil/trazo nace del anclaje del arma, la zona visual coincide con radio/objetivo lógico y el resultado se observa en enemigo, árbol o guardia. La animación acompaña la simulación: no es autoridad de daño ni fuente de RNG.

- Alcance inicial de arte: ciclo de un guardián y dos amenazas, incluyendo un Demoledor con carga claramente visible. Agregar resto de personajes tras probar escala.
- Pivote constante en los pies. Idle, APPROACH, ENGAGE, RETURN y postura de guardia rota deben leerse en una imagen pequeña; el arma/efecto no altera hitbox.
- Mantener efectos en el punto de impacto y por debajo del siguiente aviso urgente. Limitar partículas, estelas y flashes; proveer versión legible con movimiento reducido.
- ImageGen genera conceptos de dirección y retratos exploratorios, no atlas ni animación. Redibujar/aprobar assets con pivotes, metadatos de cuadros y licencias. No importar una pintura completa como fondo de nivel.

## Medidas para hoja de arte

Dimensiones en píxeles de viewport son objetivos de revisión para los fixtures de la tabla, no garantía de soporte universal. Registrar viewport lógico, escala de navegador, safe area, zoom efectivo y dispositivo junto a cada captura.

| Elemento | Medición del proyecto/captura | Objetivo comprobable |
| --- | --- | --- |
| Viewports | Capturas históricas: 393×844 vertical y 844×393 apaisado; iteración 12.2: 699×1178 y 911×974. | Fixtures 320×568, 393×844, 844×393 y 1440×900. |
| Atlas provisional | Celdas de enemigo Kenney de 16×16 px, paso de atlas 17 px; actores normales renderizados a 40×40 unidades de mundo y Demoledor a 54×54. | Hoja propia en celdas 96×96 px, nearest-neighbor; silueta humana de 58×72 px, pies en pivote (48,84). |
| Actores en móvil | Con zoom aproximado 0,58 en viewport 393×844, 40×40 mundo ocupa ~23×23 px, 54×54 ~31×31 px; héroe vectorial actual ~34×32 px visibles. | En zoom de lectura cercano a 0,55, héroe ~32×40 px, enemigo común ~29×33 px y Demoledor ~39×43 px. Si no se lee el mundo, recortar/panear; no reducir indefinidamente actores ni HUD. |
| Árbol sagrado | En 393×844 comparte espacio con guardianes y puede quedar pequeño en encuadres amplios. | Copa/tronco como referencia de 120–150 px de ancho y 140–175 px de alto; confirmar que no tapa unidades ni alertas. |
| Retrato-firma | Retratos SVG actuales de 280×320 px; ilustración en dock de aprox. 36×40 px. | Ilustración de 30–38 px dentro de blanco 44–56 px; mostrar glifo de firma/cooldown sin perder la silueta. Etiquetas auxiliares ≥12 px, texto central ≥16 px. |
| Emergencia | El control actual comparte zona con poderes en el HUD de cuatro botones. | Control separado, blanco ≥44×44 px, estado listo/recarga inequívocos y sin depender de un color. |
| Mundo/HUD | Efectos y trazos actuales pueden reducirse por zoom de cámara. | Marcador de blanco 18–24 px; señal cardinal 36–44 px; borde/ruta crítica ≥2 px en viewport. Aro de puesto legible sin contorno permanente grueso. |

Para cada fixture anotar tamaño en pantalla del árbol, héroe, enemigo normal y amenaza grande, además del ancho real de blancos táctiles. Si el zoom necesario para ver todo reduce cuerpos por debajo de la meta, mostrar menos campo y apoyar la lectura con las señales fuera de cámara; no cambiar la geometría del mundo.

## Concepto visual y brief

La referencia seleccionada es [concepto-escuadron-v2.png](images/plan13/concepto-escuadron-v2.png); su evaluación y prompts están en [README de concepto](images/plan13/README.md). Corrige árbol central, cuatro frentes y guardianes humanoides provisionales. Es una composición exploratoria, no arte aprobado, captura de runtime, hoja de sprites ni prueba de hitboxes. El encuadre del campo difiere entre paneles: no demuestra que ambos viewports compartan geometría, posiciones ni escala. No muestra una prueba con seis retratos. La imagen no se genera de nuevo como parte de este plan.

Brief para una futura lámina correctiva, con dos paneles del mismo juego:

> Lámina de dirección visual para un juego táctico original de fantasía, vista cenital 3/4. Mostrar dos paneles del mismo instante y la misma arena: viewport móvil vertical 393×844 y escritorio apaisado 1440×900. El mismo árbol sagrado central, cuatro puestos alrededor de sus raíces, los mismos guardianes y enemigos en las mismas posiciones y con la misma escala de mundo; solo cambia el recorte de cámara para el formato, nunca se estira ni se reorganiza la arena. Ataques entran desde los cuatro frentes. Mostrar un guardián aproximándose automáticamente a una amenaza local, otro regresando a su puesto y un Demoledor anunciando su golpe; líneas de movimiento discretas y fieles a esas acciones reales. UI de madera, pergamino, raíces y cristal ámbar, sin paneles de tarjeta repetidos. En móvil, cinta superior fina, banda de poderes compacta y todos los controles visibles, con botones de retrato accionables; en escritorio, la misma jerarquía con campo dominante. Árbol, amenazas, siluetas, alertas y acción se leen antes que decoración. Arte original, humanoides provisionales, terreno central tranquilo y efectos contenidos. No copiar estética, personajes, niveles ni assets de Bad North. No usar animales como héroes, no relegar el árbol al fondo, no añadir texto ilegible, no ocultar firmas, no representar selección más botón de poder, no dibujar órdenes manuales durante combate, no crear spritesheet. Esta es dirección de composición, no arte final.

**Crítica/aceptación de la lámina:** rechazar si árbol no es centro, las amenazas no llegan de cuatro frentes, los dos paneles cambian posiciones/escala del mundo, aparecen órdenes de movimiento manuales durante combate, alguna firma queda oculta, el HUD cubre el sur o la ilustración sugiere que es una captura terminada.

## Accesibilidad y rendimiento

- Estado y disponibilidad se distinguen por forma/glifo y texto además del color. Orden de foco recorre árbol/emergencia y todos los retratos-firma; cada acceso tiene nombre accesible que incluye héroe, firma y recarga.
- No depender de hover, doble toque, timing de pulsación estrecho ni precisión sobre un sprite del mundo. Soportar foco visible y confirmación de teclado; el cancelado debe ser explícito al salir del blanco. Texto central de 16 px como referencia, auxiliares no menores de 12 px.
- Ajuste de movimiento reducido conserva preaviso, objetivo, resultado y cooldown; quita sacudidas, flashes rápidos y estelas no esenciales. Audio/vibración complementan la señal visual, nunca son el único aviso.
- Compartir escenarios N=2/4/6 con olas densas; registrar rendimiento con criterio del plan técnico (p50/p95, resolución, modelo, backend y pico de entidades). Metas iniciales 60 FPS escritorio y 30 FPS en teléfono representativo son presupuestos por medir, no una promesa.
- Reusar atlas/materiales, limitar partículas y agrupar impactos. La simulación y el RNG no dependen de framerate, animación o número de efectos. Captura/emulación no certifica un teléfono real.

## Paquetes de trabajo y aceptación

### 13D-a — Congelar contrato visual

**Entregables:** maqueta de banda superior/inferior para 320×568, 393×844, 844×393 y 1440×900; estados y eventos que consume de combate; medidas táctiles.

**Aceptación:** formación previa distinta de movimiento autónomo en batalla; cada retrato activa directamente su firma; todos los estados y blancos proceden de contrato; emergencia separada; no se atribuye al HUD autoridad de combate.

### 13D-b — Roster-firma y layout

**Entregables:** controles de firma por instancia, cooldown por ID estable, filas responsivas para N=2/4/6, navegación por teclado/foco, cancelación al soltar fuera y emergencia separada.

**Aceptación:** seis firmas siguen visibles en 320×568 en dos filas de tres; blancos nunca <44×44 px; sin selección de héroe previa, scroll, matrices de 12 poderes o botones ocultos. Retratos reordenados no transfieren cooldown ni perfil.

### 13D-c — Movimiento y lenguaje visual

**Entregables:** animación legible de guardia, aproximación, combate, retorno y guardia rota; blanco y trayecto real del movimiento autónomo; alertas cardinales y condición del árbol.

**Aceptación:** observador identifica quién se mueve, hacia qué blanco y a qué puesto vuelve; el trayecto nunca se confunde con orden manual; imagen de STALLED explica el bloqueo; ruta/alertas no tapan árbol ni amenaza.

### 13D-d — Ataque y primera hoja de arte

**Entregables:** escala real de un héroe, dos amenazas y una firma; tiempos de anticipación/ejecución/impacto/recuperación; atlas de producción redibujado y acreditado.

**Aceptación:** efecto nace del arma, coincide con resultado lógico, mantiene pivote, diferencia básico/firma/control/protección por forma, y no oculta amenaza; movimiento reducido conserva información.

### 13D-e — Captura y validación humana

**Entregables:** capturas de los cuatro viewports con N=2/4/6, anotaciones de medidas y sesión real en teléfono; prueba breve sin explicación oral.

**Aceptación:** las personas pueden describir (a) dónde se asignó cada guardián, (b) por qué está interceptando o volviendo, (c) cuál amenaza urge, (d) qué firma activan y resultado. Registrar errores de cámara/cast, comprensión de preview y reacción a GUARD_BROKEN. Una captura no sustituye combate real ni valida diversión.

## Riesgos y puerta

1. **La autonomía podría borrar la decisión de formación.** Si los guardianes persiguen demasiado, vuelven erráticamente o todos van al mismo frente, corregir límites/lectura en combate antes de añadir detalle de arte.
2. **Seis firmas pueden recargar el dock.** Usar dos filas de tres en 320 px; no resolver presión reduciendo controles, ocultando firma ni introduciendo una segunda selección. Si no cabe el estado auxiliar, priorizar icono legible y nombre accesible/foco.
3. **La escala de concepto puede ser engañosa.** Contrastar los valores de la tabla en runtime y viewport real; no prometer consistencia de dispositivos antes de probar.
4. **El ataque vistoso puede tapar lectura.** Corregir duración, contraste y partículas si interfiere con preavisos, siluetas o árbol.
5. **La autoría sigue compartida.** La lámina no aprueba especies, personajes ni lore; Carlos define arte/personajes finales. No adoptar materiales ni composiciones de terceros.

**Puerta:** avanzar dentro de 13D solo con layout que conserva la geometría de combate, accesos directos a todas las firmas y estados fieles a simulación. Para cerrar el corte, preservar 12.2 y perfiles, integrar comparación móvil/estático, registrar una sesión humana y revisar en teléfono real. No afirmar diversión o compatibilidad universal a partir del mockup.
