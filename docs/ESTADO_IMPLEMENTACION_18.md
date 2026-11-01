# Estado local — iteración 18

Fecha: 01/11/2026. Rama privada: `codex/combate-con-identidad-12`. Implementación de gameplay: `e5e9fa6`; este registro y los manifiestos posteriores identifican la integración. No es publicación ni aprobación de balance.

## Cambio principal: poderes desde el HUD

Defender enviaba los poderes por `Main._request_run_ability()` a una API que rechazaba su modo interno `legacy_static`, aunque había apuntado manual y progresión. Se corrigió esa condición de acceso de forma acotada. El modo heredado no manual sigue rechazado; pausa, carta y final conservan sus bloqueos.

La integración nueva usa la configuración de Main y el snapshot de ExpeditionStore, no un modo alternativo de fixture. Cubre el casteo real de Amparo por la misma ruta que utiliza el HUD. La reparación puede cambiar la dificultad percibida respecto del build anterior: no se compensaron cifras sin jugarlo.

## Evolución provisional del Paladín

**Amparo de rechazo** aparece como una elección tras obtener **Arco de guardia 2** y **Amparo presto 1**. Una vez elegida, un Amparo exitoso prepara un básico durante cuatro segundos de combate.

- Un único golpe preparado; no acumula ni refresca cargas.
- El siguiente básico válido consume la preparación incluso si falla. Un punto fuera de alcance conserva el rechazo normal y no consume.
- Mantiene daño, alcance, cadencia y cap de blancos. Amplía moderadamente el arco y empuja a comunes golpeados; no desplaza a jefes ni añade daño o aturdimiento.
- Pausa y cartas congelan la ventana; resultado/abandono limpian el estado.
- El anillo y la etiqueta breve muestran la preparación. El cono y el contorno del barrido usan origen, alcance y ángulo reales; la animación queda dentro de la zona de golpe.

Se comprobó que un común desplazado fuera de contacto falla su golpe mediante la validación de impacto ya existente. No se añadió otro cancelador de acciones.

## Verificación independiente de integración

Coordinación repitió ocho suites en procesos con APPDATA aislado y marcador de prueba:

| Suite | Comprobaciones aprobadas |
| --- | ---: |
| Paladín: receta, estado temporal, golpe, límites y cierre | 101 |
| Ruta Defender de Main / snapshot / poderes | 18 |
| Combate 16 | 51 |
| Equipo en combate | 39 |
| HUD y pausa | 50 |
| Builds | 26 |
| Bloqueo del jefe | 10 |
| Cue por elección | 6 |
| Total | 301 |

Todos los procesos terminaron con salida 0; no aparecieron avisos ni errores de script en esos logs. Evidencia: `evidence/iteracion-18/integration-20261101/summary.json` y logs por suite. No se volvió a ejecutar todo el catálogo histórico.

Además se ejecutó la prueba de ruta sin el marcador: terminó con código 2 y mensaje de seguridad antes de cargar Main, aun usando un APPDATA temporal como segunda protección. Los fixtures que pueden guardar resultados no deben ejecutarse contra el perfil real.

Luna produjo dos capturas de la escena en 393×844, revisadas por coordinación: preparación y barrido. Son pruebas técnicas en escritorio; no acreditan teléfono físico, comodidad ni diversión.

## Entrega y límites

El export local de este corte se registra en `DISTRIBUCION.md` y en su manifiesto con HEAD y SHA-256. La demo pública sigue en la entrega anterior registrada; no se hizo merge ni publicación.

Build generado: `exports/v18-paladin-20261101/{web,windows}`, ambos presets con salida 0. El manifiesto identifica fuente `e5c3ee5`, estado rastreado limpio y Godot 4.7.2. El ejecutable empaquetado arrancó en modo headless cinco frames con APPDATA temporal: salida 0 y stderr vacío. Es una comprobación de arranque, no de una partida completa en Windows.

Pendiente: jugar la nueva combinación y valorar si crea una decisión útil, dificultad con los poderes corregidos, teléfono físico, audio escuchado y recorrido carta/resultado en navegador. La prueba web de esta ronda encontró canvas negro y aproximadamente 1 callback de animación por segundo en el entorno automatizado; no se confirmó la causa ni una avería del producto. No se alteró el juego para fabricar una prueba web aprobada.

Decisión y límites de diseño: `ITERACION_18_DECISION.md`. Implementación y reproducción de Luna: `CIERRE_PALADIN_18.md`. El nombre de la evolución y sus parámetros son experimentales, no lore atribuido a Carlos.
