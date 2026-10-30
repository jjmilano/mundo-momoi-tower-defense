# Anexo del Plan 16 — combate, hordas y progresión

Fecha: 30/10/2026. Estado: especificación de trabajo; no implementada. Este anexo desarrolla los paquetes P04–P07 de PLAN_MAESTRO_16_REEMPLAZO.md. No modifica el runtime, los datos ni los documentos históricos de iteraciones anteriores.

## 1. Alcance y autoridad

La dirección de juego vigente es una sola defensa: árbol inmóvil, arena compacta, hordas desde varios frentes, apuntado manual del guardián activo y cadencia automática. «Vampire-like» significa presión creciente, experiencia, elecciones durante la partida y builds; no incorpora movimiento libre ni esquiva del avatar.

El Plan Maestro 16 manda en navegación, presentación y entrada. Este anexo fija reglas de combate y el recorrido finito de progresión. La secuencia de segundo a sexto corte descrita en ITERACION_15_DIRECCION.md deja de ser el orden de producción activo; RESEARCH_15_KING_DIES_RICH.md sigue siendo antecedente y evidencia, no un backlog vigente ni una lista de funciones a copiar.

**Contrato propuesto para ejecutar la dirección 16:**

- El jugador dirige un área desde el árbol y el guardián activo resuelve allí sus ataques básicos con su propia forma, alcance y cadencia.
- Un toque coloca el foco; arrastrar lo desplaza. Soltar conserva el último punto válido. El ataque básico no requiere mantener ni repetir el toque.
- El foco no elige blancos por IA ni se corrige solo al perder alcance. Un ataque fuera de alcance o que no cruce al enemigo falla; la interfaz distingue punto pedido, área efectiva e impacto.
- Tocar un retrato, deslizar dentro de la zona de retratos o usar Q/E cambia al guardián. Cambiar no lanza poderes, no da un golpe gratis, no reinicia recargas y conserva el punto del foco.
- Solo el guardián seleccionado ejecuta básicos. Los otros guardianes quedan disponibles para cambiar y activar sus dos poderes; los brotes conservan su comportamiento automático actual.
- La progresión temporal de XP y cartas se conserva como una autoridad de la incursión. Equipo y recursos permanentes se guardan por separado y se reclaman una sola vez.
- La única ruta normal del jugador es Defender. Los modos, puestos y calendarios anteriores no aparecen como alternativas de producto.

**Valores de calendario, vida, daño, rareza y coste que siguen son hipótesis de diseño para probar.** Son números propios para Momoi, no cifras reconstruidas de King Dies Rich. Deben medirse y reajustarse con telemetría local y sesiones de juego.

## 2. Diagnóstico del punto de partida

Iteración 15 aporta árbol fijo, disparo dirigido, retícula, cambio entre los tres guardianes, habilidades, brotes, XP, cartas y evoluciones temporales. Sus recorridos de integración no demuestran todavía una sesión completa balanceada. El calendario de dos atacantes se usó como arranque de ajuste incluso cuando solo un guardián dispara; no debe servir de curva final.

La disparidad se ve en los datos actuales de data/units.json y data/enemies.json. El daño por intervalo es sólo una aproximación de fuego sostenido sin viaje, fallos, áreas, objetivos adicionales ni mejoras:

| Guardián | Daño / intervalo actual | DPS nominal |
|---|---:|---:|
| Vigía | 18 / 0,85 s | 21,2 |
| Tejedor | 13 / 1,35 s | 9,6 |
| Paladín | 32 / 1,1 s | 29,1 |

Aplicando ese DPS nominal a la vida actual:

| Enemigo actual | Vida | Vigía, TTK aprox. | Tejedor, TTK aprox. | Paladín, TTK aprox. |
|---|---:|---:|---:|---:|
| Brote | 62 | 2,9 s | 6,4 s | 2,1 s |
| Corredor | 37 | 1,7 s | 3,8 s | 1,3 s |
| Demoledor | 184 | 8,7 s | 19,1 s | 6,3 s |
| Chamán | 83 | 3,9 s | 8,6 s | 2,9 s |

La cifra del Tejedor ignora su daño de área y por eso subestima su valor en grupos; la del Paladín ignora que necesita un enemigo cercano. Aun así, el Demoledor aislado durante unos 19 segundos y la diferencia entre los tres DPS revelan que no corresponde trasladar estas vidas intactas a una defensa de foco manual. Se conservan como línea base de comparación, no como balance aprobado.

## 3. Bucle de una sesión

