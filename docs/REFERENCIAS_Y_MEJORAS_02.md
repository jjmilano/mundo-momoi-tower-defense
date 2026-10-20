# Referencias y mejoras — iteración 02

**Fecha:** 20 de octubre de 2026  
**Estado:** iteración implementada y verificada técnicamente el 20 de octubre de 2026; validación con jugadores pendiente. `PLAN_PROTOTIPO_01.md` se conserva como registro histórico.

Este documento separa tres cosas: lo que hace el código de esta iteración, las referencias que pueden orientar diseño y las mejoras que conviene evaluar con el equipo. Ninguna mecánica o estética de otro juego se considera automáticamente parte de Mundo Momoi.

## 1. Qué implementa la iteración actual

La build local tiene un recorrido de hub, equipo, combate, elección entre oleadas y resultado. Es offline y no define todavía una plataforma de publicación.

| Parte | Comportamiento observado en el código/datos |
|---|---|
| Equipo | Se eligen hasta dos guardianes con presupuesto de siete puntos. Vigía cuesta 3; Tejedor y Custodio, 4. Cada guardián puede asignarse a uno de cuatro sectores fijos. |
| Ataque | Ataques automáticos; el sector asignado a cada guardián influye en la prioridad de objetivo. Los poderes ofensivos se dirigen al sector elegido en el combate. |
| Vigía | Ataque automático de un objetivo y poder sectorial de 65 de daño base. |
| Tejedor | Ataque automático de área; poder sectorial de 90 de daño base y ralentización de cuatro segundos. |
| Custodio | Ataque automático de apoyo; habilidad que repara 45 puntos al anillo vivo con más vida faltante o, si no quedan anillos vivos, al cristal. |
| Amenazas | Brote, corredor, bruto y chamán. El chamán cura ocho puntos a aliados cercanos cada dos segundos; no es solo un enemigo con más vida. |
| Arena y oleadas | Tres anillos con 190/240/290 de vida inicial y cristal con 240. Las oleadas tienen 12, 17 y 22 amenazas. La tercera puede entrar desde los cuatro sectores; las entradas y composiciones se presentan durante la intermisión. |
| Intermisión | El combate se detiene para mostrar amenazas/entradas próximas y elegir una bendición gratis. Savia restaura 30 % de la vida máxima de cada anillo vivo y 20 % del cristal; Ramas aumenta 15 % el daño; Viento acelera 15 % la recarga. La siguiente oleada se reanuda sola tras una demora breve. |
| Economía persistente | Perfil local: 30 de luz inicial; 25 para reclutar Custodio; 20 por fortificación, hasta dos niveles y +15 % de vida base por nivel; 5 para acelerar una recarga. Victoria: +20 luz; derrota o abandono: sin premio. |
| Presentación y acceso | La arena carga sprites desde `assets/sprite_catalog.json` y completa el dibujo con formas/equipamiento provisional. Hay efectos sonoros sintetizados, botón para silenciar y opción para reducir movimiento. |

Fuentes locales de estos datos: [`scripts/main.gd`](../scripts/main.gd), [`scripts/battle.gd`](../scripts/battle.gd), [`scripts/battle_view.gd`](../scripts/battle_view.gd), [`scripts/profile_store.gd`](../scripts/profile_store.gd), [`data/units.json`](../data/units.json), [`data/enemies.json`](../data/enemies.json) y [`data/waves.json`](../data/waves.json). Los valores son de prueba; no se presentan como balance final.

## 2. Dirección visual

La referencia recibida del usuario es una aventura 2D vista desde arriba, con *Zelda*, *Sea of Stars* y *Final Fantasy Tactics Advance* como referencias visuales. La lectura que propongo para esta etapa es combinar:

- mundo y terreno con detalle suficiente para sugerir exploración;
- siluetas expresivas y estados de combate fáciles de distinguir;
- una arena que conserve prioridad visual sobre los paneles y las métricas;
- controles y señales que comuniquen sector, acción, impacto y recarga.

Es una interpretación de dirección, no un diseño aprobado. No copiar personajes, mapas, interfaz, sprites, música, nombres ni marcas de esas franquicias. El árbol, el cristal y las criaturas propios requieren el arte y los acuerdos del equipo.

