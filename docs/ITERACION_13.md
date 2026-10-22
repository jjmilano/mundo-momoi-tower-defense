# Iteración 13 — Defensa de escuadrón

Fecha: 22/10/2026. Rama: `codex/combate-con-identidad-12`. Esta entrega implementa el experimento definido en [Plan 13](PLAN_MAESTRO_13_ESCUADRON.md). La iteración 12.2 se conserva como comparación histórica y para perfiles migrados.

## Qué puede probarse

- Los perfiles nuevos empiezan en **Puestos**. Antes del combate se asigna un puesto a cada guardián. En la pelea, cada uno adquiere amenazas cercanas, se aproxima dentro de su zona, ataca y vuelve a su ancla. No se dan órdenes manuales de movimiento.
- El retrato activa directamente la firma del guardián sobre un objetivo elegido por la simulación. El árbol mantiene un control de emergencia separado. Básicos y brotes siguen automáticos.
- El entrenamiento de Puestos usa el escenario independiente `data/scenarios/iteration_13.json`: 52 enemigos, dos frentes, tres fases de 30 segundos y ventanas medidas de descanso tras limpiar las dos primeras fases. El calendario 12.2 queda en `data/waves.json`.
- El botín entre oleadas detiene el combate hasta asignarlo u omitirlo. Omitir evita un bloqueo cuando ningún destino es válido y queda registrado sin aplicar una mejora.
- El HUD muestra estado del árbol, oleada, señales de amenaza y firmas en una banda compacta. Hay una versión de laboratorio con 4 y 6 guardianes para medir composición; **el juego normal todavía despliega dos**. Los personajes adicionales y los límites de rendimiento no se presentan como contenido listo.

## Decisiones y compatibilidad

- `roster_instance_id`, `definition_id`, `post_id` y `signature_ability_id` son identificadores separados. Los puestos y perfiles de ejecución se cargan de JSON. El tamaño del escuadrón es una capacidad validada, no una constante de la simulación.
- El guardado migra a esquema 2 con copia de respaldo. Los perfiles anteriores mantienen `legacy_static`, los poderes anteriores y el calendario 12.2; las expediciones conservan esa ruta. Los registros nuevos usan esquema 2, con versión de runtime, experimento, escenario y semilla; se siguen leyendo registros del esquema anterior.
- Si el escenario nuevo falta o es inválido, el entrenamiento de Puestos no inicia. No se cambia silenciosamente al calendario viejo.
- El fixture sintético de seis guardianes sirve para probar layout y contratos. Repite definiciones actuales; no implica seis personajes diseñados ni balanceados.

## Balance observado, no prometido

El escenario de 80 enemigos de 12.2 hacía perder a la variante de Puestos con dos firmas útiles en la semilla 42. Se probó un escenario separado y se ajustó de 54 a 52 enemigos. En la simulación con Vigía y Tejedor, equipo inicial, dos brotes y botín elegido: sin firmas se pierde cerca del final; con una firma se gana con 14–19 % de núcleo; con dos, con ~34 %. La última entrada llega en el segundo 77 y la victoria, si se limpian todas las amenazas, alrededor del segundo 96–98. Son resultados de una política y semillas concretas. No prueban diversión, dificultad general ni equilibrio de todas las composiciones. [Triage y A/B](../evidence/iteracion-13/triage-21-fallos-plan13.md).

## Verificación y límites

- Pasada final: `tests/headless_checks.gd` **114 PASS**, `tests/iteration_13_combat.gd` **71/71** y `tests/iteration_12_checks.gd` **50/50**, cada una con salida 0. La compilación y los exports Web/Windows finalizaron con salida 0. La [Distribución](DISTRIBUCION.md) registra la URL pública, Sites 14, commits y ZIP. La captura diagnóstica completa con `--headless --capture` quedó esperando un frame; la configuración de semilla sí se verificó en la suite.
- Capturas Web y fixture real de vista están en `evidence/iteracion-13/`: 393×844, 844×393, 1440×900 y 320×568. En el fixture N=6 a 320×568 aparecen seis firmas en dos filas, cada blanco mide 92×64 px y SOS 44×44 px. Eso verifica layout de laboratorio, no rendimiento de seis guardianes en un teléfono real.
- La dirección visual elegida está en [concepto de escuadrón](images/plan13/concepto-escuadron-v2.png). El campo actual conserva mapa, árbol, enemigos y actores temporales de estilo pixelado. **La ilustración no está implementada como arte de producción.** Reemplazar una sola capa crearía estilos incompatibles. El siguiente paquete de arte debe producir, a la misma escala y con pivotes estables, árbol, un héroe, enemigo común, animaciones y efectos coherentes, con Carlos.
- Falta playtest humano sin guía, medición p50/p95 en dispositivo representativo y decisión sobre capacidad real superior a dos. No se afirma compatibilidad universal PC/móvil/Web por una captura emulada.

## Archivos principales

- `scripts/battle.gd`: puestos, estados de movilidad, adquisición de blanco, firmas, escenario y registros.
- `scripts/battle_view.gd`: representación del movimiento, ataques y señales sin decidir daño.
- `scripts/main.gd`, `scripts/refuge_ui.gd`: selección previa, HUD, controles y botín.
- `scripts/profile_store.gd`: identidades de roster y migración.
- `data/formations.json`, `data/runtime_profiles.json`, `data/legacy_ability_slots.json`, `data/scenarios/iteration_13.json`: contratos de datos.

El plan y el documento de Carlos siguen siendo referencias de diseño. Esta variante se evalúa por claridad de amenazas, valor de la formación y decisiones durante la pelea; no se adopta como versión final solo porque compile.
