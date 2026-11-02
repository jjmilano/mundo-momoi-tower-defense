# Revisión de coordinación — combate 20

Fecha: 02/11/2026. DeepSeek cerró su paquete en `db4c199`, con documentos/evidencia posteriores hasta `6250f1f`. Su estado `complete` se contrastó con Git, logs y capturas, sin otro escritor activo. No acredita playtest humano ni teléfono físico.

## Corrección encontrada al revisar la entrega

La revisión detectó que la prueba de retratos llamaba `gui_input` pasando coordenadas de viewport. Godot transforma esos eventos a coordenadas locales del Control al enrutarlos realmente. El código guardaba ese punto local, pero resolvía el release en `_input` usando coordenadas del viewport; un toque real no seleccionaba el retrato esperado.

Se reprodujo con `Input.parse_input_event`, Main por su ruta Defender y una ventana nativa a393×844 sobre APPDATA temporal: seleccionar el segundo retrato fallaba. Se corrigió la conversión local→viewport en la pulsación del chip y en el fallback de release GUI. El release global mantiene una sola convención. La prueba antigua ahora simula correctamente la transformación de entrada.

La prueba nueva `tests/iteration_20_real_input.gd` recorre el enrutamiento del viewport y comprueba click de ratón, toque, swipe decidido al soltar y ausencia de disparo del árbol al operar el HUD. Pasó después de la corrección; el log anterior fallido queda preservado como reproducción. Sigue siendo entrada sintética, no teléfono físico.

Coordinación repitió HUD20 (60 aprobadas) y HUD16 (50 aprobadas), cada uno en un proceso con APPDATA y marcador propios. La prueba adicional del resultado19 llegó a sus primeras comprobaciones de UI pero quedó esperando una captura gráfica y se cerró a los45s; no se cuenta como aprobada. Se preserva ese límite sin atribuirlo al producto ni modificar el fixture para fabricar aprobación. DeepSeek había completado42 checks del resultado antes de este arreglo; el cambio revisado no toca ese runtime. Evidencia en `evidence/iteracion-20/coordinator-review/`; no se suman repeticiones como si fueran cobertura nueva.

## Aceptación y límites

Se revisaron las capturas verticales finales y la captura del tercer retrato seleccionado: sin las bandas verdes planas de la primera propuesta, con el mapa extendido y el retrato seleccionado visible. Los héroes quedan alrededor del árbol, sin añadirles HP propio. Las animaciones son respuesta procedural provisional, no equivalen a sprites animados finales de Carlos.

El probe posterior al cap del Tejedor conserva una limitación conocida: con tres guardianes el juego automático todavía gana con margen. Con dos guardianes el básico circular cambia el resultado en el diagnóstico. No se declara balance definitivo ni se aumenta otra vez la horda para ajustar a un oráculo. La alpha20 se entrega como experimento de control y presentación, con esa cuestión abierta a jugar.

Por cambiar código después del export de DeepSeek, se genera un export revisado con HEAD y hashes propios; no publicar el paquete antiguo `db4c199` como si incluyera este arreglo de entrada. El paquete19 y la demo histórica se conservan como respaldo. Distribución y lectura web posterior se registran en `DISTRIBUCION_ITCH_20.md`.
