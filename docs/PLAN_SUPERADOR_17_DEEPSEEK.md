# Mundo Momoi — siguiente salto de calidad, plan 17 para DeepSeek

Fecha: 01/11/2026. Autor: coordinación Codex. Estado: encargo de implementación por cortes, no funciones entregadas.

## 1. Qué estamos intentando mejorar

La promesa jugable es defender un árbol vivo de una horda, apuntar la zona donde dispara el guardián activo, cambiar de patrón cuando cambia la amenaza y transformar la defensa mediante elecciones durante la partida. Preparar una build debe dar ganas de probarla. Ganar y perder deben dejar una explicación y un próximo intento imaginable.

El plan no consiste en añadir todo lo que tienen otros juegos. La siguiente versión debe mejorar lo que se siente al apuntar, cambiar, conectar, construir y resistir. Cada sistema nuevo tendrá que demostrar una decisión o una mejora perceptible. King Dies Rich sigue siendo referente del ciclo; no afirmamos conocer su catálogo completo ni usamos sus assets. Momoi conserva su identidad.

Este documento complementa Plan16. Mantiene sus contratos de apuntado manual, árbol fijo, guardianes sin desplazamiento táctico, recibos persistentes, refugio y ruta Defender. No reintroducir modos antiguos ni cambiar de motor. Conservar documentación histórica. Las ideas siguientes son propuestas del equipo de desarrollo; no atribuirlas a Carlos.

## 2. Punto de partida comprobable

Fuentes: `docs/CORTE_20261031_OPENCODE.md`, `docs/ESTADO_IMPLEMENTACION_16.md`, `docs/HANDOFF_OPENCODE_MOMOI.md`, código y datos inspeccionados al redactar. Releerlos: DeepSeek sigue trabajando y puede cerrar pendientes antes de tomar este encargo.

| Estado observado | Consecuencia para el siguiente corte |
| --- | --- |
| Existen combate manual, tres patrones, cartas, evolución, equipo, gemas, forja, árbol, dos santuarios y colección. | Mejorar los sistemas existentes antes de duplicarlos. |
| El corte de OpenCode reporta 355 comprobaciones aprobadas en nueve suites y capturas en cuatro tamaños. | Evidencia técnica reportada; volver a ejecutar sólo lo afectado. No equivale a playtest. |
| Su captura automática gana el claro en 152,8 s con 51 bajas y 97 % de vida. | Una política puede trivializar la prueba. No inferir facilidad para personas. |
| La sonda reporta peor resultado de Paladín y Tejedor en otoño. | Aislar causas antes de inflar daño o vida. |
| `_home_position()` distribuye guardianes por índice y tamaño de plantilla. `_manual_attack_origin()` suma un offset propio al puesto. | Cambiar orden de plantilla altera origen y cobertura. Puede confundir diferencias de clase con diferencias de posición. |
| El escenario piloto declara 180 s, límite de 18 enemigos vivos y cola de 12. | No anunciar 50 enemigos simultáneos ni aumentar límites sin medir render, lógica y lectura. |
| `_build_options()` favorece ramas comenzadas y garantiza una opción de mejora cuando puede. | Evaluar diversidad real de ofertas antes de escribir otro generador de cartas. |
| El informe identifica Paladín oculto tras copa, cartas pequeñas con scroll, bandas en vertical y mensaje ambiguo de recompensa. | Son defectos/limitaciones concretos para reproducir. |
| La lógica heredada sigue en `battle.gd`; Defender la evita. | Retirada gradual tras prueba de dependencias y migración, nunca poda masiva. |

No está demostrado: diversión, balance humano, comodidad en teléfono físico, mezcla de audio, rendimiento móvil ni calidad final de arte. No bloquear trabajo independiente esperando esos datos, pero tampoco inventarlos.

## 3. Mandato operativo para OpenCode

