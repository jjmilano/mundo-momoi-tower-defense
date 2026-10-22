# Plan 13 — Defensa de escuadrón del árbol vivo

Fecha: 22/10/2026. Estado: planificación técnica revisada; NO implementación ni publicación de gameplay. Base de código: `eeffad1`, contenido 12.2. Los documentos históricos conservan las decisiones de su fecha. Este plan reemplaza para el experimento 13 las restricciones de pareja fija y guardianes inmóviles del plan 12.

## Dirección y decisiones

Promesa: formar un grupo de habitantes del árbol, asignar sus puestos y combinar intervenciones en una defensa legible. Cada guardián actúa automáticamente dentro de su zona; el jugador decide la formación y cuándo activar poderes de objetivo inteligente. Bad North aporta la relación entre orden sencilla y autonomía local; no se copia su arte ni se promete reproducir su juego.

La plantilla de personajes es ampliable por datos. La capacidad desplegada pertenece al escenario: un entero validado contra puestos disponibles, integrantes desbloqueados y límites de rendimiento. **2, 4 y 6 son casos de prueba, no un enum ni un tope final de colección.** N no significa simultaneidad infinita. Incorporar más personajes exige decisiones legibles, presupuesto artístico y rendimiento medido. No ampliar el mapa ni reducir sprites automáticamente por cada personaje.

Primera variante: un poder manual principal (`signature_ability_id`) por guardián, retrato accionable, básicos automáticos y emergencia del árbol separada. Mantener las dos habilidades actuales y sus IDs en el modo anterior; no borrar compras ni información para experimentar con menos controles. No hay que seleccionar un héroe antes de pulsar su poder. Vista previa por mantener/foco, activación al soltar dentro, cancelación al salir; teclado permite acceso directo. Las reglas exactas de entrada se implementan una sola vez en el HUD.

Los add-ons conservan puestos separados y ataques automáticos. La emergencia mantiene su contrato actual hasta una comparación específica; cargarla con combos es una hipótesis posterior, no un cambio simultáneo. No introducir salud universal de héroes, permadeath, anuncios, inventario nuevo o jefe en el primer corte.

## Documentos de ejecución

- [Combate, movimiento y personajes](PLAN_13_COMBATE.md): estados, límites, roles y escenarios.
- [Arquitectura, migración y motor](PLAN_13_TECNICA.md): archivos, contratos y verificación.
- [Arena, controles y producción visual](PLAN_13_PRESENTACION.md): composición, dimensiones e inputs.
- [Concepto visual y crítica](images/plan13/README.md): referencia exploratoria, no sprites utilizables ni captura del juego.

Si hay conflicto entre anexos, prevalecen las decisiones integradas de este documento: capacidad extensible, una firma manual por héroe, escenario espacial independiente del viewport, preservación de perfiles y comparación reversible.

### Precisiones de contrato tras revisión cruzada

- Los `skills` actuales no tienen todos un `id` explícito: añadir IDs estables con namespace, por ejemplo `archer:volley`, y tabla de correspondencia desde `definition_id + ordinal_legacy`. `kind` sigue describiendo comportamiento, no identidad. `signature_ability_id` apunta al ID nuevo; logs viejos se leen con adaptador por versión, sin reescribirlos. El implementador debe registrar los nombres exactos tras revisar el catálogo, no usar el ejemplo como ID existente.
- Retrato activa directamente su firma. Ratón/touch: press prepara, release dentro ejecuta, salida cancela. Teclado: tecla directa al presionar, ignorar autorepeat; tecla/foco de inspección distinta para preview. No exigir seleccionar otro control primero ni mapear tap de suelo a orden táctica.
- `data/formations.json` define puestos/subpuestos explícitos con `post_id`, ancla y radio; validador comprueba pertenencia al suelo y separación mínima por footprint. No calcular capacidad a partir de cuantos iconos entren. `data/runtime_profiles.json` define `profile_id` y `max_deployed_guardians` para fixtures y capacidades medidas; es contenido/configuración, no dato libre del save ni promesa de soporte hardware.
- Retarget: durante 0,6 s conservar blanco salvo muerte, inaccesibilidad o salida del leash. Fin de canalización no fuerza por sí solo cambio de blanco. Tras esa ventana, reevaluar por clases de prioridad (amenaza que impacta antes de llegar, amenaza activa, enemigo normal), coste de viaje y desempate por ID. Prueba de oscilación con dos enemigos alternando distancias muy similares.
- `STALLED` se prueba con fixture sintético de destino rechazado por exclusión del árbol/separación o bloqueo inyectado. No construir pathfinding general para fabricar el caso. Retorno y desvíos también respetan segmentos fuera del núcleo; un endpoint válido no vuelve seguro el segmento hasta él.
- Comparación A/B de movimiento usa el mismo encuentro de 108 s y entradas. El corte de 90 s se compara contra su propia variante estática con idénticas entradas y composición. No comparar totales de daño entre calendarios distintos como efecto causal del movimiento.

