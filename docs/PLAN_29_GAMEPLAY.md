# Plan 29 — Gameplay: acercar el combate al alma de King Dies Rich

Para: DeepSeek Harness. Base: `main` `748ef84`, perfil por defecto `tree_command_20`.
Implementar como **perfil nuevo opt-in `combat_29`**; `tree_command_20`, sus tests y los saves quedan intactos.
Referencia: `docs/research/kdr-1.8.0/02_LOOP_DE_COMBATE.md` y `03_ESCUELAS_HABILIDADES_Y_ARMAS.md`.
Regla de identidad: se adoptan **principios mecánicos**, nunca nombres, textos, arte ni números copiados.

## Diagnóstico: qué se copió de KDR y qué se perdió

En KDR (ver research, cap. 02–03):
- Hay **un solo personaje en el centro y un solo círculo**. El golpe pega a **todo** lo que está dentro, sin límite.
- **Todo el build modifica ese círculo**: las escuelas se activan por piezas equipadas (Mastery a 3, Dominion a 5)
  y convierten cada golpe del círculo en meteoros, cadenas, andanadas, anillos, nubes.
- **Los enemigos obligan a mover el círculo**: 24 tipos con conductas distintas (enjambres rápidos, arqueros que
  orbitan a distancia, cargadores, tanques, chamanes que levantan cuerpos, luz/oscuridad que limita a quién podés pegar).
- La decisión del jugador es **dónde poner el círculo ahora** y, entre partidas, **qué build armar**.

En Momoi hoy:
- Se copió bien la capa meta (ítems, rarezas, gemas, forja, afinidades, capítulos, dificultad).
- Pero el combate se alejó: hay **3 guardianes que pegan solos** y **6 poderes que se apuntan solos**. Hacen gran parte
  del daño, así que el círculo importa menos (3 guardianes sin tocar nada ganaron 3/3 en `PRESION_20.md`).
- Solo 5 tipos de enemigos y casi todos "caminan y pegan": el círculo casi nunca tiene que moverse por una razón interesante.
- Las afinidades de ítems (senda/raíz/amparo, 2 y 4 piezas) potencian a guardianes, no al círculo.

**Conclusión:** para que se sienta como KDR, el círculo tiene que volver a ser el centro de todo.
Los guardianes no desaparecen: pasan a ser la "escuela" del círculo.

## Idea central: los guardianes son las escuelas del Árbol

- El **único golpe base** es el círculo del Árbol (cursor/dedo), con cadencia automática, como KDR.
- Cada guardián desplegado **no dispara por su cuenta**: **encanta el círculo**. Cada golpe del círculo dispara el
  efecto de cada guardián presente. Ejemplos (nombres y números propios, a ajustar):
  - **Vigía (precisión)**: cada N golpes del círculo, sale una andanada de proyectiles desde el Árbol hacia los
    enemigos del círculo.
  - **Tejedor (área/control)**: los golpes del círculo dejan raíces/zonas que ralentizan; a cierto nivel, explotan.
  - **Paladín (protección)**: los golpes del círculo dan guardia al Árbol; a cierto nivel, un anillo empuja hacia afuera.
- Las **afinidades de equipo** existentes (2 y 4 piezas) pasan a funcionar como Mastery/Dominion de cada guardián:
  cambian **cómo** se comporta su efecto, no solo cuánto daño hace.
- Los poderes manuales: **uno por guardián**, lanzado **en el círculo** (no autoapuntado), con botón fijo. Sin paso de selección Q/E.
- La emergencia del Árbol se mantiene.

Hipótesis: con todo pasando por el círculo, moverlo bien pasa a ser la habilidad del juego,
y armar el equipo (qué guardianes y qué piezas) pasa a ser la decisión entre partidas, como en KDR.

## Pasos (uno por vez; commit + `tools/verify_all.ps1` verde + medición antes del siguiente)

### K1 — El círculo como única fuente de golpe
- En `combat_29`, los guardianes no tienen básico propio. El círculo pega a todos los enemigos dentro, sin tope.
- Subir el daño/radio base del círculo para compensar (empezar por el DPS total que hoy aporta el escuadrón).
- Aceptación (probe): AFK pierde siempre con 2 y 3 guardianes; un oráculo que apunta bien gana.

### K2 — Guardianes como escuelas del círculo
- Implementar el efecto "on strike" de los tres guardianes descrito arriba, con 2 niveles de intensidad.
- Visual claro: cada efecto tiene color propio y sale **del círculo o del Árbol**, para que se entienda la causa.
- Aceptación: tests de contrato de cada efecto; en el probe, el daño de los efectos depende de que el círculo pegue.

### K3 — Afinidades = Mastery/Dominion
- Reusar las familias de `items16.json`. A 2 piezas: el efecto del guardián cambia de forma (ej. la andanada penetra);
  a 4 piezas: transformación grande (ej. raíces que explotan en cadena). Una por guardián.
- Aceptación: con el mismo equipo de guardianes, dos builds de piezas distintos se ven y se juegan distinto.

### K4 — Enemigos que obligan a mover el círculo
Agregar **conductas** (no copiar enemigos de KDR), reusando o extendiendo los 5 actuales. Máximo 4:
- **Enjambre veloz** (poca vida, mucha cantidad) → premia barrer con el círculo.
- **Tirador a distancia** que se queda lejos del Árbol → obliga a estirar el círculo.
- **Cargador** que acelera en línea recta → obliga a anticipar.
- **Apoyo** (el Chamán actual) que cura o refuerza a otros → hay que ir a buscarlo atrás.
El Demoledor y el jefe se quedan con sus ataques anunciados.
- Aceptación: en el probe, un oráculo que solo apunta al grupo más grande pierde contra tiradores/apoyos;
  uno que prioriza gana.

### K5 — Mejoras de la partida sobre el círculo
- Bajar a 5–6 subidas por partida. Las ofertas mejoran el círculo o el efecto de un guardián
  (radio, cadencia, frecuencia de andanada, duración de raíces), no stats aisladas de cada guardián.
- Aceptación: la gente en playtest puede decir qué cambió al elegir.

## Cómo medir

- Probe determinista con tres oráculos: AFK, "grupo más grande", "prioriza amenazas". Meta: AFK pierde,
  grupo-grande gana ajustado o pierde contra K4, prioriza gana cómodo.
- Después de K2 y de K4: build web oculta en itch con `combat_29`, 5–8 personas (incluye Carlos) y 5 preguntas.
  La clave: "¿En qué pensabas mientras movías el círculo?" y "¿Jugarías otra?" (1–5).

## Reglas para el agente

- Todo detrás de `combat_29`. No tocar refugio, forja, gemas, mercado ni economía.
- No copiar nombres, textos, valores ni sprites de KDR; usar el research solo como referencia de principios.
- No compensar problemas subiendo HP o cantidad: primero revisar decisiones y lectura.
- Estado en `docs/ESTADO_29.md` (≤ 60 líneas). Si te trabás dos veces en lo mismo, anotalo en
  `docs/PLAN_29_PREGUNTAS.md` y pará.

## Prompt para arrancar

> Leé `docs/PLAN_29_GAMEPLAY.md` completo y los capítulos 02 y 03 de `docs/research/kdr-1.8.0/`.
> Implementá solo K1 como perfil `combat_29`, con tests de contrato y el probe de los tres oráculos.
> Corré `tools/verify_all.ps1`, commiteá, actualizá `docs/ESTADO_29.md` con los resultados y pará. No empieces K2.