1. Terminar el corte actual y respaldarlo antes de tomar este documento. No abandonar una verificación o commit a medias.
2. Leer `AGENTS.md` y el handoff anterior. Registrar HEAD, diff, archivos previos, suites existentes y estado de la sesión.
3. Crear `docs/SEGUIMIENTO_17_DEEPSEEK.md` con una fila por paquete: pendiente / en curso / implementado / verificado / bloqueado. Anotar commit y evidencia al cerrar cada uno.
4. Ejecutar G00 → G01 → G02 → G03 → G04 → G05 → G06 → G07 → G08 → G09. G10/G11 cierran producción y regresión. No abrir todos a la vez.
5. Un solo escritor por archivo. Codex puede producir planes/documentación mientras OpenCode modifica runtime. No sobrescribir cambios ajenos ni usar `git add .`, `git clean`, resets o force-push.
6. Cada paquete produce una mejora jugable comprobable, un commit acotado y una nota del antes/después. Se autoriza push a la rama privada actual tras verificar. Sin merge, release ni despliegue.
7. Usar el modelo DeepSeek V4.1 Flash de la sesión actual. No cambiar la configuración global de Codex ni instalar otro motor, backend o framework.
8. No usar el perfil real para pruebas destructivas. Los tests de fallo/corrupción trabajan en carpetas temporales y recibos propios.
9. No declarar que un script o screenshot demuestra sensaciones humanas. Separar resultados de código, captura, automatización, observación humana y teléfono físico.
10. Al cerrar un paquete, escribir un reporte breve en el seguimiento; al terminar o bloquearse, emitirlo como respuesta final en esta sesión. El seguimiento de Codex revisa esa sesión cada 15 minutos. No hay canal push directo confirmado entre OpenCode y Codex.

## 4. Diseño que guía los paquetes

Tres decisiones durante la pelea: dónde concentro daño, qué patrón necesito ahora y cuándo gasto una herramienta importante. Las cartas cambian las respuestas posibles. El equipo y el árbol preparan esas decisiones.

Los guardianes en reserva conservan sus recargas y sus roles. No añadir daño automático oculto a los inactivos: borraría el valor de cambiar y alteraría el presupuesto completo del encuentro. Los add-ons conservan su autoridad y slots separados.

La horda debe alternar presión, oportunidad de barrido y amenaza prioritaria. Una pantalla permanentemente llena y partículas permanentes harían menos visibles las decisiones. El descanso no exige vaciar todos los enemigos ni abrir otro menú.

La versión piloto permanece corta mientras se valida. La propuesta de tres minutos por oleada queda como experimento posterior; multiplicar su duración sin nuevos acontecimientos amplifica la repetición.

## G00 — baseline reproducible y tablero de pendientes (P0)

**Problema:** los informes se actualizan a distinta velocidad y pueden describir código/export distintos.

**Trabajo:**
- Registrar `git status --short --branch`, HEAD, versión de Godot, escenario, equipo y semilla de pruebas. No volcar credenciales ni el export entero de OpenCode: contiene imágenes en base64.
- Reconciliar el último corte con el estado actual y marcar qué pendientes ya se resolvieron. El informe fechado no reemplaza el código.
- Crear un índice de pruebas vigentes: comando, runner script/escena, superficie y última evidencia. `iteration_16_flow_migration` se ejecuta como escena.
- Mantener un registro de incidencias con reproducción, gravedad y aceptación. No convertir observaciones subjetivas en bugs confirmados.
- Preparar perfiles de fixture: inicial, inventario con duplicados, receta próxima a evolución, progreso avanzado, perfil antiguo copiado y guardado futuro en sólo lectura.

**Aceptación:** otra sesión puede reproducir el mismo run y distinguir export viejo, fuente vigente y perfil usado. No se pierden archivos previos.

## G01 — apuntado y lectura del guardián activo (P0)

**Objetivo:** que la orden y el ataque se correspondan sin esfuerzo de interpretación.

**Archivos de entrada:** `scripts/battle.gd` (`_home_position`, `_manual_attack_origin`, `get_manual_aim_preview`, `_update_basic_attacks`), `scripts/battle_view.gd`, `scripts/run_hud.gd`, rutas de input de `scripts/main.gd`, `data/units.json`.

