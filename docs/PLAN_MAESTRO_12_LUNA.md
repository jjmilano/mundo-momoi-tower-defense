# Mundo Momoi: reconstruir la experiencia de combate

Fecha: 22/10/2026. Entrega de planificación para Luna. No autoriza implementar todo simultáneamente. Base revisada: README, units/equipment, funciones de battle.gd, documentación y evidencia visual/balance de11. No se realizó una nueva partida humana ni auditoría exhaustiva de todas las rutas. Las cifras propuestas abajo son hipótesis, no balance final.

## Dictamen

El prototipo tiene sistemas funcionando, pero todavía no demuestra una experiencia propia irresistible. El problema principal es la relación entre amenaza, decisión y consecuencia. Dos parejas ganan pasivamente en el diagnóstico42; activar poderes tan pronto como están disponibles gana con las tres. Esto no prueba que el timing sea irrelevante en toda situación, pero sí impide afirmar que ya sea el corazón del juego. Añadir enemigos o aumentar vida no resuelve por sí solo esa debilidad.

La imagen móvil muestra terreno muy detallado compitiendo con unidades pequeñas y simples, personajes amontonados sobre el árbol, avisos largos sobre el campo y botones de texto visualmente equivalentes. La armería cambia daño e intervalo en idéntica proporción: hay diferencias de remate y cadencia, pero una fantasía de build débil. Hay contradicciones documentales: ITERACION_11 abre como no publicada aunque incluye entrega; README habla de retirada y también de guardianes inmóviles. Corregirlas sin borrar historia.

## Promesa de producto

Defender un árbol vivo con una pareja de guardianes, leer una amenaza y activar una combinación en el momento oportuno para cambiar el destino de la pelea. La preparación debe producir un plan reconocible; el combate debe ponerlo a prueba; el resultado debe enseñar algo que invite a otra partida.

Mantener decisiones aceptadas: guardianes estáticos con idle; básicos automáticos; objetivos inteligentes; espacios separados de apoyos; mejoras permanentes antes de combatir; drops pequeños durante combate; emergencia escasa; botín pequeño por derrota. No reintroducir movimiento, apuntado cardinal o clic repetitivo como requisito. Conservar escenas/perfiles actuales y migraciones; ningún reinicio silencioso de progreso.

## Orden de ejecución y puertas de salida

Implementar P0, luego P1 y P2. Evaluar una partida completa antes de P3. No agregar metaprogresión o jefe hasta comprobar lectura y decisiones. Cada paquete requiere commit independiente, documentación y resultado verificable. Crear rama codex/combate-con-identidad-12 desde el estado actual confirmado, sin descartar cambios ajenos. El juego publicado permanece hasta tener una versión completa y comprobada.

### P0 — Una fuente de verdad y una medición útil

Archivos: docs/ITERACION_11.md, README.md, scripts/battle.gd, scripts/profile_store.gd.

1. Corregir estados documentales y terminología: recuperar guardia sin desplazarse. Identificar parámetros aprobados frente a provisionales.
2. Añadir registro local por partida, con schema_version, semilla, loadout, versión de contenido y eventos timestamp: spawn, inicio de amenaza, habilidad usada, interrupción, impacto al árbol, consumo de botín, emergencia y resultado. Solo datos de juego; no red ni identidad personal.
3. Guardar un resumen compacto con daño útil, curación efectiva, daño evitado e interrupciones reales. No contar sobrecuración como beneficio ni atribuir causalidad contrafactual sin medición.
4. Crear tres escenarios fijos: aprendizaje, presión cruzada y ruptura final. Semillas registradas; misma configuración en comparación. Política pasiva, uso inmediato y uso que responde a señales deben evaluarse por separado.

Aceptación: misma semilla y mismas entradas reproducen el resultado; pausa no avanza relojes; carga/guardado no borra perfiles; abandonar no da premio; duplicar callback de final no duplica recompensa. Obtener baseline antes de tocar balance. Las simulaciones diagnostican, no certifican diversión.

### P1 — Amenazas que se puedan leer y contrarrestar

Archivos: data/enemies.json, data/waves.json, scripts/battle.gd, scripts/battle_view.gd. Crear scripts/combat/threat_resolver.gd solo si reduce duplicación real.