1. En el refugio, el jugador ve los tres guardianes preparados, el equipo y Defender. No escoge duración de entrenamiento ni despliegue por puesto.
2. La sesión inicia en el santuario disponible y presenta el árbol, los frentes y la instrucción breve de apuntado. La selección de más santuarios se desarrolla en P08 del plan maestro.
3. El jugador apunta a una amenaza o grupo, observa si el patrón del guardián seleccionado puede alcanzarlo y cambia cuando otro patrón conviene más.
4. Los básicos se repiten con la cadencia propia. Los poderes de los tres guardianes y la emergencia del árbol siguen siendo decisiones separadas.
5. Las bajas conceden XP automáticamente; no hay personaje que tenga que caminar para recoger orbes. Las subidas abren una elección de carta con combate pausado.
6. Élites y capítulos otorgan botín de incursión; el resultado registra drops y efectos con IDs para no duplicarlos. En P06, el botín persistente se traduce en objetos que se guardan.
7. El árbol llega a cero o se resuelve el jefe final. La pantalla de resultado explica el motivo, lo ganado y lo conservado también tras una derrota.
8. El jugador vuelve a la preparación con un recurso persistente, compara equipo y puede iniciar otra defensa.

La sesión completa propone **8 minutos** como hipótesis de diseño, pendiente de validar. El corte16A–16B comienza con un encuentro piloto de 3 minutos que compruebe lectura y roles; sólo se extiende a ocho si hay decisiones y escalada suficientes, sin rellenar tiempo. El reloj organiza la escalada, no fuerza una victoria: hay que derrotar al jefe final que aparece durante el último capítulo. Una prueba abreviada puede usar una semilla/calendario de diagnóstico, pero no se ofrece como modo alternativo.

### Encuentro 16: curva inicial propuesta

Presión continua, con cambios de composición anunciados. Un capítulo nuevo no espera a que mueran todos los enemigos del anterior. Las decisiones de XP sí congelan la simulación.

| Tiempo | Propósito | Composición y frentes |
|---|---|---|
| 0:00–1:00 | Aprender puntería y lectura del árbol | Brotes en un frente; entrada de a pocos. Primera baja y primer pulso de XP claramente visibles. |
| 1:00–2:30 | Enseñar prioridad y cambio | Brotes más Corredores; alternar entre dos frentes con aviso direccional breve. |
| 2:30–4:00 | Enseñar grupo y control | Paquetes mixtos; entra el Chamán con canalización interrumpible. Primer drop de incursión. |
| 4:00–5:30 | Crear presión cruzada | Hasta tres frentes, Corredores y Demoledor anunciado. Primera élite; segunda oportunidad de build/recompensa. |
| 5:30–6:45 | Comprobar build y amenaza | Aumenta la frecuencia de entrada, no la vida de los enemigos sin límite. Una élite con respuesta propia. |
| 6:45–8:00 | Cierre legible | Aviso del jefe, fase de ataque con ventanas y horda de apoyo acotada. El jefe derrotado cierra con victoria; árbol destruido cierra con derrota. |

El calendario 16 tiene semilla, versión de reglas y eventos estables para repetir un balance. La tensión escala primero por mezcla y frecuencia, luego por concurrencia; no por multiplicadores exponenciales de vida/daño. Si el límite de enemigos vivos se alcanza, el director reduce entradas y no acumula un backlog que explote al liberarse un cupo.

## 4. Roles, TTK y balance inicial

El TTK se medirá desde el primer ataque que podría conectar hasta la muerte, separado por héroe, posición de apuntado, número de blancos y estado de build. Se reportarán además tiempo desde aparición hasta impacto al árbol (TTD), ataques fallidos, daño desperdiciado y daño al árbol. Un DPS de hoja de cálculo no valida la diversión ni el control.

### Objetivos de primera calibración

| Rol | Objetivo de TTK con foco adecuado | TTD objetivo desde aparición | Decisión que debe provocar |
|---|---:|---:|---|
| Brote, presión básica | 1,3–2,5 s; más rápido en área si llega agrupado | 12–16 s | Priorizar volumen; el daño individual no sorprende. |
| Corredor, urgencia | 0,8–1,8 s | 7–10 s | Obliga a reconocer el frente y cambiar de patrón rápido. |
| Demoledor, impacto anunciado | 4–7 s si se aprovecha la exposición/interrupción; 8–10 s si se deja avanzar | 15–22 s | Amenaza lenta, fuerte y legible; el Paladín tiene una ventana cercana útil. |
| Chamán, apoyo | 2,5–5 s para interrumpir o eliminar; no restablece toda la vida de aliados con una canalización | 12–18 s | Elegir entre frenar al apoyo o limpiar la horda que lo protege. |
| Élite | 10–16 s, con una regla especial fácil de observar | 20–30 s | Cambiar foco o habilidad en una ventana anunciada, no sólo acumular vida. |
| Jefe | 35–55 s de encuentro; dos o tres fases de lectura | Duración del encuentro | Alternar patrones, interrumpir ventanas y sobrevivir; sin daño inevitable silencioso. |

Son bandas de primera pasada, no valores finales. El objetivo es que los enemigos comunes permitan sentir la cadencia y que un enemigo especial sea una decisión, no una esponja de vida. El Tejedor puede tardar más contra un objetivo aislado si gana claramente contra grupos; la ventaja de área se mide sobre grupos de 3 y 5, no se supone. El Paladín tiene que poder influir cerca del árbol sin recibir blancos lejanos falsos. El Vigía necesita que trayectoria, alcance y penetración sean visibles antes de concluir que sus fallos son falta de daño.

