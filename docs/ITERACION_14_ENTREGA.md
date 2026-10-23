# Iteración 14 — santuario y decisiones de mejora

## Implementado

- Santuario pintado con árbol ámbar, recinto de piedra en rombo y cuatro accesos. Árbol, recinto, terreno y actores son capas separadas. El recinto es visual: no agrega vida, colisión ni otra regla de muro.
- Tres guardianes disponibles (Vigía, Tejedor, Paladín), despliegue experimental de dos o tres, puestos con autonomía local y objetivo automático. Seleccionar retrato cambia foco; los dos poderes tienen botones propios.
- Experiencia compartida por bajas, niveles temporales y elecciones de una carta entre hasta tres opciones útiles. El combate se detiene hasta elegir u omitir. Doce mejoras y dos evoluciones condicionadas; no se guardan como poder permanente.
- Recompensa entre oleadas, sin duplicar la de nivel. Curación solo cuando falta vida; barreras temporales no acumulables. Ninguna opción útil implica consumir el ticket sin presentar un panel vacío.
- Tres oleadas de 60 segundos de entradas, más limpieza; variante de Carlos de 180 segundos por oleada. Calendarios distintos para dos y tres guardianes. Límite de 60 enemigos vivos con cola de entradas.
- HUD compacto, barra de experiencia, retratos, controles táctiles y panel de cartas desplazable. Cámara con escala uniforme y desplazamiento dentro del mapa.

## Revisión y límites

Revisión integrada en navegador local a 320 px de ancho: inicio, dos subidas de nivel, elección de mejora y reanudación observados; daño al árbol visible. No aparecieron errores ni advertencias en la consola durante ese recorrido. Se corrigieron desbordes del panel de cartas, pausa sin publicación de estado y prioridad de derrota frente a victoria.

Las 33 comprobaciones enfocadas ejecutadas durante el desarrollo preceden los últimos cambios de elegibilidad; no son certificación del código final. Las exportaciones y revisión visual final se registran en DISTRIBUCION.md. No se hicieron pruebas humanas de diversión, sesión completa equilibrada, medición en teléfono físico ni certificación de compatibilidad universal.

La referencia del usuario dirige la composición; no se copian personajes, texturas o sistemas de los juegos mostrados. El arte generado sigue siendo provisional y reemplazable por assets de Carlos. Quedan fuera de esta entrega el tablero de misiones, nuevos sistemas de muros, un cuarto héroe y lore definitivo.

## Siguiente evaluación útil

Comparar dos y tres guardianes en la partida corta: si se entiende qué mejoró cada carta, si activar habilidades cambia el resultado, y si la derrota se explica por amenazas visibles. Revisar después si tres minutos por oleada aporta decisiones o solo alarga la partida. Ajustar estos datos antes de sumar más sistemas.

## Documentos

- ITERACION_14_EJECUCION.md: alcance y tareas.
- ITERACION_14_PROGRESION.md: contratos y reglas de mejoras.
- ITERACION_14_UI.md: señales y adaptación.
- ITERACION_14_ARTE.md y assets/iteration14/manifest.json: procedencia y capas.
- ITERACION_14_COMPOSICION_ROMBO.md: variante solicitada por José.