Construir encuentros de 15–25 segundos con una intención cada uno. Primer encuentro enseña una amenaza aislada; segundo suma distracción; tercero combina dos decisiones. Mantener presupuesto de enemigos actual inicialmente. Evitar aumentar simultáneamente vida, velocidad, cantidad y daño.

Demoledor: preparación visible de1,8–2,2s con forma de martillo/cuñas, sonido grave y progreso de carga. Interrumpir cancela el golpe y abre exposición de2,5s. Sin interrupción produce daño visible pero el primer fallo no debe destruir un árbol sano. Chamán: vínculo visible a aliados y canalización2s; interrumpir evita esa curación, con texto breve solo una vez. Corredor: silueta alargada y trayectoria rápida; presión por llegada, no por barra enorme. Brote: relleno fácil de leer, baja prioridad de efectos.

Contrato de objetivo automático: prioridad por amenaza inmediata, beneficio real del efecto y proximidad; desempate estable por ID. Mostrar objetivo previsto al tocar/mantener o enfocar habilidad, sin exigir apuntar. Revalidar al activar; si no hay efecto válido, conservar recarga y explicar con icono breve. No cambiar selección cada fotograma por diferencias mínimas: fijación visual100–200ms, revalidación lógica al disparar. Eventos de amenaza deben ser independientes del render.

Aceptación: una persona puede señalar quién prepara el golpe y qué herramienta lo detiene; enemigos fuera de cámara tienen indicador de borde; interrupción y fallo dejan consecuencias distintas y visibles. El cast no daña objetivos eliminados y no gasta recarga sin efecto.

### P2 — Combinaciones y elecciones entre guardianes

Archivos: data/units.json, scripts/battle.gd, scripts/battle_view.gd, scripts/main.gd; extraer scripts/combat/status_effects.gd si se necesita una única implementación de duración/apilado.

Conservar dos habilidades por héroe. Cada pareja debe tener una interacción propia y una limitación:
- Vigía/Tejedor: marcar una amenaza y aprovechar el control para una descarga eficaz. Reutilizar marca/ralentización existentes; no sumar tres monedas de combo.
- Vigía/Paladín: Paladín retiene y expone la amenaza cercana; Vigía remata el objetivo expuesto. La exposición debe nacer de bloquear un golpe real, nunca de pulsar un botón sin peligro.
- Tejedor/Paladín: control compra tiempo para recuperar guardia; golpe contra enemigo retenido produce área útil. Evitar cadena de control infinita con resistencia temporal tras varias interrupciones; comunicarla visualmente.

Primero implementar una sola interacción nueva: bloqueo perfecto de Amparo. Si se activa durante la preparación visible del golpe, evita daño adicional y expone al atacante2,5s; activado antes sigue protegiendo normalmente, pero no expone. Ventana inicial0,8s, ajustable. No castigar latencia móvil con ventanas de reacción minúsculas. Los efectos y multiplicadores iniciales deben registrarse como experimentales.

Estados con reglas explícitas: marca refresca duración sin apilar; exposición usa máximo multiplicador vigente; raíces refrescan sin multiplicar lentitud; efectos expiran en tiempo de combate. Por enemigo registrar fuente y expiración. Máximo una llamada central de cálculo de daño para básicos/poderes, con desglose útil para diagnóstico.

Aceptación: responder al golpe aporta ventaja mensurable frente a pulsar Amparo apenas vuelve; fallar el timing mantiene utilidad defensiva; cada pareja puede ganar con buen uso y tiene alguna situación incómoda. Comparar varias semillas, no ajustar solo semilla42. No exigir que todas pierdan pasivamente en el nivel inicial; reservar exigencia para desafío anunciado.

### P3 — Armería que cambia cómo jugás

Archivos: data/equipment.json, scripts/refuge_ui.gd, scripts/battle.gd, scripts/equipment_art.gd si existe. Revisar ruta real antes de editar.

Reemplazar gradualmente ligero/contundente por dos variantes funcionales por héroe, sin aumentar cantidad de slots. Vigía: remate de objetivo herido frente a penetración de una segunda amenaza alineada. Tejedor: zona breve persistente frente a explosión compacta. Paladín: más capacidad de retención frente a mejor respuesta de guardia. Cada variante sacrifica algo explícito; nunca ofrecer daño, alcance y cadencia superiores a la vez.

