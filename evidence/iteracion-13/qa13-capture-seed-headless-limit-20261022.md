# Límite de verificación CLI de `--capture`

Intenté ejecutar `Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --capture` y el caso con `--seed=7319`. En headless, la captura queda esperando `process_frame` antes de imprimir `CAPTURE_RESULT`; interrumpí el proceso para no bloquear la pasada de QA. El segundo comando no llegó a iniciarse.

La prueba de `tests/headless_checks.gd` sí confirmó que el escenario diagnóstico 13 toma seed 42 al omitir `seed` y conserva 7319 cuando se especifica. Los PNG previos de `artifacts/hub.png`, `battle.png` y `result.png` se respaldaron y restauraron sin cambios. Falta observar la ruta completa del flag `--capture` en una ejecución con render/frame pump; esta prueba headless no demuestra la salida visual.
