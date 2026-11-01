# Revisión de coordinación del corte 17

Fecha: 01/11/2026. Fuente revisada: HEAD `a9f5b85`. Estado: revisión técnica inicial, con una tanda de correcciones solicitada; no aceptación total del plan.

## Hechos comprobados por coordinación

- La sesión DeepSeek terminó y quedó inactiva tras entregar el corte G00–G11. Git estaba sincronizado en `a9f5b85`, sin modificaciones rastreadas pendientes.
- El diff `38623b0..a9f5b85` sí cambia `battle.gd`, `main.gd`, `run_hud.gd`, `refuge_ui.gd` y `upgrade_choice_panel.gd`. Un primer informe de revisión de Luna afirmó incorrectamente lo contrario para algunas rutas; se pidió repetirlo con hashes explícitos. No se usa ese informe como aprobación del código.
- Se repitieron en coordinación `iteration_17_enemies.gd` (18 checks) y `iteration_17_control.gd` (25 checks), ambos con código de salida 0.
- La suite de control deja avisos de recursos sin liberar: un CanvasItem RID y tres objetos ObjectDB. No prueban una fuga del producto; hay que distinguir limpieza de fixture frente a ciclo real de HUD.
- El reporte de DeepSeek informa 522 comprobaciones en 17 suites, export local Web/Windows y revisión parcial en Chrome. Coordinación todavía no repitió el conjunto ni completó carta/resultado en navegador.
- El seguimiento completo se copió y verificó en Drive como archivo `1Tte3bOJKX4LMKFXL-Z5gHWbhvXjPyaT6`.

## R1 — resistencia del jefe: verificar el efecto real, no sólo stun_time

Inspección: `_interrupt()` siempre cancela `windup` y pone `recover` en 2 s cuando la interrupción es confirmada, antes de aplicar resistencia sólo a `stun_time`. `_update_enemy()` no reduce `recover` mientras persiste stun. `_apply_basic_hit_effects()` puede interrumpir una preparación con un ataque básico si el equipo resuelve `interrupt_windup`.

Riesgo concreto por reproducir: la prueba de G05 demuestra que disminuye el número almacenado en `stun_time`, pero no demuestra que el jefe pueda completar una acción contra una build que interrumpe sus preparaciones repetidamente. Una recuperación fija y la cancelación sin resistencia pueden mantener el bloqueo aunque el aturdimiento sea más corto.

Encargo: construir un caso con equipo/cadencia legales, jefe con vida suficiente y ataques reales, medir acciones iniciadas/completadas/canceladas durante un intervalo. Si se reproduce bloqueo continuo, corregir el contrato con una ventana de respuesta clara y datos explícitos, preservando la utilidad de una interrupción oportuna. No anunciar corrección antes de reproducir y probar el desenlace. La prueba debe detectar el efecto sobre ataques del jefe, no sólo el valor interno.

## R2 — cleanup de pruebas

Reproducir los avisos de `iteration_17_control`. Liberar correctamente nodos/controles de fixture y esperar el ciclo de borrado si corresponde. Si una instancia del producto conserva conexiones/objetos al repetir entrada/salida de combate, corregir eso y verificar varios ciclos. No ocultar advertencias de Godot para hacer verde el log.

## R3 — cerrar los recorridos web pendientes

El export local ya existe. Intentar carta y resultado real en un perfil aislado de navegador con pestaña activa y suficiente tiempo de ejecución. Registrar pasos, errores, semilla y resultado. Un fixture de render no sustituye recorrido interactivo. Si automatización controla apuntado/carta, etiquetarlo como tal; no llamarlo playtest.

No instalar otro framework ni publicar para resolver esto. Si no puede completarse por una limitación real, registrar el error y el límite; no repetir indefinidamente el mismo intento.

## R4 — reconciliar alcance con el plan

Los paquetes G00–G11 tienen entregas técnicas, pero algunas aceptaciones humanas y partes de producción siguen pendientes. Revisar el tablero y conservar etiquetas parciales donde corresponde: cambios de comportamiento versus auditoría de rutas existentes, grabación de dos builds, movimientos/animaciones/shaders que realmente se modificaron, audio no escuchado, teléfono no probado y recorrido web parcial.

No convertir una inspección/auditoría o una prueba de parámetros en la implementación de toda una experiencia. No sumar nuevas funciones de relleno para cubrir esta distinción.

## Cierre esperado

Entregar reproducción y resolución de R1/R2, evidencia o bloqueo preciso de R3 y tablero corregido R4. Commit/push sólo a rama privada, sin merge/publicación. Regenerar export local si cambia runtime y anotar HEAD exacto. Después, la siguiente decisión de diseño se apoya en revisión visible y prueba humana; el trabajo técnico independiente puede continuar sin inventar esos datos.