1. Reproducir la ocultación tras la copa con plantillas de 2/3 integrantes y distintos órdenes. Separar solución visual de solución de geometría.
2. Primera solución: oclusión selectiva/fade de copa o contorno del guardián activo detrás de ella. No mover el origen físico del ataque sólo para arreglar dibujo. Con movimiento reducido, evitar pulsaciones continuas.
3. Señalar el origen de fuego y el patrón activo con silueta/forma, no sólo color. Cambiar retrato debe dar feedback inmediato sin reiniciar recargas ni teletransportar proyectiles ya lanzados.
4. Revisar el contrato fuera de alcance. Mantener el rechazo actual en este corte; mostrar alcance efectivo, punto pedido y causa. Si parece necesario permitir disparo hasta el límite, proponerlo como experimento separado con comparación explícita; no colarlo como bugfix.
5. Swipe sólo en banda de retratos; arrastre en arena sólo apunta. Un gesto tiene un propietario hasta soltar/cancelar. Ratón, touch cancel, pérdida de foco, pausa, carta y abandono desarman el disparo.
6. Permitir consultar nombre/rol y recarga de reserva sin abrir una ficha grande. No convertir cada retrato en múltiples botones diminutos.
7. Revisar la ayuda inicial: `run_hud.gd` mantiene una pista de cinco segundos. Pasar a una ayuda por acciones aprendidas (primer apuntado y primer cambio) y reapertura desde pausa, con límite de intrusión. Guardar sólo la preferencia mínima necesaria; un perfil antiguo no vuelve a recibir un tutorial largo obligatorio.
8. Revisar lectura de tiempo de vuelo contra Corredor: apuntar a su posición actual puede fallar cuando se mueve. Primero mostrar trayectoria/viaje coherentes; si una pista de anticipación ayuda, probarla como opción visual sin autoapuntado, sin revelar un acierto garantizado y sin modificar hitboxes.

**Pruebas:** cambio durante vuelo, cambio durante recarga, pausa con botón sostenido, soltar fuera de ventana, swipe diagonal, cambio repetido, resize. Cerrar overlay requiere input nuevo antes de disparar. Revisar 320×568 y 393×844 con enemigos presentes.

**Aceptación:** guardián activo visible en todas las posiciones; misma geometría antes/después del arreglo visual; ningún disparo extra por gesto o overlay; causa fuera de alcance legible.

## G02 — calibración real de clases y cobertura (P0)

**Objetivo:** que cada patrón tenga una situación donde vale la pena elegirlo.

| Guardián | Problema que resuelve | Debilidad que debe conservar |
| --- | --- | --- |
| Vigía | Blancos importantes, líneas y tiro a distancia. | Menor eficiencia ante enjambre disperso. |
| Tejedor | Grupos, espacio y preparación de estallido/control. | Menor eficiencia contra un blanco aislado. |
| Paladín | Presión cercana, arco de barrido y protección puntual. | Alcance corto; no reemplazar al Vigía como francotirador. |

1. Crear `tests/iteration_17_role_matrix.gd` o extender una sonda existente si su contrato sirve. Congelar plantilla, orden/posición, equipo, mejoras, poderes, semilla y patrón de spawn para comparar una variable.
2. Microcasos por clase: 1/3/5 blancos agrupados y separados, tanque, corredor, canalizador y enemigos a ambos lados del árbol. Medir daño útil sin sobre-daño, tiempo hasta baja, ataques fallidos, tiempo fuera de alcance y daño recibido.
3. Separar escenario de origen normal y origen controlado de fixture. No cambiar puestos por defecto para falsear la matriz.
4. Luego escenarios completos en al menos cinco semillas fijas, con política sin input, apuntado inmediato, apuntado espaciado y cambio de rol razonado. Es diagnóstico; no tasa de victoria humana.
5. Ajustar una familia de parámetros por experimento. Primero geometría/alcance/forma de presión; después cadencia/daño. Guardar matriz previa y posterior con versión de datos.
6. Paladín no debe ser requisito universal para sobrevivir ni quedar inútil durante casi toda la pelea. Si el mapa/patrón no deja amenazas en su radio, corregir el encuentro antes de convertirlo en mago de alcance global.
7. Revisar escalado de equipo, gemas, cartas y árbol para que sus multiplicadores no hagan irrelevantes las debilidades. Documentar orden de aplicación, límites y redondeos.

**Aceptación:** cada clase presenta ventaja verificable en al menos un microcaso por su patrón; el perfil inicial puede ganar mediante una política explícita sin metaprogresión obligatoria; el test sin input pierde; documentar variación por semilla sin convertirla en garantía de dificultad.

## G03 — director de hordas con ritmo (P0)

