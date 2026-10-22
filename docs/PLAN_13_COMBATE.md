# Plan 13 — Guardianes móviles, roster escalable y árbol vivo

Fecha: 22/10/2026. Documento de diseño e implementación; no contiene cambios de runtime ni convierte ideas narrativas en canon.

## Recomendación

Probar guardianes asignados a puestos alrededor del árbol, capaces de desplazarse por cuenta propia para interceptar amenazas cercanas y volver a su puesto. El jugador prepara la formación y activa **una habilidad firma manual, reconocible por héroe**, con objetivo automático inteligente y vista previa. Las habilidades secundarias existentes quedan disponibles en datos/legacy para compatibilidad, pero la variante 13 no las muestra ni las activa. La autonomía debe resolver trayectos cortos, no jugar la pelea por el jugador.

La regla anterior de guardianes inmóviles queda reemplazada, por autorización explícita de José, para este experimento. Se conserva el modo estático como comparación y como opción de diagnóstico hasta que la movilidad pase las pruebas. El espíritu de Bad North que se toma es la legibilidad de posiciones y movimiento local autónomo; no la estética, personajes ni una copia literal de sus sistemas.

Para los contratos de capacidad, IDs de habilidad, entrada del retrato y criterios de comparación, prevalece `PLAN_MAESTRO_13_ESCUADRON.md`, sección **“Precisiones de contrato tras revisión cruzada”**. Este anexo concreta el comportamiento de combate y los escenarios dentro de esas reglas.

Probar fixtures de **2 → 4 → 6** guardianes en puertas separadas. Son tamaños comparables de laboratorio, no un enum de producción ni un tamaño final de grupo ya decidido: la capacidad es un entero configurable N, validado contra los puestos/subpuestos seguros, la cantidad de héroes jugables disponibles y el perfil de rendimiento activo. Los fixtures de 4 y 6 pueden usar guardianes sintéticos de laboratorio; no obligan a fabricar seis héroes de contenido ni a incluirlos en el roster jugable. Las observaciones de lectura y agencia se hacen con contenido real; las sintéticas sirven para validar asignación, presentación y rendimiento.

El árbol debe sentirse como un ser sagrado vivo y el centro de la defensa. El árbol mismo no dispara: los brotes/add-ons defensivos ya equipados sí atacan automáticamente y deben seguir identificándose como aliados del jugador, no como ataques intrínsecos del árbol. Sus raíces dan señales legibles y el árbol conserva su emergencia controlada. Toda propuesta de lore de este documento es una pregunta para conversar con Carlos, no material aprobado.

## Punto de partida verificado en el proyecto

- `battle.gd` ya cuenta con una prueba de movimiento: cuatro sectores, ancla por guardián, blanco recordado, radio de amenaza de 360, velocidad de 145, límites por guardián (100 para Vigía y Tejedor; 155 para Paladín) y 70 de distancia mínima al centro. El Paladín se acerca a 52; los demás mantienen una distancia de ataque calculada por alcance. Son parámetros de laboratorio, no balance aprobado.
- Esa prueba usa movimiento directo `move_toward`; no calcula rutas ni detecta atascos. La arena actual es abierta y radial, por eso no conviene introducir navegación general antes de necesitarla.
- El Paladín tiene 120 de guardia, retiene hasta dos enemigos y, al agotarla, suelta los bloqueos y queda seis segundos en recuperación. Los otros héroes todavía no tienen salud ni estado de muerte. Los enemigos sí tienen muerte, bloqueos y blancos temporales que se deben liberar al morir.
- En la implementación actual, los ataques básicos son automáticos y cada héroe tiene dos poderes manuales con enfriamientos separados. El juego calcula blancos automáticamente y vuelve a validar al lanzar; no hay apuntado directo. La decisión de Plan 13 reduce la interfaz jugable a una habilidad firma manual por héroe, seleccionable por `signature_ability_id`; la otra habilidad queda como dato legacy/secundario.
- La cantidad está fijada a dos en `battle.gd`, `main.gd`, `refuge_ui.gd` y `profile_store.gd`. El perfil tiene esquema 1, exige héroes desbloqueados y únicos, y `set_team` rechaza más de dos. El HUD presenta un héroe principal y un compañero, cuatro poderes y dos destinos de botín para héroes. `skill_uses` también nace con cuatro posiciones. El roster actual tiene solo tres identidades.
- `waves.json` define tres fases de 36 segundos, 80 apariciones en total y semillas diagnósticas 12012, 22012 y 32012. En modo árbol, `battle.gd` usa una vida central de 600; el árbol no daña enemigos por sí mismo. Las oleadas y la economía no deben alterarse a la vez que se prueba movimiento o capacidad.

