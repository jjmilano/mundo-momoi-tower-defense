# Iteración 04 — HUD centrado en combate y poderes con objetivo automático

Fecha: 21 de octubre de 2026. Estado: decisiones de la iteración y contrato de implementación; la compilación, las capturas finales y la publicación se registran en el cierre de integración.

## Objetivo y criterio

Dar más espacio a la arena y facilitar decidir **cuándo** usar los cuatro poderes de los dos guardianes. José confirmó objetivo automático inteligente: se retira la selección cardinal manual. Los cuatro frentes siguen siendo parte de la simulación y de la lectura de amenazas; dejan de ser un control que el jugador deba manejar.

La selección automática aplica reglas pequeñas y deterministas. No representa una IA infalible ni garantiza la decisión que cada jugador preferiría. El mismo selector informa la vista previa y resuelve la activación con el estado disponible en ese instante; el objetivo puede cambiar mientras transcurre el combate.

## Aportes de Carlos y decisiones de interfaz

Referencias aportadas por el equipo, con las marcas utilizadas para esta iteración:

- Audio **19:28:34**, 17,66–23,22: retrato del personaje y dos ataques. A los 33,06–43,18: cambio mediante swipe/carrusel.
- Audio **19:29:21**: ergonomía todavía por resolver; no se considera aprobado un diseño final para todos los dispositivos.
- Audio **19:32:11**: la orientación horizontal es válida como opción de exploración.

La traducción de estas propuestas al prototipo es una arena amplia y una franja inferior con retrato, dos habilidades del guardián seleccionado y dos controles compactos del compañero. **Las cuatro recargas deben permanecer visibles**, incluso al cambiar de retrato. Esto evita ocultar información necesaria para preparar una combinación.

Controles de la iteración:

- Q/E o swipe: cambiar el guardián destacado; cambia la presentación, no la composición del equipo ni el objetivo del poder.
- 1–4: activar directamente los cuatro poderes globales, en orden estable `posición del guardián × 2 + habilidad`.
- Botones principales y compactos: activan los mismos poderes que sus atajos.
- Clic sobre la arena: no es una orden de selección cardinal.

En el hub se eligen dos de tres guardianes. Retrato y rol permiten comparar rápidamente; los detalles de habilidades y talentos se muestran al inspeccionar un personaje. Se busca reducir la cantidad de texto simultáneo sin esconder lo que cambia la elección.

## Reglas del objetivo automático

Los ataques básicos conservan alcance y prioridad de formación. El cambio de esta iteración corresponde a los poderes, que evalúan objetivos en toda la arena.

### Descarga, Raíces y Estallido

Cada enemigo vivo es un posible centro de un círculo de radio 75 unidades. Se incluyen todos los enemigos vivos dentro del círculo, aunque pertenezcan a otro frente. Se elige el centro con mayor valor calculado; los empates conservan el orden de evaluación, sin azar adicional.

- Daño útil estimado por enemigo: el menor entre su vida restante y el daño que produciría el poder.
- Estallido incluye su bonificación de daño contra enemigos ralentizados.
- Raíces da más peso a la amenaza y añade valor a controlar enemigos que todavía no están ralentizados. Prioriza preparaciones de ataque o curación; puede interrumpirlas.
- Descarga y Estallido ponderan principalmente el daño útil del grupo y, en menor medida, su amenaza.

La amenaza combina una bonificación por preparar curación o ataque, una brecha en el frente, cercanía al centro y vida restante. Es una heurística provisional: no predice todos los eventos futuros ni coordina planes completos entre guardianes.

Pesos actuales de laboratorio: `amenaza = preparación + brecha + max(0, 315 − distancia) × 0,55 + vida × 0,15`; preparación vale 150 al canalizar curación o 120 al preparar ataque, siempre sin aturdimiento; brecha vale 65. El valor del grupo suma daño útil más `amenaza × 0,5` para Raíces o `amenaza × 0,08` para los otros poderes de área. Raíces añade 15 por enemigo todavía no ralentizado. Son constantes ajustables de la implementación, sin validación de balance que las convierta en valores finales.

