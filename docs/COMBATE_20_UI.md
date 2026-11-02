# Combate 20 — controles y presentación

La ruta Defender de `Main` usa el perfil `tree_command_20`. El básico manual sale desde el árbol, con origen fijo en `(450, 314)` y alcance de 300 unidades. La retícula, el origen y el alcance usan ámbar; el halo verde menta identifica al guardián seleccionado. El apuntado del árbol y el destino de los poderes quedan separados.

## Controles

- Tocar o arrastrar en el campo apunta el básico del árbol. El disparo repetido continúa mientras el apuntado esté activo y el punto sea válido y esté en rango.
- Un toque sobre un guardián lo selecciona sin mover la retícula, iniciar el disparo ni gastar un poder. Un arrastre mayor a 13 px desde el campo apunta; no cambia la selección.
- Los retratos y Q/E mantienen accesible la selección. La selección solo cambia el destinatario de las habilidades, que siguen ligadas al ID de instancia.
- R conserva la emergencia del árbol y sus cargas/cooldown. Es una acción distinta del básico apuntado.
- Todos los guardianes hacen sus básicos automáticamente al mismo tiempo.

La selección directa usa los anclajes estables del roster en coordenadas de mundo y un radio de entrada moderado. Las marcas dibujadas son indicaciones visuales; no modifican áreas de daño ni hitboxes.

## Refugio y brotes

Solo para el perfil 20, Main envía `tree_addons: false` y `addon_loadout: []`; el preview del Refugio muestra la misma formación y oculta la sección de configuración de brotes. Estos valores pertenecen a la sesión de combate: la prueba compara el perfil persistido antes y después de iniciar Defender y confirma que no se reescribe. La mejora permanente «Raíces del árbol» sigue en el backend.

## Respuesta visual de los guardianes

La presentación suma respiración leve y parpadeo en actores vectoriales, anticipación y recoil en el básico automático, postura sutil ante peligro, y una reacción breve cuando el Paladín bloquea un impacto. No crea puntos de vida ni altera anclajes o reglas de combate. Movimiento reducido suprime la anticipación y el recoil; no se añadieron shaders ni postprocesado.

Los guardianes se dibujan después de la copa del árbol para conservar su silueta y área visual legibles.

## Verificación y evidencia

El harness `tests/iteration_20_hud.gd` instancia Main por la ruta Defender después de validar `APPDATA` aislado. La corrida nativa completó **39/39 verificaciones**, cubriendo el perfil, la preservación del save, Refugio sin brotes, selección/tap/arrastre, pausa/carta y fixtures de ataque, impacto y movimiento reducido. Para comprobar el ID enviado por la ficha, la fixture habilita temporalmente un poder que puede estar en recarga; no valida aquí el balance ni el resultado de su efecto.

Comando ejecutado con Godot 4.7.2 y renderizador OpenGL 3.3 en una NVIDIA GeForce RTX 3070 Laptop GPU:

```powershell
$env:APPDATA = 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\evidence\iteracion-20\ui-hud\appdata-ui'
$env:MOMOI_TEST_APPDATA = $env:APPDATA
& 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe' --path 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi' --script 'res://tests/iteration_20_hud.gd' -- --capture --capture-hold
```

El manifiesto está en [ui20-manifest.json](../evidence/iteracion-20/ui-hud/ui20-manifest.json) y la salida completa en [ui20-native.log](../evidence/iteracion-20/ui-hud/ui20-native.log). Son capturas nativas de una fixture controlada de Main y HUD; no son una partida humana ni prueban diversión, rendimiento de referencia o compatibilidad móvil.

![Fixture Main y HUD a 320 × 568](../evidence/iteracion-20/ui-hud/battle-main-320x568.png)

![Fixture Main y HUD a 393 × 844](../evidence/iteracion-20/ui-hud/battle-main-393x844.png)

![Fixture Main y HUD a 1440 × 900](../evidence/iteracion-20/ui-hud/battle-main-1440x900.png)