## Contrato de combate

### Puesto, alcance y movimiento

1. Antes de la incursión, cada guardián recibe un puesto en uno de los cuatro sectores. Un puesto es parte de la estrategia, no una orden de perseguir al enemigo por el mapa. Asignaciones repetidas usan subposiciones deterministas separadas en ángulo y radio para que los héroes no se apilen. Los fixtures de tamaño N reutilizan estos subpuestos seguros y no requieren contenido jugable nuevo.
2. Un guardián adquiere amenazas dentro del radio local de su puesto. Para la primera comparación conservar el radio 360 existente y los límites de unidad del laboratorio; luego ajustarlos con registros, no con intuición. Da prioridad a carga o curación peligrosa, tiempo hasta el árbol, sector asignado y coste de viaje. Desempata por ID estable.
3. La posición final respeta distancia de ataque, separación entre aliados, el límite respecto de su puesto y la distancia mínima del árbol. Nunca atraviesa el centro para perseguir un objetivo de otro sector. Si no hay un blanco útil, vuelve a su ancla.
4. Durante 0,6 s conserva el blanco salvo que muera, resulte inaccesible o salga del leash. Que termine su canalización no fuerza por sí solo un cambio. Cumplida la ventana, reevalúa por clases de prioridad (amenaza que impactaría antes de llegar al árbol, amenaza activa, enemigo normal), coste de viaje y desempate por ID estable. Una diferencia pequeña de prioridad no causa cambios de blanco cada fotograma. La fijación de habilidades y la del movimiento comparten criterio, pero pueden usar temporizadores distintos.
5. En esta arena abierta, el movimiento directo sigue siendo suficiente mientras haya progreso. Para entrar en `STALLED`, el fixture sintético rechaza el destino por exclusión del árbol/separación o inyecta un bloqueo; también se detecta menos de 2 unidades de avance durante 0,6 s cuando el guardián debería moverse. No construir pathfinding general para fabricar el caso. Probar dos desvíos laterales deterministas, uno por lado, dentro de los límites del puesto. Retorno y desvíos deben mantener el segmento de movimiento fuera del núcleo; un destino final válido no vuelve seguro el trayecto. Si ambos desvíos fallan, marcar ese blanco inaccesible durante 1,5 s y volver al puesto. No introducir A*, navegación general de obstáculos ni física de escuadrones en esta etapa.

### Máquina de estados del guardián

La autoridad es `battle.gd`; vista y HUD solo muestran el estado. Mantener un registro por guardián (ID, puesto, posición, blanco, estado, temporizador atascado y datos de guardia) en la estructura existente de batalla. No crear un agente autónomo genérico ni mover el nodo visual como autoridad.

| Estado | Comportamiento | Salida |
|---|---|---|
| `GUARD` | En el ancla, libre para atacar blancos en alcance; idle legible. | Aparece amenaza válida → `ACQUIRE`. |
| `ACQUIRE` | Calcula blanco por prioridad, ajuste al puesto y distancia. | Blanco útil → `APPROACH`; ninguno → `GUARD`. |
| `APPROACH` | Se acerca al punto de ataque sin exceder el leash. | En alcance → `ENGAGE`; blanco inválido → `RETURN`; sin progreso → `STALLED`. |
| `ENGAGE` | Básico automático; conserva el blanco mientras siga válido, sujeto a la retención y reevaluación de 0,6 s descrita arriba. El fin de una canalización no basta para cambiarlo. Poderes esperan la orden manual. | Sale de alcance → `APPROACH`; blanco muerto/inaccesible/fuera del leash → `ACQUIRE` o `RETURN`. |
| `STALLED` | Estado cubierto por fixture sintético de destino rechazado o bloqueo inyectado; prueba dos desvíos laterales acotados sin pathfinding general. | Segmento libre → `APPROACH`; ambos fallan → `RETURN` y el blanco queda inaccesible durante 1,5 s. |
| `RETURN` | Vuelve al ancla por un trayecto cuyo segmento respeta la exclusión del núcleo; no cambia de puesto. | Llega → `GUARD` o `ACQUIRE` si ya hay amenaza local. |
| `GUARD_BROKEN` | Exclusivo del guardián con guardia: cancela intercepciones/bloqueos, prioriza volver al ancla y no puede bloquear durante seis segundos. | Al terminar la recuperación repone guardia y reevalúa amenazas. |
| `DOWNED` | **Contrato futuro, no implementar ahora:** solo existe si se diseña salud para los demás héroes. Un héroe derrotado deja de atacar, lanzar poderes y retener blancos; la recuperación y la posibilidad de rescate deben tener reglas visibles y probarse antes de añadir daño a héroes. | No hay muerte permanente hasta una decisión explícita de diseño. |

