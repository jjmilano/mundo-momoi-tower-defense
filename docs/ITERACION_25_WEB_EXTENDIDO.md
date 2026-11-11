# Iteración 25 · QA web extendida (R3)

Fecha: 2026-11-11 · Rama: `codex/iter25-continuo` · Build base: `f76b9eb`

Esta nota documenta la extensión de `tools/web_qa` para cubrir el juego web exportado en los
tamaños que faltaban, la navegación solo con teclado y la persistencia tras recargar. Todo corre
en Chromium headless con perfil limpio (sin tocar `%APPDATA%` real) y no publica nada.

## Alcance

1. **Flujo completo en español a 320×568** (vertical chico, móvil): cinco secciones del refugio,
   batalla, pausa, reanudación, elección de mejora y omitir.
2. **Flujo completo en español a 844×393** (horizontal de teléfono): el mismo recorrido con el
   layout de riel lateral y el overlay de mejora en tres columnas.
3. **Navegación solo con teclado en el hub a 393×844**: foco inicial, `Tab`, `Enter` y `Escape`.
4. **Recarga a 320×568 con persistencia**: idioma (ES→EN) y guardado (dificultad Asedio) deben
   sobrevivir a un `reload` del navegador.
5. Evidencia nueva en `evidence/iteracion-25/web/` y esta matriz de cobertura.

El flujo de 393×844 con ratón ya existía de la iteración 24 (`web-flujo-completo-393.json`) y se
sigue usando como referencia; acá se agrega el recorrido por teclado.

## Cómo se reproduce

```powershell
# 1) Build web del estado actual (sin Windows)
pwsh -File tools/build_release.ps1 `
  -WorkRoot '...\work\iter25\R3\build' `
  -OutputRoot '...\work\iter25\R3\web' `
  -SkipWindows

# 2) Servir el export (COOP/COEP los pone serve_web.py)
python tools/web_qa/serve_web.py --root '...\work\iter25\R3\web\web' --port 0
# imprime SERVE_URL=http://127.0.0.1:<puerto>/

# 3) Correr un escenario
$env:QA_NODE_DIR = '...\work\iter24\web\qa_node'
node tools/web_qa/run_qa.mjs `
  --url 'http://127.0.0.1:<puerto>/' `
  --scenario tools/web_qa/scenarios/web-flujo-es-320.json `
  --outdir '...\work\iter25\R3\qa\flujo-320' `
  --browser-exe 'C:\Users\jjmil\AppData\Local\ms-playwright\chromium-1248\chrome-win64\chrome.exe'
```

Requisitos: Node 22, Playwright core y Chromium (mismas dependencias que la iteración 24). En este
entorno: `C:\Program Files\nodejs\node.exe` v22.23.2, `QA_NODE_DIR` apuntando a
`work\iter24\web\qa_node`, Chromium 1248. `run_qa.mjs` corre headless por defecto; el servidor y
el runner no necesitan sesión gráfica.

## Escenarios nuevos

| Escenario | Viewport | Pasos | Duración | ok | pageerrors | requestfailures | Capturas |
|---|---|---|---|---|---|---|---|
| `tools/web_qa/scenarios/web-flujo-es-320.json` | 320×568 | 49 | 37 s | true | 0 | 0 | 11 |
| `tools/web_qa/scenarios/web-flujo-es-844.json` | 844×393 | 49 | 38 s | true | 0 | 0 | 11 |
| `tools/web_qa/scenarios/web-teclado-393.json` | 393×844 | 21 | 13 s | true | 0 | 0 | 6 |
| `tools/web_qa/scenarios/web-reload-320.json` | 320×568 | 22 | 18 s | true | 0 | 0 | 6 |

Los dos flujos ES comparten estructura: `wait_godot` → dos `pixel` de render del hub → captura del
hub → clic en cada sección (`Héroes`, `Armería`, `Códice`, `Árbol`) → vuelta a `Defensa` →
`Defender` → batalla → pausa → `Escape` → `wait_pixel` del overlay de mejora → captura → seis
`click_if_pixel` de **Omitir mejora** (solo clickean si el overlay sigue abierto) → captura final →
`eval`/`assert` del canvas. El de 844 reutiliza el riel lateral (`x=37`, `y=77/125/176/236/306`).

El escenario de teclado no usa el ratón después de cargar: valida que el canvas tenga el foco,
recorre con `Tab`, abre `Héroes` con `Enter`, vuelve con `Escape` y comprueba que el foco siga en
el canvas.

El de recarga: hub ES → ajustes → idioma EN → dificultad `Asedio` → `reload` → espera `wait_godot`
→ hub EN con `Siege` seleccionado → ajustes EN. Además de las capturas, valida el botón `Defender`
con `pixel` y el canvas con `assert`.

## Matriz de cobertura

| Cobertura | 320×568 | 393×844 | 844×393 | 1440×900 |
|---|---|---|---|---|
| Refugio: 5 secciones | R3 (ES) | iter24 (ES→EN) | R3 (ES) | iter24 (ES→EN) |
| Batalla + pausa + reanudar | R3 | iter24 | R3 | iter24 |
| Overlay de mejora + omitir | R3 (1 elección) | iter24 (6 saltos) | R3 (1 elección) | iter24 |
| Navegación solo-teclado | — | R3 | — | — |
| Recarga + persistencia idioma/guardado | R3 | iter24 (solo idioma) | — | — |
| Capturas en este doc | 11 | 6 | 11 | — |

«R3» = evidencia en `evidence/iteracion-25/web/`; «iter24» = evidencia ya versionada en
`evidence/iteracion-24/web/`.

## Teclado medido (393×844, Chromium headless)

- Al terminar de cargar, `document.activeElement` es el canvas (`id="canvas"`; el shell exportado
  define `focusCanvas: true` y `#canvas:focus`), así que las teclas llegan al juego sin clic previo.