### Tiro penetrante

Elige un enemigo según esa amenaza: acciones peligrosas en preparación, avance por una brecha, proximidad al cristal y resistencia. No elige simplemente la mayor vida ni depende del frente seleccionado anteriormente.

### Amparo

Estima tiempo hasta impacto con recorrido, velocidad actual, preparación, recuperación y aturdimiento. Solo considera enemigos que podrían impactar durante la duración del escudo. La presión de cada frente suma `daño / (0,5 + tiempo estimado hasta impacto)`, con más peso en una brecha. Omite frentes con más de 0,5 s de escudo restante y enemigos canalizando curación.

Protege el frente con más presión estimada. Si no existe una amenaza útil, no activa ni consume recarga. Los cambios posteriores de velocidad, interrupciones o muertes pueden hacer que esa predicción deje de cumplirse.

### Savia

Prioriza el cristal si está herido. Si el cristal está sano, repara la sección viva con más vida faltante absoluta. No reconstruye brechas. El talento de emergencia se aplica si la sección reparada está por debajo de media vida. No consume recarga si todo objetivo reparable está sano; la métrica de curación cuenta únicamente vida realmente recuperada.

### Contrato con interfaz y presentación

`cast_ability(index)` conserva el índice global de 0 a 3. Consulta el mismo selector que `get_status().skill_targets`; si no encuentra objetivo válido, no consume recarga. Cada entrada de `skill_targets` informa `kind`, `position`, `label`, `valid`, `radius`, `sector` y `target_ids`. La validez del objetivo se informa separadamente de la disponibilidad por recarga.

La señal de activación usa la posición real del objetivo. Los indicadores de área y los pulsos de presentación deben corresponder a ese punto. `select_sector` queda únicamente por compatibilidad y no modifica la selección automática.

## Dirección visual provisional

Menú y HUD exploran noche azul con acentos dorados; la arena conserva bosque y terreno terroso. Los retratos mejoran reconocimiento y vínculo con cada rol. No hay una paleta de Carlos verificada que cierre la identidad visual: esta combinación es una propuesta provisional y reemplazable, no una decisión definitiva de marca o arte.

## Riesgos y evaluación pendiente

- El objetivo automático facilita la ejecución pero reduce libertad para preparar una jugada intencional. Observar si el jugador comprende y acepta el objetivo mostrado; la falta de aceptación puede exigir revisar prioridades o explorar otra interacción posteriormente.
- Cuatro poderes visibles no garantizan decisiones interesantes. Hace falta playtest humano para comprobar cuándo conviene reservar, combinar o interrumpir, y si pulsar al completar cada recarga resulta dominante.
- El cambio de guardián no debe ocultar recargas ni producir atajos ambiguos. La interfaz necesita confirmar qué poder se activó y sobre qué objetivo.
- Swipe es una interacción experimental; no certifica portabilidad ni ergonomía móvil. Adaptación completa, dispositivos y orientación definitiva permanecen para otra etapa.
- No se incorporan campañas adicionales, monetización, anuncios ni sistemas de progresión nuevos en esta iteración.

## Cierre de implementación — 21/10/2026

Código integrado en `d76e40e90339bddf153d1af7895ba35032b9d7ff`. Web y Windows compilados en release con salida 0. Capturas del hub y combate revisadas a 1440 × 900; se compactó el dock y la cabecera tras observar la primera composición. La arena amplía el encuadre del claro y extiende el entorno al ancho disponible, sin alterar las coordenadas del combate. Los retratos SVG originales son provisionales y reemplazables.

Publicación confirmada por Sites: versión 3, despliegue `appgdep_6ad87f446140819196a8737f7bd6f91a`, estado `succeeded`, misma URL compartida. Evidencias y rutas en [Distribución](DISTRIBUCION.md). Documento compartido de diseño actualizado con esta iteración, preservando el texto anterior y el documento original de Carlos.

No se ejecutó una suite de gameplay ni un playtest humano. Las capturas y compilaciones no verifican balance, comodidad de swipe, funcionamiento en todos los navegadores ni diversión. Esos puntos siguen pendientes.
