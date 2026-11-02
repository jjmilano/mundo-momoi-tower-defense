# Iteración 20 — línea base gráfica de rendimiento

**Fecha:** 2 de noviembre de 2026

**Línea base:** `431da1fcf463d735a0bed3efc5e0b01fe9761476` (`codex/combate-con-identidad-12`)
**Resultado:** tres pasadas gráficas nativas, con 240 muestras por caso y sin errores del harness.

## Recomendación

Esta prueba no muestra una razón local para cambiar de motor: con los 18 enemigos de la densidad normal del escenario, el p95 mediano quedó entre **7,67 y 7,84 ms** en ambas ventanas. A 60 enemigos el p95 mediano quedó cerca de 11 ms, aunque el peor frame observado llegó a **21,33 ms**. Es una línea base de esta laptop; no alcanza para decidir compatibilidad ni rendimiento en navegador o teléfono.

## Qué se midió

El harness [iteration_20_performance.gd](../tests/iteration_20_performance.gd) inicia `scenes/main.tscn` y la ruta Defender real en una ventana de Windows: `Main`, `ArenaCamera`, `BattleView` y `RunHUD`. Cada caso prepara 18, 25, 40 o 60 Brotes, mantiene el apuntado y la simulación activos e incluye un disparo manual de la ruta de combate para tener proyectiles reales en la muestra. No dibuja contadores técnicos sobre el juego. La captura 60, rotulada como **fixture de carga**, muestra el estado medido con el HUD del producto:

- [Fixture de carga 1440×900, 60 enemigos](../evidence/iteracion-20/fixture-carga-1440x900-60-enemigos.png)
- [Fixture de carga 393×844, 60 enemigos](../evidence/iteracion-20/fixture-carga-393x844-60-enemigos.png)
- [Fixture de carga 1440×900, 18 enemigos](../evidence/iteracion-20/fixture-carga-1440x900-18-enemigos.png)
- [Fixture de carga 393×844, 18 enemigos](../evidence/iteracion-20/fixture-carga-393x844-18-enemigos.png)

Se desactivó VSync y se dejó el límite de FPS sin tope. Tras 60 frames de calentamiento se midieron 240 intervalos de reloj entre `RenderingServer.frame_post_draw`; incluye espera/planificación del motor y trabajo del render, no separa CPU de GPU. Se repitieron los ocho casos tres veces en secuencia. La tabla presenta la mediana de p50 y p95 entre pasadas, el rango observado de p95 y el peor máximo de las tres. `Draw calls` es el máximo por frame.

| Ventana nativa | Enemigos cargados (mínimo vivos) | p50 mediano | p95 mediano (rango entre pasadas) | Máximo observado | Draw calls máx. |
|---|---:|---:|---:|---:|---:|
| 1440×900 | 18 (15) | 6,06 ms | 7,67 ms (7,64–8,21) | 13,97 ms | 329 |
| 1440×900 | 25 (22) | 6,07 ms | 8,94 ms (8,43–12,16) | 16,98 ms | 350 |
| 1440×900 | 40 (37) | 6,12 ms | 10,77 ms (9,26–10,97) | 18,96 ms | 384 |
| 1440×900 | 60 (57) | 7,21 ms | 10,88 ms (10,68–10,97) | 21,33 ms | 429 |
| 393×844 | 18 (15) | 6,06 ms | 7,84 ms (7,25–8,25) | 14,74 ms | 329 |
| 393×844 | 25 (22) | 6,07 ms | 9,03 ms (7,99–9,84) | 12,77 ms | 350 |
| 393×844 | 40 (37) | 6,32 ms | 10,18 ms (9,99–10,40) | 16,32 ms | 384 |
| 393×844 | 60 (57) | 7,08 ms | 10,74 ms (10,25–11,23) | 20,13 ms | 425 |

El recuento entre paréntesis es el mínimo que siguió vivo durante las muestras: los ataques reales eliminaron algunos enemigos. El escenario usa únicamente Brotes repartidos en cuatro frentes para aislar el coste de una horda; no reproduce la composición ni el calendario completo de una oleada normal. El HUD sí es el real, pero no se midió una carta de mejora. El máximo de efectos activos observado fue 2; el máximo de efectos de proyectil, 1.

## Máquina y aislamiento

- Lenovo Legion 5, modelo 82JQ; AMD Ryzen 7 5800H, 16 procesadores lógicos; 32 GB de RAM.
- NVIDIA GeForce RTX 3070 Laptop GPU; controlador 595.97; OpenGL 3.3 / renderer `gl_compatibility`.
- Windows 11 Home Insider Preview, build 26220; Godot `4.7.2.stable.official.ed1daf0bf`.
- Con corriente y plan Legion Performance Mode. El equipo también reporta un monitor virtual 3440×1440 y el panel NVIDIA 2560×1600; el juego se midió en ventanas, no a pantalla completa.
- No se cerraron otras aplicaciones de la sesión. No es un banco de pruebas aislado ni controlado térmicamente.
- Antes de instanciar `Main`, el harness exigió `APPDATA` y `user://` bajo `evidence/iteracion-20/appdata-native`. El resultado registra ambos controles como correctos. Ese perfil está excluido del commit por [.gitignore](../evidence/iteracion-20/.gitignore).

## Lectura y límites

Como referencia, un presupuesto de 16,67 ms por frame corresponde a 60 Hz. El p95 mediano quedó por debajo en los ocho casos; los máximos superaron ese umbral en parte de las ejecuciones, sobre todo con 40–60 enemigos. La densidad de producción de 18 se mantuvo holgada en esta PC. El salto a 60 no produjo una caída sostenida en p95, pero sí picos de 20–21 ms.

Los enemigos son un fixture de carga, no una partida humana. No mide diversión, legibilidad, todas las composiciones, creación prolongada de cartas/efectos, rendimiento del export web, navegador, GPU integrada ni teléfono. `393×844` es solo el tamaño de una ventana nativa en esta laptop: no es emulación certificada de pantalla ni validación física.

## Evidencia reproducible

- [Resumen agregado de tres pasadas](../evidence/iteracion-20/frame-time-summary.json)
- [Pasada final](../evidence/iteracion-20/frame-time.json), [pasada 2](../evidence/iteracion-20/frame-time-run2.json) y [pasada 1](../evidence/iteracion-20/frame-time-run1.json)
- [Log de la pasada final](../evidence/iteracion-20/performance-native-run.log) y [log de la pasada 2](../evidence/iteracion-20/performance-native-run2.log)

La ruta visual de Iteración 17 sigue siendo la referencia previa; este harness no modifica `battle.gd`, `battle_view.gd` ni `main.gd`. Para repetir en Windows con el mismo aislamiento:

```powershell
$env:APPDATA = Join-Path (Resolve-Path '.').Path 'evidence\iteracion-20\appdata-native'
New-Item -ItemType Directory -Path $env:APPDATA -Force | Out-Null
& 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe' --path . --script tests/iteration_20_performance.gd -- --capture --capture-hold
```

No ejecutar con `--headless` para obtener FPS o frame-times gráficos. Esta medición establece únicamente el comportamiento nativo de Windows en la máquina indicada.
