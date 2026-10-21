# Iteración 06 — legibilidad y adaptación visual de la demo móvil

Fecha: 21 de octubre de 2026. Estado: decisiones de implementación; las capturas y la publicación requieren cierre de integración con evidencia.

## Motivo y alcance autorizado

José mostró que la demo se veía como una miniatura en el celular y pidió mejorar su calidad visual. El problema principal identificado fue escalar una interfaz concebida para 1440 × 900, con proporción conservada y mínimos de escritorio, dentro de una ventana móvil. Aumentar detalles de arte sin corregir esa composición no resolvería la lectura ni los controles.

Este pedido actual habilita una corrección acotada de presentación móvil, aunque la portabilidad completa se hubiera postergado antes. Se trabaja sobre el proyecto Godot actual: no se fusiona automáticamente el antiguo borrador de portabilidad. El ritual de 120 segundos, sus 15 encuentros, habilidades y reglas de objetivo automático se conservan.

## Adaptación de ventana y composición

- En web, leer `window.innerWidth` y `window.innerHeight` en píxeles CSS mediante `JavaScriptBridge` y ajustar `content_scale_size` a ese espacio. Evitar confundirlo con la resolución física o multiplicar otra vez por la densidad de píxel del dispositivo.
- Usar `CONTENT_SCALE_MODE_CANVAS_ITEMS`, aspecto `IGNORE` y mínimo de ventana 320 × 280. El cambio de aspecto permite reorganizar la interfaz; la arena debe seguir escalándose uniformemente para no deformar círculos ni distancias.
- Activar composición vertical cuando el ancho sea menor que 760 y la altura supere el ancho. Usar composición compacta por debajo de 1000 de ancho; mantener escritorio para tamaños mayores.
- Detectar cambios de tamaño y orientación. Reconstruir controles conservando el nodo de simulación de combate existente; no llamar a `setup` ni crear otra partida durante esa adaptación.
- Conservar semilla, tiempo del ritual, fase, enemigos, vida, recargas, escudos, métricas y guardián destacado. Evitar señales duplicadas al reconectar controles nuevos.

