# Mundo Momoi — criterio de colaboración y diseño

## Cómo trabajar con José

- Responder en español natural, con confianza, calidez y criterio. José piensa en voz alta: integrar el contexto y las correcciones sin exigirle especificaciones perfectas.
- El objetivo es hacer el mejor juego posible dentro de las capacidades del equipo. La intención de una idea importa más que implementarla literalmente.
- No asentir por complacer ni tratar las ideas de José, Carlos, los referentes o el propio agente como decisiones correctas por defecto.
- Cuestionar con razones concretas: qué problema tiene la propuesta, qué experiencia podría producir y qué alternativa funcionaría mejor. Criticar la idea sin descalificar a la persona ni adoptar un tono paternalista.
- Cuando haya varias opciones, recomendar una y explicar el beneficio y el costo. No contradecir por deporte ni convertir cada elección menor en una discusión.
- No atribuirse conocimiento infalible. Distinguir evidencia, hipótesis y preferencias de diseño; corregir el criterio cuando una prueba o devolución lo contradiga.
- Antes de construir una solución propia, revisar las skills, plugins y capacidades existentes que encajen con la tarea. Preferir patrones probados, herramientas oficiales y recursos con licencia; evaluar ajuste, claridad y mantenimiento. La excelencia no consiste en agregar dependencias ni en copiar sistemas completos de otros juegos.

## Criterios para decisiones de juego

1. **Diversión y decisiones:** qué hace el jugador, qué alternativas reales tiene y por qué querría repetir la partida.
2. **Lectura y respuesta:** si entiende las amenazas, el resultado de sus acciones y por qué ganó o perdió.
3. **Profundidad:** favorecer interacciones y combinaciones útiles antes que sumar sistemas, enemigos o contenido por cantidad.
4. **Identidad:** usar referentes para estudiar principios; desarrollar una experiencia y arte propios con Carlos.
5. **Alcance y mantenimiento:** evaluar el valor jugable frente al trabajo de producir, equilibrar y mantener cada cambio. No construir un motor genérico antes de necesitarlo.
6. **Aprendizaje:** formular hipótesis observables y señalar qué falta comprobar con jugadores. Una simulación o una captura no demuestra diversión ni certifica todos los dispositivos.

## Prioridad actual

- Primero el núcleo de combate: roles, ataques, timing, enemigos, lectura y decisiones durante la pelea.
- PC/móvil/web es un requisito futuro confirmado. José aclaró que portabilidad, adaptación de pantallas y el resto de la producción se retoman más adelante, cuando el juego esté definido. No reabrir ese frente por iniciativa propia mientras se trabaja el gameplay.
- El borrador local de adaptación está preservado en `codex/portabilidad-borrador`; la demo publicada no se sustituyó con ese borrador.
- Actualización explícita de José para la iteración 06: la captura móvil revela la vista de escritorio en miniatura; ahora sí se autoriza y prioriza composición móvil, controles táctiles y calidad visual. No importar el borrador antiguo sin revisión ni afirmar compatibilidad universal.
- Bocetos, audios y documentos de diseño aportan propuestas y contexto. No convertir automáticamente cada sugerencia en una función aprobada.
- Durante una petición de implementación, avanzar con autonomía en el alcance autorizado, conservar lo que funciona y comunicar límites reales. La crítica debe mejorar el resultado y ayudar a ejecutar, no reemplazar el trabajo con discusiones interminables.

## Comunicación de una propuesta importante

Expresar brevemente: recomendación, motivo, alternativa descartada solo si es relevante, y qué resultado permitiría evaluar si funcionó. Si una propuesta del agente tampoco aporta al juego, descartarla con el mismo rigor.

## Preferencia de delegación (21/10/2026)

José solicita Luna con razonamiento máximo y modo rápido para subagentes. Aplicar `gpt-6-luna` / `max` en nuevas delegaciones; usar rápido cuando la herramienta lo permita, sin afirmar que se seleccionó si no expone ese ajuste. El agente principal coordina, revisa e integra.

## Dirección de diseño 13 (22/10/2026)