## Orden y entregables

| Paquete | Resultado concreto | Dependencias y salida |
|---|---|---|
| 13A — Contratos y deuda | Triage individual de los 21 fallos existentes; adaptador de API y mapa de IDs; fixture actual reproducible | No borrar aserciones para conseguir verde. Separar regresión, fixture obsoleto y requisito retirado, con motivo y evidencia |
| 13B — Movimiento expresivo | Dos guardianes con ancla, adquisición estable, aproximación, ataque, retorno y recuperación | Reutilizar laboratorio existente, observar misma semilla y misma formación estática/móvil. Sin modificar simultáneamente oleadas |
| 13C — Escuadrón extensible | IDs de instancia, perfil migrable y formaciones por datos; fixtures de 2/4/6 | Cargar perfil antiguo sin pérdida; pruebas sintéticas claramente separadas del catálogo real de tres guardianes |
| 13D — Presentación jugable | HUD de firmas, arena central adaptada y animación completa de un héroe y enemigo | Contratos de eventos congelados antes del trabajo paralelo. Maqueta no sustituye captura real |
| 13E — Corte integrado | Escena de unos 90 s, dos frentes, enjambre y demoledor, una combinación visible y emergencia | Datos de escenario separados del calendario 12.2. Ajustar dificultad después de integrar movimiento/controles |
| 13F — Evaluación y entrega | Comparación, correcciones, exportación y documentación de versión | Publicar solo paquete completo y revisado. Conservar versión anterior y perfiles compatibles |

13B y 13C requieren edición de `battle.gd`: ejecutarlas en secuencia por el mismo responsable o integrar por commits. 13D puede preparar assets y componentes independientes mientras tanto, sin tocar el archivo de simulación. La armería funcional del plan 12 se retoma después de este corte: sus variantes deben apoyar comportamientos que ya resulten interesantes.

## Distribución de trabajo Luna

Máximo tres trabajadores simultáneos, `gpt-6-luna` con razonamiento `max`; la herramienta actual no permite escoger fast. El orquestador define contratos, revisa resultados, pide cambios e integra. No multiplicar agentes que buscan lo mismo.

1. **Simulación y datos:** dueño de `battle.gd`, definiciones y pruebas de combate. Entrega primero contrato de eventos/estado para UI. No modifica UI, perfil ni publica.
2. **Presentación:** dueño de `battle_view.gd`, retratos, animaciones y assets. Implementa únicamente eventos acordados; no calcula daño ni usa RNG de combate.
3. **Interfaz y persistencia:** dueño de `main.gd`, `refuge_ui.gd`, cámara y perfil, en tareas secuenciales. No cambia combate por su cuenta. Primero migración; después HUD y roster.

Cada encargo lleva alcance, archivos exclusivos, requisitos, entradas/salidas, casos borde, evidencia y condición de devolución. Si un cambio cruza propiedad, acordar el contrato antes de editar. El orquestador puede reasignar la revisión a un Luna que haya terminado, con lectura sin escritura sobre archivos ajenos.

## Qué significa terminado

