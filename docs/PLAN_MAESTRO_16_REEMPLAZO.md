# Plan maestro 16 — un solo juego de defensa activa

Fecha: 30/10/2026. Estado: especificación de reemplazo, pendiente de ejecución. Autoriza planificación; no acredita cambios de runtime ni publicación. Dirección solicitada por José: reproducir el ciclo de combate y construcción de build de King Dies Rich con el árbol y personajes de Momoi, y retirar la complejidad heredada del HUD.

## 1. Decisión de producto

Defensa de arena con centro fijo y progreso roguelite. El jugador apunta una zona, el héroe activo ataca con cadencia automática y puede alternar entre guardianes. No camina ni esquiva con un avatar. Enemigos de varios frentes intentan destruir el árbol. Las bajas construyen poder temporal; el botín alimenta preparaciones posteriores. La expresión «vampire-like» describe hordas, escalado y combinaciones, sin trasladar el movimiento de Vampire Survivors a este juego.

La partida debe sostenerse por priorizar amenazas, cambiar patrones de ataque y elegir mejoras. No por pulsar continuamente ni recorrer menús. La interfaz tiene que hacer evidente ese ciclo.

La referencia mecánica es King Dies Rich; el catálogo investigado no es una especificación completa de sus fórmulas. Los nombres, lore, arte y efectos propios se diseñan para Momoi. No se promete paridad con versiones o funciones no observadas.

## 2. Estado real de partida

El código 15 ya tiene árbol fijo, básicos dirigidos del seleccionado, retícula, cambio por retratos/swipe/Q/E, tres guardianes, brotes automáticos, XP, cartas y evoluciones temporales. Esto es base reutilizable, no producto cerrado.

Faltan: una navegación única; HUD compuesto para apuntar; selección y roles más claros; cámara compatible con los cuatro frentes y el dedo; enemigos y calendario equilibrados para un atacante activo; presentación de impactos y daño; loop persistente de equipo comparable al referente; afinidades, gemas y forja; santuarios y jefes; migración de datos y validación de los recorridos completos.

No volver a confundir exportación exitosa con comprobación del runtime: en 15 un error de Control.to_global sólo apareció al iniciar combate en navegador.

## 3. Qué sale, qué queda y qué reemplaza

| Elemento actual | Acción de reemplazo | Destino técnico |
|---|---|---|
| Anillo y cuatro segmentos de muro | Sacar del producto principal; el árbol es el único objetivo vital | Dejar los archivos históricos recuperables en Git; retirar sus ramas de UI y configuración activa después de migrar |
| Defensa activa / Guardia automática | Eliminar selector; defensa activa es la única regla principal | Un único run config vigente; la comparación automática sólo en herramienta de desarrollo fuera del menú |
| Entrenar / Incursión | Unificar en **Defender** | Un solo resultado, recompensa y guardado; laboratorio explícito sólo para desarrolladores |
| 60/180 segundos experimentales | Sacar selector del refugio | Duración pertenece al encuentro; variantes en datos de balance |
| Norte/Sur/Este/Oeste y selector de puestos | Sacar del HUD y la preparación normal | Posiciones visuales del árbol resueltas automáticamente; no exponer coordenadas técnicas |
| Barra superior a todo ancho con texto de fase y tres renglones | Rehacer en widgets compactos | Vida central del árbol; pausa en una esquina; progreso de encuentro discreto |
| Dock inferior opaco a todo ancho | Reemplazar por conjunto compacto contextual | Retratos y poderes juntos; resto del ancho libre |
| Rótulos permanentes de ayuda | Mostrar en introducción y retirar | Una instrucción breve, ayuda completa dentro de pausa |
| Dos menús distintos de equipo/talentos de prueba y compra | Unificar comparaciones y estados | Armería con slots, inventario y detalle sólo al seleccionar |
| «roster», «runtime», «coste 11/11», «legacy», número de iteración | Retirar de la experiencia de jugador | Datos de depuración en panel de desarrollo |
| Guardias quietos que flotan sobre el árbol | Reubicar pivotes y anclajes | Base de pies estable, altura por profundidad y poses coherentes |
| Rombo con aspecto de muro sin función | Sustituir por raíces y piedras bajas con accesos abiertos | Capa decorativa, no barrera que prometa bloquear enemigos |
| XP y elecciones temporales | Mantener y revisar legibilidad/ritmo | Una sola autoridad para progreso de la partida |
| Proyectiles dirigidos de 15 | Mantener y corregir tolerancia/rango | No volver al impacto garantizado ni a objetivos elegidos por la IA |
| Habilidades y emergencia | Conservar provisionalmente, compactar | Medir si los tres controles activos añaden decisiones; no agregar más botones |
| Documentación histórica | Conservar como archivo | README y un índice vigente señalan el plan16; no reescribir aprobaciones antiguas |

