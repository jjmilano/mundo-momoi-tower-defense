# Mundo Momoi: camino técnico y de producto

Fecha: 19 de octubre de 2026. Estado: investigación inicial y propuesta para conversar; no constituye elección de motor ni aprobación del alcance.

## 1. Recomendación

Evaluar primero Godot con GDScript para un juego 2D, mediante una prueba técnica pequeña que incluya exportación. Construir después una partida completa con gráficos provisorios y reglas editables. Extraer una base reutilizable cuando el juego haya demostrado qué necesita.

La reutilización tiene tres niveles distintos:

1. **Motor existente:** renderizado, audio, entrada, editor, escenas y exportación. Aprovechar lo que ya ofrece.
2. **Piezas del estudio:** vida, daño, habilidades, oleadas, configuración, guardado y herramientas para probar contenido. Diseñarlas con límites claros dentro de este proyecto.
3. **Contenido del juego:** personajes, estadísticas, mapas, incursiones y arte. Poder agregar variantes sin copiar todo el código.

La meta inicial es agregar un segundo enemigo y cambiar un sprite sin modificar el controlador de la partida. La posibilidad de trasladar sistemas al juego 02 se evaluará con sus necesidades reales; reutilizar el mismo motor no vuelve compatibles todos los géneros.

## 2. Evidencia y preguntas abiertas