### Daño recibido y justicia

- Un enemigo común no debería quitar más de 2–4% de la vida máxima del árbol por impacto.
- Corredor: 3–5% por impacto para compensar la llegada rápida, con una animación de preparación evidente.
- Demoledor: 8–12% después de una carga interrumpible; ninguna pérdida de vida antes de resolver el aviso.
- Jefe: 12–18% en un ataque grande que se anuncia, con oportunidad de cambiar de guardián/poder.
- Primera victoria competente: objetivo de terminar con 10–30% de vida del árbol. Si se gana con el árbol intacto o se pierde en los primeros minutos sin comprender por qué, ajustar entrada, cadencia y daño antes de inflar mejoras permanentes.

Estos porcentajes son objetivos relativos para evitar atar la prueba a una vida provisional fija. La generación de enemigos y los efectos deben mantener cuatro aproximaciones visuales; pueden alternarse tres frentes activos, sin pedir que el jugador cubra cuatro ataques urgentes al mismo tiempo.

### Reglas de balance por guardián

- **Vigía:** ataque lineal al punto ordenado. La flecha puede fallar; atravesar un blanco sólo si el patrón/mejora lo permite. Respuesta fuerte a una amenaza prioritaria y a interrupciones.
- **Tejedor:** ataque de área centrado en el punto; gana valor con concentración de enemigos y control. El área y su daño deben coincidir con el indicador.
- **Paladín:** cono corto y limitado al alcance existente. No pega a enemigos lejanos. La entrada del Demoledor y el daño próximo al árbol deben darle una ventana real, no obligar a apuntar sobre el centro siempre.
- Cambiar no concede cadencia extra. Las recargas de cada guardián se mantienen al alternar; los dos poderes permanecen activos desde la preparación y consumen sus propias recargas.
- El balance se evalúa con composiciones de 2 y 3 guardianes, pero el director mantiene el mismo presupuesto de amenaza. La tercera selección agrega otra respuesta y recargas, no un aumento proporcional de enemigos.

## 5. Calendario y API del combate

### Datos a crear y datos a retirar de la ruta normal

- Crear data/scenarios/iteration_16_horde.json para capítulos, semilla de calibración, eventos, composición y límites. No usar data/scenarios/iteration_14_quick_2.json como sustituto ni derivar la curva 16 de los 60/180 segundos de entrenamiento.
- Añadir scripts/horde_director.gd para progresión temporal y solicitudes de aparición. No mover vida, XP, loot ni dibujo del HUD a este módulo.
- Mantener data/enemies.json como catálogo de definiciones; revisar vida, velocidad, daño, telegráficos y recompensas para la curva manual.
- Mantener data/units.json como definición de los tres guardianes; ajustar daño, intervalo, rango, área y rol conforme a TTK, sin convertirlo en selección automática.
- En scripts/battle.gd conservar una sola autoridad de vida, proyectiles, colisión, muerte, XP y resultado. Retirar de la ruta Defender las ramas de sectores/puestos y calendarios de legado después de una matriz de migración comprobada.
- En main.gd enviar un RunConfig del encuentro 16 y retirar el selector de modo/duración del flujo normal. El laboratorio queda bajo flag de desarrollo.
- La historia de data/waves.json, data/scenarios/iteration_13.json y los calendarios 14 queda recuperable en Git; no borrarla como parte de una migración de jugadores.

### Contratos sugeridos

- HordeDirector.configure(RunConfig, seed) valida el calendario y devuelve éxito/error antes de iniciar.
- HordeDirector.advance(delta, estado_vivo) devuelve solicitudes acotadas de aparición con ID de evento, tipo, arco de entrada, capítulo y semilla derivada. No instancia enemigos ni les aplica daño.
- HordeDirector.get_state() expone capítulo, tiempo restante, siguiente aviso y concurrencia para RunState/HUD. No expone métricas de depuración en la interfaz de jugador.
- Battle registra cada muerte con el ID del enemigo una sola vez; entrega XP al módulo temporal y loot al adaptador de recompensas, ambos con idempotencia.
- Se conserva set_controlled_guardian(roster_instance_id) -> bool y set_manual_aim(world_position, firing). Cerrar pausa, recuperar foco, cerrar carta o derrota cancela disparo; se necesita una entrada nueva para rearmarlo.
- get_status()/RunState informa sólo los datos que la HUD necesita: vida del árbol, reloj/capítulo, XP/nivel, foco solicitado y efectivo, guardián activo, recargas, jefe presente, estado pausado y elección actual.
- Una salida fuera de alcance nunca selecciona otro enemigo en secreto. La marca solicitada permanece diferenciada del área efectiva y no causa daño hasta que el jugador la corrige.

## 6. P04 — reemplazar oleadas de puestos por horda dirigida

**Dependencia:** contratos P00, entrada única P02, HUD/dimensiones acordados P01–P03 según PLAN_MAESTRO_16_REEMPLAZO.md.