Estas decisiones usan las propiedades de escalado documentadas de [Window](https://docs.godotengine.org/en/stable/classes/class_window.html) y el acceso a objetos del navegador descrito en [JavaScriptBridge](https://docs.godotengine.org/en/stable/tutorials/platform/web/javascript_bridge.html). Las referencias fundamentan la API; no certifican la compatibilidad de esta demo con todos los navegadores.

## HUD, hub y resultados

### Combate vertical

Barra superior compacta con información esencial y opciones agrupadas en menú. Objetivos táctiles mínimos de 44 unidades de interfaz, separados para reducir activaciones accidentales. Reservar márgenes seguros donde el navegador o el dispositivo expongan recortes y áreas ocupadas.

La arena ocupa el espacio central disponible y encaja su campo lógico de aproximadamente 690 unidades con escala uniforme. Los cuatro frentes y sus puntos de entrada deben quedar visibles: no resolver la legibilidad recortando amenazas laterales. El tamaño mínimo real de enemigos y rótulos se evalúa después de aplicar la escala, no solamente en coordenadas del mundo.

Franja inferior con fila de guardianes/retrato, dos poderes principales del seleccionado y dos controles compactos del compañero. Las cuatro recargas permanecen visibles. Cambiar de retrato reorganiza el énfasis de la interfaz y mantiene los índices globales de habilidades; no reinicia recargas.

### Preparación y resultado

En horizontal compacto, los cuatro poderes se agrupan en una franja a la derecha. La primera captura con controles inferiores dejaba la arena demasiado baja; el cambio busca recuperar altura sin volver al antiguo panel de métricas y selección cardinal. Escritorio conserva su dock inferior.

En vertical, el hub usa una tira de tres guardianes, una ficha inspeccionable con scroll y un control de inicio persistente. El usuario debe poder comparar roles, seleccionar dos y revisar sus poderes sin que el botón de inicio desaparezca detrás de una ficha larga.

El resultado puede desplazarse verticalmente. Acciones de continuar o repetir deben seguir accesibles aunque haya métricas y texto adicionales.

## Calidad visual y límites del arte

Reducir ruido decorativo y reforzar contraste y contornos de enemigos. La referencia de tamaño lógico del renderer sube a unos 40 para enemigos comunes y 54 para el Demoledor; rótulos relevantes a 20. Los guardianes se amplían 1,14 veces conservando sus coordenadas de combate. Los cambios de tamaño dibujado no deben modificar alcance, velocidad o selección de objetivos.

La prioridad es distinguir siluetas, acciones anunciadas, impactos y estado de defensa. No se presenta este trabajo como arte nuevo de calidad AAA ni como identidad final de Carlos. La mejora propuesta es legibilidad, jerarquía y composición con los recursos provisionales existentes.

## Evidencia prevista y riesgos

La integración debe capturar y revisar **393 × 844**, **844 × 393** y **1440 × 900**. Este documento no afirma que esas revisiones hayan pasado ni que una versión nueva esté publicada.

Puntos que deben observarse en esas capturas y en una revisión posterior de interacción:

- Campo entero frente a tamaño de objetos: preservar todos los frentes puede dejar enemigos pequeños en vertical. Revisar ambos objetivos juntos; no ocultar una parte del campo para aparentar sprites mayores.
- Densidad de texto: el tamaño lógico de un rótulo no garantiza lectura cuando la arena se reduce. Priorizar mensajes breves y contrastados antes que acumular etiquetas.
- Controles de 44: comprobar el tamaño final y la separación, incluida la pareja de poderes compactos. El valor configurado no demuestra por sí solo una buena ergonomía.
- Orientación: vida, fase y recargas deben continuar desde el mismo estado después del cambio, sin duplicar simulación o perder conexiones.
- Áreas seguras y barras del navegador: comprobar que retratos y acciones inferiores no queden ocultos. Una captura de viewport emulado no sustituye la comprobación de un dispositivo real.

Las propuestas posteriores sobre soporte universal, distribución nativa, más orientaciones o arte definitivo quedan fuera de esta corrección. Se retoman con un pedido y alcance propios. El cierre principal debe registrar por separado compilación, capturas revisadas, limitaciones observadas y publicación efectiva.

## Integración observada

Web y Windows compilados en release con salida 0. Capturas locales revisadas a 393 × 844, 844 × 393 y 1440 × 900. En vertical se observa hub con inicio fijo y batalla ocupando el viewport, sin el marco horizontal en miniatura. La captura horizontal se revisó nuevamente después de mover los poderes a la derecha: la arena recupera altura. Ambas orientaciones muestran el mismo reloj 01:48 después del cambio de composición durante una pausa, sin una partida nueva.

La emulación de ratón desde toque se activa explícitamente; los retratos procesan ese único flujo para evitar cambiar de guardián dos veces por recibir toque y evento emulado. El estado de botón presionado mantiene contraste. Se incluyen márgenes seguros expuestos por el navegador y reajuste ante cambios de altura del viewport.

La revisión de la publicación detectó sustitución de fuente y símbolos ausentes en web. Se incluye Atkinson Hyperlegible Regular como fuente de cuerpo, con su licencia OFL; se reemplazan los círculos de selección y flechas sin cobertura por etiquetas textuales. Pixelify Sans permanece en títulos. Se evita así depender de que el navegador tenga las fuentes del equipo Windows.

Las capturas nativas no prueban una pantalla física ni Chrome/Safari móvil reales. La vista local respondió HTTP 200, pero el navegador integrado no pudo abrir ese servidor local. Se revisó entonces la publicación en una pestaña nueva: viewport de 394 × 844 CSS, densidad emulada 3 y lienzo de 1182 × 2532; el hub ocupa la pantalla, conserva inicio visible y ya no presenta símbolos ausentes. No hubo errores de carga en el registro consultado. El envío automatizado de toques no está soportado en ese navegador; el funcionamiento táctil en un teléfono físico sigue pendiente. No se ejecuta una suite automatizada de gameplay.

![Composición vertical del combate](media/iteracion-06-vertical.png)

![Composición horizontal compacta](media/iteracion-06-horizontal.png)

## Publicación

Entrega final confirmada por Sites: versión 6, despliegue `appgdep_6ad8a65b47348191899514f40aba040d`, estado `succeeded`, misma URL pública. Código final `ade7900a976e6a196f7b4c0264d1261da8a09d29`; fuente del sitio `d7be1509d6a340be407f2d6d521152a48ddd54a1`. La versión 5 fue la primera publicación de esta iteración, antes de incluir la fuente de interfaz.