**Fuente de diseño:** [Juego de defensa de torre, de Carlos](https://docs.google.com/document/d/1cfrdzHMTM2HUcc3VV4_dWthletZLEHuls-HXSi3T0hk/edit), releído durante esta conversación. Es un concepto exploratorio, no una especificación cerrada.

El Doc describe preparación con personajes y armas bajo presupuesto de puntos; activación de habilidades, recargas y ultimates; tres oleadas; tres anillos defensivos con vida; cristal y árbol; luz para reclutar, mejorar y acortar recargas; experiencia, recompensas y personajes desbloqueables. Propone partidas de 15–30 minutos y varias alternativas de mundo. No hay evidencia de que todo eso esté aprobado para una primera versión.

En las capturas del 19 de octubre Carlos pide placeholders reemplazables y señala el hub y el árbol como elementos importantes. Las imágenes son referencias, no assets propios disponibles para incorporar. El jardín aparece en una referencia, pero su mecánica no está determinada.

**Pendiente de Carlos/equipo:** colocación fija o libre, control de unidades, entradas enemigas, función del hub/jardín, uso de luz dentro y fuera del combate, y qué experiencia debe representar el primer prototipo. También hay que resolver si la victoria ocurre al terminar un temporizador, al eliminar la última oleada o mediante ambas condiciones: el Doc menciona defender hasta que termine el evento.

**Pendiente de producción:** plataforma principal, orientación de pantalla, controles, equipo/dispositivo de referencia, tiempo real disponible y experiencia técnica del equipo. Las capturas verticales de redes no prueban que el juego deba ser vertical o móvil.

## 3. Opciones de motor

| Opción | Cuándo la elegiría | Qué comprobar antes |
|---|---|---|
| Godot + GDScript | Primera evaluación para este 2D, con editor de escenas y contenido editable | Exportación real, flujo de arte, controles y rendimiento en el destino elegido |
| Phaser + TypeScript | Si acordamos web como plataforma principal y preferimos trabajar con herramientas web | Aceptar su flujo de desarrollo y el trabajo adicional para aplicaciones nativas |
| Unity | Si hay experiencia previa aprovechable o un requisito concreto que justifique su ecosistema | Flujo del equipo, exportación, términos del plan y dependencias necesarias |

Godot ofrece escenas reutilizables y datos editables; esa combinación encaja con la variación de enemigos y oleadas propuesta aquí. Su licencia es MIT y el juego puede tener una licencia propia, cumpliendo los avisos aplicables del motor. [Licencia oficial](https://godotengine.org/license/).

Hay una restricción decisiva para la prueba: la documentación estable consultada indica que Godot 4 con C# no exporta a web. La exportación web utiliza WebAssembly/WebGL 2 y el renderizador Compatibility; la modalidad de un solo hilo evita los requisitos adicionales de aislamiento de la versión con hilos. Navegador móvil y aplicación nativa requieren evaluaciones separadas. [Exportación web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html).

Phaser es una opción centrada en juegos web 2D; no conviene asumir que exportar a una app nativa es el mismo recorrido que publicar en navegador. [Introducción oficial](https://docs.phaser.io/phaser/getting-started/what-is-phaser). Unity queda como alternativa condicionada; sus condiciones deben revisarse al elegir plan. [Unity Personal](https://unity.com/products/unity-personal).

**Prueba discriminante propuesta:** una escena con un defensor, un enemigo que llega a un objetivo, una habilidad, pausa y cambio de sprite. Exportar y ejecutarla en el dispositivo/navegador acordado. Registrar fricción de edición, carga, entrada, audio y rendimiento. Evaluar una segunda opción si aparece un impedimento concreto; no construir tres prototipos completos para comparar motores.

## 4. Arquitectura funcional

```mermaid
flowchart LR
    H[Hub mínimo] --> P[Preparación por puntos]
    P --> C[Combate por oleadas]
    C --> R[Resultado de la incursión]
    R --> G[Recompensa y progreso]
    G --> H
    D[Definiciones de contenido] --> P
    D --> C
    D --> G
```

Cada etapa debe tener entrada, acciones permitidas y condición de salida. El resultado se calcula una sola vez y luego se representa en pantalla. El hub empieza como una pantalla útil para preparar y volver a intentar; su forma de mundo explorable depende de lo que confirme Carlos.

El combate debe comunicar qué anillo recibe daño, desde dónde viene la amenaza, qué habilidad está disponible y por qué una acción no se puede ejecutar. Mostrar contorno de alcance, aviso de oleada y señal visible de destrucción antes de agregar efectos vistosos. El color debe acompañarse con formas, iconos o texto.

## 5. Arquitectura de código propuesta

Separar **definición**, **estado** y **presentación**:

| Parte | Ejemplo | Qué cambia |
|---|---|---|
| Definición | Tipo de enemigo: vida máxima, velocidad, ataque, política de objetivo, visual | Se edita para diseñar contenido |
| Estado de instancia | Enemigo 42: vida actual, objetivo, posición, recarga, vivo/muerto | Cambia durante la partida |
| Presentación | Sprite, animación, sonido y efecto de impacto | Se reemplaza sin cambiar daño o recompensa |

En Godot las definiciones podrían ser Resources y las entidades escenas. Resources se pueden editar en el Inspector y guardar como texto. Un recurso cargado puede compartirse entre instancias: no usar su vida máxima como vida actual mutable de cada enemigo. [Resources](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html).

**Módulos iniciales:** flujo de partida; combate (vida, daño, selección de objetivo y habilidades); director de oleadas; escenario y objetivos defensivos; catálogo de contenido; resultado/recompensas; progreso/guardado; presentación/UI. Son límites de responsabilidad, no ocho aplicaciones ni servicios.

Un controlador de partida coordina las etapas; no debe contener las reglas particulares de cada enemigo, el texto de cada pantalla y todo el guardado. Las escenas deben tener dependencias explícitas para que moverlas o reutilizarlas no rompa rutas ocultas. [Organización de escenas](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html).

Usar señales para avisos como daño recibido, enemigo muerto o anillo destruido. Las órdenes que necesitan respuesta inmediata —activar una habilidad y validar su costo— deben tener una respuesta clara. Evitar al comienzo un bus global para todo, una arquitectura ECS o un sistema de plugins propio: no hay una necesidad demostrada que compense esa complejidad.

## 6. Cómo crear enemigos

Crear primero una base común y agregar capacidades cuando aparezca un comportamiento distinto.

**Ejemplo de ficha de diseño, valores ilustrativos:** `raider_basic`, 30 de vida, velocidad 45 unidades/segundo, daño 4 por ataque, intervalo 1,2 segundos, objetivo «anillo intacto exterior», movimiento terrestre y recompensa fija de luz. Estas cifras no están balanceadas ni vienen del Doc.

Estados mínimos: aparecer → avanzar → atacar → morir. Mientras el anillo objetivo siga en pie, el enemigo lo ataca. Al destruirse, vuelve a seleccionar el siguiente objetivo accesible hacia el centro. No confundir alcanzar un anillo con llegar al cristal, ni eliminar automáticamente al enemigo tras cada golpe.

| Variante futura | Lo que reutiliza | Lo que necesita realmente nuevo |
|---|---|---|
| Rápido | Vida, daño, ruta y objetivo | Otra configuración; después comprobar si genera una decisión distinta |
| Resistente | Vida, daño, objetivo | Estadísticas; armadura solo cuando exista esa regla |
| Catapulta | Vida, objetivo, daño | Ataque a distancia y alcance |
| Volador | Vida, ataque | Regla de movimiento y objetivos atacables |
| Subterráneo | Vida, daño | Regla explícita para ignorar defensas y señal que permita reaccionar |

Cambiar estadísticas puede usar una ficha nueva; cambiar una regla exige código de comportamiento y verificación. No prometer que todo enemigo futuro se logrará solo editando datos.

Flujo de daño: comprobar que el blanco sigue vivo → resolver daño → actualizar vida → emitir muerte una vez → registrar la causa y recompensa → actualizar presentación → retirar la entidad. Destruir una instancia por reinicio o limpieza de escena no equivale a matarla y no debe producir loot.

## 7. Mapas, anillos y oleadas

Construir un mapa manual de prueba con centro, tres anillos y entradas configurables. Mantener separados fondo decorativo, geometría jugable, puntos de colocación, rutas y objetivos. La forma exacta de las rutas depende de la respuesta sobre colocación y movimiento.

Si hay rutas fijas, empezar con puntos de recorrido. Si colocar defensas cambia los caminos, evaluar navegación dinámica y qué ocurre cuando se bloquea una entrada. Esa decisión modifica el trabajo técnico; no asumir que basta con cambiar el dibujo del mapa.

Una ficha de mapa contiene sus objetivos, entradas, rutas y lugares permitidos. Una ficha de oleadas contiene grupos, tipos de enemigo, cantidades, tiempos y entradas; no incrustar cada oleada en el código. La condición de final de oleada debe contemplar grupos pendientes y enemigos activos. Definir por separado la condición de victoria de la incursión.

TileMapLayer puede servir para construir el escenario por capas y reutilizar TileSets. La documentación advierte limitaciones de navegación integrada; el aspecto de mosaicos no determina por sí solo el sistema de movimiento. [TileMaps](https://docs.godotengine.org/en/stable/tutorials/2d/using_tilemaps.html).

Dejar generación procedural y biomas para después de validar que una arena manual permite decisiones interesantes.

## 8. Loot, luz, experiencia y progresión

Son cuatro preguntas distintas: qué recompensa ocurre durante una batalla, qué se conserva al terminar, qué cambia una decisión y qué motiva volver.

**Primera hipótesis:** recompensa de luz fija y visible; resultado de partida con recompensa fija; experiencia mínima solo si queremos probar progresión. Antes de agregar azar, comprobar que las habilidades y la preparación generan decisiones. El Doc menciona recompensas, pero no define una tabla de loot aleatorio ni obliga a diseñar rarezas.

La luz puede estar cumpliendo dos papeles incompatibles para balance: recurso táctico de la partida y moneda acumulada fuera de ella. Decidir si es una sola reserva o dos. Lo mismo ocurre con «recarga»: distinguir segundos de una habilidad en combate de tiempos de espera entre partidas. Definirlo antes de programar la economía.

Si luego agregamos loot aleatorio: tabla con entradas elegibles, pesos, cantidad de tiradas y tratamiento de duplicados. Por ejemplo, pesos 70/25/5 representan una distribución solo cuando esas entradas son elegibles y se normalizan juntas. Todo resultado debe registrarse; guardar una semilla por sí sola no garantiza que una carga no duplique recompensas.

Asignar un identificador a la incursión y registrar si su premio ya se otorgó. Guardar el resultado sorteado y el progreso aplicado como una operación coherente, con versión de guardado y recuperación ante interrupciones. Para un prototipo offline esto busca consistencia; no proporciona protección ante manipulación del cliente ni resuelve compras reales.

La XP de cuenta, nivel de personaje y mejoras de la partida son estados diferentes. Agregar los tres a la vez dificultaría entender por qué una partida resultó más fácil. Probar primero una capa de progreso. La monetización del Doc sigue siendo una hipótesis para evaluar por separado.

## 9. Arte y producción de contenido

Crear formas y siluetas propias provisionales. Con Carlos, acordar un contrato de asset: tamaño de referencia, pivote, escala, direcciones, nombres y animaciones mínimas. Separar el radio de ataque y colisión del tamaño de la textura.

Primer pedido de arte sugerido: árbol/objetivo, defensor A/B, enemigo básico, proyectil, estados de daño/muerte y unos elementos de UI. Ajustarlo después de comprobar qué se ve y qué se necesita durante el prototipo. El reemplazo de un asset debe probarse pronto con un archivo preliminar de Carlos.

Para código, tipografías, sonidos o packs externos, conservar fuente, autor, licencia, versión y modificaciones. Que el motor sea abierto no define la licencia de cada asset. La biblioteca de Godot contiene contenido con diversas licencias. [Asset Library](https://docs.godotengine.org/en/4.5/community/asset_library/what_is_assetlib.html).

## 10. Workspace y reutilización práctica

Discord conserva coordinación, tareas, feedback y decisiones. Drive conserva diseño, referencias y originales de arte. Al empezar implementación, Git debe guardar el proyecto y su historia; evitar usar una carpeta de Drive sincronizada como sustituto del control de versiones del proyecto activo.

Mantener una sola fuente editable para estadísticas. Si nace una tabla de balance en Sheets, definir después un paso de importación y validación; no editar manualmente Sheets y Resources como dos catálogos independientes. Usar IDs estables para contenido y versiones para guardados. Acordar versión del motor y dependencias.

Antes de incorporar una plantilla o addon: comprobar compatibilidad, mantenimiento, licencia, contenido incluido y costo de adaptarlo. Que un tutorial funcione no demuestra que represente nuestros tres anillos o la selección de equipo. Tomar una pieza pequeña y comprensible suele ser más fácil de sostener que una plantilla completa ajena al diseño.

## 11. Secuencia con evidencia de salida

| Etapa | Entrega | Qué nos permite decidir |
|---|---|---|
| Respuestas de diseño | Reglas elegidas y supuestos temporales anotados | Qué debe representar la prueba |
| Prueba del motor | Escena mínima ejecutada fuera del editor | Si la edición/exportación sirven al destino |
| Combate de prueba | Una arena, un enemigo, defensa, daño, habilidad y victoria/derrota | Si se entiende la amenaza y hay una decisión interesante |
| Bucle completo | Preparación, tres oleadas, tres anillos, resultado y retorno al hub | Si elegir el equipo y usar habilidades se conectan bien |
| Versión representativa | Arte preliminar reemplazado, sonido y una recompensa/progresión | Si el conjunto comunica la experiencia buscada |
| Base del estudio | Extraer únicamente piezas ya reutilizadas y documentar sus límites | Qué merece compartirse con otro proyecto |

Los 3–5 minutos de la prueba son una propuesta experimental, no un reemplazo aprobado de las partidas de 15–30 minutos del Doc. El orden puede cambiar con la devolución del equipo; todavía no hay estimaciones de calendario defendibles.

Para el primer playtest, observar a unas pocas personas: si identifican qué proteger, si entienden el costo del equipo, por qué usan o guardan una habilidad y si una derrota se puede explicar. Preguntar qué cambiarían en el siguiente intento; una victoria automática o una encuesta positiva no prueban que haya estrategia.

Verificaciones técnicas cuando exista código: presupuesto que no puede gastarse dos veces; recarga que no se salta por pulsación repetida; muerte y premio únicos; pausa coherente; salida al hub sin enemigos residuales; victoria/derrota mutuamente excluyentes; guardado sin duplicar premios. Medir cargas de enemigos crecientes en el dispositivo elegido antes de aplicar pooling, índices espaciales u otras optimizaciones. Una semilla ayuda a reproducir escenarios, pero no garantiza simulación idéntica entre plataformas.

## 12. Qué falta investigar con evidencia propia

Esto es una base de investigación documental y diseño propuesto. No se implementó el prototipo, no se comparó rendimiento de motores ni se verificó una build. Tampoco es un estudio de mercado o una validación de monetización.

Las próximas decisiones necesitan: devolución de Carlos/Julio, elección de plataforma de prueba, inventario real de assets y una escena exportada. Con esos resultados se puede redactar una especificación corta del primer prototipo, estimar trabajo y elegir las piezas que efectivamente construiremos.