### Tareas atómicas

**P04.1 — Fixture y validación del encuentro**

- Archivos: data/scenarios/iteration_16_horde.json; tests/data/scenarios/iteration_16_*.json.
- Definir capítulos de 8 minutos, semillas de aprendizaje y presión cruzada, composición, límite vivo, amenazas simultáneas y avisos.
- Criterio: parseo rechaza IDs desconocidos, tiempos fuera de orden, cantidades negativas, densidad que supera el límite y jefe ausente. Dos ejecuciones con la misma semilla generan la misma secuencia.
- Casos: calendario normal, semilla de prueba, archivo truncado, referencia a enemigo inexistente, fin al derrotar jefe y derrota del árbol en el mismo tick que una recompensa.

**P04.2 — Director temporal**

- Archivos: scripts/horde_director.gd; integración acotada en scripts/battle.gd.
- Implementar reloj monotónico, capítulos, presupuesto de apariciones, arcos de entrada y freno por límite vivo; la pausa detiene reloj y apariciones.
- Criterio: presión no se detiene a esperar que muera la última unidad, no produce acumulación de miles de apariciones al descongelar, y los avisos llegan antes del ataque correspondiente.
- Casos: pausa en cada transición, elección que cruza un capítulo, jugador sobrevive con límite lleno, múltiples eventos con mismo tiempo, orden determinista de IDs.

**P04.3 — Recalibración de enemigos**

- Archivos: data/enemies.json; tests/iteration_16_balance_probe.gd; datos de salida bajo evidence/iteracion-16/.
- Recalcular salud/daño/velocidad a partir de las bandas TTK/TTD anteriores y las formas de ataque 16. Conservar Brote, Corredor, Demoledor y Chamán en su función legible; cambiar números cuando el dato anterior provenga del calendario de varios atacantes.
- Añadir una variante élite y jefe final sólo con reglas observables: por ejemplo, dos anuncios diferenciados y una ventana interrumpible. No agregar estadísticas de boss ocultas.
- Criterio: matriz TTK/TTD se registra por los tres guardianes, cantidad de blancos y semillas; no basta con la victoria agregada.
- Casos: enemigo fuera de alcance, muerte por daño de área, impacto tras quedar a cero, interrupción con marcador, jefe cambia de fase, jefe y árbol mueren en el mismo tick.

**P04.4 — Ataque manual fiable**

- Archivos: scripts/battle.gd, scripts/battle_view.gd, scripts/arena_camera.gd.
- Corregir la correspondencia mundo/viewport tras redimensionar, escala, safe area y transición de pausa. El efecto visual consume estado/eventos de batalla; no decide si hubo impacto.
- Mostrar punto solicitado, forma/alcance efectivo, origen del patrón, trayectoria y colisión. Conservar último punto al cambiar de héroe; una selección válida no suma proyectil ni reinicia intervalos.
- Criterio: disparos reales coinciden con flecha/radio/cono; fallo fuera de alcance se entiende; ningún enemigo sufre daño por mera proximidad al cursor.
- Casos: origen del Vigía, punto más allá del alcance, Tejedor sobre grupo y espacio vacío, cono de Paladín en el máximo de alcance, foco exacto sobre árbol, cambio durante recarga, resize mientras apunta, toque emulado doble, pérdida/recuperación de foco.

**P04.5 — Feedback de ataques y amenazas**

- Archivos: scripts/battle_view.gd, assets/sprite_catalog.json y nuevos efectos de audio si están disponibles.
- Dar lectura al inicio, viaje, choque y fallo de cada patrón. Avisos de jefe, canalización y golpe mayor deben quedar por encima de decoración y no tapar el punto de ataque.
- Criterio: el jugador distingue un impacto de un disparo perdido sin leer texto ni depender sólo del color. Mantener límite de partículas y cifras con concurrencia máxima de prueba.

## 7. P05 — XP, cartas y botín de incursión

**Dependencia:** P04 fija muertes y capítulos; la persistencia de P06 aún no se requiere para probar cartas temporales.

### XP y elecciones

- Reutilizar scripts/run_progression.gd, data/run_upgrades.json y upgrade_choice_panel.gd como fuente única de XP, tickets, rangos y evoluciones. No duplicar progreso en Battle, HUD y perfil.
- Mantener gain_xp(enemy_id, amount) idempotente. El director recompensa muertes confirmadas; una notificación visual no es otra concesión de XP.
- Reemplazar request_wave_reward por eventos de capítulo/élite/jefe con un ID estable de encuentro. Una recompensa de capítulo sólo se emite cuando ese capítulo efectivamente llegó al objetivo; el primer capítulo de aprendizaje no debe llenar al jugador de paneles.
- Ajustar umbrales y valores para 4–6 decisiones relevantes en 8 minutos. Banda objetivo: una decisión cada 75–105 s, con una oferta de élite/jefe; evitar dos elecciones seguidas salvo un evento simultáneo explícito.
- Conservar un máximo de tres opciones distintas y una opción útil para la plantilla activa. Las opciones futuras de inventario no deben aparecer como carta si no pueden equiparse durante la incursión.
- Una carta pausa simulación/input y conserva el estado. Omitir no cura, no otorga botín y consume únicamente ese ticket. Resolver la carta no rearma disparo sin un toque/orden nuevo.
- Rebalancear upgrades para el ataque manual: cadencia, daño útil, penetración, radio, control y respuesta de proximidad. Los poderes de héroes no deben ganar ataques automáticos nuevos sin una prueba de lectura.

