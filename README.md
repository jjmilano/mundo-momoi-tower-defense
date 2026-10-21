# Mundo Momoi — Iteración 10 · Guardia y movimiento

Laboratorio de defensa táctica en Godot 4 / GDScript. La iteración 10 está en desarrollo y todavía no se publicó. La demo pública sigue correspondiendo a la iteración 09; esta ronda ajusta el combate, el refugio, el HUD y la presentación del bosque.

## Jugar y compartir

- [Demo pública temporal (iteración 09)](https://mundo-momoi-demo.tempestsouthern.chatgpt.site): misma URL autorizada para compartir. El estado de publicación se registra en [Distribución](docs/DISTRIBUCION.md).
- Código e historial en este repositorio privado. No se cambia su visibilidad.
- Local: abrir `Jugar.cmd` con el Godot portable configurado, o abrir `project.godot` en Godot 4.7.2.
- [Documento de diseño del equipo](https://docs.google.com/document/d/14pZSUZiE1NG-6zjCDnwcarFsnBpqseqlqJCeEjyAzQQ/edit).

## Cómo funciona

1. Desde **Mi árbol**, entrar a Guardianes para elegir exactamente dos de tres guardianes, sus posiciones y un talento por guardián. En Armería se elige el equipo; entrenamiento permite probarlo gratis.
2. Defender tres fases de **18, 26 y 36 enemigos** (80 en total, repartidos en 4, 5 y 6 grupos). Los ataques normales son automáticos. Activar poderes con 1–4 o sus botones: cada poder escoge un objetivo automáticamente.
3. La última entrada llega 31 segundos después del comienzo de la tercera fase. El reloj no otorga la victoria por sí solo: hay que consumir el calendario y eliminar a todos los enemigos. Si el núcleo llega a cero, se pierde.
4. En el modo Anillo, los cuatro segmentos tienen vida independiente: una brecha deja pasar enemigos de ese sector hacia el cristal. El modo Árbol sin muros deja el núcleo expuesto.
5. Cambiar de guardián con Q/E, flechas del carrusel o swipe sobre su retrato; el compañero sigue atacando. Después se puede reintentar o preparar otra combinación.

**Espacio** pausa/reanuda. El botón de velocidad alterna ×1/×2. Las recargas avanzan con el tiempo de combate y se detienen en pausa.

### Guardianes

| Guardián | Poderes | Función |
| --- | --- | --- |
| Vigía | Descarga / Tiro penetrante | Precisión y daño concentrado |
| Tejedor | Raíces / Estallido | Área, control e interrupción |
| Paladín | Amparo / Savia | Melee frontal, protección y recuperación |

El Paladín puede retener hasta dos enemigos con 120 de guardia; al agotarla, se retira seis segundos. Sus básicos golpean hasta tres objetivos en un arco frontal. Los poderes conservan la selección automática de objetivos. Los talentos cambian efectos concretos; los detalles y cifras vigentes están en `data/units.json`.

### Amenazas y apoyos

Brote: presión básica. Corredor: llegada rápida. Demoledor: golpe potente anunciado e interrumpible. Chamán: curación preparada visible. Sus entradas están en `data/waves.json` y sus atributos en `data/enemies.json`.

En preparación se pueden activar por separado y sin coste los guardianes móviles y dos brotes defensores; funcionan en Anillo y Árbol sin muros. Los guardianes avanzan hasta 145 unidades de mundo por segundo: 100 de leash para Vigía y Tejedor, 155 para el Paladín, que mantiene su distancia de combate según rol. Cada brote norte o sur ataca a un objetivo válido de su semiplano dentro de 220 unidades, por 10 de daño cada 1,8 segundos.

El pulso manual del árbol hace 16 de daño, tiene una recarga de 1,8 segundos, empuja y puede interrumpir. No cambia el objetivo automático de los poderes. El refugio presenta Guardianes y Armería en tarjetas con métricas comparables y detalles plegables. En móvil, el HUD de combate reserva menos alto de pantalla; los shaders de bosque y árbol incluyen una opción de movimiento reducido. La importación local y una captura de shaders con GLES3/NVIDIA salieron sin errores; sigue pendiente la recaptura final del refugio móvil y comprobar la experiencia en dispositivos reales.

No hay gasto para acelerar recargas, reclutamiento, anuncios ni premios diarios. En Mi árbol puede elegirse la prueba sin muros de Carlos, también en incursión (recompensa provisional). [Comparación, crítica y plan 07](docs/ITERACION_07_CARLOS.md). La selección se guarda en `user://lab_profile.json`; el anterior `user://profile.json` se conserva aparte. La pelea no se reanuda al cerrar.

[Cambios, verificación y límites de 10](docs/ITERACION_10_GUARDIA.md). La ronda anterior queda registrada en [Iteración 09 — oleadas, apoyos y balance](docs/ITERACION_09_OLEADAS.md), sin reescritura.

## Arquitectura

- `scripts/main.gd`: composición del HUD, navegación y resultado.
- `scripts/refuge_ui.gd`: presentación del refugio, guardianes y armería.
- `scripts/arena_camera.gd`: cámara, arrastre y conversión del clic al mundo.
- `scripts/hero_portrait.gd` y `assets/portraits`: retratos SVG originales, reemplazables.
- `scripts/battle.gd`: simulación a paso fijo, amenazas, poderes, sectores y ritual.
- `scripts/battle_view.gd`: sprites, shaders y señales visuales; no decide daño.
- `assets/shaders`: luz del bosque y respuesta visual del árbol, acotadas a sprites del mundo.
- `scripts/profile_store.gd`: persistencia local; el laboratorio usa un archivo separado.
- `data/*.json`: definiciones de contenido. Los comportamientos nuevos requieren código, no duplicar fichas.

La simulación comunica estado, eventos visuales y resultado mediante señales. Los proyectiles normales aplican daño al impactar y siguen identificadores de enemigo, no índices reutilizables.

## Investigación, criterios y límites

[Diseño, investigación y evaluación de la iteración 03](docs/ITERACION_03_COMBATE.md): decisiones, contratos, mejores prácticas de Godot, fuentes primarias y protocolo de prueba con personas. Carlos es codiseñador de gameplay y responsable creativo; ninguna idea del equipo o de un referente se adopta por autoridad.

El balance es una hipótesis de laboratorio. Compilar o simular no demuestra diversión, dificultad adecuada ni que todas las parejas estén equilibradas. La iteración 06 registró una vista web móvil con composición vertical y horizontal compacta; las capturas emuladas no certifican todos los dispositivos ni sustituyen probar en un teléfono real. El borrador de adaptación queda en `codex/portabilidad-borrador`.

El arte temporal conserva Kenney Tiny Town / Tiny Dungeon (CC0) y Pixelify Sans (OFL). Las referencias Zelda, Sea of Stars y Final Fantasy Tactics Advance son de dirección; no se incorporan sus assets, personajes o música. [Licencias de assets](assets/vendor/README.md).

## Historial y documentación

- [Iteración 10 — guardia, movimiento y presentación](docs/ITERACION_10_GUARDIA.md): cambios en curso, corrida automatizada acotada y validaciones pendientes.
- [Iteración 09 — oleadas, apoyos y balance provisional](docs/ITERACION_09_OLEADAS.md): registro histórico publicado; el balance de esa ronda quedó en evaluación.
- [Registro histórico de la iteración 08](docs/ITERACION_08_CLARO.md): el claro, el pulso manual y la verificación de la demo publicada. Se conserva sin reescrituras.
- [Diseño y cambios de la iteración 06](docs/ITERACION_06_MOBILE.md): vista móvil, legibilidad, controles y orientación.
- [Diseño de combate de la iteración 05](docs/ITERACION_05_TIMING.md): encuentros, timing y señales.
- [Diseño histórico de la iteración 04](docs/ITERACION_04_HUD.md): carrusel y objetivos automáticos.
- [Registro histórico de la iteración 03](docs/CAMBIOS_03.md).
- [Wyatt Cheng, MDA y tipos de diversión](docs/WYATT_CHENG_Y_TIPOS_DE_DIVERSION.md): investigación aplicada y [catálogo de 53 piezas con estado de revisión](docs/CANDLESAN_CATALOGO.json). [Lectura compartida en Drive](https://docs.google.com/document/d/1iqsmr7M3ATar2SjUkcUe_xYnXcWed-5eDMpYZLtypjo/edit).
- [Distribución y estado de compilaciones](docs/DISTRIBUCION.md).
- [Plan histórico 01](docs/PLAN_PROTOTIPO_01.md) y [referencias históricas 02](docs/REFERENCIAS_Y_MEJORAS_02.md) se preservan. Sus comprobaciones no certifican la iteración 03.
- Los scripts de prueba anteriores reflejan reglas de v2; no se ejecutaron ni actualizaron como parte de esta ronda.
