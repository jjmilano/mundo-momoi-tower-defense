# Mundo Momoi — Defensa activa

Defensa de un árbol fijo en Godot 4 / GDScript: apuntado manual, cadencia automática, selección de guardián durante la pelea y mejoras por partida. [Dirección vigente](docs/ITERACION_15_DIRECCION.md) · [Investigación del referente](docs/RESEARCH_15_KING_DIES_RICH.md). La entrega 14 queda documentada como antecedente.

## Plan vigente de reemplazo

El trabajo local sigue el [Plan maestro 16](docs/PLAN_MAESTRO_16_REEMPLAZO.md) y su [anexo de combate y progresión](docs/PLAN_16_COMBATE_PROGRESION.md). La implementación ya incluye un flujo Defender, HUD renovado y progresión persistente; el [estado de implementación](docs/ESTADO_IMPLEMENTACION_16.md) distingue lo probado y lo pendiente. La demo pública sigue en la versión anterior: no refleja automáticamente los cambios del repositorio.

El [seguimiento 17](docs/SEGUIMIENTO_17_DEEPSEEK.md) registra la armería en cuadrícula, señales de ataque y correcciones del jefe. La [iteración 18](docs/ITERACION_18_DECISION.md) conecta Amparo con un barrido de rechazo y cubre la ruta de poderes del HUD; su [cierre técnico](docs/CIERRE_PALADIN_18.md) distingue implementación, pruebas y pendientes humanos.

La [iteración 19](docs/ESTADO_IMPLEMENTACION_19.md) mejora el resultado: daño efectivo por amenaza, último golpe, premio breve y acciones visibles antes de los detalles plegables de build y recompensa. No modifica el balance ni publica automáticamente la demo.

Las [iteraciones 23 y 24](docs/ITERACION_23_KDR_INDEX.md) aplicaron la investigación de King Dies Rich al juego local: escalado por capítulos y élites con presión medida (tres guardianes pasivos ya no ganan), presupuesto por rol y telemetría, ítems con rarezas/niveles y loot determinista, afinidades con dominio a 6 piezas, dificultad Calma/Marcha/Asedio, kits guardados, botín en el resultado con acceso a la chatarra segura, [i18n ES/EN](docs/ITERACION_23_KDR_I18N.md), [ritmo de combate](docs/ITERACION_24_PACING.md), [UX móvil y accesibilidad](docs/ITERACION_24_UX.md) y [export limpio con runner de verificación](docs/ITERACION_24_RELEASE.md). Tests: 38 suites headless (1.811 checks) y 3 suites nativas en verde; el índice de la entrega está en [ITERACION_24_INDEX](docs/ITERACION_24_INDEX.md). La demo pública sigue en corte22; estos cambios están en `main` y en builds locales.

La [iteración 25](docs/ITERACION_25_INDEX.md) es el corte de mejora continua sobre `main` `4bc2d6e`:
higiene de `.import`, paquete de publicación verificado en `exports/iter25-release/` (sin publicar),
QA web ampliada a 320×568 y 844×393 con teclado y recarga, gate de performance con 5 pasadas,
i18n del texto dibujado del combate y pulido del refugio en 320 y 1440. La demo pública sigue en
corte22; guía de subida y rollback en [ITERACION_25_PUBLICACION](docs/ITERACION_25_PUBLICACION.md).

La [iteración 26](docs/ITERACION_26_INDEX.md) es el corte de profundidad y accesibilidad sobre
`main` `ed81cc1`: crítico elegible con contrato aditivo, progresión de incursión hasta nivel 12,
guía de 3 pasos en la primera defensa y ajuste de alto contraste para telegrafías y avisos.
Cierre verificado con 42 suites headless (2.096 checks), 3 suites nativas y smoke web ES/EN en
393×844 y 320×568; paquete local verificado en `exports/iter26/` (sin publicar). La demo pública
sigue en corte22.

La [iteración 27](docs/ITERACION_27_INDEX.md) agrega el historial visible de las últimas diez
defensas dentro del Códice (resultado, capítulo alcanzado, tiempo y luz), guardado de forma aditiva
en el perfil con migración de partidas anteriores y textos ES/EN. Cierre verificado con 43 suites
headless (2.142 checks) y 3 suites nativas; paquete y build en `exports/iter27/`.

