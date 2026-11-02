# Combate 20 — controles y presentación

La ruta Defender de `Main` usa el perfil `tree_command_20`. El básico manual es un foco circular del árbol: daño 14, radio 45, alcance 300 y cadencia de 0,7 s. El alcance se mide desde el centro `(450, 350)`; `(450, 314)` es el origen visual de emisión. El foco aplica daño de área al instante; la retícula ámbar muestra el círculo de 45 unidades y no una trayectoria de proyectil. El halo verde menta identifica al guardián seleccionado. El apuntado del árbol y el destino de los poderes quedan separados.

## Controles

- Tocar o arrastrar en el campo apunta el básico del árbol. El disparo repetido continúa mientras el apuntado esté activo y el punto sea válido y esté en rango.
- Un toque sobre un guardián lo selecciona sin mover la retícula, iniciar el disparo ni gastar un poder. Un arrastre mayor a 13 px desde el campo apunta; no cambia la selección.
- Los retratos y Q/E mantienen accesible la selección. La selección solo cambia el destinatario de las habilidades, que siguen ligadas al ID de instancia.
- En portrait, el swipe sobre la fila de retratos cambia un solo guardián al soltar cuando el recorrido horizontal supera 32 px y domina al vertical. Un tap solo selecciona si no hubo swipe; el recorrido de 13–32 px no selecciona para no robar el gesto al scroll. Al cambiar por Q/E, tap o swipe, el roster se desplaza lo mínimo para dejar visible el retrato elegido; nunca se gastan poderes por seleccionar.
- Un `mouse-up` sin pulsación previa (por ejemplo, después de perder el foco) no apunta ni reanuda el disparo. Perder foco de ventana o recibir la pausa de aplicación limpia el botón sostenido, el arrastre y el estado de disparo; al volver hace falta un gesto nuevo. La prueba de estas rutas es programática y no sustituye una prueba física en teléfono.
- R conserva la emergencia del árbol y sus cargas/cooldown. Es una acción distinta del básico apuntado.
- Todos los guardianes hacen sus básicos automáticamente al mismo tiempo.

La selección directa usa los anclajes estables del roster en coordenadas de mundo y un radio de entrada moderado. Las marcas dibujadas son indicaciones visuales; no modifican áreas de daño ni hitboxes.

## Refugio y brotes

Solo para el perfil 20, Main envía `tree_addons: false` y `addon_loadout: []`; el preview del Refugio muestra la misma formación y oculta la sección de configuración de brotes. Estos valores pertenecen a la sesión de combate: la prueba compara el perfil persistido antes y después de iniciar Defender y confirma que no se reescribe. La mejora permanente «Raíces del árbol» sigue en el backend.

## Respuesta visual de los guardianes

La presentación suma respiración leve y parpadeo en actores vectoriales, anticipación y recoil en el básico automático, postura sutil ante peligro, y una reacción breve cuando el Paladín bloquea un impacto. No crea puntos de vida ni altera anclajes o reglas de combate. Movimiento reducido suprime la anticipación y el recoil; no se añadieron shaders ni postprocesado.

Los guardianes se dibujan después de la copa del árbol para conservar su silueta y área visual legibles.

## Composición portrait

En portrait UI20, la cámara presenta 720 unidades de mundo a lo ancho. Incluye los cuatro frentes al radio de spawn 315 más 25 unidades de margen; el árbol y los puestos siguen siendo parte del mundo activo. El fondo extiende el terreno con un recorte de la textura real que cubre el viewport sin estirar el arte. La conversión cursor/touch a coordenadas de mundo sigue usando la transformación de cámara y no cambia hitboxes.

El HUD portrait usa una sola fila de retratos, dos habilidades y R; la ayuda temporal ocupa una franja breve. La selección de retratos sigue desplazable si la plantilla no cabe en el ancho disponible; con tres guardianes la fila se desplaza lo necesario para mantener a la vista el elegido.

## Verificación y evidencia

El harness `tests/iteration_20_hud.gd` instancia Main por la ruta Defender después de validar `APPDATA` aislado. La corrida nativa del cierre completó **60/60 verificaciones**: perfil, preservación del save, Refugio sin brotes, selección/tap/arrastre, tres retratos en portrait con Q/E/tap/swipe y reveal (con captura del tercero visible), `mouse-up` huérfano, foco/pausa de aplicación, pausa/carta y fixtures de ataque, impacto y movimiento reducido. La plantilla de tres guardianes se fija solo en el perfil temporal; no toca ningún save real. Para comprobar el ID enviado por la ficha, la fixture habilita temporalmente un poder que puede estar en recarga; no valida aquí el balance ni el resultado de su efecto.

`tests/iteration_20_mobile_composition.gd` completó **41/41** comprobaciones nativas con capturas a 320×568, 393×844 y 1440×900; comprueba anclajes, cuatro frentes, retícula circular y toque sobre el ancla.

Comandos ejecutados con Godot 4.7.2, renderizador OpenGL 3.3 y una NVIDIA GeForce RTX 3070 Laptop GPU, con `APPDATA`/`MOMOI_TEST_APPDATA` en un directorio temporal del cierre:

```powershell
& 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe' --path '<repo>' --script 'res://tests/iteration_20_hud.gd' -- --capture --capture-hold --output-dir=res://evidence/iteracion-20/deepseek-close/ui
& 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe' --path '<repo>' --script 'res://tests/iteration_20_mobile_composition.gd' -- --capture --capture-hold --output-dir=res://evidence/iteracion-20/deepseek-close/mobile
```

Logs y manifiestos del cierre en [ui-native.log](../evidence/iteracion-20/deepseek-close/ui-native.log), [ui20-manifest.json](../evidence/iteracion-20/deepseek-close/ui/ui20-manifest.json), [mobile-native.log](../evidence/iteracion-20/deepseek-close/mobile-native.log) y [mobile-composition-manifest.json](../evidence/iteracion-20/deepseek-close/mobile/mobile-composition-manifest.json). Son capturas nativas de fixtures controladas de Main y HUD; no son una partida humana ni prueban diversión, rendimiento de referencia o compatibilidad móvil física.

![Fixture Main y HUD a 320 × 568](../evidence/iteracion-20/deepseek-close/ui/battle-main-320x568.png)

![Fixture Main y HUD a 393 × 844](../evidence/iteracion-20/deepseek-close/ui/battle-main-393x844.png)

![Fixture Main y HUD a 1440 × 900](../evidence/iteracion-20/deepseek-close/ui/battle-main-1440x900.png)