**Objetivo:** crear tensión sin sostener un pico de amenaza imposible o una lluvia uniforme de enemigos.

**Entrada:** escenarios `iteration_16_horde.json` y `iteration_16_autumn.json`, director/calendario ya presentes en `battle.gd`, `data/enemies.json`. Extender esquema sólo si los datos actuales no expresan el diseño.

1. Elaborar una línea de tiempo de 180 s con presentación → combinación → clímax. Cada bloque declara presión, frente, ventana de respuesta y enemigo prioritario.
2. Definir cuatro tipos de evento sobre el director existente: enjambre de baja vida, frente resistente, amenaza de acción interrumpible y tregua corta. No crear un segundo reloj paralelo.
3. Garantizar avisos de entrada para peligros especiales. Enemigos comunes no necesitan banner por unidad. No lanzar carga y canalización crítica simultáneas antes de que sus contramedidas estén disponibles.
4. Mantener caps/cola explícitos. Al alcanzar límite: conservar o diferir eventos con regla determinista y acotada; al reanudar no descargar toda la cola en un frame. Registrar diferidos, descartados y retraso máximo.
5. Añadir un escenario de estrés local independiente para 25/40/60 enemigos; no subir producción a 60 sin pruebas. Separar conteo de spawns total y máximo simultáneo.
6. Usar densidad espacial y escalonamiento para formar oportunidades de área. No empujar visualmente enemigos a posiciones distintas de sus hitboxes para fabricar una horda bonita.
7. La tregua deja respirar unos segundos, muestra consecuencias y permite preparar la siguiente amenaza; no exige navegar un menú.
8. No aplicar ajuste oculto de dificultad según vida del jugador. Si se ensaya asistencia, debe ser un modo explícito con datos propios, posterior al baseline.

**Aceptación:** mismo calendario con misma semilla; pausa no acumula entradas; ausencia de tormenta al reanudar; frentes y picos identificables en log; claro y otoño requieren prioridades diferentes por composición/patrón, no únicamente por multiplicar vida.

## G04 — builds que transforman el combate (P1)

**Objetivo:** recuperar el placer de elegir una mejora y notar un cambio concreto.

**Entrada:** `data/run_upgrades.json`, `scripts/run_progression.gd`, modificadores básicos/skills de `battle.gd`, overlays de cartas en `main.gd` y HUD.

1. Inventariar cartas actuales: beneficiario, condición, efecto de comportamiento, efecto numérico, rango, incompatibilidades y evolución. Retirar del pool las que no aplican; conservar IDs históricos si persisten en saves/fixtures.
2. Construir tres rutas demostrables usando primero efectos existentes: precisión/penetración del Vigía, control/estallido del Tejedor y barrido/protección del Paladín. No añadir 30 cartas nuevas.
3. Cada ruta necesita una primera mejora perceptible, una combinación que cambie la prioridad de apuntado y una culminación observable. Resolver primero las evoluciones existentes antes de añadir otra capa de rareza.
4. Primera elección propone alternativas de comportamiento elegibles. No garantizar siempre la misma carta. Registrar reglas de oferta y distribución en un barrido de semillas; no prometer probabilidades que no se midieron.
5. Carta: icono propio, título, destinatario, cambio breve antes→después, rango y receta de evolución sólo cuando aporta. Detalle ampliado opcional. Evitar párrafos y nombres de estadísticas internas.
6. Vista de tres alternativas en móvil: comparar compactas y expandir seleccionada, con confirmación inequívoca. Nunca achicar texto hasta ilegible para evitar scroll. No convertir un swipe en aceptación.
7. Controlar ráfagas de tickets: preservar cada elección/ID y pausa; no introducir menú repetido por error. Si se necesitan varios tickets legítimos, mostrar progreso de decisiones sin llenar HUD persistente.
8. Añadir feedback de evolución de duración breve: cambio del patrón + acento visual + nombre. Respetar movimiento reducido y no ocultar una amenaza al volver.
9. No agregar reroll gratis, bloqueo de cartas o compra de mejoras en combate antes de demostrar que las ofertas actuales dejan construir rutas.

**Pruebas:** efecto alcanza el ataque real; receta elegible en siguiente ticket; elección duplicada no aplica dos veces; personaje ausente no recibe carta; cap no ofrece mejora agotada; RNG no depende del render/input.

