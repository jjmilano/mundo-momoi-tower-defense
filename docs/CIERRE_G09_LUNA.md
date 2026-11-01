# Cierre G09 — expresividad visual

Fecha: 01/11/2026. Implementación visual local sobre el G09 de audio ya registrado en `docs/SEGUIMIENTO_17_DEEPSEEK.md`.

## Qué quedó hecho

- El cue de ataque ahora reconoce tanto el puesto del guardián como su origen real de disparo. Esto corrige una omisión de la vista: los orígenes manuales de Vigía, Tejedor y Paladín tienen offsets, por lo que el cue anterior no encontraba al guardián.
- Se agregó una anticipación breve durante el tramo final de recarga, sólo cuando el jugador mantiene el disparo o el guardián está atacando. La salida tiene un pequeño retroceso, avance y recuperación visual; no espera ni modifica la entrada, la cadencia o el daño.
- Vigía usa una silueta de flecha fina y definida. La marca adicional de penetración sólo aparece si el proyectil real informa más de un impacto disponible.
- Tejedor conserva un orbe legible durante el viaje. Al resolver el ataque, dibuja un único anillo en el centro y radio de área del efecto real; agrupa los impactos del mismo proyectil para evitar círculos repetidos por enemigo. Un fallo también muestra dónde terminó el área, sin indicar que haya hecho daño.
- Paladín muestra un barrido en arco con el alcance y medio ángulo consultados al combate. Los indicadores de golpe siguen apareciendo en los enemigos que recibieron daño.
- Se conserva la respiración idle ya existente (bamboleo menor a un píxel); no se agregó otra capa constante.
- Movimiento reducido desactiva la anticipación, el desplazamiento del guardián y los destellos de golpe, mantiene los proyectiles necesarios para leer el ataque y deja el arco en una forma estable y tenue. La pausa congela la vida de las señales.
- La retícula y el aviso de alcance siguen dibujándose después de los efectos. No se añadieron partículas nuevas ni postproceso global. Se conservaron `forest_light` y `heart_oak`: el primero ambienta el terreno y el segundo responde al estado del árbol; ninguno mejora la lectura de un ataque.

No se editaron `battle.gd`, `main.gd`, `run_hud.gd`, `refuge_ui.gd` ni los fixtures visuales compartidos. No cambiaron la simulación, los hitboxes, los orígenes, las cadencias ni los recursos de shader.

## Evidencia y comprobaciones

Se creó `tests/g09_attack_visual_fixture.gd`, independiente de los fixtures compartidos. Inicia la escena y usa sus ataques reales; para obtener una captura de vuelo/impacto avanza el proyectil con `_update_manual_projectile`. El estado de anticipación se prepara sólo dentro del fixture. No representa una sesión de una persona.

Godot 4.7.2, SubViewport local en 393×844 y 1440×900. Las capturas `combat-baseline-*` se guardaron antes de modificar la vista; `combat-final-*`, `flight-final-*`, `impact-final-*` y `windup-final-*` corresponden a la fuente final. Para movimiento reducido se ejecutó además Tejedor en 393×844.

Resultados en `evidence/iteracion-17/g09-luna/`:

- Los siete casos finales terminan con `failures: []`. Los seis casos normales verifican anticipación, cue de ataque, pausa y daño; el caso reducido verifica ausencia de sacudida.
- Vigía: el blanco de prueba pasa de 46 a 25 de vida al completar el viaje.
- Tejedor: cuatro blancos reciben daño y aparece un cue de área único de radio 63, que es el radio devuelto por esa configuración real de combate.
- Paladín: tres blancos dentro del arco pasan de 46 a 16 de vida.
- El resultado de pausa confirma que el cue conserva su vida mientras la defensa está pausada. El de movimiento reducido mantiene centrada la vista.

Comando reproducible, por ejemplo:

```powershell
& 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe' --path . --script tests/g09_attack_visual_fixture.gd -- --unit=mage --size=393x844 --tag=repro-mage-mobile
```

## Límites

La geometría, los impactos y el daño se verifican en la escena local y en tamaños SubViewport; no se validaron en un teléfono físico. Tampoco se probó la lectura en una sesión humana ni se evaluó audio perceptivamente. Esas validaciones siguen pendientes; este cierre no demuestra diversión, balance ni compatibilidad universal.
