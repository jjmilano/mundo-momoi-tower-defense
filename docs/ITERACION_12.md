# Iteración 12 — amenazas legibles y respuestas con timing

**22/10/2026 · Paquete P0 + P1 + una interacción de P2.** Se conserva el calendario de tres fases, 80 enemigos totales, dos guardianes estáticos, básicos automáticos, dos apoyos separados y la emergencia limitada. La versión de contenido es `12.1`. No se añadieron jefe, progresión permanente ni una reescritura visual.

## Cambios integrados

### Registro y fuente de verdad

- `data/waves.json` es la fuente del calendario, fases, entradas, escenarios diagnósticos y semillas. Cada fase dura 24 s; el último grupo está pautado en el segundo 21 de la tercera fase. El reloj no concede victoria: hay que derrotar los enemigos que siguen vivos.
- Cada partida genera un registro local versionado (`schema_version: 1`) en `user://combat_logs/<run_id>.json`, con semilla, loadout, versión de contenido y eventos con tiempo de combate: entradas, señales, poderes, interrupciones, impactos, botín, emergencia y resultado. El registro se guarda de forma atómica, no se reemplaza si ya existe y no incluye red ni identidad personal.
- El resultado registra daño útil, curación efectiva, curación enemiga, daño evitado, interrupciones y bloqueos perfectos. La sobrecuración no suma; el progreso y la recompensa conservan sus rutas de guardado existentes. Abandonar deja un resultado local sin recompensa.
- La validación de contenido comprueba referencias y rangos del calendario/enemigos al iniciar. Si falla, el juego vuelve al refugio con el detalle del error.

### Amenazas, objetivo y señales

- El primer escenario abre con un Demoledor aislado; los siguientes combinan presión de sectores y una ruptura final. Las pruebas usan `learning` (12012), `cross_pressure` (22012) y `final_break` (32012).
- Las señales de amenaza no dependen del render. La vista indica carga y resultado; el HUD mantiene una alerta corta con el próximo grupo cuando no hay amenaza activa. El Demoledor expuesto durante 2,5 s recibe 1,25× daño. No se modificaron vida, daño ni velocidad de enemigos; se ajustó el tiempo de entrada y se añadió exposición.
- El targeting mantiene candidatos durante 150 ms, prioriza amenazas y utilidad, desempata por ID y vuelve a validar al activar. Sin objetivo válido, el poder no se consume ni entra en recarga. Mantener o tocar un poder conserva la vista previa del objetivo.
- El Paladín sigue bloqueando y atacando desde su puesto. Amparo temprano conserva el escudo existente. Durante los últimos 0,8 s de la carga de un Demoledor, Amparo cancela el golpe, evita su daño y lo expone durante 2,5 s. La respuesta se registra como interrupción y `perfect_block`; usar Amparo antes protege, pero no expone.

## Verificación y resultados

Godot 4.7.2 importó el proyecto sin errores y pasó **50 comprobaciones enfocadas**. Se cubrieron persistencia/idempotencia de logs y recompensas, pausa, amenazas, efectos, daño al blanco válido, selección estable, abandono y ambos timings de Amparo. `focused-checks.log` conserva la salida completa.

La comparación de campaña usa equipo Vigía/Tejedor, dos Espinos, defensa de árbol y semillas 42, 7319 y 20261020. Las políticas son sin poderes, uso inmediato cuando el API acepta y respuesta a señales. El baseline anterior a P1 está en `pre_p1.json`; el post-P1, en `post_p1.json`.

| Política | Baseline: victorias / 3 | P1: victorias / 3 | Enemigos generados promedio | Tiempo promedio de derrota/fin |
| --- | ---: | ---: | ---: | ---: |
| Sin poderes | 0 | 0 | 62 en P1 (antes completaba los 80) | 115,08 s → 57,94 s |
| Uso inmediato | 3 | 3 | 80 | 122,48 s → 87,76 s |
| Respuesta a señales | 1 | 0 | 68 en P1 (antes completaba los 80) | 134,68 s → 63,89 s |

La presión de campaña aumentó con el calendario de 72 s: la política reactiva también perdió 3/3 y la pasiva perdió antes de terminar de generar sus grupos. Eso **no** demuestra una mejora de balance; queda como ajuste pendiente. En los escenarios aislados, sin embargo, la política reactiva gana `cross_pressure` y `final_break` con 2 y 3 interrupciones efectivas; `learning` es intencionalmente accesible y las tres políticas ganan. La simulación indica dónde investigar, no certifica diversión.

La prueba acotada de P2 repite temprano y perfecto con las tres semillas diagnósticas. El Demoledor causa 38 de daño:

| Momento de Amparo | Daño recibido al núcleo | Daño evitado registrado | Bloqueo perfecto | Exposición |
| --- | ---: | ---: | ---: | ---: |
| Temprano, carga restante 1,2 s | 9,5 | 28,5 | 0 | 0 s |
| Perfecto, carga restante 0,6 s | 0 | 38 | 1 | 2,5 s |

La comparación usa el mismo contenido, escenario y loadout en cada par; es una prueba determinista del contrato, no una partida humana. La campaña adicional con Paladín/Vigía registra 0/3 victorias sin poderes y 3/3 con uso inmediato o Amparo reactivo más los demás poderes; cada política activa registró un bloqueo perfecto promedio por campaña. Los datos completos están en `post_p2.json`.

### Captura, compilaciones y límites

Captura nativa de Godot con la amenaza prioritaria, la carga, el botón de Amparo y la etiqueta de respuesta:

![Captura nativa del Demoledor y Amparo](../evidence/iteracion-12/captura-amenaza-amparo.png)

La captura local mide 699×1178 px en este entorno; no equivale a validación en un teléfono físico. Evidencia auxiliar: `diagnostics.log`, `focused-checks.log`, `web-export.log`, `windows-export.log` y los JSON pre/post del diagnóstico. Web y Windows se exportaron en release con Godot 4.7.2 y los avisos/licencias acompañan los ZIP de `exports/v12/`.

Faltan cinco sesiones cortas con personas para observar si distinguen el golpe, entienden la ventana y quieren repetir. También falta ajustar la presión de campaña, probar en navegador real/telefono físico y medir rendimiento en hardware móvil. No se afirma que la compilación, la captura o la simulación demuestren diversión ni compatibilidad universal.

## Qué sigue

P2 queda abierto para probar una interacción por pareja y revisar resistencia a interrupciones; aquí solo se implementó el bloqueo perfecto de Amparo. P3 (armería funcional), el rediseño visual amplio de P4 y cualquier jefe/metaprogresión quedan fuera de este paquete. No incorporar arte de referencia comercial ni atribuir a Carlos una aprobación nueva.
