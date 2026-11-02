# Cierre 20 — encargo ejecutable para DeepSeek

Fecha: 02/11/2026. José autoriza continuar con DeepSeek al agotarse la cuota de Luna. Todos los Luna de implementación/revisión se detuvieron por límite de uso. No hay otro escritor autorizado de runtime mientras dure este encargo. Coordina Codex; no reanudar la sesión antigua de Plan17.

## Objetivo finito

Cerrar y verificar el experimento 20 que YA está implementado parcialmente. No empezar otro juego, motor, economía o catálogo. Conservar cada cambio existente y terminar los bordes pendientes. Entregar código coherente, pruebas, capturas reales y exports locales identificados. **No publicar ni hacer merge**: Codex revisa y actualiza itch después. No enviar mensajes, tocar cuentas, compartir secretos, cambiar configuración global ni ejecutar APKs.

## Línea base y propiedad

Repo: `C:/Users/jjmil/Documents/ChatGPT/Mundo Momoi`, rama privada `codex/combate-con-identidad-12`. HEAD reciente `babcb01` y commits previos `fa809a0`, `a6a4711`, `7ee573b`, `81bba25`, `9438b42`. Verificar Git antes de actuar. Hay cambios SIN COMMIT de los Luna que debes conservar y completar, no restaurar ni sustituir con el HEAD.

Puedes modificar: `scripts/battle.gd`, `main.gd`, `arena_camera.gd`, `run_hud.gd`, `battle_view.gd`, `refuge_ui.gd`; `data/tree_command_20.json`, nuevo `data/scenarios/iteration_20_horde.json`; tests de iteración20 y ajustes justificados de aserciones obsoletas en tests históricos; docs `COMBATE_20_DISENO.md`, `COMBATE_20_UI.md`, `PRESION_20.md`, un nuevo `CIERRE_20_DEEPSEEK.md`; evidencia propia bajo `evidence/iteracion-20/deepseek-close/`. No editar investigación APK de Codex, README/AGENTS ni distribución pública sin acordarlo. No tocar perfiles reales, archivos ajenos sin seguimiento, historial, binarios APK, `.codex`, autenticación o configuración de proveedores.

Prohibido `git add .`, `git add -A`, clean/reset/restore/stash/destrucciones. Staging por rutas explícitas, conservando cualquier staging ajeno. Puedes hacer commits locales de las rutas terminadas y verificadas; no push/merge/release/publicación. Un commit parcial debe decir qué no está cerrado.

## Decisiones confirmadas de José

1. Árbol fijo, apuntado manual por cursor/dedo. Foco circular radio45 y alcance300 medido al CENTRO solicitado desde CENTER; emisor visual es CENTER+(0,-36).
2. Todos los guardianes hacen básicos automáticos simultáneos. Selección por modelo/retrato/QE/swipe cambia poderes disponibles, nunca el básico ni aim del árbol.
3. Básico del árbol es AoE en el círculo y solo consume cadencia al haber objetivo. No copiar código propietario: ya existe implementación propia en Battle.
4. Sin los pequeños brotes/add-ons en20 ni su configuración visible; conservar saves/compra histórica. Derrota por árbol. Héroes con animación/personalidad, SIN HP nuevo.
5. Mayor fluidez: listo sin blancos queda listo; no gastar recarga vacía ni acumular ráfagas al reanudar. Las mejoras y los poderes conservan IDs, equipo y recargas propias.
6. No agregar paneles ni datos técnicos al HUD. Círculo ámbar para foco del árbol; halo menta para héroe seleccionado. Árbol y héroes visibles, frentes legibles en portrait.

## P0: terminar y comprobar los bordes de entrada

Revisión independiente detectó tres pendientes, todavía no declarados corregidos:

- `ArenaCamera._gui_input`: mouse-up huérfano (sin pressed previo, por ejemplo tras blur) no debe reactivar manual_firing. Inyectar evento y comprobar que no apunta ni dispara. Un ciclo down→drag→up normal debe seguir funcionando.
- Pérdida de foco/aplicación pausada: limpiar input sostenido y estado pressed. Android/iOS distinguen application pause/resume de WM window focus; atender notificaciones soportadas por Godot y comprobar rutas programáticas. No afirmar prueba física por esa inyección.
- Portrait con tres guardianes: Q/E, tap en modelo/retrato y swipe deben dejar visible el retrato seleccionado. El roster tiene scroll estrecho; usar ensure_control_visible o equivalente sin entrar en bucle. Conservar SWIPE-SELECT pedido por Carlos: zona roster, umbral~32px, un cambio por release; tap selecciona solo si no hubo swipe. Evitar conflicto con arrastre nativo del ScrollContainer en esa misma zona. Nunca gastar poderes al seleccionar.

El parche de composición ya intenta fit de bounds críticos~720u y backdrop center-crop para eliminar bandas planas, sin estirar el mundo ni ocultar frentes. Revisar capturas a320×568 y393×844. No revertir al mapa pequeño centrado con bandas verdes. No usar cover vertical que recorte amenazas para disimular. HUD inferior compacto; targets principales>=44px. Reusar el código existente, no reescribir UI.

## P0: cerrar Battle y horda con evidencia honesta

Ya existen perfil20, círculo, cap de básicos Mage y horda20. Revisar lo que está escrito antes de agregar nada:

- Árbol14 daño/0.70s, círculo45, rango300; todos los candidatos con collider intersectando el círculo, sin falloff ni consumir CD al vacío. Preview.radius/attack_kind se usan en view. Pulse VFX no aplica daño adicional. Legacy15/19 queda intacto.
- Guardianes×1.08 daño y×0.92 intervalo; posición en anillo132; sin persecución. La última orden agregó `guardian_basics.mage_max_targets=4`: limitar SOLO básico automático del Tejedor a4 víctimas por cercanía al centro + ID estable. Poderes y árbol conservan AoE completa. Test>4 blancos y confirmar que el cap no alcanza otras fuentes. No nerfear globalmente ni inflar HP.
- El calendario20 tiene42/54/66 enemigos,162 total con jefe, caps18/25/40, jefe~172s, cola40 y defer_entire_event. Histórico16 intacto. Revisión del director debe confirmar cola, caps por capítulo, pausa/final y ninguna supresión silenciosa.
- Antes del capMage4, el probe dio2guardianes AFK0/3 vs focoideal3/3; con3guardianes AFK3/3 conservando90.8%core y primer daño193s, conpico18vivos. Eso era insuficiente para agencia del jugador. Después del capMage4, repetir UNA tanda de12 corridas para informar qué cambió; no ajustar infinitamente para ganar con un bot ni prometer diversión.
- El probe usa Battle, sin Main; dos/tres héroes, semillas17/42/73, sin powers/emergencia, cartas omitidas. Los premios automáticos por capítulo siguen activos: registrar diferencias de avance. Tres semillas dieron mismafirma; no presentarlo como probabilidad estadística.

## Pruebas y seguridad de perfiles

Godot REAL: `C:/Users/jjmil/AppData/Local/CodexTools/Godot/Godot_v4.7.2-stable_win64_console.exe`. No está en PATH. No instalar otro motor.

Cualquier proceso que instancie Main o un export debe iniciar con `APPDATA` ABSOLUTO temporal distinto del real y `MOMOI_TEST_APPDATA` igual, mediante ProcessStartInfo.Environment ANTES de arrancar. No confiar en un --user-data-dir que no se probó. Los fixtures comprueban el marcador y user://. Conservar perfiles reales.

Ejecutar suites adecuadas y registrar logs/códigos, sin raw transcripts ni base64:

- `tests/iteration_20_combat.gd` (último total antes capMage99; no tratar contador como objetivo).
- `tests/iteration_20_horde.gd` (último52).
- `tests/iteration_20_pressure_probe.gd -- --scenario=iteration_20_horde`.
- `tests/iteration_20_hud.gd` y `tests/iteration_20_mobile_composition.gd`: ventanas nativas, noheadless para capturas; `--capture --capture-hold`, `--output-dir=RUTA` si existe. Leer args reales.
- Regresión:16combat_runtime,16hud_flow,16item_inventory,17armory,19damage_summary,19result_flow (capturas con salida propia), y escena `tests/iteration_16_flow_migration.tscn` (NO --script). Las aserciones viejas de escenario16 pueden necesitar actualizarse a Main20; conservar migración, diarios, transacciones y premios.
- No ejecutar Godot simultáneamente con ediciones incompletas que invaliden un resultado. Si falla, entender y corregir; no borrar checks útiles. Distinguir fallo del producto y fixture obsoleto.

Al congelar runtime y pasar suites, avisar en el estado. Revisar screenshot real, no solo propiedades. Una captura o simulación no equivale a playtest humano ni teléfono.

## Rendimiento y export local

La línea base19 en `RENDIMIENTO_20.md` es nativaWindows en laptop RTX3070: p95~8ms18enemigos y~11ms60, noAndroid/web. No sobrescribir archivos baseline.

Antes de repetir `tests/iteration_20_performance.gd`, permitir salida separada `--output-dir=...` y APPDATA por marcador (el harness actual fija appdata-native; conservar protección). Reemplazar llamadas de fixture a `_manual_attack` viejo por la ruta real actual del círculo y skills; registrar qué habilidades realmente se aceptaron. El fixture original agrupa Brotes: declarar ese límite. Reportar mínimos vivos, efectos activos, drawcalls,p50/p95/máximo; no convertir tiempo headless en FPS. No ajustar rendimiento para ocultar problemas ni optimizar sin cuello medido. Una pasada controlada nueva alcanza para detectar regresión; repetir solo si hay anomalía.

Cuando fuente esté coherente/commiteada, exportar Web y Windows localmente a `exports/v20-focus-20261102/{web,windows}`. Usar APPDATA habitual SOLO para el comando editor `--export-release` porque allí están las plantillas; no instancia Main. El arranque del exe empaquetado vuelve a APPDATA temporal. Documentar HEAD exacto, dirty, Godot4.7.2, códigos y SHA256. No publicar ni subir paquetes.

El packager propio `tools/build_itch_packages.py --label20` (en CLI usar `--label 20`) puede preparar ZIP desde manifiesto, pero Codex es dueño de distribución. No tocarlo sin necesidad. Itch público actual sigue19: `https://jjmilano.itch.io/mundo-momoi`; usuario ya resolvió login/correo y autorizó alpha pública por enlace. No hay que pedirle otra confirmación de publicación, pero Codex revisa20 antes de sustituir19. Conservar Sites15 y guardados por dominio.

## Reporte y aviso de fin

Escribir periódicamente `evidence/iteracion-20/deepseek-close/STATUS.json` con status running|complete|blocked, fase, archivos poseídos, último avance real, pruebas ejecutadas y pendientes; no incluir secretos. Al cerrar, `docs/CIERRE_20_DEEPSEEK.md` y STATUS final con commits/logs/export/limitaciones y qué queda para Codex. Mantener el estado al día es el aviso a Codex, no enviar mensajes externos.

Trabajar por fases: inventario→entrada/UI→regresión→probe final→capturas→rendimiento→export. No agregar funciones que alarguen el encargo. Si falla un paso tres veces por misma causa, registrar diagnóstico preciso y avanzar en algo independiente; no bucle de recuperación. Límites humanos: comodidad móvil, mezcla escuchada, diversión y balance final permanecen pendientes, aunque todas las pruebas pasen.
