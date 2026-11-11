# Iteración 25 — Paquete de publicación listo (sin publicar)

Fecha: 2026-11-11. Rama `codex/iter25-continuo`, fuente final `2b87395`
(`2b87395739acc2b1d78032b61018cd6d37a64311`), árbol tracked limpio al momento del build
(`tracked_dirty_count = 0`). El corte se rehízo al cierre (R8) para incluir los cambios de R5–R7.
**Estado: paquete generado y verificado en local; no se subió a itch.io ni a Drive.**
La página pública https://jjmilano.itch.io/mundo-momoi sigue sirviendo el corte 22 hasta que
José suba estos archivos.

Este documento es una lista de subida, no un recibo de publicación: todo lo que dice
«medido» se ejecutó en esta máquina y quedó en evidencia; lo que depende de itch.io se marca
como pendiente de acción externa.

## Fuente y comandos

```powershell
# 1) Export reproducible (Windows + Web) con perfil de Godot aislado
pwsh -NoProfile -File tools/build_release.ps1 `
  -WorkRoot 'C:\Users\jjmil\Documents\King dies rich KDR\work\iter25\R8\release2' `
  -OutputRoot 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\exports\iter25-release' `
  -BaselineExe 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\exports\iteracion-23\windows\MundoMomoi.exe'

# 2) Empaquetado + verificación de integridad (ZIP, CRC, extracción, SHA256SUMS)
pwsh -NoProfile -File tools/package_release.ps1 `
  -ReleaseRoot 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\exports\iter25-release' `
  -Label iter25 -WorkRoot 'C:\Users\jjmil\Documents\King dies rich KDR\work\iter25\R8\package'

# 3) Recomprobación independiente de hashes declarados
pwsh -NoProfile -File tools/package_release.ps1 `
  -ReleaseRoot 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\exports\iter25-release' -VerifyOnly
```

`tools/package_release.ps1` es nuevo en esta iteración: lee el `MANIFEST.json` que escribe
`tools/build_release.ps1`, recalcula los hashes del export, arma los ZIP con `index.html` en la
raíz (web) o `MundoMomoi.exe` (Windows), agrega licencias y `LEEME.txt`, comprueba CRC, expande
cada ZIP en un temporal y escribe `SHA256SUMS.txt` + `PACKAGES.json`. No publica ni commitea.

## Paquetes (medido)

| Paquete | Archivo en `exports/iter25-release/` | Bytes | SHA256 |
|---|---|---|---|
| Web | `mundo-momoi-web-iter25.zip` | 36.715.913 (35,02 MiB) | `e91c81556f86370c71386d889a71585426ce5a73337de6670c66c0ead26b6f1b` |
| Windows | `mundo-momoi-windows-iter25.zip` | 65.591.139 (62,55 MiB) | `2c72c9086a6efc0479af87540f736b0f76007d754e0c113b3f05cb06fedc3279` |

Artefactos crudos del export:

| Artefacto | Bytes | SHA256 |
|---|---|---|
| `windows/MundoMomoi.exe` (pck embebido) | 135.914.640 | `faf71dafb9687fa78dd66d2508df3f6f7cbf49d2b73881a3caebc6fdd40fbd34` |
| `web/index.wasm` | 39.514.754 | `fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0` |
| `web/index.pck` | 26.645.156 | `321b23b0e879b7dcd47756dcab9040d19d34eaa21de7edd0622157061a3c82ba` |
| `web/index.js` | 279.815 | `33c94cb3175f3333b82e2a3be5e8e86f77986f0aa2042b1631f6367a4e5bb6ba` |
| `web/index.html` | 5.968 | `5a1fd974f5410bcd6266f4701376e004ec5ce9879295466b4d730555080b0178` |

Export web total: 66.496.043 B en 9 archivos. Salidas del export: Windows exit 0 en 18,4 s,
Web exit 0 en 18,0 s, `forbidden_clean=true` (sin `tmp/`, `output/`, `tools/`, `CLAUDE.md`,
`AGENTS.md`, `Jugar.cmd` ni `.playwright-cli/` empaquetados). El exe quedó 4.760.128 B
(−3,38 %) por debajo del baseline de iteración 23 (140.674.768 B).