La muerte del enemigo libera exactamente una vez su bloqueo y asignaciones; los guardianes sin blanco pasan a `ACQUIRE` o `RETURN`. La muerte del árbol termina la incursión. La rotura de guardia no elimina al Paladín ni cuenta como muerte. Esta separación evita tratar como implementado un sistema de salud que hoy no existe.

### Blancos y habilidad firma manual

- La variante 13 ofrece exactamente una habilidad firma manual por héroe. Los `skills` actuales no tienen todos un `id` explícito: el trabajo de implementación añade IDs estables con namespace y una tabla de correspondencia desde `definition_id + ordinal_legacy`. `kind` describe comportamiento, no identidad. `signature_ability_id` referencia el ID nuevo; `archer:volley` del maestro es un ejemplo, no un ID confirmado del catálogo. Registrar los nombres exactos después de revisar las definiciones existentes. Leer logs antiguos mediante adaptador por versión, sin reescribirlos. La habilidad secundaria queda guardada como dato legacy/secundario, pero no genera botón, orden ni enfriamiento activo en esta variante. Los básicos siguen siendo automáticos.
- Cada retrato activa directamente la firma correspondiente, con objetivo automático, vista previa y validación final antes de gastar enfriamiento. Ratón/táctil: press prepara la vista previa; release dentro del retrato ejecuta; salir del retrato cancela. Teclado: tecla directa al presionar, ignorando autorepeat; una tecla/foco de inspección distinta muestra la vista previa. No requiere seleccionar otro control primero y tocar el suelo no crea órdenes tácticas. Implementar estas reglas una sola vez en el HUD.
- Escalar datos por identidad: un enfriamiento y un uso activo por instancia de guardián desplegada, vinculados al `signature_ability_id` estable, no al orden visual ni al tipo (`kind`). El historial no debe depender de un arreglo fijo de cuatro ni duplicar datos legacy.
- La habilidad firma de cada personaje resuelve un problema reconocible con coste temporal: interrumpir una carga, evitar un impacto, abrir una ventana, controlar una agrupación o recuperar una parte real de la vida/guardia del árbol. Cada firma debe expresar a esa persona, no una clase. Control, marca y exposición no se acumulan sin límite: renovar duración no duplica potencia y un enemigo que acaba de salir de una interrupción obtiene resistencia breve a control encadenado.
- Sin multiplicadores automáticos por cantidad de aliados; el poder y daño de cada guardián permanecen legibles. Los escenarios fijan N y prueban consecuencias de la cantidad desplegada; no ampliar vida enemiga automáticamente para compensar más atacantes. La dificultad y el calendario se balancean después, con pruebas separadas.
- Con 2 guardianes, conservar el HUD actual como referencia y mostrar dos firmas. Con fixtures de 4 y 6, mostrar cuatro o seis retratos/indicadores de puesto y una firma por guardián (máximo seis botones); todas las firmas muestran disponibilidad y pueden activarse sin selección de blanco. Si no cabe en móvil sin tapar la pelea, reducir densidad visual antes de ocultar la orden.
- `guardian_capacity` es entero positivo N y se valida contra el menor de: cantidad de puestos/subpuestos seguros, guardianes elegibles del roster y máximo de guardianes medido por el perfil de rendimiento activo. En producción, roster elegible son unidades jugables únicas/desbloqueadas; en laboratorio, los IDs sintéticos registrados en el fixture sustituyen ese conteo. No aceptar ni enumerar únicamente `{2, 4, 6}`. Los fixtures configuran N=2, N=4 y N=6 para comparación. Un escenario define el máximo activo; no obliga a desplegar todos los espacios. Mantener IDs, moneda y equipo de guardados existentes; migrar explícitamente el esquema del perfil solo si hace falta.