La base de conocimiento completa que originó estas iteraciones (King Dies Rich 1.8.0: nativo,
combate, escuelas, loot, economía, UI, assets y aplicación a Momoi) queda integrada en el
repositorio en [docs/research/kdr-1.8.0](docs/research/kdr-1.8.0/README.md), con evidencia
`archivo:línea`, etiquetas de certeza y las correcciones sobre las investigaciones anteriores.
La integración de ese paquete (procedencia, verificación de hashes y limpieza del repositorio) está
documentada en [ITERACION_28_MERGE](docs/ITERACION_28_MERGE.md). El espacio de trabajo completo de
la investigación (~1,25 GB, con APK, bundle y logs) vive ahora dentro del proyecto en
`kdr-workspace/`, ignorado por git, conservando su ruta original como junction para que los chats
de DSH sigan accesibles: ver [KDR_WORKSPACE](docs/research/KDR_WORKSPACE.md).

## Jugar y compartir

- [Alpha en itch.io](https://jjmilano.itch.io/mundo-momoi): juego web y descarga Windows, corte22 con refugio visual, inventario ilustrado, mercado y chatarra segura. [Publicación y límites](docs/PUBLICACION_22_ITCH.md) · [Prueba para el equipo](docs/PRUEBA_22_EQUIPO.md). La [demo histórica de Sites](https://mundo-momoi-demo.tempestsouthern.chatgpt.site) conserva la entrega15.
- Código privado; abrir `project.godot` en Godot 4.7.2 o usar `Jugar.cmd` para la fuente local. Las rutas y el manifiesto del último build están en [Distribución](docs/DISTRIBUCION.md); no es una distribución final certificada.
- Corte22 revisado: nuevo refugio sobre el combate20 de foco circular, guardianes automáticos y selección para poderes. Ejecutable en `exports/v22-reviewed-20261102/windows/MundoMomoi.exe`. [Revisión22](docs/REVISION_22_COORDINACION.md) · [Investigación de menús KDR](docs/RESEARCH_21_KDR_MENUS.md).
- [Documento del equipo](https://docs.google.com/document/d/14pZSUZiE1NG-6zjCDnwcarFsnBpqseqlqJCeEjyAzQQ/edit).

## Cómo jugar a la defensa activa

Estas instrucciones describen el corte20 local y publicado en itch.

1. En Guardianes prepara dos o tres integrantes; en Equipo puedes comparar piezas, gemas y mejoras. Elige un santuario desbloqueado desde Árbol.
2. Pulsa **Defender**. El árbol permanece fijo y el encuentro piloto dura aproximadamente tres minutos, con un jefe al final.
3. Toca o arrastra en la arena para apuntar el foco circular del árbol; ataca con su cadencia cuando hay blancos dentro. Los guardianes hacen sus básicos automáticamente. Selecciona uno tocando el modelo, retrato, swipe sobre el roster o Q/E para usar sus poderes con botones o1/2. R activa la emergencia del árbol y espacio abre la pausa.
4. Las bajas dan XP compartida. Al subir de nivel, el combate se pausa para elegir una mejora u omitirla; puedes consultar la build en pausa. Las evoluciones aparecen como opciones cuando se cumple su combinación.
5. Derrota al jefe antes de que caiga el árbol. La recompensa se guarda también al perder; desde el refugio puedes preparar la siguiente defensa.

El balance es provisional. Las exportaciones no acreditan diversión ni compatibilidad con todos los dispositivos.

### Referencia histórica: iteración 12.2 y modo estático

Las descripciones siguientes registran el modo legado y su contenido. El entrenamiento histórico 13 usa `data/scenarios/iteration_13.json`; las expediciones y perfiles anteriores conservan el calendario `data/waves.json`. [Detalle de la iteración 12](docs/ITERACION_12.md).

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

- [Corte 31/10/2026 — seguridad del guardado y lectura del apuntado](docs/CORTE_20261031_OPENCODE.md): correcciones verificadas por código, capturas en cuatro tamaños y pendientes humanos.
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