**Aceptación:** mostrar dos runs con rutas distintas y patrón distinto en grabación/fixture; una evolución alcanzable con registro de receta, no por debug silencioso; elección compacta utilizable en el tamaño más pequeño probado.

## G05 — enemigos y jefe con contrajuego (P1)

1. Auditar enemigos actuales antes de sumar especies. Para cada uno registrar amenaza, aviso, respuesta, coste de ignorarlo, recuperación y lectura por silueta.
2. Corredor exige priorizar tiempo; resistente exige daño sostenido/penetración; canalizador exige interrupción; enjambre exige área. Confirmar que esas diferencias se ejecutan realmente, no sólo en textos.
3. Diseñar máximo dos combinaciones nuevas de enemigos ya presentes. Ejemplo experimental: un canalizador protegido por pequeños grupos; la respuesta puede ser abrir línea o interrumpir y limpiar. No afirmar que existe si no se implementó.
4. Revisar inmunidades, control encadenado y límites: jefe no debe quedar cancelado para siempre ni ignorar toda interacción sin aviso. Si hay resistencia progresiva, expresarla en dato/estado legible y probar su expiración.
5. Jefe con dos patrones reconocibles y transición breve. Cada patrón tiene aviso, zona, plazo, daño y ventana de respuesta; muerte/cambio de fase cancela acciones pendientes según regla explícita.
6. Evitar victoria con jefe vivo y daño residual después de resultado. Congelar XP, recibos y calendario al finalizar.
7. Remate del jefe puede celebrar victoria de forma breve sin apagar respuesta del input ni gastar otra emergencia.

**Aceptación:** derrota por una amenaza identificable; avisos corresponden a impactos; interrupción cambia desenlace en caso controlado; jefe mantiene una respuesta posible con la plantilla inicial. Sesión humana sigue siendo validación pendiente.

## G06 — HUD orgánico y presentación del santuario (P1)

**Inventario de combate:** vida del árbol arriba; progreso/tiempo discretos; retratos y cambio; dos habilidades del activo; emergencia del árbol diferenciada; pausa. Aviso de jefe sólo contextual. El resto vive en pausa o refugio.

1. Revisar pantallas con horda y efectos, no sólo arena vacía. Vida y amenaza tienen prioridad sobre decoración, números flotantes y nombre de fase.
2. Usar bordes, hojas, piedra y retratos como lenguaje gráfico consistente. Evitar multiplicar paneles, brillos, gradientes y fuentes. Respetar el boceto aprobado de santuario sin usar una ilustración de UI como hitbox del juego.
3. Resolver las bandas verticales ampliando decoración/fondo seguro; mantener visibles entradas laterales y espacio táctil. No recortar frentes ni estirar sprites. Documentar proyección mundo→pantalla y límites de cámara.
4. Efectos por prioridad: ataque peligroso > retícula/área efectiva > activo > impactos > números > decoración. Agregar calidad reducida que suprima decoración antes que información.
5. Un estado listo no necesita parpadear siempre. Mostrar disponibilidad por forma, relleno y etiqueta breve; contraste no sólo rojo/verde.
6. Recompensa: total de luz claro y desglose desplegable de conversión. Distinguir equipo recibido, duplicado convertido y progreso de colección sin sumas ambiguas.
7. Estados de resultado, abandono y escritura fallida tienen una acción principal clara. Reintentar no entrega otra recompensa ni borra el diario pendiente.

**Aceptación:** capturas comparables antes/después en los cuatro tamaños del handoff; arena poblada; área táctil mínima objetivo 44 px lógicos sin solapamientos; sin términos técnicos visibles. El teléfono real no se declara probado por un SubViewport.

## G07 — guardianes y armería con interacción visual (P1)

**Problema:** acumular más estadísticas y texto no mejora la preparación de la build.