### Identidad, árbol y lore provisional

No diseñar «seis clases». Cada guardián debe ser una persona reconocible, relacionada con el árbol o con el mundo de una manera propia, con una habilidad firma que exprese esa relación. Los datos de habilidades secundarias se conservan como legacy; no son parte de la interfaz/loop de esta variante. Los tags actuales pueden resumir su lectura en combate, no sustituir su personalidad.

El árbol informa en tres niveles visuales propuestos: sano, herido y en peligro. Un enemigo que se prepara para golpear o sanar muestra una señal direccional coherente con la raíz/sector, la animación y el HUD. Mantener la emergencia del árbol como acción manual rara y legible. El árbol no tiene ataque automático propio; los brotes/add-ons equipados sí disparan automáticamente, como en la implementación actual. La vida del árbol es su condición de derrota y la respuesta visual a sus heridas, no un objetivo adicional de daño.

Semillas de conversación para Carlos —no canon ni brief de arte—:

- ¿El árbol elige, recuerda o simplemente reacciona? ¿Qué evidencia podría leer el jugador antes de que el árbol corra peligro?
- ¿Qué vínculo tienen Vigía, Tejedor y Paladín con él, además de sus tareas de combate? ¿Son habitantes, protectores voluntarios, criaturas nacidas de raíces u otra cosa?
- Para futuras plazas, explorar personas con vínculos distintos —alguien que lee cicatrices de la corteza, alguien que teme oírla y alguien que llega desde fuera—. No asignarles poderes definitivos ni nombres hasta que Carlos defina qué encaja en el universo.

## Paquetes de implementación y puertas

### A — Medición y movilidad con los dos héroes actuales

**Archivos previsibles:** `scripts/battle.gd`, `scripts/battle_view.gd`, `data/units.json`, `scripts/main.gd` solo para conservar un selector estático/móvil de laboratorio. Sin expansión de roster ni cambio de oleadas.

**Trabajo:** registrar asignaciones, cambios de blanco, llegada/retorno, progreso de ruta, tiempo fuera del puesto, daño al árbol por frente, bloqueos, guardia rota e interrupciones. Llevar la máquina de estados anterior a la simulación y activar una `signature_ability_id` por héroe. La comparación A/B de movimiento usa el mismo encuentro de 108 s y las mismas entradas, además de semillas, equipo, talentos, calendario y estado inicial del árbol. El corte integrado de 90 s se compara con su propia versión estática, con idénticas entradas y composición; no comparar totales entre calendarios distintos como efecto causal del movimiento. No exigir resultados o balance idénticos.

**Aceptación:** replay con semilla fija conserva decisiones; no hay teleportación ni cruce del árbol; los blancos no oscilan por fotograma; muerto/inválido libera su asignación; el estado `STALLED` se resuelve en menos de 1,5 s con la recuperación o el retorno previsto; el Paladín vuelve a cubrir el puesto después de la guardia rota. Completar los tres escenarios con movimiento estático y local sin alterar sus enemigos.

### B — Confirmar que moverse crea decisiones

Comparar estático y movimiento local en el mismo encuentro de 108 s y con entradas idénticas. Usar las tres semillas de `waves.json` para formar diagnósticos reproducibles; después hacer partidas humanas comparables. Registrar vida restante del árbol, daño por frente, impactos evitados, interrupciones reales, tiempo sin objetivo, distancia recorrida, cambios de blanco y uso de habilidades firma. El corte integrado de 90 s tiene su propia línea base estática de 90 s con idéntica composición y entradas. No comparar el total bruto de daño de ese corte con el calendario de 108 s para atribuir causalmente efectos a la movilidad. La simulación revela diferencias mecánicas, no diversión. Esta puerta mide lectura, control y agencia; no exige que moverse mejore victorias, daño al árbol o balance en dos de tres semillas.

**Puerta:** en cinco partidas de observación, al menos cuatro personas pueden explicar por qué se movió su guardián, reconocer cuándo volvió al puesto y señalar una decisión manual útil. Si solo siguen la animación pero no entienden el movimiento, corregir señalización; si todos corren al mismo punto, corregir asignación antes de subir daño. La comparación puede mostrar que el movimiento es distinto sin ser más fuerte: eso no lo invalida si mejora lectura o decisiones sin crear persecución caótica.

