# Iteración 18 — Amparo de rechazo

## Decisión y alcance

Evolución provisional para el Paladín: `evolution_sentinel_ward_rebuff`, con receta `sentinel_cleave` rango 2 + `sentinel_ward_cooldown` rango 1. Un Amparo resuelto prepara un básico manual durante 4 s de tiempo de simulación. La carga tiene máximo 1; un nuevo Amparo no la acumula ni reinicia. El primer básico válido la consume aunque no encuentre blancos. El tiempo se congela durante pausa y carta.

La hipótesis añade una decisión de timing y orientación: lanzar Amparo antes de entrar en el siguiente intercambio puede abrir un arco un poco más amplio y apartar a enemigos comunes que alcance el golpe. El primer corte usa +0,15 radianes de medio ángulo y 18 unidades de empuje radial. Conserva origen, dirección, alcance, daño, cadencia y cap de blancos. Sólo empuja enemigos comunes vivos alcanzados; los jefes mantienen sus reglas de movimiento e interrupción. Si un enemigo común pierde contacto con el árbol, la resolución existente de impacto deja fallar su golpe sin aturdimiento ni exposición; conserva la recuperación normal del intento. No se añade una segunda regla de cancelación. No añade daño, autoapuntado, estado permanente ni control gratuito.

Estos números son hipótesis iniciales. Aún no se validaron con jugadores; la receta de mejora de rango sí altera el cap del golpe por sus reglas existentes. El ajuste temporal no lo altera.

## Implementación

- `data/run_upgrades.json`: definición, ID, receta y parámetros temporales.
- `scripts/run_progression.gd`: entrega el efecto sólo a la instancia Paladín que eligió la evolución.
- `scripts/battle.gd`: arma al resolver Amparo, maneja el temporizador, consume en el siguiente básico válido, conserva el cap y daño existentes, empuja sólo comunes y limpia el estado al terminar o abandonar.
- `scripts/battle.gd`: corrige el contrato de `cast_instance_ability` para que Defender manual con progresión pueda lanzar habilidades aunque el modo interno de Battle siga siendo `legacy_static`. Rechaza legacy sin apuntado manual y conserva las guardas de combate pausado, carta pendiente y defensa terminada.
- `scripts/battle_view.gd`: anillo de carga, etiqueta breve, preview del cono preparado y cue que reutiliza el medio ángulo guardado en el golpe consumido. El contorno del slash usa el origen, alcance y arco reales; el barrido animado permanece dentro de ese arco.

## Hallazgo de integración

La primera prueba desde la escena Main mostró que `_battle_config_for_run()` deja el modo interno de Battle en `legacy_static`, aunque configura Defender con apuntado manual y progresión. Main enviaba la firma por `cast_instance_ability`, que antes rechazaba cualquier modo distinto de `assigned_posts`. Por eso los ensayos que llamaban directamente a métodos de combate pasaban mientras el input del HUD no podía castear Amparo. El cambio acota la excepción a Defender manual con progresión.

Esta corrección de entrada de habilidades puede cambiar la dificultad percibida respecto del build 17, porque habilita casteos reales que el HUD antes rechazaba. No se compensaron cifras: hace falta medirlo en una partida jugada antes de reequilibrar.

## Verificación local

Godot 4.7.2. Los fixtures que instancian Main exigen `MOMOI_TEST_APPDATA` absoluto y verifican que `OS.get_user_data_dir()` quede debajo de ese directorio antes de cargar la escena; sin esa condición salen con código 2. Los runs finales usaron APPDATA temporal único por proceso. El fixture de ruta silencia el SFX para aislar la prueba y liberar las voces al cerrar.

Comando reproducible en PowerShell (repetir el bloque con el script de cada prueba; genera un perfil temporal nuevo):

```powershell
$GodotExe = 'C:\ruta\a\Godot_v4.7.2-stable_win64_console.exe'
$FixtureAppData = Join-Path (Get-Location).Path ('tmp\godot18-' + [System.Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $FixtureAppData -Force | Out-Null
$env:APPDATA = $FixtureAppData
$env:MOMOI_TEST_APPDATA = $FixtureAppData
& $GodotExe --verbose --headless --path . --script tests/iteration_18_paladin_defender_route.gd
```

Para `tests/iteration_18_paladin_rebuff_visual.gd`, repetir con otro directorio temporal único y quitar `--headless`; guarda las dos capturas en `evidence/iteracion-18`. La prueba `iteration_18_paladin_rebuff.gd` también puede ejecutarse con el bloque headless.

Resultados:

- `tests/iteration_18_paladin_rebuff.gd`: 101 checks pasan; cubre receta, héroe ausente, no acumulación, fallos y consumo, congelamiento/expiración, daño/alcance/cap, arco, empuje, jefe, impacto común desplazado fuera de contacto y limpieza.
- `tests/iteration_18_paladin_defender_route.gd`: 18 checks pasan contra `Main._battle_config_for_run()`, el snapshot de `ExpeditionStore`, el handler `_request_run_ability`, pausa/carta/fin y rechazo del legacy sin control manual. El log verbose terminó sin fugas ni advertencias.
- `tests/iteration_18_paladin_rebuff_visual.gd`: captura la escena principal a 393×844 tras un Amparo exitoso por el handler de Main y durante el barrido real; ambos asserts pasan.
- Geometría de barrido probada en varios puntos de la animación: nunca sale del cono del golpe; el frame final cubre sus extremos reales.

Capturas revisadas:

- [Amparo preparado, 393×844](../evidence/iteracion-18/paladin-rebuff-ready-393x844.png)
- [Barrido real, 393×844](../evidence/iteracion-18/paladin-rebuff-sweep-393x844.png)

La captura confirma lectura del anillo y de “RECHAZO LISTO”; la acción queda concentrada alrededor del árbol por la escala de pantalla. La comprobación de combate y del cono se apoya en el runtime y la geometría, no sólo en la captura.

Logs reproducibles: `evidence/iteracion-18/godot-iteration18-paladin-rebuff-focused.log`, `godot-iteration18-defender-ability-route.log` y `godot-iteration18-paladin-rebuff-visual.log`.

## Pendiente de producto

La evidencia automatizada no demuestra diversión ni equilibrio. El smoke web de esta iteración tuvo canvas negro y `requestAnimationFrame` cercano a 1 Hz, por lo que no validó cartas ni el resultado en navegador. Root debe ejecutar la regresión/export integrada; después conviene probar si la preparación del básico produce una decisión visible y útil en una partida real antes de ajustar parámetros.