Retirar del runtime no significa borrar saves ni eliminar historia. Primero adaptar entradas/saves, luego eliminar rutas muertas comprobadas. No mantener eternamente dos productos en la pantalla para evitar una migración.

## 4. Loop completo objetivo

1. Abrir el refugio y ver árbol, equipo preparado y una acción principal: Defender.
2. Elegir santuario mediante una ficha con amenaza, modificador y recompensa. Primera sesión tiene un destino disponible, sin tablero de bloqueos innecesario.
3. Preparar guardianes y equipo con comparación clara; volver con un toque.
4. Entrar a combate con una cuenta breve, sin panel intermedio de reconocimiento obligatorio.
5. Tocar/arrastrar la zona; el seleccionado mantiene ataques. Cambiar de héroe para resolver otro tipo de amenaza.
6. Recibir XP y un aviso discreto del botín recogido automáticamente; no perseguir objetos con un avatar inexistente.
7. Al alcanzar nivel, congelar combate y elegir una carta; ningún temporizador castiga la lectura.
8. Resolver élite/jefe o caída del árbol. Una sola pantalla explica resultado, recompensas y siguiente acción.
9. Conservar botín y recursos confirmados una sola vez; comparar/equipar antes del siguiente intento.

## 5. Contrato de control

### Apuntado

- Toque directo coloca la zona; arrastre la mueve. Al soltar conserva el último punto válido y su cadencia.
- Ratón: primer clic habilita el apuntado, después mover cursor dentro de arena cambia el punto. El menú debe explicar este comportamiento; no exigir clics repetidos.
- Mostrar centro exacto, área efectiva y límite de alcance. Si el jugador apunta más lejos, dibujar el punto solicitado y la zona efectiva de forma inequívoca; no aparentar que el ataque llega donde no llega.
- Mantener la dirección al apuntar exactamente sobre el origen, sin normalizar vector cero.
- No gastar disparos ni lanzar una ráfaga acumulada mientras hay pausa, elección o derrota.
- Cerrar pausa/elección requiere un toque nuevo para rearmar disparo. La interfaz lo señala con retícula inactiva; no reactivar por el movimiento de ratón generado al cerrar el panel.
- Pérdida de foco cancela disparo y cualquier dedo capturado. Recuperar foco no dispara automáticamente.
- Respetar entrada táctil primaria y evitar el doble evento táctil/ratón emulado.

### Cambio de héroe

- Toque en retrato selecciona; swipe horizontal sólo en la zona de retratos cambia uno; Q/E equivalente.
- Mantener el objetivo al cambiar. Cada héroe conserva su enfriamiento; cambiar no concede golpe gratuito.
- Swipe no dispara habilidad y el release no cae en la arena como apuntado accidental.
- El seleccionado tiene aro y nombre breve. El color de retícula coincide con su patrón, sin depender sólo del color.
- No exigir desplegar un héroe nuevo al subir nivel; la plantilla preparada está disponible durante toda la partida.
- Arquitectura admite listas de héroes, pero el primer contenido real son los tres existentes. No mostrar slots vacíos por prometer N personajes.
- Los puestos antiguos no limitan a un héroe a defender norte o sur. Los guardianes son recursos del árbol y su ataque debe poder orientarse 360°. Definir anclas cerca del centro y origen de arma visible; el Paladín debe alcanzar las amenazas que ya golpean el árbol desde cualquier frente, sin pedir movimiento del personaje.
- Los héroes inactivos no ejecutan básicos. Una contribución pasiva de equipo puede explorarse después; no sumar ataques invisibles para resolver un problema de balance ni diluir la importancia de cambiar.

## 6. HUD nuevo: inventario cerrado

### Visible durante combate

1. Vida del árbol: una barra corta y reconocible, número exacto sólo al inspeccionar/pausar o cuando sea crítico.
2. Progreso de encuentro: una pista pequeña con tiempo/etapa; no mostrar a la vez ritual, cuenta atrás, fase, nombre largo y oleada redundante.
3. XP: línea fina con nivel y pulso al recibir experiencia. Nunca compite con la vida.
4. Héroe activo y acceso al cambio de personaje.
5. Dos habilidades del activo: iconos y lectura radial de recarga. Mostrar segundos cuando está enfriando, no textos repetidos «sin blanco».
6. Emergencia del árbol: un botón de hoja/semilla, visualmente separado del ataque común; sólo mostrar usos si son limitados.
7. Pausa: único acceso a opciones, sonido, ayuda y abandonar.