- Reglas: pausa congela estado, un cast inválido no consume recarga, objetivo muerto no se reutiliza, un resultado solo recompensa una vez. Movimiento nunca atraviesa el núcleo ni depende del framerate visual.
- Datos: colección y despliegue separados; reordenar retratos no cambia propietarios de cooldowns, loot, equipo ni registros. Migración con backup y rollback que no rebaja silenciosamente un perfil nuevo.
- Vista: móvil vertical y escritorio muestran la misma geometría, posiciones y alcance. Táctil mantiene objetivos de al menos 44 px, sin ocultar firmas durante batalla. Camera drag y pinza nunca disparan.
- Presentación: anticipación, impacto y recuperación de ataques coinciden con simulación; sombras y efectos no ocultan enemigos. El arte nuevo de un personaje debe funcionar también a escala real, no solo como retrato.
- Rendimiento: medir dispositivo, resolución, backend, p50/p95 de frame y pico de entidades en fixtures de 50/100 enemigos. Objetivos iniciales 60 fps escritorio y 30 fps móvil representativo; son presupuestos, no resultados existentes.
- Diseño: observar partidas comparables y pedir al jugador que explique amenazas, conducta del guardián y decisiones. No imponer que móvil gane más que estático. Si la libertad local borra el valor de la formación o provoca persecución confusa, corregirla antes de producir más personajes.
- Entrega: código, assets/licencias, tests pertinentes, build Web/Windows, Git privado, registro de publicación y resumen en Drive. No merge automático ni mensajes al equipo.

## Decisión de motor

**Continuar en Godot/GDScript.** La inspección encuentra topes y controles escritos para dos personajes en nuestro código; cambiar de motor no los elimina sin reimplementar. Godot permite el corte 2D propuesto. Web usa Compatibility/WebGL2 y tiene restricciones de navegador, audio y persistencia; no se promete rendimiento móvil por haber exportado. Unity también exige validar su exportación Web y la migración obligaría a reconstruir simulación, datos, UI, guardados y pipeline artístico. Abrir una comparación de motores solo ante un bloqueo reproducible o una integración comercial necesaria no resoluble razonablemente, con el mismo escenario y dispositivos. Referencias verificadas: [Godot Web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html), [Unity Web](https://docs.unity3d.com/6000.3/Documentation/Manual/webgl-browsercompatibility.html). Detalle y criterios de medición en el anexo técnico.

## Identidad y producción de assets

Ficha por personaje: motivo para proteger el árbol, relación con otro integrante, silueta, ritmo de movimiento, verbo de combate, limitación y firma. Un nombre de clase no reemplaza identidad. Las historias son propuestas para Carlos. Empezar con Paladín/Vigía/Tejedor existentes; un cuarto concepto entra después de detectar una función ausente, no para llenar una cuadrícula.

Imagegen se usa para dirección y retratos exploratorios. El mapa se produce en capas (suelo, obstáculos, decoración, árbol, efectos) y los personajes en animaciones revisadas con pivotes constantes. Una ilustración no proporciona colisiones, navegación ni un spritesheet consistente. Conservar prompts, versiones y crítica; no poner una pintura completa detrás del juego esperando que sustituya un nivel.

## Preguntas abiertas para Carlos, sin bloquear

1. ¿Qué hace sagrado al árbol y por qué estas personas viven o permanecen allí?
2. ¿Qué relación/conflicto une a nuestros tres personajes iniciales? Una frase por pareja basta para comenzar.
3. ¿Hay límites narrativos de especies, armas, tecnología o magia que el arte provisional deba respetar?

La capacidad del equipo, el control y la cámara se resuelven mediante prototipo y observación; no cargamos a Carlos con todas las decisiones técnicas. Ninguna respuesta se presume ni se envían estas preguntas automáticamente.

## Alcance de esta entrega

Documentos y concepto visual revisados. El juego público continúa en 12.2. No se ejecutó implementación ni se afirma haber validado el nuevo gameplay. El siguiente paquete concreto es 13A y luego 13B, con el diseño 13D preparado en paralelo.

Resumen agregado y leído de vuelta en el [documento del equipo](https://docs.google.com/document/d/14pZSUZiE1NG-6zjCDnwcarFsnBpqseqlqJCeEjyAzQQ/edit), sección «Plan 13 — Defensa de escuadrón del árbol vivo (22/10/2026)». El detalle ejecutable y los prompts quedan en este repositorio. No se alteró el documento original de Carlos.