### Botín temporal durante una incursión

- Reutilizar apply_battle_loot y sus efectos limitados a la sesión; separar claramente carta de nivel, loot temporal y pieza permanente.
- La XP se absorbe al confirmar la muerte, sin orbes perseguibles. Drops de capítulo/élite se recogen automáticamente y muestran un toast breve; no paran la batalla salvo una elección de carta.
- Drops temporales modifican esta sesión y se pierden al volver al refugio; el resultado los registra como obtenidos/usados, no los agrega al inventario.
- En P05 no introducir mercado, venta, probabilidad oculta ni moneda de compra aleatoria. El recurso persistente y los objetos permanentes entran por P06 con fuente y cantidad en la pantalla de resultado.

### Tareas y salida P05

**P05.1 — XP y ritmo.** Archivos: data/run_upgrades.json, scripts/run_progression.gd, scripts/battle.gd. Simular semillas de 2/3 guardianes y ajustar XP por rol para obtener la banda de elecciones sin premiar una clase de ataque exclusivamente. Probar doble muerte, exceso de XP, nivel máximo y elección pendiente durante cambio de capítulo.

**P05.2 — evento de recompensa.** Reusar cola idempotente con origen chapter_id/elite_id/boss_id. Probar capítulo repetido, ticket emitido durante pausa y jefe muerto junto con el árbol.

**P05.3 — botín temporal.** Archivos: data/run_upgrades.json o un catálogo pequeño data/run_loot.json, scripts/battle.gd, scripts/upgrade_choice_panel.gd. Un efecto se aplica una sola vez y desaparece en nueva incursión; un drop recogido no aumenta el recurso permanente.

**Criterio de salida P05:** un jugador puede señalar qué carta cambió su build y ver el efecto en ataques reales; no hay duplicación de XP/loot, elecciones vacías ni pausas que escondan un impacto al árbol.

## 8. P06 — objetos, inventario, afinidades y persistencia

P06 reemplaza la tienda de tres presets por un loop permanente, no lo superpone. La primera entrega contiene tres escuelas propias y una colección contenida, no copia las siete escuelas, nombres, cifras o efectos del referente.

### Modelo recomendado

- Dos slots por guardián: arma (cambia el patrón/uso del básico) y vínculo (apoya poder, control o árbol). Con tres guardianes hay seis posiciones posibles; un equipo de dos puede activar una sinergia completa.
- Empezar con 12 definiciones fijas: tres afinidades por cuatro piezas, cubriendo ambos slots. La rareza puede añadir un rango numérico acotado, no una habilidad sorpresa por cada objeto.
- Contar afinidad sobre el equipo de todos los guardianes desplegados, no sólo el guardián activo. Cambiar en combate no prende/apaga una sinergia.
- Umbrales propuestos: 2 piezas = efecto menor comprensible; 4 = cambio de comportamiento/evolución; nunca depender de alcanzar cinco piezas en una plantilla de dos guardianes.
- Etiquetas provisionales: Senda/Precisión para trayectoria, Raíz para grupo/control y Amparo para protección/interrupción. Son nombres de trabajo sujetos a revisión creativa; cada identidad debe ser distinguible por patrón, no sólo por color o porcentaje.
- Atributos se expresan en valores de impacto para el jugador: daño básico, intervalo, radio, alcance, control, barrera o recuperación. No sumar multiplicadores sin un tope y orden de aplicación documentado.

### Esquema y guardado

- Crear data/gear_items.json como catálogo inmutable. Cada definición lleva id, nombre, slot, afinidad, guardianes compatibles, rango base, efecto, fuente de drop, rareza, descripción corta e icono.
- ItemInstance lleva instance_id estable, definition_id, rank/affixes, acquired_run_id y versión. El equipo del perfil apunta a instance_id; no se guarda el nombre visible como ID.
- Extender expedition_store.gd como autoridad de recurso, inventario, equipamiento y recompensas permanentes; conservar profile_store.gd para roster/resultados/logs si la integración vigente lo requiere. La interfaz nunca expone dos saldos intercambiables.
- Guardar un RunResult/SaveEnvelope versionado. award_run_result(run_id, result) debe ser idempotente. Equipar exige propiedad, slot y compatibilidad. Fallo de escritura deja saldo/inventario anteriores intactos.
- Los drops usan la semilla del run y una tabla documentada. Cada run garantiza avance: equipo nuevo o conversión explícita de duplicado; perder no borra equipo ya adquirido.
- No acumular estadísticas dentro de la definición compartida. Toda tirada modifica una instancia; dos objetos del mismo catálogo no comparten estado mutable.