La v2 utiliza perspectiva desde arriba, sprites/tiles temporales, filtrado nearest, sombras, animaciones cortas, partículas, cifras de impacto y shake reducido cuando se activa movimiento mínimo. Los recursos incluidos actualmente son Kenney Tiny Town 1.1 y Tiny Dungeon 1.0, ambos declarados CC0 en sus avisos originales; la tipografía Pixelify Sans se conserva con SIL OFL 1.1. El detalle de origen y licencias está en [`assets/vendor/README.md`](../assets/vendor/README.md). El catálogo visual actual asigna nombres locales a recortes de los atlas; esos nombres no son nombres oficiales de Kenney.

## 3. Referencias de jugabilidad

Estas referencias sirven para encontrar patrones que probar con identidad propia, no para reproducir sus mundos o presentaciones.

| Juego y fuente primaria | Patrón observado | Aplicación posible aquí |
|---|---|---|
| [Thronefall — página de sus desarrolladores en Steam](https://store.steampowered.com/app/2239150/Thronefall/) | Alterna construcción/economía y defensa de oleadas, y permite que el personaje jugador participe en el combate. | La división hub/combate ya existe. Se puede probar, tras la bendición, un control para iniciar la próxima oleada cuando el equipo esté listo; hoy el combate reanuda automáticamente. No hace falta importar el ciclo de día/noche ni el reino medieval. |
| [Kingdom Rush — página oficial](https://www.kingdomrush.com/kingdom-rush) y [guía oficial de Ironhide para Kingdom Rush Battles](https://support.ironhidegames.com/support/solutions/articles/4000223620-kingdom-rush-battles-beginners-guide) | Torres/defensas con funciones diferenciadas; héroes reubicables y poderes cuya recarga hace que el momento de uso importe. | El prototipo ya contrasta precisión, área y protección, con poderes y recargas. En la prueba humana, confirmar si se reconoce el rol de cada guardián y si el cooldown crea una decisión. No añadir deck, PvP ni sistema de héroes de esa franquicia. |
| [Bad North — sitio oficial](https://www.badnorth.com/) | El relieve y la forma del escenario condicionan dónde se posiciona la defensa; el juego describe explícitamente el uso táctico de la forma de cada isla. | Traducirlo a la geometría radial: que los cuatro sectores y la distribución de entradas cambien dónde conviene asignar guardianes. La intermisión actual ya muestra tipos y sectores próximos. No copiar escuadras, islas, estética ni estructura roguelite. |
| [Dome Keeper — página oficial en Steam](https://store.steampowered.com/app/1637320/Dome_Keeper/) | La preparación para la oleada compite con otra actividad productiva: explorar y extraer recursos antes de volver a defender. | La bendición entre oleadas ya ensaya una elección de inversión sencilla. Una segunda actividad como minería partiría el foco del prototipo y no la propongo para esta iteración. |

## 4. Proyectos Godot y límites de reutilización

Las licencias siguientes son las que declaran las fuentes revisadas. Código, assets, addons y tipografías deben tratarse como elementos separados.

| Fuente | Licencia declarada | Uso recomendado como referencia |
|---|---|---|
| [Quiver — Outpost Assault](https://github.com/quiver-dev/tower-defense-tutorial), [README](https://github.com/quiver-dev/tower-defense-tutorial/blob/main/README.md) | [`LICENSE.txt`](https://github.com/quiver-dev/tower-defense-tutorial/blob/main/LICENSE.txt): MIT para el código. [`LICENSE_ASSETS.txt`](https://github.com/quiver-dev/tower-defense-tutorial/blob/main/LICENSE_ASSETS.txt): CC BY 4.0 para el arte. | Referencia de organización Godot para escenas, señales, enemigos, pathfinding, HUD y economía. El crédito/atribución de assets está sujeto a la licencia CC BY declarada. El proyecto acompaña un tutorial Godot 4 de 2023: adaptar su estructura, no asumir que sirve sin inspección. No se incorporó a este workspace. |
| [GuaraProductions — towerdefensegodot](https://github.com/GuaraProductions/towerdefensegodot), [README](https://github.com/GuaraProductions/towerdefensegodot/blob/main/README.md) | [`LICENSE`](https://github.com/GuaraProductions/towerdefensegodot/blob/main/LICENSE): MIT para el repositorio. [`assets/License.txt`](https://github.com/GuaraProductions/towerdefensegodot/blob/main/assets/License.txt) documenta CC0 para los emotes de Kenney. | Referencia de waves, selección/mejora de torres, escenas y menús. La licencia CC0 encontrada solo corresponde a los emotes; no reutilizar el resto de sus assets sin identificar su procedencia y términos. No se incorporó a este workspace. |
| [Kenney — Tower Defense (Top-Down)](https://kenney.nl/assets/tower-defense-top-down) | La página oficial declara CC0 para ese paquete 2D. | Candidato opcional para futuras pruebas gráficas. No forma parte de los assets actuales; estos son Tiny Town y Tiny Dungeon, detallados en [`assets/vendor/README.md`](../assets/vendor/README.md). |

La referencia visual o funcional de un juego comercial no otorga permiso para reutilizar su contenido. La investigación no descargó, ejecutó ni incorporó proyectos externos. Este documento no reemplaza la revisión de archivos de licencia concretos si se decide traer contenido al proyecto.

## 5. Mejoras posibles, por orden de aprendizaje

No están implementadas en esta iteración salvo donde se indica expresamente.

1. **Validar lectura del combate:** observar si los tres integrantes entienden qué anillo está recibiendo daño, cuántas amenazas quedan por sector y por qué un poder está listo o recargando. La UI y las cifras ya están; primero comprobar si se leen con naturalidad.
2. **Validar asignación y composición:** en una nueva incursión, confirmar si asignar cada guardián a un sector y ver la siguiente composición/entrada cambia de verdad las decisiones. Si no, mejorar el énfasis visual de entradas, sector seleccionado o siluetas; no agregar más contadores por defecto.
3. **Evaluar el ritmo entre oleadas:** comprobar si la elección entre Savia, Ramas y Viento resulta distinta según el estado de defensas y la oleada próxima. Solo si la pausa y la demora automática no dan suficiente control, probar un botón «Empezar oleada» como hipótesis separada.
4. **Integrar arte propio en etapas:** reemplazar primero árbol/cristal y luego guardianes/amenazas con assets aprobados por Carlos. Mantener separadas la escala visual y las reglas de alcance, vida y colisión. Registrar la fuente y licencia de cada recurso temporal que quede.
5. **Revisar presentación por separado del balance:** animaciones y feedback actual son provisionales; decidir si ritmo, contraste o lectura necesitan cambios a partir de observación. Mantener las opciones de silenciar y reducir movimiento.

Fuera del siguiente corte por ahora: loot aleatorio, XP y rarezas, generación procedural, exploración libre, colocación dinámica, minería, monetización, multijugador y distribución móvil/web. Cada tema requiere una decisión de producto o una necesidad observada; no se deduce de los juegos comparados.

## 6. Estado de validación

La iteración actual pasó 110 comprobaciones automatizadas y el recorrido se capturó con render real de Godot: hub, combate, bendición y resultado. Las capturas finales se revisaron visualmente. El log final no presenta errores ni advertencias de cierre; la suite espera al mezclador de audio antes de salir para liberar las reproducciones detenidas. Evidencia: `artifacts/qa-v2-headless.txt` y PNG de `artifacts/`. El log verbose anterior conserva un aviso de audio de una ejecución previa, ya corregido en el cierre de la suite. En tres semillas sin gastar luz, el uso automático de poderes logró tres victorias con cristal al 100 %; sin poderes hubo dos victorias con 33–36 % y una derrota. Es una muestra técnica pequeña: la primera dificultad es permisiva y aún falta probar diversión, comprensión y dificultad con personas. Las cifras o resultados anotados en [`PLAN_PROTOTIPO_01.md`](PLAN_PROTOTIPO_01.md) describen la iteración anterior; no son evidencia de que la v2 haya pasado las mismas comprobaciones ni de que su balance sea adecuado para jugadores.