Todo lo demás debe justificar su presencia. Oro, bajas, inventario, descripción del héroe, stats y log no ocupan espacio permanente durante la pelea. El total de botín puede verse en pausa y resultado.

### Composición de escritorio y paisaje

- Barra de vida compacta en borde superior; pausa arriba a la derecha. Evitar un gran contenedor que pinte toda la franja.
- XP como línea discreta junto al progreso, con ancho máximo definido; no atravesar toda la pantalla.
- Abajo, retratos en grupo y poderes inmediatamente a su derecha. Nada de héroes a la izquierda y botones al extremo opuesto.
- HUD inferior de referencia: 64–80 px de alto a 900 px de viewport; adaptar según densidad real. A 393 px de alto, reservar como máximo unos 64 px, manteniendo objetivos táctiles de 48 px.
- Emergencia junto al grupo pero con una separación clara. Sin segunda fila de comandos si cabe una.
- El campo útil entre HUD debe mostrar árbol y cuatro direcciones de aproximación. Decoración puede quedar recortada; amenazas no.

### Composición vertical

- Vida/progreso arriba con reserva de área segura del dispositivo.
- Grupo inferior de dos filas como máximo: retratos + habilidades, altura objetivo 116–136 px incluyendo márgenes; validar a 320×568 y 393×844.
- Mantener los botones táctiles de 48 px aunque obligue a reducir adornos. No reducir toda la escena de escritorio hasta convertirla en una miniatura.
- Tres retratos visibles; si la plantilla crece, desplazamiento horizontal con indicación de más personajes, sin comprimir infinitamente las caras.
- Apuntar por encima del dedo con opción de desplazamiento visual, preservando correspondencia entre punto y daño. Probar mano izquierda/derecha.
- Si no hay composición vertical satisfactoria para el mismo encuentro, recomendar paisaje con un aviso descartable; nunca impedir entrar sin una decisión explícita de producto.

### Estados que deben dibujarse antes de construir

- Primeros cinco segundos, ayuda breve.
- Combate normal, recarga, habilidades listas.
- Árbol herido y crítico; evitar una capa roja opaca permanente.
- Cambio de héroe y alcance inválido.
- Jefe con vida secundaria sólo durante su presencia.
- Elección de mejora: tres tarjetas con icono, destinatario, efecto, rango y máximo; omitir accesible.
- Pausa y confirmación de abandono.
- Derrota, victoria y botín sin espacio artificialmente vacío.

### Presupuesto visual

- Objetivo: al menos 80% del área útil libre de superficies opacas del HUD en móvil y 88% en escritorio; medir rectángulos, no sólo contar botones.
- Un estilo: raíces/madera y metal suave con relieve dibujado, paneles pequeños. Evitar apilar rectángulos genéricos con borde dorado.
- Una tipografía funcional legible, una de título para acentos. Sin párrafos en pixel font.
- Menos de dos segundos para reconocer héroe activo, vida y habilidad lista en una captura de combate.
- Ningún control usa sólo hover; foco de teclado visible y contraste legible sobre arena.
- Reducir movimiento mantiene señales de peligro y daño; elimina temblor y adornos, no información jugable.

## 7. Refugio y armería

- Pantalla inicial: árbol, guardianes preparados, recurso disponible y Defender. Accesos secundarios: Guardianes, Equipo, Árbol; ajustes en un único menú.
- Guardianes: retratos como selector; rol en una frase; patrón de ataque visible en una demostración corta. Incluir o quitar del equipo desde el detalle. Suprimir norte/sur/coste técnico.
- Equipo: slot seleccionado → piezas compatibles → comparación → equipar. Ver qué ataque cambia antes de cerrar.
- Tarjeta de objeto: nombre, rareza, afinidad, un efecto principal y diferencia de atributos. Números secundarios mediante expandir.
- Filtros por héroe/slot/afinidad; orden por nuevo y rareza. El scroll no reinicia al equipar.
- Vender, mejorar y reforjar son acciones distintas. No vender el objeto equipado por defecto; confirmación contextual para piezas valiosas.
- Botón Defender accesible al terminar de preparar, sin duplicarlo en todas las subsecciones como barra enorme.
- Reemplazar los tres presets balanced/swift/focus por la primera colección real cuando el inventario persistente esté implementado; no presentar ambos sistemas al jugador.