1. Ficha de guardián con retrato/sprite protagonista, rol, patrón animado de demostración y dos poderes. La demostración usa reglas reales o una reproducción identificada; no inventa daño/alcance distinto.
2. Lista de plantilla con activos, reservas y capacidad. La colección puede crecer; desplegar N ilimitado simultáneo no es requisito. Revisar capacidad real y no hardcodear tres en UI/recibos.
3. Probar fixtures de 2/3/6/12 entradas para selección y navegación. Si sólo existen tres definiciones, usar fixtures claramente marcados, no presentar personajes inexistentes como contenido.
4. Armería: personaje seleccionado, slots visibles, grid de piezas e inspector contextual. Navegación por slot/compatibilidad; ordenar por reciente/compatible cuando el inventario lo justifique.
5. Seleccionar pieza muestra cambios relevantes y set/afinidad; equipar refleja de inmediato sprite/icono/slot y resumen. Mantener snapshot de la partida independiente del perfil.
6. Venta, desguace, fusión y reforja tienen vista previa, coste y confirmación donde hay pérdida. No encadenar tres modales para equipar una pieza reversible.
7. Retener scroll, filtro y selección al operar; si se vende la seleccionada, seleccionar una alternativa válida o mostrar vacío útil. No saltar al comienzo del panel tras cada click.
8. Introducir términos gradualmente. Gemas/forja/colección pueden seguir accesibles, pero la primera visita destaca preparar y Defender. No ocultar una compra ya hecha ni cambiar desbloqueos del perfil sin migración.

**Aceptación:** preparar→equipar→Defender→resultado→volver→mejorar sin perder contexto; comparación de cifras coincide con snapshot; 100 piezas de fixture navegables; ningún cambio cosmético altera transacciones.

## G08 — progreso que invita a repetir sin tapar mal combate (P2)

1. Auditar ingresos/gastos con perfil inicial y avanzado. Contar victorias, derrotas y duplicados con sus recibos. Separar luz permanente, XP de run y materiales.
2. Simular diez defensas con al menos tres secuencias de resultados; registrar compras posibles, mejoras útiles y saldos. Son escenarios económicos de diseño, no retención prevista.
3. Derrota conserva loot pequeño y feedback sobre avance; evitar premio tan alto que perder inmediatamente sea la mejor fuente de recursos. Probar abandono y muerte temprana como exploit de economía.
4. Mostrar un próximo objetivo útil —una receta, equipo compatible o santuario— sin llenar pantalla de alertas. No agregar obligación diaria, anuncios ni tienda de dinero real en este corte.
5. No obligar a farmear vida/daño permanente para superar el tutorial. Comprar un nodo debe sentirse visible sin destruir el valor de apuntar/cambiar.
6. Persistencia de transacciones mantiene atomicidad, idempotencia, respaldo y protección de esquemas futuros. Una mejora económica no se implementa moviendo recursos en la vista.

**Aceptación:** matrices de ingreso/gasto y pruebas contra doble premio; sin ruta evidente de abandono rentable; coste y efecto de cada compra visibles; saldo nunca negativo por reintento.

## G09 — expresividad audiovisual sin ocultar la pelea (P2)

1. Ataque tiene anticipación breve, lanzamiento, viaje/área, impacto y recuperación. El daño ocurre en un punto coherente con su animación; no retrasar input para fabricar peso.
2. Paladín: arco visible y golpe con peso; Vigía: trayectoria limpia y penetración legible; Tejedor: área definida y control reconocible. Reusar estados/efectos ya presentes cuando sirven.
3. Añadir idle/breathing y reacción al impacto con amplitud moderada. No mover pies/origen de hitboxes mediante animación decorativa.
4. Shaders sólo con propósito: destello corto al recibir golpe, emisión del corazón del árbol, desaturación/contorno para oclusión. Mantener versión sin shader y reducir efectos caros en calidad baja.
5. Sonidos distinguen disparo, impacto, fallo, daño al árbol, elección, evolución y jefe. Limitar voces simultáneas y repetición; priorizar peligro al árbol sobre decoración.
6. Escuchar mezcla real si el entorno lo permite. Si no se puede escuchar, dejar pendiente explícito y probar sólo rutas y límites de reproducción.
7. Documentar activos provisionales, autores/licencias y encargo de assets separados para Carlos: capas de copa/tronco, pivotes, retratos, ataques, idle, impactos, siluetas enemigas e iconos. No pedirle rehacerlo todo sin formatos concretos.

**Aceptación:** retícula y avisos sobreviven al clímax; movimiento reducido elimina sacudidas/destellos intensos; ausencia de clipping de audio revisada con escucha real o pendiente explícito. No atribuir arte propio nuevo a Carlos.