### Migración y transición de tienda

- Crear fixture de usuario nuevo y de los perfiles actuales antes de aumentar schema. No escribir encima de un perfil dañado, de sólo lectura o con versión futura.
- Mapear balanced, swift y focus a instancias iniciales equivalentes por guardián, preservando exactamente el efecto equipado y las tres ubicaciones hero→equipo. Guardarlas como equipo legado no vendible hasta que el jugador las reemplace; no entregar un objeto aleatorio ni quitar un bono al entrar al modo nuevo.
- Preservar light, completed_runs, attempts, victories, roster y registros históricos. No mezclar lab_profile y expedition_profile a ciegas ni importar configuración de entrenamiento como preferencia del producto.
- Sacar de la ruta Defender la compra de presets cuando el catálogo real pueda compararse y equiparse. El detalle del objeto muestra slot, rareza, afinidad, efecto y diferencia contra la pieza equipada.

### API de inventario sugerida

- InventoryStore.get_inventory() devuelve ItemInstance, moneda y equipo por guardián.
- InventoryStore.equip_item(hero_id, slot_id, instance_id) -> resultado aceptado/rechazado con razón estable.
- InventoryStore.award_run_result(run_id, RunResult) -> aceptación idempotente y conjunto de recompensas.
- InventoryStore.salvage_item(instance_id) valida propiedad, no equipado y valor visible antes de confirmar.
- RunConfig captura copias inmutables de equipo/afinidades al comienzo. Cambios de refugio no alteran una partida activa.

### Tareas y salida P06

**P06.1 — catálogo y modelo.** Crear data/gear_items.json y documentación de efectos/rareza. Criterio: todos los IDs únicos, campos válidos, descripciones concordantes con el efecto; build de dos y tres héroes equipable sin slots invisibles.

**P06.2 — migración transaccional.** Extender scripts/expedition_store.gd con schema nuevo, copia segura y operaciones atómicas. Casos: perfil v1 normal, respaldo, archivo principal corrupto, falta de espacio/escritura, versión futura, claim repetido, inventario duplicado y operación inválida.

**P06.3 — recompensa y drop.** Integrar enemigo élite/jefe con resultado. Una recompensa puede otorgar pieza, duplicado o recurso de forja; explicar cuál en pantalla. Recompensa tras derrota se calcula por tiempo/capítulo, sin anular objetos anteriores.

**P06.4 — armería real.** Rehacer la sección de equipo de scripts/refuge_ui.gd: filtros por guardián/slot/afinidad/nuevo, comparación antes/después, equipar y volver sin perder scroll. Reducir presets a la conversión migrada.

**P06.5 — resolver de afinidad.** Añadir data/schools.json y un único resolver puro del roster desplegado. Contrato: resolve_affinities(RunConfig) -> bonos; se calcula al iniciar, queda estable toda la partida y se incluye en RunResult.

**Criterio de salida P06:** guardar, cerrar y reabrir conserva cada pieza, moneda y afinidad; cambiar/equipar no altera el combate ya iniciado; botín repetido no se reclama dos veces; cada escuela completa su efecto menor y su evolución con 2/4 piezas.

## 9. P07 — gemas, forja y árbol permanente

Estos sistemas se entregan en la misma fase de producto, con subentregas dependientes en el orden indicado. No se dejan como «más adelante si hay tiempo». No se incorporan mercado, compra de cofres, torneos, nube ni juego social.

### Gemas

- Crear data/gems.json con tres familias originales vinculadas a daño/trayectoria, control de grupo y supervivencia del árbol.
- Un primer engaste por guardián está disponible en la primera versión; un engaste adicional puede ser desbloqueo del árbol permanente. No aumentar espacios sin mostrar qué cambió en el poder.
- Tres gemas idénticas de igual rango se fusionan a una del rango siguiente, con vista previa de materiales consumidos y resultado. El rango máximo inicial es III.
- Se pueden retirar/cambiar sin destruirlas. No se confunde gema engastada con pieza de equipo ni con conjunto/afinidad.
- Fusión de tres piezas tiene IDs concretos y una transacción única. Doble clic, segundo evento táctil y cierre del juego no duplican ni borran materiales.

### Forja

- Separar Mejorar de Reforjar en acciones y mensajes diferentes.
- Mejorar: incremento pequeño, fijo y acotado por pieza; máximo +3. Mostrar costo, atributos actuales y resultado antes de confirmar.
- Reforjar: conserva slot, afinidad y rango; cambia sólo un atributo secundario por una de dos alternativas visibles. No destruye el objeto ni promete resultado aleatorio oculto.
- Usar light como único recurso persistente en P06/P07. Fragmentos se obtienen de duplicados convertidos con valor visible, no de un segundo saldo indistinguible.
- No aplicar costes que dejen al jugador sin pieza funcional. Equipamiento inicial y objetos migrados pueden mejorarse de forma explícita.

