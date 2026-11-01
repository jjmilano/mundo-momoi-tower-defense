# Iteración 19 — resumen de daño al árbol

Fecha: 01/11/2026. Alcance de este cierre: ledger de Battle, contrato del resultado y prueba aislada. La presentación de la pantalla de resultado se trabaja y valida por separado.

## Cambio

`Battle` acumula daño en el momento de cada impacto efectivo al núcleo. Cada entrada agrupa `kind`, nombre resuelto, daño y cantidad de golpes. Se suma únicamente la vida que perdió el núcleo después de la mitigación por escudo y barrera, limitada a los HP restantes. Golpes al muro o a la guardia, contacto fallido, absorción total y daño que excede la vida restante no se cuentan.

Al cerrar, `result.defense_summary` expone la versión 1 del contrato acordado: `schema_version`, `total_core_damage`, `damage_sources` y `last_tree_hit`. Las fuentes se ordenan por daño descendente y luego por `kind` ascendente; los nombres se guardan al impacto y usan `Enemigo` si falta una definición. El último golpe sólo cambia cuando hubo daño real. Que un golpe sea el último no lo convierte en la fuente de mayor daño.

La curación puede elevar la vida final sin borrar el daño acumulado. El ledger se reinicia en `setup`, se copia al resultado sin alias y no se guarda como dato persistente. El abandono conserva su ruta de `get_combat_record`; no emite `battle_finished` ni agrega premios. No se modificaron daño, cadencia, balance ni recibos de economía.

También se añadieron `kind` y `name` al evento existente `tree_hit`/`core_hit` para mantener trazabilidad. Los eventos de impacto sin daño real siguen en el historial, pero no generan fuente ni reemplazan `last_tree_hit`.

## Verificación

Ejecutado con Godot 4.7.2, headless y una instancia directa de `Battle.new()`; no se cargó Main ni se tocó el perfil del juego:

```powershell
& 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe' --verbose --headless --path . --script tests/iteration_19_damage_summary.gd
```

Resultado: **44 comprobaciones aprobadas, salida 0**, sin errores de GDScript ni fallos. La suite cubre impactos de varios tipos, orden y empate, mitigación, barrera completa, daño a muro/guardia, fallo, cura, overkill, letalidad, impacto de cero HP posterior, fallback de nombre, snapshot, doble finalización, reconfiguración y abandono. Log: [`godot-iteration19-damage-summary.log`](../evidence/iteracion-19/godot-iteration19-damage-summary.log).

El log contiene además un aviso aislado de MbedTLS al omitir un certificado no parseable del almacén del sistema; no impidió cargar el juego ni afectó los 44 checks.

## Límites

La prueba verifica el contrato y la lógica automatizada de Battle, no la lectura de la pantalla, diversión, balance ni una partida humana. No se hizo exportación ni publicación. La integración visual y su recorrido de resultado requieren la validación conjunta de la coordinación.