### C — Fixture de capacidad 4

**Dependencias:** fixture de laboratorio con cuatro guardianes sintéticos diferenciados por ID/color/puesto, no incorporados al contenido ni al roster. Ampliar selección de puestos, batalla, presentación, métricas y controles. No requiere fabricar ni desbloquear cuatro héroes jugables ahora. Si una etapa posterior los agrega al roster, cada uno necesitará identidad y habilidad firma propias, y entonces deberá revisarse el perfil.

**Puerta:** usar el mismo calendario como diagnóstico mecánico inicial, no como compromiso de balance equivalente. Probar fixtures de 4 en los escenarios existentes y comprobar que la lectura de estados, el reparto por puestos y la agencia manual se conservan. La presentación hace utilizables las cuatro habilidades firma, sin cambios masivos de blanco. Los actores sintéticos no entran a guardados ni reciben recompensas.

### D — Fixture de capacidad 6, solo si cuatro pasó

**Dependencias:** ampliar el fixture sintético a seis IDs y repetir el contrato de la etapa C. `guardian_capacity` sigue siendo N validado con límites de puestos, roster real o fixture y perfil de rendimiento; no es un enum rígido ni un roster jugable de seis.

**Prueba de presión:** usar los mismos tres encuentros y una variante que divida frentes, sin subir a la vez vida, daño y cantidad de enemigos. Comparar seis contra cuatro como fixtures de lectura y rendimiento, no como balance final. Validar seis habilidades firma, sectores ocupados repetidos, atascos de movimiento, varias habilidades listas, Paladín con guardia rota y blancos que mueren en el mismo paso.

**Puerta:** el fixture seis pasa si la distribución y los estados de movimiento siguen siendo legibles, sus seis habilidades firma son accesibles y el rendimiento queda dentro del perfil validado. La prueba humana de agencia se hace con héroes reales; no usar actores sintéticos para afirmar diversión. Si solo aumenta daño/ruido, documentar que N=6 no mejora la experiencia y no escalar el roster por obligación; no se infla el encuentro para justificarlo.

## Encuentros para probar una hipótesis cada vez

1. **Una señal, una respuesta:** Demoledor aislado llega desde el puesto elegido; mostrar carga y permitir cortar o protegerse. Mide si el guardián local puede interceptar sin perseguir desde el lado opuesto.
2. **Frentes cruzados:** corredor en un frente y Demoledor en otro; obliga a puestos diferentes. Mide si la asignación se separa y qué amenaza no llega a tiempo.
3. **Curar o cortar:** Chamán prepara sanación mientras otra amenaza se acerca al árbol. Mide si auto-target de poderes reconoce valor real y si el jugador puede elegir cuándo interrumpir.
4. **Guardia rota:** dos amenazas presionan al Paladín hasta agotar su guardia. Mide si el equipo cubre su ancla durante la retirada y si su recuperación se entiende.
5. **Fixture N=6:** solo en diagnóstico, seis guardianes sintéticos sobre subpuestos de cuatro sectores y dos señales simultáneas. No añadir un jefe ni sistemas nuevos para esta prueba.

## Riesgos y recortes

- Más guardianes multiplican daño automático y botones; una habilidad firma por guardián mantiene el HUD acotado a N. Los fixtures comprueban los efectos mecánicos; no prueban balance ni obligan a escalar el roster real. No aumentar HP enemiga, convertir firmas en daño plano ni añadir un recurso global nuevo antes de probar.
- Movimiento libre puede borrar la importancia del puesto y del árbol. Se contiene con sector asignado, leash, distancia al centro, retorno y blanco fijado.
- Implementar salud/muerte de todos los héroes abriría otro sistema de selección de objetivos y daño que no existe hoy. Se posterga; la primera versión prueba muerte de enemigos y recuperación actual de guardia.
- No se producen arte ni lore final sin Carlos. Para esta etapa bastan señales visuales temporales que distingan puesto, ruta, blanco y estado.
- La prueba de movimiento y las pruebas 2/4/6 no justifican cambios de portabilidad en paralelo ni garantizan diversión. Capturas y simulaciones complementan, pero no reemplazan, observación de jugadores.