## Contenido de cada ZIP (medido)

- **Web — 16 entradas:** `index.html` en la raíz, `index.js`, `index.wasm`, `index.pck`,
  `index.png`, `index.icon.png`, `index.apple-touch-icon.png`, los dos *worklets* de audio,
  seis licencias (`licenses/Godot.txt`, `Kenney-Tiny-Town.txt`, `Kenney-Tiny-Dungeon.txt`,
  `Pixelify-Sans.txt`, `Atkinson-Hyperlegible.txt`, `ASSETS.md`) y `LEEME.txt`.
- **Windows — 8 entradas:** `MundoMomoi.exe`, las mismas seis licencias y `LEEME.txt`.
- Límites conservadores de itch.io comprobados por el script: ≤1000 archivos, ≤500 MB por
  archivo y ≤200 MB por entrada individual. El paquete real queda muy por debajo.

## Verificación ejecutada (medido)

1. **Build:** `checks.windows_ok`, `checks.web_ok` y `checks.forbidden_clean` en `true`;
   `tracked_dirty_count = 0` en el `MANIFEST.json`.
2. **Empaquetado:** 10 hashes del export recalculados contra el manifiesto (sin diferencias);
   los dos ZIP se leyeron completos (CRC válido); `Expand-Archive` en temporal devolvió
   16 archivos web y 8 de Windows con **0 diferencias** de hash contra el export.
3. **Recomprobación:** `-VerifyOnly` recorrió 11 hashes (9 de `SHA256SUMS.txt` + 2 paquetes)
   → `RESULT | PASS | release package verify`.
4. **Smoke Playwright del build web servido por HTTP** (`tools/web_qa/serve_web.py` sobre
   `exports/iter25-release/web`, escenario `probe-393.json` a 393×844): `ok=true`,
   **0 pageerrors**, **0 requestfailures**, `crossOriginIsolated=true`, canvas 393×844 y
   capturas del refugio y de Ajustes. Reporte y capturas:
   `evidence/iteracion-25/release/probe-393x844*.png` y `...report.json`.
   Se repitió el smoke sobre el build final (commit `2b87395`) y se sumó `web-battle-en-320`
   (320×568, ES→EN, combate): `ok=true`, 0 pageerrors, 0 requestfailures, canvas 320×568,
   hub EN y combate con «TREE»/«Watcher». Reporte y capturas en `evidence/iteracion-25/release/
   battle-en-320*`. Esto acredita que el paquete arranca, dibuja el refugio y responde a clics;
   no es un playtest humano ni cubre una partida completa.

## Qué se entrega en este corte

Refugio carbón/ámbar con santuarios, escuadrón, armería con Equipo/Gemas/Forja, mercado y
chatarra segura; combate de árbol fijo con foco circular, guardianes que atacan solos y
selección para poderes; mejoras por nivel con pausa y omisión; dificultad Calma/Marcha/Asedio;
kits guardados; ítems con rareza/nivel, afinidades y botín determinista; ritmo de combate y UX
móvil de la iteración 24; i18n ES/EN; guardado local por navegador/dominio.

Límites que la página debe seguir declarando: prototipo en desarrollo, balance provisional,
arte temporal (Kenney CC0 + Pixelify Sans/Atkinson OFL), **sin certificación de teléfono
físico**, sin audio real validado y con progreso que no se transfiere desde Sites ni entre
navegadores.

## Checklist de subida a itch.io (acción de José, no del bucle)

1. Entrar a `https://jjmilano.itch.io/mundo-momoi` (proyecto 5286999) → **Edit game**.
2. En **Uploads**, subir `mundo-momoi-web-iter25.zip` y marcar
   **«This file will be played in the browser»**; confirmar que itch detecta `index.html`
   como archivo de entrada y que el embed arranca en modo pantalla completa.
3. Subir `mundo-momoi-windows-iter25.zip` y marcarlo **solo Windows**; no marcar Linux,
   macOS ni Android.
4. Elegir el embed web nuevo como principal y **ocultar** (no borrar) los archivos del corte 22
   (`web 20243323`, `Windows 20243324`) para conservar el rollback.
