# Estado local — iteración 29, K1

Fecha: 16/11/2026. Corte local sin publicar. Implementa **sólo K1** de `docs/PLAN_29_GAMEPLAY.md`: el círculo del árbol pasa a ser la única fuente de golpe en un perfil nuevo y opt-in. `tree_command_20`, sus pruebas y los saves quedan intactos. K2 no se empezó.

## Qué cambia

El perfil `combat_29` (`data/combat_29.json`) comparte con el histórico la formación del anillo, el apuntado posicional y la política de objetivos, pero declara `guardian_basics.auto_attacks = false`: los guardianes conservan formación, poderes y retirada, y no disparan básicos propios. El círculo sube de 14 de daño / 0,7 s / radio 45 / alcance 300 a **17 / 0,6 s / radio 85 / alcance 320** para compensar el DPS que aportaba el escuadrón.

`scripts/battle.gd:64-66` declara la familia de perfiles de círculo; `is_tree_control_profile_id()` y `tree_control_profile_path()` (`:306-315`) eligen el JSON según el id. `_validate_content()` rechaza un perfil desconocido, un `auto_attacks` no booleano, un `combat_29` con guardianes que disparan (`:408-409`) y **cualquier** perfil de círculo sin apuntado manual (`:792-793`). `_update_basic_attacks()` saltea el bucle de guardianes cuando el perfil lo pide (`:3037-3043`). `main.gd`, `arena_camera.gd` y `battle_view.gd` aceptan la familia para conservar escenario y cámara; refugio, forja, gemas, mercado y economía no se tocaron.

## Medición

Contrato: `tests/iteration_29_combat.gd`, **43 comprobaciones**, 0 fallos. Cubre registro y rutas de perfil, rechazos de validación, guardianes silenciosos, un pulso que golpea diez enemigos dentro del círculo y respeta borde y exterior, y `tree_command_20` intacto (radio 45, básicos de guardianes con daño).

Presión: `tests/iteration_29_pressure.gd`, 18 corridas deterministas (3 oráculos × semillas 17/42/73 × plantillas de 2 y 3) sobre `iteration_20_horde`, dt fijo 1/60 y refresco de foco cada 0,1 s. Evidencia en `evidence/iteracion-29/combat29/combat29-iteration_20_horde.json`.

| Oráculo | Victorias | Núcleo medio | Duración media | Daño del círculo | Blancos por pulso |
| --- | ---: | ---: | ---: | ---: | ---: |
| AFK | 0/6 | 0,00 % | 36,4 s | 0 | 0,00 |
| Grupo más grande | 4/6 | 17,42 % | 242,4 s | 12,8 k | 2,47 |
| Prioriza amenazas | 6/6 | 44,11 % | 233,4 s | 12,5 k | 2,60 |

Las plantillas de 2 y 3 guardianes dan resultados idénticos, que es lo esperado al no aportar básicos. `guardian_basic_damage` y `guardian_basic_attacks` quedan en 0 en toda corrida con oráculo. La derrota del oráculo de grupo es la semilla 73, a 239,8 s y con 160 de 162 enemigos muertos: la partida se pierde en el último tramo, no por abandono del apuntado.

Una primera calibración (22 / 0,55 s / radio 110) también pasaba la aceptación y era demasiado fácil: ambos oráculos ganaban 3/3 con el núcleo al 100 %. Se descartó y no se publica.

## Qué no prueba

La pérdida AFK se cumple por construcción, no por dificultad: sin otra fuente de daño, el núcleo cae a los 36,4 s siempre. La señal útil es el gradiente entre oráculos, no ese cero. Los oráculos tienen conocimiento perfecto y refresco de 10 Hz, omiten las cartas de progresión y no usan poderes, así que la plantilla de 3 sólo se distinguiría por habilidades. El probe no mide diversión, no reemplaza una partida humana y no se corrió en teléfono.

`combat_29` todavía no se elige desde la interfaz: el refugio sigue arrancando en `tree_command_20` y el perfil se alcanza por configuración y por las pruebas. Tampoco hay todavía compensación visual del silencio de los guardianes: en pantalla siguen formados mientras el daño sale sólo del círculo.

## Próximo paso

K2 del plan (efectos «on strike» de los guardianes como escuelas) queda sin empezar a propósito. Antes de acumular capas conviene decidir con José si el gradiente medido (grupo 2/3 contra amenazas 3/3) alcanza como tensión o si K1 necesita otra vuelta de ajuste, y llevar el perfil a una partida humana con el opt-in expuesto.
