# Mundo Momoi — Iteración 09 · Oleadas en evaluación

Laboratorio de defensa táctica en **Godot 4 / GDScript**. Dos guardianes atacan automáticamente; elegimos el momento de sus cuatro poderes con objetivo automático inteligente para resistir tres oleadas. La iteración 09 está en curso y todavía no se publicó; la demo compartida sigue en 08.

## Jugar y compartir

- [Demo pública temporal (iteración 08)](https://mundo-momoi-demo.tempestsouthern.chatgpt.site): misma URL autorizada para compartir. La iteración 09 aún no está publicada. El estado de publicación se registra en [Distribución](docs/DISTRIBUCION.md).
- Código e historial en este repositorio privado. No se cambia su visibilidad.
- Local: abrir `Jugar.cmd` con el Godot portable configurado, o abrir `project.godot` en Godot 4.7.2.
- [Documento de diseño del equipo](https://docs.google.com/document/d/14pZSUZiE1NG-6zjCDnwcarFsnBpqseqlqJCeEjyAzQQ/edit).

## Cómo funciona

1. Desde **Mi árbol**, entrar a Guardianes para elegir **exactamente dos de tres guardianes**, sus posiciones cardinales y un talento por guardián. Todos los héroes y talentos están disponibles. En Armería se elige el equipo; entrenamiento permite probarlo gratis.
2. Defender **tres oleadas: 24, 36 y 50 enemigos** (110 en total; grupos de 6, 6 y 10). Los ataques normales son automáticos. Activar poderes con **1–4** o sus botones: cada poder elige un objetivo útil automáticamente.
3. El reloj acompaña las fases, pero no concede la victoria al llegar a 120 segundos. El último grupo aparece a los 109; la batalla termina al completar el calendario de entradas y eliminar a todos los enemigos. Si el núcleo llega a cero, se pierde.
4. En el modo Anillo, sus cuatro segmentos tienen vida independiente: una brecha deja pasar enemigos de ese sector hacia el cristal. El modo Árbol sin muros deja el núcleo expuesto.
5. Cambiar de guardián con **Q/E**, flechas del carrusel o swipe sobre su retrato; el compañero sigue atacando. Ganar exige sobrevivir a las tres oleadas y limpiar los últimos refuerzos. Después se puede reintentar o preparar otra combinación.

**Espacio** pausa/reanuda. El botón de velocidad alterna ×1/×2. Las recargas avanzan con el tiempo de combate y se detienen en pausa.

### Guardianes

| Guardián | Dos poderes | Función |
| --- | --- | --- |
| Vigía | Descarga / Tiro penetrante | Grupos y daño concentrado |
| Tejedor | Raíces / Estallido | Control, interrupción y combinación de poderes |
| Paladín | Amparo / Savia | Barrido cuerpo a cuerpo, protección y recuperación |

Los talentos cambian efectos concretos: interrumpir, marcar, prolongar control, empujar o mejorar protección/reparación. Los nombres y cifras exactas están en `data/units.json`.

### Amenazas

Brote: presión básica. Corredor: llegada rápida. Demoledor: golpe potente anunciado e interrumpible. Chamán: curación preparada visible. Sus combinaciones y entradas se editan en `data/waves.json`; sus atributos, en `data/enemies.json`.

Hay dos modos: entrenamiento gratuito con todo el equipo disponible e incursión con equipo adquirido y +15 luz por victoria (30 iniciales). La armería ofrece alternativas de cadencia por 20 luz. En preparación se pueden activar por separado y sin coste los guardianes móviles y los dos brotes defensores; funcionan tanto en Anillo como en Árbol sin muros. Los guardianes se desplazan automáticamente hacia amenazas cercanas, hasta 55 unidades desde su puesto (95 para el Paladín). Los brotes norte y sur disparan solos en su mitad del campo, hasta 220 unidades, por 10 de daño cada 1,8 s.

El refugio y HUD se componen sobre un mapa continuo, con ficha lateral o inferior según orientación. El pulso manual del árbol se conserva: clic o toque cerca de un enemigo vivo para disparar (12 de daño, recarga de 0,65 s); arrastrar o usar WASD/flechas desplaza la cámara y F/Centrar vuelve al árbol. Los poderes de los guardianes siguen eligiendo objetivo automáticamente. No hay gasto para acelerar recargas, reclutamiento, anuncios ni premios diarios. En Mi árbol puede elegirse la prueba sin muros de Carlos, también en incursión (recompensa provisional). [Comparación, crítica y plan 07](docs/ITERACION_07_CARLOS.md). La selección se guarda en `user://lab_profile.json`; el anterior `user://profile.json` se conserva aparte. La pelea no se reanuda al cerrar.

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

- [Iteración 09 — oleadas, apoyos y balance provisional](docs/ITERACION_09_OLEADAS.md): cambios en curso, simulación acotada y preguntas abiertas.
- [Registro histórico de la iteración 08](docs/ITERACION_08_CLARO.md): el claro, el pulso manual y la verificación de la demo publicada. Se conserva sin reescrituras.
- [Diseño y cambios de la iteración 06](docs/ITERACION_06_MOBILE.md): vista móvil real, legibilidad, controles y orientación.
- [Diseño de combate de la iteración 05](docs/ITERACION_05_TIMING.md): encuentros, timing y señales.
- [Diseño histórico de la iteración 04](docs/ITERACION_04_HUD.md): carrusel y objetivos automáticos.
- [Registro histórico de la iteración 03](docs/CAMBIOS_03.md).
- [Wyatt Cheng, MDA y tipos de diversión](docs/WYATT_CHENG_Y_TIPOS_DE_DIVERSION.md): investigación aplicada y [catálogo de 53 piezas con estado de revisión](docs/CANDLESAN_CATALOGO.json). [Lectura compartida en Drive](https://docs.google.com/document/d/1iqsmr7M3ATar2SjUkcUe_xYnXcWed-5eDMpYZLtypjo/edit).
- [Distribución y estado de compilaciones](docs/DISTRIBUCION.md).
- [Plan histórico 01](docs/PLAN_PROTOTIPO_01.md) y [referencias históricas 02](docs/REFERENCIAS_Y_MEJORAS_02.md) se preservan. Sus comprobaciones no certifican la iteración 03.
- Los scripts de prueba anteriores reflejan reglas de v2; no se ejecutaron ni actualizaron como parte de este cambio.