Tarjeta visual con objeto grande, verbo principal, coste y una comparación de comportamiento. Máximo dos líneas descriptivas; cifras en detalle desplegable. Panel de prueba de8–12s con enemigos y secuencia fija, botón repetir; mismo escenario para comparar. No gastar luz al probar. Compra y equipar deben ser acciones distintas; mostrar equipado y saldo después de guardar correctamente.

Migración: conservar IDs antiguos como alias o convertir con tabla explícita y compensación documentada. No cobrar de nuevo equipo adquirido. Datos de conducta mediante behavior_id validado, no scripts arbitrarios en JSON.

Aceptación: jugador describe la diferencia sin leer porcentajes; puede probar, comprar, equipar y regresar sin perder equipo. No hay variante dominante en todos los encuentros del conjunto diagnóstico.

### P4 — Dirección artística y HUD de juego

Archivos: scripts/battle_view.gd, scripts/main.gd, scripts/refuge_ui.gd, scripts/hero_portrait.gd, assets/portraits, assets/maps, assets/shaders.

Objetivo: bosque cálido y árbol protagonista, con unidades de siluetas claras. El suelo del área activa debe tener menos contraste y detalle que enemigos/héroes. Bordes del mapa pueden conservar riqueza. Unificar escala, contorno y tratamiento de luz: evitar retrato elaborado junto a miniatura geométrica sin relación. Antes de producir catálogo, aprobar una hoja con árbol, héroe, enemigo y dos efectos al tamaño real del teléfono. Usar referencias de Carlos para proporción/identidad; no copiar sprites comerciales.

Separar guardianes visualmente en dos plataformas integradas a raíces, manteniendo coordenadas/alcances coherentes. Idle: respiración y tela, anticipación de ataque, impacto y recuperación. No mover el punto lógico con el bob visual. Proyectiles deben salir del arma; área de daño coincide con efecto y vista previa.

HUD: salud del árbol con número opcional, oleada y pausa arriba. Cuatro poderes siempre accesibles abajo, agrupados por retrato; selección de héroe sirve para información, no es paso obligatorio para disparar. Emergencia separada con icono de árbol y cargas1/2 claras. Mostrar una única alerta de amenaza prioritaria, máximo una línea corta. Quitar textos técnicos permanentes del campo. Botín como pestaña compacta expandible; no tapa amenazas ni habilidades, se puede posponer sin perderlo.

Criterios de layout: blancos táctiles>=44px; texto principal>=16px como objetivo, microtexto>=12px; comprobar320×568,393×844,844×393,1440×900. Arena ocupa el espacio disponible y conserva centro seguro. En horizontal el panel de botín no invade el HUD lateral. Márgenes de sistema y cambios de orientación sin reiniciar combate. Animación/sonido nunca son única señal; modo de movimiento reducido elimina sacudidas y flashes, no información.

Sonido: tres prioridades (amenaza, acción del jugador, ambiente), limitar simultaneidad de impactos repetidos; volumen configurable y silencio persistente. Emergencia merece sonido/onda distintivos, sin ocultar2s de juego con partículas.

Aceptación: captura a tamaño real permite distinguir enemigo, carga, salud y poder listo; ninguna tarjeta tapa botones; partículas no cambian hitboxes ni RNG; controlar tiempo de fotograma con50enemigos simultáneos en escenario específico, separado del balance normal. Objetivo inicial60fps escritorio y30estables en teléfono representativo, siempre con dispositivo/métricas registrados, sin prometer compatibilidad universal.

### P5 — Un cierre memorable y ganas de repetir

Solo después de P1/P2. Un jefe provisional en data/bosses.json y máquina de estados pequeña: aproximación, anuncio, ejecución, recuperación, derrota. Dos patrones que reutilicen respuestas aprendidas: golpe interrumpible y escolta que obliga a distribuir control. Sin invulnerabilidad larga, daño inevitable o requisitos de héroe concreto. Salud por fases visible, una transición clara, no una explosión de sistemas nuevos.

Resultado: mostrar un momento decisivo verificable (interrumpiste X golpes / daño recibido principal), premio y acción reintentar con variante. Desbloqueo inicial horizontal de una opción tras primera victoria; no experiencia infinita ni ads. Guardar versión de desbloqueos y transacción. Carlos debe confirmar qué significa avanzar en el mundo antes de producir mapa/campaña.

