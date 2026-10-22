# Mundo Momoi — Iteración 13

Laboratorio de defensa táctica en Godot 4 / GDScript. La iteración 13 prueba un escuadrón que se desplaza automáticamente alrededor de puestos asignados: el jugador decide cuándo activar la firma de cada guardián. [Cambios, evidencia y límites](docs/ITERACION_13.md) · [Plan de diseño](docs/PLAN_MAESTRO_13_ESCUADRON.md) · [Preguntas para Carlos](docs/PREGUNTAS_CARLOS_11.md).

## Jugar y compartir

- [Demo pública temporal](https://mundo-momoi-demo.tempestsouthern.chatgpt.site): misma URL autorizada para compartir. El estado exacto de publicación se registra en [Distribución](docs/DISTRIBUCION.md).
- Código e historial en este repositorio privado. No se cambia su visibilidad.
- Local: abrir `Jugar.cmd` con el Godot portable configurado, o abrir `project.godot` en Godot 4.7.2.
- [Documento de diseño del equipo](https://docs.google.com/document/d/14pZSUZiE1NG-6zjCDnwcarFsnBpqseqlqJCeEjyAzQQ/edit).

## Cómo funciona

1. Desde **Mi árbol**, entrar a Guardianes para elegir dos guardianes y asignarles puestos. En Armería se elige el equipo; Entrenar permite probar gratis la defensa de Puestos.
2. El entrenamiento nuevo presenta tres oleadas y 52 enemigos desde dos frentes. Los guardianes adquieren blancos, se mueven cerca de su puesto, atacan y regresan por sí solos. Cada retrato activa directamente su firma; el objetivo se selecciona automáticamente. Los brotes atacan solos y el árbol conserva una emergencia separada.
3. El reloj no otorga la victoria por sí solo: hay que eliminar a todos los enemigos. Si el núcleo llega a cero, se pierde. El botín entre oleadas se asigna u omite antes de continuar.
4. En el modo Anillo, los cuatro segmentos tienen vida independiente: una brecha deja pasar enemigos de ese sector hacia el cristal. El modo Árbol sin muros deja el núcleo expuesto.
5. Los perfiles anteriores conservan el modo estático y el calendario 12.2. El laboratorio de 4 y 6 guardianes comprueba contratos y disposición de la interfaz; la partida normal todavía usa dos.

**Espacio** pausa/reanuda. El botón de velocidad alterna ×1/×2. Las recargas avanzan con el tiempo de combate y se detienen en pausa.

### Referencia histórica: iteración 12.2 y modo estático

Las descripciones siguientes registran el modo legado y su contenido. El entrenamiento nuevo de Puestos usa `data/scenarios/iteration_13.json`; las expediciones y perfiles anteriores conservan el calendario `data/waves.json`. [Detalle de la iteración 12](docs/ITERACION_12.md).

### Guardianes

| Guardián | Poderes | Función |
| --- | --- | --- |
| Vigía | Descarga / Tiro penetrante | Precisión y daño concentrado |
| Tejedor | Raíces / Estallido | Área, control e interrupción |
| Paladín | Amparo / Savia | Melee frontal, protección y recuperación |

El Paladín puede retener hasta dos enemigos con 120 de guardia; al agotarla, recupera seis segundos en el mismo puesto. Sus básicos golpean hasta tres objetivos en un arco frontal. Amparo reduce el daño si se activa antes; durante los últimos 0,8 s de la carga de un Demoledor, cancela el golpe y lo expone 2,5 s. Los poderes conservan la selección automática de objetivos. Los talentos cambian efectos concretos; los detalles y cifras vigentes están en `data/units.json`.

### Amenazas y apoyos

Brote: presión básica. Corredor: llegada rápida. Demoledor: golpe anunciado, interrumpible y expuesto tras una interrupción. Chamán: curación preparada visible e interrumpible. El HUD muestra una sola amenaza prioritaria en una línea breve, y el campo marca inicio y resolución de ataques. Sus entradas están en `data/waves.json` y sus atributos en `data/enemies.json`.

Los guardianes permanecen en dos puestos dentro del árbol con animaciones idle. El Paladín retiene hasta dos enemigos cercanos al núcleo; al agotarse su guardia se recupera durante seis segundos sin desplazarse. Los dos brotes Norte/Sur ocupan espacios independientes: Espino inflige daño y Escarcha ralentiza; se pueden dejar vacíos y son gratuitos en el prototipo.

El árbol tiene una emergencia mediante botón propio o R: una carga inicial y otra al limpiar la segunda oleada; máximo dos usos, 45 s de recarga. Empuja y aturde en 360 grados, con daño moderado. Arrastrar el mapa no consume cargas. Al limpiar las dos primeras oleadas aparece botín temporal asignable a un héroe o brote. Victoria: 15 luz; derrota: 2 por oleada realmente completada; entrenamiento y abandono no recompensan. Los valores siguen siendo provisionales.

El refugio presenta Guardianes y Armería con métricas comparables. El HUD mantiene composición vertical y horizontal, shaders acotados al mundo y movimiento reducido. La comparación de guardianes móviles queda en una rama de comportamiento local mediante `--mobile-lab`, fuera del menú público.

No hay gasto para acelerar recargas, reclutamiento, anuncios ni premios diarios. En Mi árbol puede elegirse la prueba sin muros de Carlos, también en incursión (recompensa provisional). [Comparación, crítica y plan 07](docs/ITERACION_07_CARLOS.md). La selección se guarda en `user://lab_profile.json`; el anterior `user://profile.json` se conserva aparte. La pelea no se reanuda al cerrar.

[Cambios, verificación y límites de 10](docs/ITERACION_10_GUARDIA.md). La ronda anterior queda registrada en [Iteración 09 — oleadas, apoyos y balance](docs/ITERACION_09_OLEADAS.md), sin reescritura.

## Arquitectura

- `scripts/main.gd`: composición del HUD, navegación y resultado.
- `scripts/refuge_ui.gd`: presentación del refugio, guardianes y armería.
- `scripts/arena_camera.gd`: cámara, arrastre y navegación sin gastar la emergencia.
- `scripts/hero_portrait.gd` y `assets/portraits`: retratos SVG originales, reemplazables.
- `scripts/battle.gd`: simulación a paso fijo, amenazas, poderes, sectores y ritual.
- `scripts/battle_view.gd`: sprites, shaders y señales visuales; no decide daño.
- `assets/shaders`: luz del bosque y respuesta visual del árbol, acotadas a sprites del mundo.
- `scripts/profile_store.gd`: progreso local y registros versionados en `user://combat_logs/`; cada partida guarda semilla, contenido, equipo, eventos y métricas sin datos personales ni red.
- `data/*.json`: definiciones de contenido. Los comportamientos nuevos requieren código, no duplicar fichas.

La simulación comunica estado, eventos visuales y resultado mediante señales. Los proyectiles normales aplican daño al impactar y siguen identificadores de enemigo, no índices reutilizables.

## Investigación, criterios y límites

[Diseño, investigación y evaluación de la iteración 03](docs/ITERACION_03_COMBATE.md): decisiones, contratos, mejores prácticas de Godot, fuentes primarias y protocolo de prueba con personas. Carlos es codiseñador de gameplay y responsable creativo; ninguna idea del equipo o de un referente se adopta por autoridad.

El balance es una hipótesis de laboratorio. Compilar o simular no demuestra diversión, dificultad adecuada ni que todas las parejas estén equilibradas. La iteración 06 registró una vista web móvil con composición vertical y horizontal compacta; las capturas emuladas no certifican todos los dispositivos ni sustituyen probar en un teléfono real. El borrador de adaptación queda en `codex/portabilidad-borrador`.

El arte temporal conserva Kenney Tiny Town / Tiny Dungeon (CC0) y Pixelify Sans (OFL). Las referencias Zelda, Sea of Stars y Final Fantasy Tactics Advance son de dirección; no se incorporan sus assets, personajes o música. [Licencias de assets](assets/vendor/README.md).

## Historial y documentación

- [Iteración 12 — señales y respuestas de combate](docs/ITERACION_12.md): código, comparación diagnóstica, capturas y límites.
- [Iteración 11 — guardianes, botín y progresión](docs/ITERACION_11.md): registro histórico; la publicación posterior está aclarada al final; [preguntas abiertas para Carlos](docs/PREGUNTAS_CARLOS_11.md).
- [Iteración 10 — guardia, movimiento y presentación](docs/ITERACION_10_GUARDIA.md): versión publicada, con balance automatizado y límites de evidencia.
- [Iteración 09 — oleadas, apoyos y balance provisional](docs/ITERACION_09_OLEADAS.md): registro histórico publicado; el balance de esa ronda quedó en evaluación.
- [Registro histórico de la iteración 08](docs/ITERACION_08_CLARO.md): el claro, el pulso manual y la verificación de la demo publicada. Se conserva sin reescrituras.
- [Diseño y cambios de la iteración 06](docs/ITERACION_06_MOBILE.md): vista móvil, legibilidad, controles y orientación.
- [Diseño de combate de la iteración 05](docs/ITERACION_05_TIMING.md): encuentros, timing y señales.
- [Diseño histórico de la iteración 04](docs/ITERACION_04_HUD.md): carrusel y objetivos automáticos.
- [Registro histórico de la iteración 03](docs/CAMBIOS_03.md).
- [Wyatt Cheng, MDA y tipos de diversión](docs/WYATT_CHENG_Y_TIPOS_DE_DIVERSION.md): investigación aplicada y [catálogo de 53 piezas con estado de revisión](docs/CANDLESAN_CATALOGO.json). [Lectura compartida en Drive](https://docs.google.com/document/d/1iqsmr7M3ATar2SjUkcUe_xYnXcWed-5eDMpYZLtypjo/edit).
- [Distribución y estado de compilaciones](docs/DISTRIBUCION.md).
- [Plan histórico 01](docs/PLAN_PROTOTIPO_01.md) y [referencias históricas 02](docs/REFERENCIAS_Y_MEJORAS_02.md) se preservan. Sus comprobaciones no certifican la iteración 03.
- La suite enfocada de Iteración 12 registra 50/50 comprobaciones; `tests/headless_checks.gd` conserva aserciones incompatibles con la API vigente y sus 21 fallos están anotados en [la entrega](docs/ITERACION_12.md).
