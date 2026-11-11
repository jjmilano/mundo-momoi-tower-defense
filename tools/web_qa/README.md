# tools/web_qa — harness de QA del build web (Mundo Momoi)

Scripts reproducibles para servir el export web de Godot y recorrerlo con Chromium
headless (Playwright), juntando capturas, consola, errores de página y fallos de red.

No incluye binarios ni `node_modules`: el harness usa dependencias instaladas fuera del
repo y el navegador ya instalado en la máquina.

## Requisitos

- Python 3 (sirve el build; sólo usa la librería estándar).
- Node.js 20+ y `playwright-core` instalado en un directorio externo al repo:
  ```powershell
  mkdir C:\qa_node; cd C:\qa_node
  npm init -y
  npm install playwright-core@1.65.0
  ```
- Un Chromium/Chrome compatible con Playwright. Por defecto se usa
  `%LOCALAPPDATA%\ms-playwright\chromium-1248\chrome-win64\chrome.exe`; se puede
  cambiar con `--browser-exe` o con la variable de entorno `QA_BROWSER_EXE`.

## Servir el build

`file://` no funciona con WASM: hay que servir por HTTP y con los headers COOP/COEP.

```powershell
python tools/web_qa/serve_web.py --root exports/iter24/web --port 18724
# imprime SERVE_URL=http://127.0.0.1:18724/
```

`serve_web.py` agrega `Cross-Origin-Opener-Policy: same-origin`,
`Cross-Origin-Embedder-Policy: require-corp`, MIME correcto para `.wasm` y `.pck`,
`Cache-Control: no-store`, y falla si el puerto ya está ocupado (no comparte el bind).

## Ejecutar un escenario

```powershell
$env:QA_NODE_DIR="C:\qa_node"   # dir que contiene node_modules\playwright-core
node tools/web_qa/run_qa.mjs `
  --url http://127.0.0.1:18724/ `
  --scenario tools/web_qa/scenarios/web-flujo-completo-393.json `
  --outdir C:\...\work\iter24\web\flow393
```

Salidas: `<outdir>/<prefix>-<paso>.png` y `<outdir>/<prefix>.report.json` con pasos,
consola, `pageerrors`, `requestfailures`, capturas y `evals`. Exit code 0 si todos los
pasos se completaron; 1 si falló un paso; 2 error fatal.

## Formato del escenario

```json
{
  "name": "web-flujo-completo-es-en-393x844",
  "prefix": "web",
  "viewport": {"width": 393, "height": 844, "deviceScaleFactor": 1, "isMobile": true, "hasTouch": true},
  "steps": [
    {"type": "wait_godot", "timeoutMs": 180000},
    {"type": "wait_ms", "ms": 2000},
    {"type": "shot", "name": "es-393x844-00-hub"},
    {"type": "click", "x": 196, "y": 725}
  ]
}
```

Pasos disponibles:

| tipo | campos | uso |
| --- | --- | --- |
| `wait_godot` | `timeoutMs` | espera a que el canvas tenga tamaño y desaparezca `#status` |
| `wait_ms` | `ms` | pausa fija |
| `wait_for` | `expr`, `timeoutMs` | espera una expresión JS en la página |
| `shot` | `name` | captura PNG |
| `click` / `move` | `x`, `y`, `button`, `clickCount` | entrada de mouse (coordenadas CSS = canvas 1:1) |
| `wheel` | `deltaX`, `deltaY`, `x?`, `y?` | rueda |
| `key` | `key` | tecla (ej. `Escape`) |
| `reload` | — | recarga la página (persistencia) |
| `eval` / `assert` | `expr`, `name` | evalúa JS y lo guarda / falla si no es `true` |
| `pixel` | `checks`, `name` | muestrea píxeles de la captura y los registra |
| `click_if_pixel` | `checks`, `target`, `shot?` | click sólo si los píxeles coinciden (para overlays modales) |
| `wait_pixel` | `checks`, `mode`, `timeoutMs`, `pollMs` | espera a que los píxeles coincidan (`match`) o dejen de coincidir (`mismatch`) |
| `repeat` | `times`, `steps`, `label?` | repite pasos anidados (los shots llevan sufijo `@label-rN`) |
| `wait_actions` | `file`, `timeoutMs`, `pollMs` | piloteo interactivo: espera `{actions:[...]}` o `{finish:true}` |

`checks` es una lista AND de `{x, y, color:"#rrggbb", tol}`. Sirve para detectar
overlays del juego que no exponen DOM (por ejemplo el panel «ELEGÍ UNA MEJORA», que
pausa el combate hasta elegir u omitir).

## Escenarios incluidos

- `scenarios/web-flujo-completo-393.json` — recorrido ES/EN completo a 393×844:
  5 pantallas, Ajustes → Idioma, Defender, pausa, combate con omisión automática de
  mejoras (detectadas por píxeles) y espera de resultado; luego `wait_actions` para
  pilotear el resultado y la vuelta al refugio.
- `scenarios/hub-es-*.json`, `scenarios/probe*.json` — sondas de coordenadas y
  escenarios cortos por viewport (320×568, 844×393, 1440×900).

Los *probes* son descartables: documentan cómo se derivaron las coordenadas y pueden
borrarse sin afectar la evidencia.