## 8. Presentación de combate y arte

- Eliminar guías cardinales de puestos y sus medallones. Las amenazas fuera de cuadro usan avisos sólo cuando sea necesario.
- Asentar los pies de héroes en plataformas/ramas vinculadas al árbol; no cuerpos flotando encima del follaje.
- Retirar la pared de piedra como frontera visual. Mantener raíces/piedras bajas sin prometer colisión.
- Ordenar por profundidad para que copa y enemigos no se tapen arbitrariamente. No resolverlo sólo con una capa de brillo.
- Cada básico necesita anticipación, disparo/golpe, viaje si corresponde, impacto y recuperación. Sprites provisionales pueden usar poses/tweens cortos mientras Carlos entrega animaciones.
- Diferenciar las siluetas de proyectiles y la forma de la zona: línea de Vigía, área de Tejedor, cono cercano de Paladín.
- Hit flash corto, reacción visible y audio distinto entre impacto y fallo; cifras de daño agrupadas para no formar una nube de texto.
- VFX de peligros por encima de decoración y por debajo de lectura de controles. Límite de partículas, flashes y números simultáneos.
- Shader de agua/follaje ligero; no usar postprocesado para ocultar posiciones y contraste.
- Solicitud de assets a Carlos: árbol por capas, tres retratos coherentes, idle/ataque/impacto por héroe, cuatro enemigos iniciales con poses legibles, cuatro familias de impactos, botones/ornamentos de HUD. Especificar pivotes y escala antes de producir.

## 9. Arquitectura y poda de código

No migrar a Unity para resolver problemas de diseño. Godot ya soporta los controles y renderizado necesarios; cambiar de motor no limpia el HUD ni define las reglas.

| Responsabilidad | Archivo actual | Objetivo de refactor |
|---|---|---|
| Simulación, daño y cadencia | scripts/battle.gd | Mantener autoridad única; extraer sólo control del activo y resolución de ataques cuando el contrato esté estable |
| Presentación de arena | scripts/battle_view.gd | Sin reglas de daño; consume eventos y estado de lectura |
| Cámara y entrada | scripts/arena_camera.gd | Transformación de coordenadas y captura de puntero; sin consumo de recursos ni timers |
| HUD | scripts/run_hud.gd | Reemplazar composición; conservar señales guardian_selected/ability_requested/pause_requested |
| Elección de carta | scripts/upgrade_choice_panel.gd | Reutilizar lógica de elección; renovar jerarquía y estados |
| Flujo de pantallas | scripts/main.gd | Un camino de preparación→partida→resultado; retirar el doble HUD legacy y ramas duplicadas después de migrar |
| Refugio | scripts/refuge_ui.gd | Sustituir bloques de modos/pruebas por preparación y navegación de producto |
| Progreso temporal | scripts/run_progression.gd | Única autoridad para XP, rangos, ofertas y evoluciones; IDs estables |
| Guardado | profile_store.gd / expedition_store.gd | Adaptadores de migración hacia un modelo coherente, sin dos saldos diferentes expuestos |

Separar definiciones inmutables de instancias. No mutar el catálogo al aplicar una carta. Un evento de muerte debe dar XP y botín una sola vez. Un resultado debe tener run_id único y commit idempotente. El HUD no calcula daño ni adjudica recompensas.

Contratos mínimos: RunConfig, RunState de lectura, AimIntent, HeroSelectionIntent, AbilityIntent, ChoiceTicket, RunResult, ItemInstance y SaveEnvelope versionado. Publicar sus campos antes de delegar código en paralelo. No construir un motor genérico para juegos futuros.

## 10. Plan de trabajo por paquetes

### P00 — congelar baseline y especificar contratos

- Registrar commit de 15 y contenido vigente; conservar ZIP y fuente como recuperación.
- Inventariar configuración, saves, datos y ramas legacy realmente usadas. Crear matriz campo actual→campo destino.
- Cerrar contrato de un solo modo y esquema de guardado nuevo con pruebas de migración en copias.
- Entrega: docs/CONTRATOS_16.md y fixture de save viejo/nuevo, sin eliminar el original.

### P01 — diseño del HUD antes del código