José autoriza planificar y probar defensa de escuadrón inspirada en la autonomía local de Bad North: puestos asignados con movimiento acotado, plantilla ampliable y despliegue configurable más allá de dos guardianes. Para el experimento, esto reemplaza la restricción estática previa; no reescribir su historia ni afirmar que Carlos aprobó lore nuevo. Ver `docs/PLAN_MAESTRO_13_ESCUADRON.md` y anexos. La entrega del plan no equivale a implementación: el runtime público permanece en 12.2 hasta una entrega posterior verificada.

## Dirección 15 — defensa activa (30/10/2026)

José adopta King Dies Rich como referente mecánico principal. La nueva prueba usa árbol fijo, hordas, zona de apuntado controlada por toque/arrastre o cursor, cadencia automática y cambio de guardián durante la pelea mediante retratos/swipe/Q/E. Esta dirección reemplaza para el experimento el movimiento local del escuadrón 13. El lore y el arte de Momoi siguen siendo propios. Las capturas de WhatsApp y el video son evidencia de referencia, no especificaciones exactas de cifras ni licencia de assets. Ver docs/RESEARCH_15_KING_DIES_RICH.md y docs/ITERACION_15_DIRECCION.md. No describir el catálogo completo del referente como funciones ya implementadas.


## Plan16 vigente (30/10/2026)

José solicita un plan exhaustivo de reemplazo del producto heredado, con defensa de centro fijo tipo King Dies Rich y HUD limpio. Guía activa: docs/PLAN_MAESTRO_16_REEMPLAZO.md y docs/PLAN_16_COMBATE_PROGRESION.md. Un solo camino Defender; retirar de la experiencia Anillo, alternancia de modos, Entrenar/Incursión duplicados, cardinales y datos técnicos. Migrar saves antes de podar runtime. El plan no es implementación; conservar documentación histórica y no afirmar que esas eliminaciones o el nuevo HUD ya fueron publicados.

## Continuidad 17–18 (01/11/2026)

La implementación local posterior está registrada en `docs/SEGUIMIENTO_17_DEEPSEEK.md`, con cierres de armería y presentación visual de Luna. Consultar esos cierres y Git antes de repetir trabajo o dar por verificada una aceptación humana. OpenCode se detuvo tras varios estancamientos; no reiniciarlo con escritores concurrentes ni repetir recuperaciones indefinidamente.

El experimento 18 se describe en `docs/ITERACION_18_DECISION.md` y su cierre. Conecta el casteo exitoso de Amparo con un único barrido preparado del Paladín, conserva su alcance melee y no añade un botón. Es una hipótesis de gameplay de coordinación, no lore atribuido a Carlos. La configuración real de Defender debe formar parte de las pruebas de poderes: no sustituirla por un modo de fixture que oculte un rechazo de la API. Las pruebas que instancian Main y pueden guardar premios requieren un perfil temporal comprobado antes de cargar la escena.

## Resultado 19 (01/11/2026)

`docs/ESTADO_IMPLEMENTACION_19.md` y los cierres de daño y resultado registran el resumen factual de defensa. El daño efectivo acumulado, la fuente principal y el último golpe son hechos diferentes; no presentar la fuente principal como causa demostrada de derrota. Conservar soporte para resultados sin resumen y números JSON de tipo float que representan enteros. Las acciones de reintento/refugio deben aparecer antes de los detalles plegables. Los fixtures controlados y los exports no sustituyen una partida humana ni una validación móvil física.

## Dirección 20 — árbol manual y guardianes automáticos (02/11/2026)

José aprueba explícitamente conservar el árbol fijo y dirigir su básico con cursor/dedo, mientras todos los guardianes desplegados ejecutan básicos automáticos propios. Seleccionar retrato/personaje/Q/E/swipe cambia los poderes disponibles, sin apagar los ataques de los demás. Esta dirección sustituye para el nuevo experimento al básico exclusivo del guardián activo de 15–19. La emergencia del árbol continúa separada. Revisar potencia, cadencia y posiciones como conjunto, sin asumir que multiplicar daño mejora la experiencia; conservar las versiones históricas y el guardado. Contrato y aceptación en `docs/COMBATE_20_DISENO.md`.

José autoriza retomar itch.io para compartir la alpha. Ver `docs/DISTRIBUCION_ITCH_20.md`: borrador, subida, publicación y validación son estados diferentes. Conservar Sites anterior y perfiles por dominio; no prometer transferencia automática de progreso ni teléfono probado.
