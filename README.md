# Mundo Momoi — Iteración 08 · El claro despierta

Laboratorio de defensa táctica en **Godot 4 / GDScript**. Dos guardianes atacan automáticamente; elegimos el momento de sus cuatro poderes con objetivo automático inteligente para proteger el cristal durante un ritual de dos minutos.

## Jugar y compartir

- [Demo pública temporal](https://mundo-momoi-demo.tempestsouthern.chatgpt.site): misma URL autorizada para compartir. El estado de publicación de esta iteración se registra en [Distribución](docs/DISTRIBUCION.md).
- Código e historial en este repositorio privado. No se cambia su visibilidad.
- Local: abrir `Jugar.cmd` con el Godot portable configurado, o abrir `project.godot` en Godot 4.7.2.
- [Documento de diseño del equipo](https://docs.google.com/document/d/14pZSUZiE1NG-6zjCDnwcarFsnBpqseqlqJCeEjyAzQQ/edit).

## Cómo funciona

1. Desde **Mi árbol**, entrar a Guardianes para elegir **exactamente dos de tres guardianes**, sus posiciones cardinales y un talento por guardián. Todos los héroes y talentos están disponibles. En Armería se elige el equipo; entrenamiento permite probarlo gratis.
2. Defender durante **120 segundos de juego**, en tres fases continuas de 40 segundos. Activar poderes con **1–4** o sus botones: el juego elige un objetivo útil. Cambiar de guardián con **Q/E**, flechas del carrusel o swipe sobre su retrato; el otro guardián sigue atacando.
3. Un anillo tiene cuatro segmentos con vida independiente. Una brecha deja pasar enemigos hacia el cristal desde ese sector; los otros segmentos siguen resistiendo.
4. Ganar si el cristal sigue vivo al terminar el ritual; perder si su vida llega a cero. Reintentar o volver a preparar otra combinación.

**Espacio** pausa/reanuda. El botón de velocidad alterna ×1/×2. Las recargas avanzan con el tiempo de combate y se detienen en pausa.

### Guardianes

| Guardián | Dos poderes | Función |
| --- | --- | --- |
| Vigía | Descarga / Tiro penetrante | Grupos y daño concentrado |
| Tejedor | Raíces / Estallido | Control, interrupción y combinación de poderes |
| Custodio | Amparo / Savia | Anticipar impactos y recuperar vida |

Los talentos cambian efectos concretos: interrumpir, marcar, prolongar control, empujar o mejorar protección/reparación. Los nombres y cifras exactas están en `data/units.json`.

### Amenazas

Brote: presión básica. Corredor: llegada rápida. Demoledor: golpe potente anunciado e interrumpible. Chamán: curación preparada visible. Sus combinaciones y entradas se editan en `data/waves.json`; sus atributos, en `data/enemies.json`.

Hay dos modos: entrenamiento gratuito con todo el equipo disponible, e incursión con equipo adquirido y +15 luz por victoria (30 iniciales). La armería ofrece alternativas de cadencia por 20 luz. El refugio y HUD se componen sobre un mapa continuo, con ficha lateral o inferior según orientación. Toca/clic cerca de un enemigo para lanzar el pulso del árbol; arrastra o usa WASD/flechas para mirar y F/Centrar para volver. No hay gasto para acelerar recargas, reclutamiento, anuncios ni premios diarios. En Mi árbol puede elegirse la prueba sin muros de Carlos, también en incursión (recompensa provisional). [Comparación, crítica y plan 07](docs/ITERACION_07_CARLOS.md). La selección se guarda en `user://lab_profile.json`; el anterior `user://profile.json` se conserva aparte. La pelea no se reanuda al cerrar.

[Cambios, verificación y límites de 08](docs/ITERACION_08_CLARO.md).

## Arquitectura

- `scripts/main.gd`: composición del HUD, navegación y resultado.
- `scripts/refuge_ui.gd`: presentación del refugio, guardianes y armería.
- `scripts/arena_camera.gd`: cámara, arrastre y conversión del clic al mundo.
- `scripts/hero_portrait.gd` y `assets/portraits`: retratos SVG originales, reemplazables.
- `scripts/battle.gd`: simulación a paso fijo, amenazas, poderes, sectores y ritual.
- `scripts/battle_view.gd`: sprites y señales visuales; no decide daño.
- `scripts/profile_store.gd`: persistencia local; el laboratorio usa un archivo separado.
- `data/*.json`: definiciones de contenido. Los comportamientos nuevos requieren código, no duplicar fichas.

La simulación comunica estado, eventos visuales y resultado mediante señales. Los proyectiles normales aplican daño al impactar y siguen identificadores de enemigo, no índices reutilizables.

## Investigación, criterios y límites

[Diseño, investigación y evaluación de la iteración 03](docs/ITERACION_03_COMBATE.md): decisiones, contratos, mejores prácticas de Godot, fuentes primarias y protocolo de prueba con personas. Carlos es codiseñador de gameplay y responsable creativo; ninguna idea del equipo o de un referente se adopta por autoridad.

El balance es una hipótesis de laboratorio. Compilar o simular no demuestra diversión, dificultad adecuada ni que todas las parejas estén equilibradas. La iteración 06 incorpora una vista web móvil con composición vertical y horizontal compacta. Las capturas y el navegador emulado no certifican todos los dispositivos ni sustituyen probar en el teléfono real. El borrador de adaptación queda en `codex/portabilidad-borrador`.

El arte temporal conserva Kenney Tiny Town / Tiny Dungeon (CC0) y Pixelify Sans (OFL). Las referencias Zelda, Sea of Stars y Final Fantasy Tactics Advance son de dirección; no se incorporan sus assets, personajes o música. [Licencias de assets](assets/vendor/README.md).

## Historial y documentación

- [Diseño y cambios de la iteración 06](docs/ITERACION_06_MOBILE.md): vista móvil real, legibilidad, controles y orientación.
- [Diseño de combate de la iteración 05](docs/ITERACION_05_TIMING.md): encuentros, timing y señales.
- [Diseño histórico de la iteración 04](docs/ITERACION_04_HUD.md): carrusel y objetivos automáticos.
- [Registro histórico de la iteración 03](docs/CAMBIOS_03.md).
- [Wyatt Cheng, MDA y tipos de diversión](docs/WYATT_CHENG_Y_TIPOS_DE_DIVERSION.md): investigación aplicada y [catálogo de 53 piezas con estado de revisión](docs/CANDLESAN_CATALOGO.json). [Lectura compartida en Drive](https://docs.google.com/document/d/1iqsmr7M3ATar2SjUkcUe_xYnXcWed-5eDMpYZLtypjo/edit).
- [Distribución y estado de compilaciones](docs/DISTRIBUCION.md).
- [Plan histórico 01](docs/PLAN_PROTOTIPO_01.md) y [referencias históricas 02](docs/REFERENCIAS_Y_MEJORAS_02.md) se preservan. Sus comprobaciones no certifican la iteración 03.
- Los scripts de prueba anteriores reflejan reglas de v2; no se ejecutaron ni actualizaron como parte de este cambio.