## G10 — rendimiento, arquitectura y retirada del legado (P2)

1. Medir frame time real, no convertir duración headless en FPS. Registrar máquina, runtime, resolución, enemigos, proyectiles y calidad. Separar p50/p95/máximo y tirones de creación de UI.
2. Comparar 18/25/40/60 enemigos con efectos y overlays. Presupuesto experimental PC: p95 por debajo de 16,7 ms donde sea viable; al fallar, registrar límite y usar 33,3 ms sólo como objetivo alternativo explícito. No prometer eso en móvil.
3. Perfilar antes de optimizar. Candidatos: búsquedas enemigo×habilidad, diccionarios duplicados de estado, números flotantes, orden de draw, reconstrucción del refugio. No meter pooling o partición espacial por costumbre.
4. Si hacen falta, usar grids/IDs/cache con invalidación documentada. Una entidad muerta no puede quedar como objetivo; cache no altera reglas por orden de render.
5. Extraer de `battle.gd` sólo el subsistema que este corte necesite modificar repetidamente. Conservar API de escena y equivalencia; no diseñar un motor genérico.
6. Inventariar llamadas de modos viejos con `rg`, tests y carga de saves. Retirar una rama por commit después de demostrar que Defender y migración no dependen de ella. No borrar fixtures históricos por hacer pasar la suite nueva.
7. Borrar símbolos sin uso no es prioritario frente a un problema jugable abierto. No sustituir toda la suite histórica con snapshots que sólo reflejan implementación.

**Aceptación:** evidencia antes/después del cuello real, sin regresión lógica; límites de carga honestos; poda con mapa de dependencias; ramas antiguas fuera de la experiencia normal.

## G11 — entrega local y validación con personas (P0 de cierre)

1. Regresión enfocada por paquete y conjunto final vigente. Pruebas sólo donde pueden detectar errores reales de reglas, input, persistencia o integración; no multiplicar aserciones triviales para subir el contador.
2. Export local con manifiesto de HEAD, estado dirty si existe, versión de Godot, fecha y archivos. Instalar dependencias oficiales necesarias si faltan dentro del alcance autorizado, sin modificar herramientas globales ajenas. No requiere alojamiento nuevo.
3. Arrancar build Web servido por HTTP y Windows. Comprobar que save, carta, pausa y resultado corresponden al build. No afirmar publicación.
4. Preparar protocolo humano de 10–15 min: primera partida sin explicación extensa; repetir con otra ruta; preguntar qué dañó al árbol, por qué cambió de guardián y qué mejora notó.
5. Medir sin datos personales: comprensión de apuntado/cambio, primera elección, errores fuera de alcance, cambios motivados, lectura de amenaza y deseo expresado de repetir. Objetivo provisional 4/5 personas completan apuntado+cambio+carta sin ayuda; no inventar muestra.
6. Mientras falta muestra, seguir trabajo independiente y entregar build listo para probar con pendientes claros. No ajustar compulsivamente por un solo bot.
7. Publicar resumen documental en Git y preparar apéndice para Drive. Codex sincroniza mediante su conexión si OpenCode carece de ella. Nunca sustituir el documento creativo original de Carlos.

**Entrega:** código/commits, build local identificado, seguimiento, matriz de roles y presión, capturas comparables, resultados de persistencia, inventario de arte y bugs restantes. Cierre técnico y aprobación humana se registran por separado.

## 5. Secuencia mínima para notar mejora pronto

**Corte A — control y lectura:** G00 + G01 + microcasos G02. Termina con protagonista visible, input seguro, alcance claro y diagnóstico limpio por rol.

**Corte B — partida que cambia:** calibración G02 + G03 + G04. Termina con ritmo nuevo y dos rutas de build demostrables. Es el primer corte que merece comparación humana con el anterior.

**Corte C — personalidad y preparación:** G05 + G06 + G07. Termina con amenazas reconocibles, HUD depurado y equipo visual utilizable.

**Corte D — profundidad sostenible:** G08 + G09 + G10 y cierre G11. No requiere reescribir todos los sistemas para terminar un corte útil.

Cada corte debe arrancar y terminar una partida antes de continuar. Si se reproduce una regresión de guardado o input, interrumpe adición de features y corrígela. Si no hay persona disponible, no detener mejoras técnicas independientes ni declarar probado con jugadores.