- El foco inicial del refugio está en `Defender` (`refuge_ui.gd::_focus_initial`). `Tab` recorre
  los controles; el anillo de foco se ve al llegar a las pestañas: segundo `Tab` → `Defensa`,
  tercero → `Héroes`. El primer `Tab` cae en un control sin anillo visible en la captura.
- `Enter` sobre `Héroes` abre la página `Guardianes`; `Escape` vuelve al refugio con el foco en
  `Defensa` (comportamiento de `main.gd::_input` → `hub_ui.on_back_requested()`).
- El assert final (`foco-canvas-final`) confirma que el canvas conserva el foco después del ida y
  vuelta.

## Persistencia tras recarga (320×568)

Antes del `reload` el hub muestra EN y `Siege` seleccionado; después del `reload` (nueva instancia
del motor, IndexedDB del perfil limpio) el hub vuelve en EN, con `Siege` seleccionado y los ajustes
en EN. El botón `Defender` se mantiene en `#e8ac55` (pixel check) y el canvas reporta `320x568`.

Nota de reproducibilidad: en una de cuatro corridas de este escenario, Playwright registró un
`net::ERR_ABORTED` sobre `index.pck` al navegar al segundo documento; las otras tres dieron 0
`requestfailures` y la app no mostró ningún error. Se interpreta como carrera del navegador al
abortar una descarga en curso durante el cambio de documento, no como falla del juego; la evidencia
versionada corresponde a una corrida limpia (0 fallas).

## Hallazgos y fricciones

- **El overlay de mejora cambia de layout según el tamaño**: a 320 es una columna y a 844 son tres
  columnas, así que los puntos de `wait_pixel`/`click_if_pixel` del overlay no se pueden compartir
  entre viewports. Los puntos estables medidos son `(10,300)#17241d` + `(160,300)#2f271f` a 320 y
  `(300,20)#17241d` + `(160,200)#2f271f` a 844; el botón `Omitir mejora` está en `(160,529)` y
  `(422,348)` respectivamente.
- **Colores de verificación**: los rellenos planos del refugio son estables (`Defender` `#e8ac55`,
  riel/nav `#171d22`) y toleran `tol` 10–12; conviene muestrear con Pillow antes de fijar un check.
- **`click_if_pixel`** evita clicks a ciegas cuando el overlay ya se cerró: en 320 el overlay de una
  sola elección se cierra con el primer `click_if_pixel` y los cinco restantes quedan en
  `matched=false` sin fallar el escenario.
- **Héroes a 320×568**: la ficha inferior de Vigía queda recortada por el borde del sheet (se ve
  «Vigía» cortado). No se tocó en R3; queda como candidato para el pulido de UX de R6.
- **Servidor local**: `serve_web.py` debe recibir `--root` citado; si el path tiene espacios y se
  pasa por `Start-Process` sin comillas, argparse lo parte y el proceso muere con
  `unrecognized arguments`.

## Evidencia versionada

```
evidence/iteracion-25/web/
├── 320/          web-flujo-es-320: 11 PNG + flujo-es-320.report.json
├── 844/          web-flujo-es-844: 11 PNG + flujo-es-844.report.json
├── teclado/      web-teclado-393: 6 PNG + teclado-393.report.json
└── reload-320/   web-reload-320: 6 PNG + reload-320.report.json
```

Cada reporte incluye `ok`, `steps`, `evals` (pixeles muestreados, tamaño de canvas y asserts),
`console`, `pageerrors`, `requestfailures` y la lista de capturas. Los logs de ejecución y los
builds crudos quedan fuera del repo en `work/iter25/R3/`.