## Arquitectura y contratos para implementar sin romper todo

Battle sigue siendo autoridad de simulación; View solo presenta; UI emite intención. Conservar API setup/start/step/get_status/cast_ability/cast_tree_emergency/apply_battle_loot. Añadir campos de status de forma compatible, no reemplazar todos los diccionarios en una sola ronda. Extraer módulos solo al tocar el sistema correspondiente; evitar ECS o motor genérico. Objetos de contenido con IDs estables, validación de tipos/rangos y referencias al arrancar. Semillas de efectos visuales separadas de combate y loot.

Añadir señales threat_started(enemy_id,kind,duration), threat_resolved(enemy_id,outcome), combo_triggered(source,target,kind) con emisión exactamente una vez. UI suscribe/desuscribe al reconstruir; no callbacks duplicados tras resize o vuelta al hub. Resolver daño y muerte antes de recompensas; liberar targets retenidos al morir guardián lógico/enemigo o terminar partida. Pausa detiene amenazas, buffs, proyectiles y cooldowns.

## Delegación Luna max

Agente A: P0/P1 lógica, solo battle.gd y datos de encuentros. Agente B: P4 presentación, solo battle_view/arte; consume contrato escrito, no inventa estados. Agente C: HUD/refugio solo main/refuge_ui. Orquestador integra contratos y revisa calidad visual y mecánica. No ejecutar A y otra tarea que modifique battle.gd al mismo tiempo. P2 empieza tras integrar P1; P3 tras observar P2. Fast únicamente si herramienta lo permite.

Cada encargo debe incluir: archivos exclusivos, comportamiento antes/después, API, no-regresiones, pruebas necesarias y entrega. Si modelo detecta conflicto con decisión de José, documenta y eleva; no inventa aprobación de Carlos. Probar máquinas de estado y persistencia con casos de borde; usar capturas e interacción para UI. No crear tests que repitan literalmente constantes de implementación.

## Validación humana y criterio de recorte

Hacer5sesiones cortas con permiso, observar sin explicar durante primera partida. Registrar: entiende objetivo, detecta primer golpe, usa poder con intención, identifica por qué perdió, quiere repetir y qué cambiaría. No interpretar5personas como estadística poblacional. Comparar baseline y corte nuevo con misma preparación. Si solo funciona después de una explicación larga, mejorar comunicación antes de agregar tutoriales extensos.

Puerta de decisión: conservar mecánica si produce decisiones observables y sus costes se entienden. Si el combo obliga a pulsar dos botones siempre juntos, revisar dependencia/ventana o eliminarlo. Si loot es clic obvio al mismo destinatario, cambiar efectos u ofrecer menos drops. Si jefe exige una única build, corregir patrones. No compensar aburrimiento con recompensas diarias.

## Pendientes de Carlos y supuestos de trabajo

Preguntar únicamente: fantasía específica del árbol y facciones, meta de una incursión, primer jefe que expresa esa identidad, progresión horizontal versus poder permanente. Mientras responde: nombres provisionales, combate corto autocontenido y desbloqueos laterales. No esperar arte final para validar timing; sí exigir coherencia visual mínima del corte.

## Entrega requerida a Luna

1. Plan corto del paquete elegido con criterios de aceptación antes de editar.
2. Código y datos, documentación de decisiones nuevas, evidencia de prueba pertinente.
3. Builds Web/Windows con licencias. Git privado, sin merge automático de PR.
4. Publicar misma Sites URL solo al completar paquete comprobado; registrar commit/version/despliegue y actualizar documento del equipo sin sobrescribir el original de Carlos.
5. Informe franco: qué mejoró, qué evidencia existe, qué sigue siendo hipótesis. No declarar “mejor juego del mundo” ni diversión probada por compilación.

Primera entrega recomendada: P0+P1+una mejora de lectura del HUD. Segunda: bloqueo perfecto y una combinación entre héroes. Tercera: armería funcional y dirección visual coherente. El jefe y progresión entran después. Esta secuencia permite ambición sostenida sin convertir el prototipo en una acumulación de funciones difíciles de evaluar.