- Producir composiciones de combate normal, crítico, jefe, elección y pausa en escritorio/paisaje/vertical.
- Usar capturas reales como comparación antes/después, con enemigos visibles; no mockup vacío.
- Aprobar una composición por evidencia de lectura y área libre. No elegir entre seis conceptos estéticos sin probar controles.
- Entrega: imágenes de referencia y dimensiones por breakpoint; inventario de elementos eliminado.

### P02 — único flujo de producto

- Reemplazar selección de modos y botones duplicados. Defender inicia la misma regla que describe la pantalla.
- Migrar perfiles viejos sin borrar equipo, moneda ni colección. Configuraciones retiradas reciben valores seguros.
- Ocultar herramientas de prueba bajo flag de desarrollo; no en el menú del jugador.
- Entrega verificable: primera sesión y usuario previo llegan al combate por el mismo recorrido.

### P03 — HUD e input

- Implementar componentes con señales actuales; retirar dos composiciones de HUD superpuestas.
- Conservar foco, recargas y estado al redimensionar; no recrear simulación.
- Asegurar pausa y overlays consumen eventos sin disparar en arena al cerrarse.
- Completar lectura de alcance solicitado/efectivo y feedback de cambio.
- Entrega: captura con combate y recorrido táctil/teclado, sin cardinales ni texto técnico.

### P04 — combate con identidad y ritmo

- Ejecutar el anexo PLAN_16_COMBATE_PROGRESION.md: roles, enemigos, jefe y encuentro propio del control manual.
- Retirar el uso de calendario14_2 como sustituto de balance. Nuevo archivo de encuentro16 independiente.
- Revisar la utilidad de cada héroe y cuándo conviene alternar. No equilibrar al Paladín sólo aumentando daño.
- Implementar efectos de impacto y audio antes de juzgar si el ataque se siente flojo.

### P05 — progresión temporal

- Ofertas de cartas filtradas por integrantes/equipo; no curas inútiles ni opciones repetidas.
- Evoluciones con cambio visible; una pantalla de build en pausa, no en HUD.
- Resolver el ritmo de XP para que no haya dos elecciones seguidas sin jugar salvo acumulación extraordinaria explícita.
- Entrega: una partida permite explicar una sinergia construida y verla actuar.

### P06 — botín y equipo persistente

- ItemInstance estable, inventario, comparación, slots, equipar/vender y guardado idempotente.
- Introducir afinidades y tres primeras sinergias. Presets viejos se migran una vez a objetos iniciales equivalentes.
- Resultado muestra lo ganado y lo conservado al perder, con acción principal Reintentar y secundaria Preparar.

### P07 — gemas, mejora, forja y árbol permanente

- Implementar después de inventario y moneda únicos. Costes, efectos y reversibilidad visibles antes de confirmar.
- Fusión 3:1 con validación de instancias; ningún doble clic duplica o elimina materiales incorrectamente.
- Ramas pequeñas de progreso con objetivos concretos; no cientos de nodos por paridad de catálogo.

### P08 — santuarios, colección y contenido

- Añadir selección de encuentro con modificadores y enemigos propios, luego segundo entorno y jefe.
- Colección con progreso real y recompensas justificadas. Torneos/cloud/social requieren un proyecto de backend y operación posterior; no son parte del cierre del combate.

### P09 — integración y distribución

- Playtest sin guía, corrección de lectura y balance, guardado/migración, rendimiento con horda y VFX.
- Exportaciones Web/Windows; revisión de la versión publicada y metadatos, misma URL si pasa los criterios.
- Actualizar documentación vigente y Drive. Registrar lo implementado, lo probado y los límites; no anunciar paridad completa con el referente.

## 11. Delegación recomendada

Orquestador fija contratos y revisa integración. Subagentes Luna/max con archivos y entregables acotados:

- A: combate/encuentros, sólo battle y datos de encuentro; sin HUD ni guardado.
- B: HUD y elección, sólo componentes de presentación; sin daño ni economía.
- C: flujo/refugio y adaptador de guardado; integra contratos acordados con B, sin editar simultáneamente main con otro agente.
- Arte: tarea independiente sólo cuando el brief de escala/estado esté cerrado. Respetar límite de concurrencia; no lanzar cuatro agentes editando el mismo main.
- Revisión separada después del freeze: buscar inconsistencias, reproducir regresiones y ordenar correcciones. Ningún agente marca publicado sin resultado del despliegue.

Secuencia de dependencias: P00→P01/P02→P03/P04→P05→P06→P07→P08. P09 se aplica a cada corte, no sólo al final. Se puede publicar HUD+combate antes de completar gemas si se identifica como corte parcial.