## 6. Cosas que NO priorizamos ahora y razón

- Cambio a Unity u otro motor: no hay limitación comprobada del motor que lo justifique; diluye gameplay y migración.
- Mundo navegable gigante: esta dirección depende de defender el centro. Más terreno no añade decisión por sí mismo.
- Movimiento libre de héroes: reemplazaría el contrato vigente y requiere otra prueba de diseño.
- Multijugador, backend, cuentas, live ops, anuncios, gacha y temporadas: no resuelven lectura, roles ni diversión de la defensa actual.
- Cincuenta clases y cientos de cartas: multiplican producción y balance antes de validar tres patrones.
- HUD con DPS, detalle de loot, árbol tecnológico y recetas siempre abiertos: competiría con apuntado/amenazas.
- Duración de nueve minutos por defecto: primero demostrar que 180 s tienen suficientes decisiones.
- IA que apunte por el usuario o meta daño invisible: ocultaría problemas de alcance y anularía el control elegido.

No son prohibiciones permanentes: requieren evidencia/decisión posterior y presupuesto propio.

## 7. Preguntas para Carlos, sin bloquear el desarrollo

1. ¿Qué vínculo distingue a los guardianes del árbol: lo habitan, lo protegen por pacto, son manifestaciones suyas? Proponer una frase de premisa, no 20 páginas antes de probar combate.
2. ¿Qué rasgo visual/de carácter tiene cada uno de los tres roles actuales? Necesitamos silueta, arma/foco y gesto de ataque antes de nombres definitivos.
3. ¿El contraste del claro y otoño corresponde a lugares, estaciones o estados de corrupción? Cambia el encargo artístico, no frena el director de hordas.
4. ¿Qué puede romper visualmente un ataque enemigo: corteza, aura o entorno? Debe comunicar daño al árbol con coherencia.
5. ¿Qué activos separados puede entregar primero? Prioridad propuesta: árbol por capas, tres retratos/siluetas, una familia enemiga y dos animaciones de ataque. Definir resolución/pivote/atlas según runtime comprobado, no imponer tamaño arbitrario.

No volver a preguntarle por sectores/manual/estático como si no existieran decisiones vigentes. Si una respuesta creativa altera combate, Codex explicita el cambio antes de integrarlo.

## 8. Plantilla del reporte de DeepSeek

```text
Paquete/corte:
HEAD inicial → final:
Problema reproducido o hipótesis:
Cambio y por qué mejora una decisión/lectura:
Archivos propios:
Pruebas ejecutadas y salida:
Evidencia visual/medición, condiciones y límites:
Pendiente humano/dispositivo/audio:
Riesgos o decisión necesaria:
Siguiente paquete y archivos que va a tomar:
```

Si se bloquea: registrar error exacto sin secretos, intentos razonables y trabajo independiente ejecutable. No gastar el resto de la sesión repitiendo el mismo comando. Si termina los paquetes disponibles, entregar reporte final a Codex; no inventar funciones nuevas sin necesidad para prolongar trabajo.

## 9. Revisión independiente de Luna (sólo lectura)

La revisión confirmó superficies concretas que el implementador debe volver a localizar tras cambios concurrentes:

- `scripts/upgrade_choice_panel.gd`, construcción de opciones y alturas: es la vista real de cartas. No limitar G04 a `main.gd`.
- `scripts/run_hud.gd`, contador de ayuda e instrucciones: ayuda temporal de cinco segundos; G01 incluye reapertura y aprendizaje por acciones.
- `scripts/battle.gd`, cola de spawns: se suprimen entradas cuando se satura y el jefe puede desplazar un común. G03 debe registrar/aplicar una política deliberada; no mostrar telemetría técnica en el HUD del jugador.
- `scripts/battle.gd`, avance de proyectiles y colisión con posición actual: la lectura de anticipación es una hipótesis humana, no fallo de colisión demostrado.
- `scripts/main.gd`, resultado de recompensa: total/desglose requieren presentación coherente, no otro pago.

La revisión no ejecutó juego ni pruebas y no modificó archivos. Sus hallazgos estáticos informan tareas; no acreditan bugs adicionales ni validación de usuarios.