### Progresión permanente del árbol

- Crear data/permanent_nodes.json con 12 nodos iniciales en tres ramas de cuatro: Foco (apuntado/ataque), Vínculo (sinergia de guardianes/brotes) y Resguardo (árbol/recuperación). Son nombres de trabajo.
- Cada nodo tiene requisito, coste, efecto, cap, explicación y estado. El jugador ve el efecto antes de gastar. El nodo comprado se guarda de forma permanente y nunca retrocede al perder una incursión.
- Distribuir desbloqueos de contenido (engaste extra, recetas de forja y opciones de build) junto con bonos pequeños. Los bonos directos acumulados no exceden 15% sobre la estadística base sin una nueva prueba de presupuesto.
- No copiar seis ramas, cientos de mejoras o ingreso pasivo desconectado del juego. La colección inicial completa debe ser alcanzable en aproximadamente 8–12 victorias estándar; la cifra se valida con datos de recompensas, no se convierte en una rutina diaria.
- Una derrota concede recurso proporcional al capítulo/tiempo, menor que la victoria pero mayor que cero. La metaprogresión amplía opciones y no debe ser necesaria para superar la dificultad inicial.

### Orden interno y tareas P07

**P07.1 — transacciones de crafting.** Crear data/gems.json y data/forge_recipes.json; implementar validación de rango, slot, saldo, IDs y coste en InventoryStore. Casos: tres iguales, dos iguales, rangos mezclados, última ranura, objeto equipado, material insuficiente, rechazo del guardado y reintento con el mismo transaction_id.

**P07.2 — panel de gemas.** Integrar el engaste con armería y run config. Mostrar rango, efecto, ranura, comparación y retirar sin pérdida. No mostrar el catálogo completo durante combate.

**P07.3 — forja determinista.** Crear vista previa y confirmación separada para Mejorar/Reforjar. La salida predicha tiene que ser byte por byte la salida persistida de la misma transacción. Costo visible antes de presionar.

**P07.4 — árbol permanente.** Crear data/permanent_nodes.json y un resolver de nodos sin estado de combate. El perfil guarda IDs habilitados y transacciones; RunConfig fotografía los bonos.

**P07.5 — integración de preparación y combate.** Actualizar scripts/refuge_ui.gd, scripts/main.gd, scripts/battle.gd y scripts/run_progression.gd para una secuencia única: preparar → Defender → resultado → equipo/forja/árbol → Defender.

**Criterio de salida P07:** el usuario entiende qué pierde y qué conserva, puede completar cada transacción sin ambigüedad, el guardado no duplica gastos, y un jugador nuevo puede terminar una incursión sin que la progresión permanente sea obligatoria.

## 10. Matriz de pruebas y evidencia de salida

Estas son pruebas por ejecutar durante P04–P07, no ejecuciones declaradas en este documento. Los casos automáticos validan reglas y guardado; la diversión, carga de apuntado y claridad se observan con personas.

### Headless / lógica

- Calendario 16 determinista por semilla; director se detiene en pausa y no acumula spawns al reanudar.
- Mismo encuentro con 2/3 guardianes produce mismo presupuesto de amenaza y eventos de aparición.
- Cada una de las tres formas de ataque falla correctamente fuera de trayectoria, área o alcance; ningún fallback de IA aplica daño.
- Ataque y selección son estables a 30/60/120 Hz; no hay golpe extra al cambiar, pausar o aceptar carta.
- XP, muerte, drop de capítulo, resultado, recompensa, compra, equipamiento, venta/salvage, gema, forja y nodo permanente son idempotentes por ID.
- Carta con árbol completo, guardianes ausentes, vida al máximo o efecto incompatible nunca aparece; tickets se consumen en el orden declarado.
- Matriz TTK/TTD para cada enemigo con Vigía/Tejedor/Paladín, 1/3/5 blancos, sin mejora y en extremos de build.
- Análisis de daño recibido por capítulo: cada muerte se asocia a aviso, tipo, posición y oportunidad real de respuesta.
- Migración de fixtures v1→v2 y perfil futuro/dañado; falla de escritura conserva estado anterior y respaldo recuperable.

### UI / input manual

- Recorrido de toque/arrastre, ratón, Q/E, retrato y swipe sobre retratos sin lanzar poder ni apuntar accidentalmente al terminar el gesto.
- Foco a alcance válido/inválido; pausa/elección/abandono/derrota; cierre y rearme sólo tras input nuevo.
- Capturas/recorrido con la arena poblada en 320×568, 393×844, 844×393 y 1440×900; verificar aviso, punto pedido/efectivo, guardián activo, vida, XP y acciones.
- Cámara tras resize, cambio de orientación soportada y safe area; el dedo no cubre amenaza ni retícula sin compensación.
- HUD queda bajo el inventario cerrado de PLAN_MAESTRO_16_REEMPLAZO.md §6; este anexo añade como máximo estados contextuales de jefe y loot.