## 12. Pruebas y criterios de salida

### Control y combate

- Cero básicos antes de apuntar; héroes quietos; sólo activo dispara; brotes independientes.
- Un clic y un arrastre llegan al mismo punto con cámara/escala dadas; probar después de resize y área segura.
- Ataques pueden fallar; daño sólo en trayectoria/área real. Alcance y dibujo coinciden.
- Cambiar héroe no reinicia recarga ni dispara habilidad. Cadencia independiente del framerate.
- Pausa/elección/focusout congelan simulación e input; cerrar no dispara por accidente.
- Árbol a cero tiene prioridad sobre victoria o elección de carta en el mismo tick.

### Progresión y persistencia

- Muerte duplicada no da doble XP/botín; elegir dos veces el ticket no aplica dos rangos.
- Ninguna opción inútil por vida llena, ausencia de héroe o máximo alcanzado.
- Guardar resultado dos veces no duplica recursos. Cierre antes/después del commit no pierde ni repite premios.
- Save viejo migra a copia nueva con saldo/equipo identificables. Versión futura no se sobrescribe.
- Compra/fusión/venta valida inventario y saldo; fallo de escritura no consume recursos parcialmente.

### Interfaz y accesibilidad

- 320×568, 393×844, 844×393, 1440×900: sin desbordes ni controles ocultos; cámara muestra amenazas atacables.
- Contraste, objetivos táctiles, foco de teclado y modo de movimiento reducido.
- Pasar ratón sobre iconos no es requisito para entender función; no depender sólo de colores.
- Observar sesión sin guía: reconocer activo, apuntar, cambiar, elegir carta y explicar daño recibido.

### Calidad percibida y rendimiento

- Arena en uso durante la revisión, no sólo refugio vacío.
- Capturas antes/después con mismo tamaño, instante y densidad de enemigos.
- Medir frame time y picos con 60 enemigos, proyectiles y overlays; separar coste de simulación/VFX/HUD. Presupuesto inicial de 16,7 ms en equipo de referencia y objetivo mínimo de 33,3 ms en móvil elegido, pendiente de medir dispositivo real.
- No reconstruir widgets por cada status_changed; actualizar valores y regenerar sólo al cambiar roster/choice/estado estructural.
- Sin errores de consola/script; comprobar entrada real después de exportar. Ninguna simulación acredita diversión.

## 13. Condición para llamar cerrado un corte

Un jugador puede entrar, entender el control, completar o perder una sesión, reconocer por qué ocurrió, conservar recompensas y preparar el siguiente intento. El HUD no muestra modos antiguos ni menús de desarrollo. La evidencia de navegación, disparo, cambio de héroe, elección y resultado acompaña el commit y la demo. Todo sistema pendiente queda expresamente identificado.

### Cortes de entrega que no deben mezclarse

| Corte | Debe contener | No declarar terminado hasta |
|---|---|---|
| 16A: pantalla y control | Ruta Defender única, HUD reemplazado, retiro de cardinales/modos, cámara y alcance, selección usable | Una sesión nueva y otra migrada entran y salen sin recurrir al menú viejo; capturas con horda y revisión táctil/teclado |
| 16B: partida convincente | Roles de tres guardianes, horda diseñada, élite/jefe, XP/cartas, impactos/audio y resultado | Se observa victoria y derrota, progreso idempotente y utilidad identificable de los tres patrones |
| 16C: build persistente | Equipo aleatorio, comparación, slots, afinidades iniciales, inventario y migración | Dos partidas encadenadas cambian la preparación de forma visible y guardan correctamente |
| 16D: economía ampliada | Gemas, mejora/reforja, ramas permanentes y segundo santuario | Costes/recompensas coherentes, transacciones seguras y decisiones con resultado comprensible |

No estimar una fecha por el número de agentes. Antes de comprometer plazo, inspeccionar la migración y el coste del arte. Cada corte produce un artefacto revisable; las dependencias impiden que cuatro agentes aceleren cuatro sistemas que aún no tienen contrato.

## 14. Entrega documental de este plan

Este documento reemplaza como guía activa a las propuestas de implementación de 13–15, no a su registro histórico. El anexo de combate/progresión profundiza fórmulas, datos y tareas. La investigación15 conserva las fuentes del referente; sus propuestas antiguas de ayuda automática quedan superadas por el contrato de apuntado directo aquí definido.
