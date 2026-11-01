# Handoff para OpenCode — continuidad de Iteración 16

Fecha de referencia: 31/10/2026. Estado: guía de ejecución; no acredita cambios, diversión ni publicación.

## Dirección de trabajo

Completar la validación e integración de la Iteración 16 sobre el proyecto local existente. La propuesta es una defensa de arena con el árbol como centro fijo: el jugador apunta una zona, el guardián activo ataca automáticamente según su patrón y cadencia, y cambiar de guardián permite responder a otra amenaza. King Dies Rich inspira ese ciclo mecánico; Mundo Momoi conserva su mundo, personajes, arte y decisiones propias. No reconstruir el producto desde cero ni perseguir paridad con sistemas o fórmulas que no fueron observados.

Primero confirmar qué ya está implementado y qué falta comprobar. Priorizar una partida completa y legible, el balance del foco manual, la conservación de progreso y las señales claras de impacto, alcance y daño al árbol. Una simulación, una exportación o una captura aislada no demuestran diversión.

## 1. Abrir el proyecto y elegir el modelo

En PowerShell:

```powershell
Set-Location 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi'
opencode .
```

En la TUI de OpenCode, abrir `/models` y seleccionar `opencode-go/deepseek-v4.1-flash`. En la sesión observada el 31/10/2026, `opencode --version` mostró `v2.2.5` y `opencode models` incluyó ese identificador; volver a comprobarlo al comenzar, porque el catálogo y la disponibilidad pueden cambiar. Si no aparece, comprobar que OpenCode Go esté conectado para este proyecto antes de editar configuración. La selección por sesión con `/models` y el formato `proveedor/modelo` están documentados por [OpenCode](https://opencode.ai/v2/docs/models/). Para una consulta puntual, la CLI también permite `opencode run --model opencode-go/deepseek-v4.1-flash "..."`.

No cambiar la configuración global de Codex (`%USERPROFILE%\.codex\config.toml`) para arrancar este trabajo. No copiar credenciales, tokens ni archivos de autenticación a la carpeta del proyecto, a logs o a Git. Si se requiere una acción de autenticación, dejar que José la realice en la interfaz de OpenCode.

## 2. Entorno ejecutable observado

- Proyecto Godot: `C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\project.godot`.
- Godot local: `%LOCALAPPDATA%\CodexTools\Godot\Godot_v4.7.2-stable_win64.exe`, observado como `4.7.2.stable.official.ed1daf0bf`.
- `Jugar.cmd` abre el proyecto con esa compilación. Desde la raíz del repo: `.\Jugar.cmd`.
- Exportaciones existentes: `exports/v16/web`, `exports/v16/site-preview` y `exports/v16/windows`. Se pueden haber quedado atrás de los cambios del código; no tomarlas como release actual sin regenerarlas y comprobarlas.
- Para ejecutar una prueba que extienda `SceneTree`:

```powershell
$godot = Join-Path $env:LOCALAPPDATA 'CodexTools\Godot\Godot_v4.7.2-stable_win64.exe'
& $godot --headless --path . --script tests/iteration_16_combat_runtime.gd
if ($LASTEXITCODE -ne 0) { throw 'Falló la prueba enfocada de combate.' }
```

Las pruebas se corren individualmente y se conserva el código de salida. `tests/iteration_16_flow_migration.gd` extiende `Node` y tiene su escena runner `tests/iteration_16_flow_migration.tscn`; ejecutarla como escena, no asumir que sirve el modo `--script`. Antes de usar una variante de runner, revisar la cabecera del test y su escena. Guardar salida en un nombre nuevo dentro de `evidence/iteracion-16/`, sin reemplazar los logs existentes.

## 3. Estado local conocido y límites de evidencia

El registro vigente [ESTADO_IMPLEMENTACION_16.md](ESTADO_IMPLEMENTACION_16.md), fechado el 31/10/2026, reporta disponible localmente la ruta Defender; apuntado manual con cadencia automática y cambio de guardián; encuentro piloto, XP, cartas y evoluciones; inventario, equipo, afinidades y migración; gemas, forja, árbol permanente, un segundo santuario de otoño, jefe y colección. También registra suites automatizadas de combate (51), combate con equipo (39), HUD/pausa (50), inventario (44), forja (61), flujo/migración (61) y árbol/gemas/santuario/colección (19), además de diagnósticos reproducibles de presión y balance. Son resultados reportados allí, no una garantía de que pasen en el estado que abra OpenCode: reejecutar lo que afecte a cada cambio.

El mismo registro informa una comprobación del refugio y de acciones parciales en Chrome de escritorio, una selección de carta consultada desde pausa y una derrota en que se conservaron recompensas. Quedan pendientes una victoria completa en ejecución real, sesiones humanas, carga de hordas, revisión de otoño/jefe, interacción visible completa de equipo/forja/colección, mezcla de audio, viewport móvil fiable y exportaciones posteriores al último cambio. El teléfono físico no está certificado. El árbol de resultados y el audio agregado también requieren revisión visual/auditiva humana.

La demo pública sigue en la Iteración 15 (Sites versión 16 según `docs/DISTRIBUCION.md`); no refleja esta rama local. Las exportaciones locales de Iteración 16 tampoco son prueba de publicación. José decidirá el alojamiento más adelante: no desplegar, publicar, cambiar URL, subir paquetes a un host ni alterar el proyecto de Sites como parte de este handoff.

## 4. Resguardo obligatorio del trabajo existente

El repo ya tenía cambios ajenos y archivos de evidencia sin seguimiento al preparar este handoff. Entre ellos estaban `docs/ESTADO_IMPLEMENTACION_16.md`, `tests/iteration_16_balance_probe.gd`, `evidence/iteracion-16/`, artefactos de iteraciones anteriores, `.playwright-cli/` y `tmp/`. La lista completa puede cambiar: al inicio y antes de cada commit, ejecutar `git status --short --branch` y revisar las diferencias.

- Mantenerse en la rama actual salvo decisión explícita de José; la rama observada era `codex/combate-con-identidad-12`, con `a1e5c0a` como último commit observado. Verificar nuevamente, no asumirlo vigente.
- No ejecutar `git clean`, `git reset --hard`, `git checkout --`, `git restore`, `git stash`, borrados recursivos ni comandos equivalentes sobre el repo o los datos de usuario.
- No usar `git add -A` ni `git add .`. No reemplazar ni reescribir archivos que ya estaban modificados o sin seguimiento. Si el trabajo necesita uno, leer su diff y confirmar que no pisa una edición concurrente; ante conflicto, continuar en archivos independientes y dejar el conflicto documentado.
- No migrar ni probar sobre el perfil real del usuario. Usar fixtures y copias temporales; verificar que la prueba no elimine, reinicie ni sobrescriba `user://` real.
- Crear evidencias con nombres únicos. No reutilizar logs, capturas ni fixtures existentes como salida.
- No modificar historia aprobada, licencias, saves, secretos ni trabajo de Carlos. No escribir lore nuevo como si estuviera aprobado.

## 5. Secuencia práctica

### Fase 0 — inventario y baseline

1. Registrar fecha, rama, último commit y estado inicial con `git status --short --branch`; separar cambios previos de los que se vayan creando. No intentar “limpiar” el árbol.
2. Leer `AGENTS.md`, `README.md`, `docs/PLAN_MAESTRO_16_REEMPLAZO.md`, `docs/PLAN_16_COMBATE_PROGRESION.md` y `docs/ESTADO_IMPLEMENTACION_16.md`. Revisar contratos, pruebas y código vigente antes de proponer una refactorización.
3. Contrastar las afirmaciones de estado con escenas, datos, scripts y pruebas. Marcar cada punto como implementado en código, comprobado automáticamente, observado manualmente o pendiente. No convertir “disponible” en “probado”.
4. Crear un mapa de archivos y dependencias del corte que se trabajará. Un solo agente debe tener la propiedad de cada archivo compartido; no delegar ediciones paralelas sobre `main.gd`, `battle.gd` o el mismo HUD.

**Salida:** nota breve del baseline y lista priorizada de defectos reproducibles. Si no se reproduce un defecto, no retocar el sistema por intuición.

### Fase 1 — recorrido completo antes de ajustar

1. Abrir con `Jugar.cmd`; completar el recorrido refugio → Guardianes/Equipo → Defender → pausa/carta → resultado → regreso al refugio.
2. Repetir con una partida que termine en derrota y otra que venza el jefe del claro. Revisar el santuario de otoño y su jefe en una sesión adicional.
3. Verificar en juego, no sólo en tests: apuntar, arrastrar, soltar, cambiar por retrato y Q/E, activar poderes, abrir/cerrar pausa y carta, reanudar con input nuevo y recuperar el resultado.
4. Antes de cambiar balance, anotar semilla/escenario, composición, guardián activo, cambios, puntos de foco, cartas, ataques fallidos, tiempo, vida final del árbol, resultado y observaciones. No registrar datos personales.

**Salida:** reproducción de cada problema y evidencia de una sesión completa. Si no hay personas disponibles, marcar el playtest como pendiente; no simular una persona con un bot.

### Fase 2 — combate, roles y balance (prioridad principal)

Seguir P04 del anexo. Revisar primero el contrato de ataques manuales ya implementado: Vigía lineal, Tejedor de área y Paladín de cono corto; sólo el activo usa básicos, cada guardián conserva sus recargas y los brotes mantienen su conducta automática. El punto pedido, el área/alcance efectivo y el impacto deben ser distinguibles. Ningún blanco puede recibir daño sólo porque el cursor pase cerca; no introducir selección oculta por IA para “arreglar” fallos.

1. Reprobar trayectorias y rangos en arena real, incluyendo foco más allá de alcance, foco sobre árbol, grupo y espacio vacío, cambio durante recarga, pausa, pérdida de foco y resize.
2. Ejecutar las pruebas enfocadas de combate y el diagnóstico de presión tras cualquier ajuste a `battle.gd`, director, calendario o unidades.
3. Comparar TTK y TTD con Vigía, Tejedor y Paladín, con 1/3/5 objetivos, focos dentro/fuera de rango, builds sin mejora y con mejoras. Mantener constante semilla, cantidad de guardianes y presupuesto de amenaza. Reportar cada matriz; no resumirla sólo en “ganó/perdió”.
4. Usar las bandas objetivo y límites de daño del anexo como hipótesis de calibración. No traducirlas directamente en cifras finales. La política automática sirve para encontrar extremos y regresiones, no para evaluar diversión, justicia percibida ni rol humano.
5. Revisar que el aviso de Corredor, canalización del Chamán, carga del Demoledor, élites y fases del jefe dan tiempo y una oportunidad real de respuesta. Medir picos y simultaneidad; no inflar vida para fabricar dificultad.

**Salida:** las tres formas de ataque fallan y conectan por su regla visible; las derrotas se explican por ataques identificables; evidencia humana o pendiente explícito sobre presión/roles. No declarar equilibrio definitivo a partir de los bots.

### Fase 3 — HUD, flujo y comprensión

Validar P02/P03 ya implementados antes de reconstruirlos. Defender debe ser la ruta normal única; comprobar que no queden Anillo, selector de modo, Entrenar/Incursión, puestos cardinales, medidores de depuración ni duplicados de navegación en la experiencia de jugador. No eliminar la lógica histórica antes de probar migración y copias.

- Revisar en combate normal, crítico, jefe, elección, pausa, victoria y derrota que se reconozcan rápidamente vida del árbol, guardián, foco, habilidades listas, progreso y resultado.
- Probar retratos, poderes, emergencia, pausa, selección de cartas, botón omitir y confirmación de abandonar con ratón/teclado y toque emulado. Cerrar overlays no debe disparar un ataque o poder accidental.
- Revisar las dimensiones del plan (320×568, 393×844, 844×393 y 1440×900) con arena poblada, sin rediseñar ahora una estrategia de portabilidad completa. Si el entorno no permite una dimensión o dispositivo fiable, registrar cuál no pudo comprobarse.
- Verificar foco de teclado, contraste, señales que no dependan sólo del color, área segura y lectura de amenazas. Capturar antes/después con tamaño y estado de juego comparables.

**Salida:** evidencias de los estados principales y lista de obstáculos de lectura. Una captura del refugio vacío no sirve como revisión del HUD de combate.

### Fase 4 — XP, inventario y economía persistente

Seguir P05–P07 sin duplicar autoridades. `run_progression.gd` debe controlar la XP, tickets, cartas y evoluciones de la partida; el HUD sólo presenta estado. Resultado/inventario conserva una única concesión por `run_id`/ID de transacción. `RunConfig` conserva la copia de equipo con la que se inició el run.

1. Confirmar que las cartas disponibles aplican a la plantilla, no repiten una opción inútil y tienen el efecto observable en ataques reales. La elección congela el combate y no rearma el disparo al cerrarse.
2. Completar visible y repetidamente: recompensa tras victoria y derrota, equipar por slot, comparación, venta/salvage, engaste y retiro, fusión, Mejorar, Reforjar y compra del árbol permanente.
3. Cerrar y abrir entre pasos; volver a reclamar el mismo resultado/ticket/`transaction_id`; comprobar que no duplica recursos ni borra piezas. Fallos de escritura y perfiles corruptos/futuros se prueban sólo con fixtures temporales.
4. Revisar migración sobre una copia identificada de cada esquema soportado: balance inicial, roster, equipo, colección y respaldo. Nunca sobrescribir un archivo real o de versión futura.
5. Comprobar el segundo santuario, su jefe y colección: lectura del escenario, entradas, reglas y recompensa. El contenido y los nombres temporales no implican aprobación creativa final.

**Salida:** dos partidas encadenadas conservan recompensas y permiten cambiar la preparación de forma visible; los recibos son idempotentes y una persona entiende qué gana, qué gasta y qué conserva.

### Fase 5 — arte, audio y rendimiento

La identidad es Momoi: árbol, guardianes y criaturas propios, con raíces y ramas como escenario y patrones legibles. De King Dies Rich se toman principios de ciclo/ritmo que fueron observados, no personajes, assets, textos, cifras ni un catálogo imaginado. No importar contenido de la referencia ni crear lore o activos finales atribuidos a Carlos.

- Mantener los assets licenciados y sus avisos. Inspeccionar pivotes y anclajes: pies asentados, orden de profundidad coherente, ataques con anticipación/viaje/impacto/recuperación y formas de tiro distinguibles además del color.
- Revisar las capturas del resultado, cartas, pausa, equipo, forja y colección sobre el estado actual; arreglar artefactos concretos. Las sprites/animaciones pueden seguir provisionales si Carlos aún no entregó los activos finales.
- Escuchar la señal de impacto/fallo en una sesión real y comprobar volumen, mezcla y utilidad; un archivo presente no demuestra que se perciba bien.
- Medir frame time/picos con hordas, proyectiles, cifras y overlays por separado en la PC disponible. Registrar configuración. Las métricas de simulación headless no se presentan como FPS de navegador o móvil.

**Salida:** lista de activos temporales, necesidades de producción para Carlos y mediciones repetibles con límites explícitos.

### Fase 6 — regresión, exportación local y documentación

1. Correr las suites enfocadas afectadas y las de regresión que correspondan; comprobar salida, fallos y logs. Como referencia del estado previo están `iteration_16_combat_runtime.gd`, `iteration_16_equipment_combat.gd`, `iteration_16_hud_flow.gd`, `iteration_16_item_inventory.gd`, `iteration_16_forge.gd`, `iteration_16_flow_migration.tscn`, `iteration_16_tree_progress.gd` y `iteration_16_evolution.gd`.
2. `tests/iteration_16_balance_probe.gd` y `tests/iteration_16_pressure_probe.gd` son diagnósticos; guardar resultados por semilla y política. No confundir una prueba de regresión con un playtest.
3. La suite histórica `tests/headless_checks.gd` tiene aserciones incompatibles con la API actual, registradas en el README (21 fallos reportados). No usarla sola para bloquear o aprobar Iteración 16; analizar si una regresión actual toca su superficie.
4. Tras los cambios finales, generar exportaciones locales Web/Windows con Godot 4.7.2, mirar los logs y arrancar los builds resultantes. En Web servir el export local por HTTP y abrirlo en navegador; comprobar consola, entrada, guardar, carta, pausa y resultado. No afirmar “export actualizado” si no se vinculó con el commit/código actual.
5. Registrar por fase: objetivo, archivos propios tocados, comportamiento antes/después, pruebas y salida exacta, screenshots/logs nuevos, revisión manual realizada, problemas abiertos y riesgos. Actualizar la documentación vigente sin reescribir historial. `docs/ESTADO_IMPLEMENTACION_16.md` ya tenía cambios al preparar este handoff: leer su diff antes de tocarlo; si hay conflicto de autoría, aportar un resumen independiente y no sobrescribir.

### Fase 7 — Git y Drive

**Git:** conservar los cambios previos. Antes de preparar un commit, revisar `git diff -- <rutas propias>`, `git diff --cached` y `git status --short --branch`. Añadir sólo rutas explícitas de la fase cerrada; el commit local debe describir el alcance real y referenciar pruebas. Si no se puede separar con seguridad una edición preexistente, no incluir ese archivo. José ya autorizó respaldar el trabajo en la rama privada de GitHub; se puede empujar esa rama tras verificar cada commit. No fusionar a main ni crear un release remoto por cuenta propia.

**Drive:** cuando haya resultados verificables, preparar un apéndice fechado para el documento compartido de diseño: resumen de alcance, estado real, evidencias y pendientes. Añadirlo sin sustituir el original de Carlos. Si la sesión de OpenCode no dispone de una conexión autorizada a Drive, dejar el texto listo para copiar y marcar la sincronización como pendiente; no afirmar que Drive quedó actualizado.

## 6. Registro de pruebas y observación humana

Para cada ejecución manual guardar, cuando sea posible: escenario/semilla, tamaño y plataforma, guardianes y equipo, secuencia de cambios, cartas y poderes, duración, resultado, vida final del árbol, errores de input/alcance, ataques enemigos que causaron daño, TTK/TTD observados y notas del jugador. Separar mediciones y citas literales breves de inferencias de diseño. No guardar información personal.

Para sesiones sin guía observar especialmente: si dentro de 30 segundos la persona entiende dónde apuntar y quién dispara; si antes del minuto 2 identifica una prioridad y cambia de patrón por una diferencia real; y si después de perder puede explicar qué dañó al árbol y qué probaría distinto. El anexo plantea 4/5 personas nuevas como señal provisional para apuntado+cambio+carta; registrar muestra y resultado, y no sustituirla con bots si no se consigue esa muestra.

## 7. Criterios para cerrar un corte

Un corte local puede describirse como verificado cuando:

- el recorrido Defender funciona de principio a resultado en una sesión real, y las pruebas automáticas relevantes pasan;
- foco, geometría y daño se corresponden; cambiar, pausar y elegir no generan ataques inesperados;
- hay evidencia de victoria y derrota y el juego explica su resultado;
- recompensas, inventario, migración y transacciones sobreviven cierres y reintentos sin duplicaciones ni pérdidas en los casos probados;
- HUD, arte, rendimiento y dispositivos se informan por separado con las dimensiones realmente verificadas;
- el estado final diferencia implementado, probado por código, observado manualmente, probado con personas y pendiente.

Si no se completa una sesión humana, una victoria, un dispositivo o una prueba de audio, cerrar sólo el trabajo técnico que sí se verificó y nombrar expresamente el pendiente. No escribir “divertido”, “balanceado”, “terminado”, “compatible” o “publicado” a partir de exportar, simular o capturar. No anunciar paridad con King Dies Rich.

## Fuentes locales y externas

- `AGENTS.md`
- `docs/PLAN_MAESTRO_16_REEMPLAZO.md`
- `docs/PLAN_16_COMBATE_PROGRESION.md`
- `docs/ESTADO_IMPLEMENTACION_16.md`
- `docs/RESEARCH_15_KING_DIES_RICH.md`
- `README.md`, `docs/DISTRIBUCION.md`, `Jugar.cmd`, `project.godot`
- OpenCode: [model selection](https://opencode.ai/v2/docs/models/) y [providers](https://opencode.ai/docs/providers)
