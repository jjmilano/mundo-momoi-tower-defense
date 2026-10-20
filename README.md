# Mundo Momoi — Laboratorio 01 · iteración 02

Prototipo de defensa táctica en Godot 4 y GDScript. Esta iteración desarrolla el recorrido hub → equipo → combate → decisión entre oleadas → resultado, con un árbol central protegido por tres anillos. Exportaciones para navegador y Windows; la plataforma comercial final sigue abierta.

![Prototipo 02](docs/images/prototipo-02.png)

## Compartir y descargar

- Código e historial: este repositorio **privado**.
- Demo temporal pública: [Jugar online en Sites](https://mundo-momoi-demo.tempestsouthern.chatgpt.site). Acceso mediante enlace, sin instalar Godot. Prioridad de controles: PC; móvil todavía no validado.
- Paquetes web y Windows: [Releases](https://github.com/jjmilano/mundo-momoi-tower-defense/releases), accesibles a quienes tengan acceso al repositorio.
- Publicación en itch.io: pendiente de iniciar sesión y configurar acceso restringido; todavía no hay enlace jugable alojado allí.
- [Distribución y exportaciones](docs/DISTRIBUCION.md).

## Recorrido actual

1. En el claro, elegir hasta dos guardianes con un presupuesto de siete puntos y asignar a cada uno un sector fijo.
2. Enfrentar tres oleadas en una arena vista desde arriba. Los ataques normales son automáticos; el jugador elige un sector, activa poderes y administra las recargas.
3. Entre oleadas, revisar los tipos y sectores de entrada previstos y elegir una bendición gratuita, válida solo para esa incursión. Después la siguiente oleada se reanuda automáticamente.
4. Las amenazas rompen primero el anillo exterior, luego el medio y el interior, y finalmente atacan el cristal. La victoria llega al eliminar a todas las amenazas de la tercera oleada; si el cristal pierde toda su vida, la incursión termina en derrota.
5. Volver al hub. Una victoria entrega veinte unidades de luz; derrota o abandono no otorgan premio.

### Guardianes

- **Vigía**: ataque automático de precisión y descarga sobre el sector elegido.
- **Tejedor**: ataque automático de área; su poder golpea el sector elegido y ralentiza a las amenazas.
- **Custodio**: reclutable por 25 de luz; repara 45 puntos al anillo vivo más dañado o, si ya no hay anillos vivos, al cristal.

El Vigía cuesta tres puntos; Tejedor y Custodio, cuatro. La luz inicial de prueba es 30. Reclutar al Custodio cuesta 25; cada fortificación cuesta 20 y aumenta en 15 % la vida base del árbol y los anillos, hasta dos niveles. Las habilidades recargan solas. Acelerar una recarga cuesta cinco de luz y es opcional para ganar.

Entre oleadas se elige una bendición: **Ramas afiladas** aumenta 15 % el daño; **Viento favorable** reduce 15 % los tiempos de recarga; **Savia nueva** restaura 30 % de la vida máxima de cada anillo vivo y 20 % del cristal. Las bendiciones no se guardan entre incursiones.

## Controles

- **Flechas** o clic en la arena: elegir sector.
- **1 / 2** o botones de poder: activar la habilidad de cada guardián.
- **Espacio** o botón: pausar/reanudar.
- Botón de velocidad: alternar entre ×1 y ×2.

El hub permite asignar sectores fijos a los guardianes y muestra el equipo, la luz, victorias e incursiones. La formación y las compras se guardan localmente en `user://profile.json`; la pelea en curso no se puede reanudar después de cerrar.

## Dirección visual y licencias

La dirección de esta iteración es **2D desde arriba**, con una arena boscosa legible. Como referencias de dirección —no de assets— el usuario señaló *Zelda*, *Sea of Stars* y *Final Fantasy Tactics Advance*. El arte actual es temporal: usa recortes de Kenney Tiny Town y Tiny Dungeon (CC0) y una tipografía Pixelify Sans (SIL OFL 1.1), conservados con sus licencias en [`assets/vendor/README.md`](assets/vendor/README.md). También se puede sustituir por gráficos dibujados por código. Ningún arte, personaje, música, interfaz ni marca de esas franquicias se incorpora al proyecto.

La guía de fuentes externas y licencias de assets está en [`docs/REFERENCIAS_Y_MEJORAS_02.md`](docs/REFERENCIAS_Y_MEJORAS_02.md). Los números, personajes de prueba y economía son parámetros de prototipo, no balance o precios finales.

## Estructura

```text
project.godot / scenes/main.tscn  Entrada del proyecto
scripts/main.gd                  Hub, selección, HUD y coordinación
scripts/battle.gd                Simulación, poderes, oleadas y anillos
scripts/battle_view.gd           Cámara/presentación 2D, sprites y feedback
scripts/profile_store.gd         Progreso y transacciones offline
scripts/game_audio.gd            Efectos sonoros sintetizados en memoria
scripts/tree_preview.gd          Vista provisional del árbol en el hub
data/units.json                  Costos y estadísticas de guardianes
data/enemies.json                Tipos y estadísticas de amenazas
data/waves.json                  Composición, entradas y vida de defensas
assets/sprite_catalog.json       Rutas y recortes de sprites
assets/vendor/                   Packs originales y avisos de licencia
docs/PLAN_PROTOTIPO_01.md        Registro histórico de la iteración 01
docs/REFERENCIAS_Y_MEJORAS_02.md Fuentes y propuestas de la iteración actual
```

Las fichas JSON permiten variar las unidades, enemigos y oleadas existentes sin duplicar la lógica. Un comportamiento realmente nuevo requiere código. Los sprites se asignan mediante un catálogo y se pueden sustituir sin convertir sus dimensiones en reglas de combate.

## Ejecutar y estado

En esta PC, abrir `Jugar.cmd`. El lanzador de desarrollo usa el Godot portable de `%LOCALAPPDATA%\CodexTools\Godot`. Para jugar en otra PC sin instalar Godot, usar el ZIP Windows de Releases, extraerlo y abrir `MundoMomoi.exe`. El ZIP web se sirve desde un alojamiento HTTP, no abriendo `index.html` directamente. Las exportaciones se preparan para itch.io; la publicación allí continúa pendiente.

Validación técnica de la iteración 02: 110 comprobaciones automatizadas aprobadas, sin errores ni advertencias al cerrar la suite. Captura real del recorrido hub → combate → bendición → victoria revisada visualmente. Evidencia local: `artifacts/qa-v2-headless.txt` e imágenes en `artifacts/`. En tres semillas, con habilidades: 3 victorias y cristal al 100 %; pasivo: 2 victorias con cristal al 33–36 % y una derrota, sin gastar luz. La muestra es pequeña y no representa jugadores humanos; esa validación sigue pendiente. Los resultados de pruebas consignados en `docs/PLAN_PROTOTIPO_01.md` pertenecen al registro histórico de la iteración 01 y no deben tomarse como QA de esta iteración.

## Documentación

- [`docs/PLAN_PROTOTIPO_01.md`](docs/PLAN_PROTOTIPO_01.md): alcance, supuestos y comprobaciones históricas de la primera iteración; se conserva sin reescritura.
- [`docs/REFERENCIAS_Y_MEJORAS_02.md`](docs/REFERENCIAS_Y_MEJORAS_02.md): lo implementado en v2, referencias de juego, licencias comprobadas y siguientes hipótesis a evaluar.
- [`assets/vendor/README.md`](assets/vendor/README.md): origen y licencia de los assets actualmente incluidos.