5. Título de la página: **Mundo Momoi — Alpha 25**. Descripción: usar el texto de la sección
   siguiente (incluye controles, estado y límites).
6. Tags sugeridos (máximo razonable, en minúsculas): `tower-defense`, `action`, `pixel-art`,
   `fantasy`, `godot`, `spanish`, `singleplayer`, `prototype`, `mobile`.
7. Portada y capturas: reutilizar las de `evidence/iteracion-24/ux/` y las nuevas de
   `evidence/iteracion-25/` (refugio ES/EN 393×844, combate, refugio 1440×900). No usar
   capturas de fixtures que muestren inventario inflado sin aclararlo.
8. Declarar generación por IA en gráficos, texto y código. **No** marcar compatibilidad móvil
   certificada. Mantener gratuito, sin pagos ni donaciones; conservar el proyecto como
   `unlisted`/por enlace si se quiere evitar el catálogo.
9. Al terminar: leer la página como anónimo (HTTP 200, título Alpha 25, embed nuevo y descarga
   Windows 25), capturar la evidencia en `evidence/iteracion-25/` y recién entonces actualizar
   `README.md` y `docs/DISTRIBUCION.md` citando los IDs nuevos.
10. Rollback: reactivar el embed 22 (`20243323`) y la descarga 22 (`20243324`), y restaurar el
    título/descripción anteriores. Los archivos quedan conservados en itch.

## Descripción lista para pegar (ES)

> **Mundo Momoi — defensa activa (Alpha 25, prototipo)**
>
> Defiende un árbol sagrado con dos o tres guardianes. El árbol dispara hacia donde apuntás
> (tocá o arrastrá en la arena); los guardianes atacan solos y sus poderes se activan
> eligiéndolos con el retrato, Q/E o los botones inferiores. Cerrá la partida con mejoras por
> nivel, dificultad Calma/Marcha/Asedio y kits guardados que cambian la siguiente defensa.
>
> - Refugio con santuarios, escuadrón y armería (equipo, gemas, forja, mercado y chatarra).
> - Ítems con rareza y nivel, afinidades y botín determinista por semilla.
> - Interfaz en español e inglés (Ajustes → Idioma); guardado local por navegador.
> - Windows: descargá el ejecutable y jugá sin conexión a internet.
>
> Es un prototipo en desarrollo: el balance es provisional, el arte todavía es temporal y el
> juego se generó con asistencia de IA (código, texto y gráficos). No certificamos
> compatibilidad con teléfonos físicos; en móvil la página puede ofrecer intentarlo con aviso.
>
> Controles: arrastrá/tocá para apuntar; Q/E o retratos para cambiar de guardián; 1/2 o botones
> para poderes; R emergencia; espacio pausa.

## Bloqueos y límites

- **Subir y publicar:** requiere credenciales de la cuenta de itch.io y una acción externa;
  queda fuera del bucle por protocolo. El paquete está listo.
- **Subir a Drive:** no lo hace el agente.
- **Teléfono físico y audio real:** no disponibles en este entorno; la validación queda
  pendiente de una persona.
- El paquete no debe describirse como «Alpha 25 publicado» hasta que la lectura anónima de la
  página muestre los archivos nuevos.

## Evidencia

- `evidence/iteracion-25/release/MANIFEST.json` — manifiesto del export (commit, hashes, checks).
- `evidence/iteracion-25/release/PACKAGES.json` — recibos de los ZIP (entradas, hashes, extracción).
- `evidence/iteracion-25/release/SHA256SUMS.txt` — hashes publicables.
- `evidence/iteracion-25/release/probe-393x844*.png` + `.report.json` — smoke del build final.
- `evidence/iteracion-25/release/battle-en-320*` — captura EN del build final (combate).
- Logs del bucle: `C:\Users\jjmil\Documents\King dies rich KDR\work\iter25\R8\` (R2 en `R2`).

## Referencias

- [Guía oficial HTML5 de itch.io](https://itch.io/docs/creators/html5)
- [Guía de calidad de itch.io](https://itch.io/docs/creators/quality-guidelines)