### Sesiones observadas

- Sin guía, registrar si cada persona entiende dónde apuntar y cuál guardián dispara dentro de los primeros 30 s.
- Antes del minuto 2, observar al menos una prioridad de frente y un cambio de patrón motivado por una diferencia real entre guardianes.
- Después de una derrota, la persona identifica qué ataque dañó al árbol y qué podría cambiar en el siguiente intento.
- Registrar tiempo de lectura de cartas, elecciones sin juego, errores de alcance, cambios de héroe, uso de poderes, TTK real, TTD y vida restante.
- Como señal de aceptación provisional, 4 de 5 participantes nuevos completan apuntado+cambio+una carta sin ayuda; si no ocurre, corregir lectura/flujo antes de añadir más contenido.

La evidencia final de cada paquete debe separar claramente: cambios implementados, pruebas automáticas corridas, pantallas/dispositivos revisados, sesión observada y asuntos aún pendientes. Un export exitoso o una simulación determinista no certifica diversión ni compatibilidad con dispositivos no probados.

## 11. Dependencias, riesgos y límites

| Riesgo | Efecto probable | Mitigación / señal de cierre |
|---|---|---|
| Tejedor aislado queda lento en foco manual | Se siente débil aunque su área sea buena | Comparar contra grupos de 3/5 y ajustar su núcleo, sin inflar el resto del kit. |
| Paladín no llega a enemigos lejanos | Cambiar a él se siente como castigo | Encuentros acercan amenazas importantes con aviso; garantizar una respuesta de proximidad y medir TTD. |
| Foco fuera de alcance no se entiende | El jugador cree que el juego ignoró su orden | Dibujar punto pedido vs área efectiva y mostrar fallo/alcance; nunca apuntar por él. |
| Horda cubre árbol, héroe y retícula | Se pierde daño y presión | Presupuesto de frentes simultáneos, siluetas/formas además de color, tope de efectos y prioridad de render. |
| Loot antes del inventario complica el perfil | Se pierden objetos o se reclaman doble | P05 sólo temporal; P06 define ItemInstance y reward_id antes de soltar equipo persistente. |
| Recompensas se hacen moneda infinita o inútil | Forja trivial o acumulación sin propósito | Simular ingreso/gasto; completar árbol en 8–12 victorias objetivo y medir saldo remanente. |
| Metaprogresión tapa mal balance | Sólo el árbol arregla pérdidas | Primera incursión con catálogo inicial suficiente; limitar bonos planos y probar sin árbol comprado. |
| Se preserva demasiado modo viejo | Dos experiencias quedan expuestas indefinidamente | Compatibilidad se limita a migración y fixtures de desarrollo; después del criterio de migración, retirar selector y ramas muertas. |
| Nombres/efectos compiten con IP de Carlos | Daño de identidad y reproceso de arte | Nombres de escuelas y activos son placeholders hasta revisión creativa, sin bloquear la estructura de sistemas. |

No se incluyen en este cierre mercado, afinidades aleatorias con compra, comercio entre usuarios, torneos, temporadas, sincronización online ni ingreso offline. Requieren economía/operación propias y no son necesarias para completar los paquetes solicitados.

## 12. Secuencia de entrega sin postergación abierta

La dependencia es P00–P03 del Plan Maestro → P04 combate/calendario → P05 progresión temporal → P06 loot persistente/equipo/escuelas → P07 gemas/forja/árbol permanente → P08 santuarios y contenido. Cada etapa tiene tareas y criterio de salida arriba. P05–P07 son parte de la secuencia propuesta de ejecución del reemplazo, no ideas sujetas a «si hay tiempo». La prueba con personas informa el ajuste de cada corte, pero no elimina los siguientes entregables.

Al cerrar P07 hay un ciclo completo de ocho minutos: Defender, apuntado y cambio, build temporal, recompensa persistente, equipo por slot/afinidad, gemas, forja y progreso permanente. La publicación de cualquier corte parcial debe nombrar exactamente qué paquetes están dentro; no anunciar paridad global con King Dies Rich.

## Fuentes locales revisadas

- AGENTS.md del proyecto: prioridad de juego, crítica de diseño y dirección 15.
- docs/RESEARCH_15_KING_DIES_RICH.md: principios observados, límites de evidencia y diferencias con Momoi.
- docs/ITERACION_15_DIRECCION.md, docs/ITERACION_15_COMBATE.md, docs/ITERACION_15_UI.md y docs/ITERACION_15_ENTREGA.md: contratos locales, alcance, recortes y estado reportado.
- docs/PLAN_MAESTRO_16_REEMPLAZO.md: navegación, HUD y secuencia de paquetes vigente.
- data/units.json, data/enemies.json, data/waves.json, data/run_upgrades.json, scripts/battle.gd, scripts/run_progression.gd y scripts/expedition_store.gd: nombres y valores actuales usados como diagnóstico estático; no se ejecutó el juego ni se cambió runtime.
