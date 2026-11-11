// Runner de QA web para Mundo Momoi (build Godot 4 web) con Playwright.
//
// Uso:
//   node run_qa.mjs --url http://127.0.0.1:PORT/ --scenario scenarios/hub-es.json \
//        --outdir <dir capturas> [--browser-exe <chrome.exe>] [--headless true|false]
//
// El escenario es JSON:
// {
//   "name": "hub-es-393x844",
//   "prefix": "web-es-393x844",
//   "viewport": {"width":393,"height":844,"deviceScaleFactor":1,"isMobile":true,"hasTouch":true},
//   "steps": [
//     {"type":"wait_godot","timeoutMs":120000},
//     {"type":"wait_ms","ms":1500},
//     {"type":"shot","name":"01-hub"},
//     {"type":"click","x":196,"y":754},
//     {"type":"key","key":"Escape"},
//     {"type":"reload"},
//     {"type":"eval","name":"lang","expr":"document.documentElement.lang"}
//   ]
// }
//
// Tipos de paso: wait_ms, wait_godot, wait_for, wait_pixel, wait_actions, click,
// click_if_pixel, move, wheel, key, reload, shot, eval, assert, repeat (nested steps), pixel.
//
// wait_actions permite pilotear la sesión: espera un JSON {actions:[...]} o {finish:true}
// en un archivo y aplica los clics/shots indicados (usado para explorar pantallas nuevas).
//
// click_if_pixel / wait_pixel trabajan sobre píxeles de una captura (útil para detectar
// overlays modales del juego, p. ej. la elección de mejora). `checks` es una lista AND de
// {x,y,color,tol}; `color` es "#rrggbb" y `tol` la tolerancia por canal (default 8).
// `repeat` acepta {times, steps}; los shots dentro de un repeat llevan sufijo c<i>-r<j>.
//
// Escribe <outdir>/<prefix>.report.json con pasos, consola, errores de página y fallos de red.
// Exit code 0 si completó sin pasos fallidos; 1 si hubo fallo (el reporte se escribe igual).

import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { createRequire } from 'node:module';

// playwright-core se instala fuera del repo (node_modules es pesado y no se commitea).
// Resolución: --node-dir <dir con node_modules> | env QA_NODE_DIR | cwd.
function prescanNodeDir() {
  const flag = process.argv.indexOf('--node-dir');
  return flag > 0 ? process.argv[flag + 1] : null;
}
const requireBase = prescanNodeDir() || process.env.QA_NODE_DIR || process.cwd();
const requireFrom = createRequire(path.join(requireBase, 'package.json'));
const { chromium } = requireFrom('playwright-core');

const DEFAULT_BROWSER =
  'C:/Users/jjmil/AppData/Local/ms-playwright/chromium-1248/chrome-win64/chrome.exe';

function parseArgs(argv) {
  const args = { headless: true };
  for (let i = 2; i < argv.length; i += 1) {
    const key = argv[i];
    if (!key.startsWith('--')) continue;
    const name = key.slice(2);
    const value = argv[i + 1];
    if (name === 'headless') {
      args.headless = value !== 'false' && value !== '0';
      i += 1;
    } else if (name === 'no-headless') {
      args.headless = false;
    } else {
      args[name] = value;
      i += 1;
    }
  }
  return args;
}

function isoNow() {
  return new Date().toISOString();
}

function log(...parts) {
  console.log(`[qa ${new Date().toISOString().slice(11, 19)}]`, ...parts);
}

// Decodificador PNG mínimo (8 bits, RGB/RGBA, sin interlace) para inspeccionar píxeles
// de las capturas de Playwright sin dependencias externas.
function decodePng(buf) {
  let pos = 8;
  let width = 0;
  let height = 0;
  let bitDepth = 0;
  let colorType = 0;
  let interlace = 0;
  const idat = [];
  while (pos + 8 <= buf.length) {
    const len = buf.readUInt32BE(pos);
    const type = buf.toString('ascii', pos + 4, pos + 8);
    const data = buf.subarray(pos + 8, pos + 8 + len);
    pos += 12 + len;
    if (type === 'IHDR') {
      width = data.readUInt32BE(0);
      height = data.readUInt32BE(4);
      bitDepth = data[8];
      colorType = data[9];
      interlace = data[12];
    } else if (type === 'IDAT') {
      idat.push(data);
    } else if (type === 'IEND') {
      break;
    }
  }
  if (bitDepth !== 8 || interlace !== 0 || (colorType !== 2 && colorType !== 6)) {
    throw new Error(`PNG no soportado (bitDepth=${bitDepth} colorType=${colorType} interlace=${interlace})`);
  }
  const bpp = colorType === 6 ? 4 : 3;
  const stride = width * bpp;
  const raw = zlib.inflateSync(Buffer.concat(idat));
  const out = Buffer.alloc(height * stride);
  let rp = 0;
  for (let y = 0; y < height; y += 1) {
    const filter = raw[rp];
    rp += 1;
    const row = raw.subarray(rp, rp + stride);
    rp += stride;
    const prev = y > 0 ? out.subarray((y - 1) * stride, y * stride) : null;
    const cur = out.subarray(y * stride, (y + 1) * stride);
    for (let x = 0; x < stride; x += 1) {
      const a = x >= bpp ? cur[x - bpp] : 0;
      const b = prev ? prev[x] : 0;
      const c = prev && x >= bpp ? prev[x - bpp] : 0;
      let v = row[x];
      switch (filter) {
        case 0:
          break;
        case 1:
          v = (v + a) & 255;
          break;
        case 2:
          v = (v + b) & 255;
          break;
        case 3:
          v = (v + ((a + b) >> 1)) & 255;
          break;
        case 4: {
          const p = a + b - c;
          const pa = Math.abs(p - a);
          const pb = Math.abs(p - b);
          const pc = Math.abs(p - c);
          const pr = pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
          v = (v + pr) & 255;
          break;
        }
        default:
          throw new Error(`filtro PNG desconocido: ${filter}`);
      }
      cur[x] = v;
    }
  }
  return {
    width,
    height,
    getPixel(x, y) {
      const i = y * stride + x * bpp;
      return [out[i], out[i + 1], out[i + 2]];
    },
  };
}

function parseColor(value) {
  const m = /^#?([0-9a-fA-F]{6})$/.exec(String(value || '').trim());
  if (!m) throw new Error(`color inválida: ${value}`);
  const hex = m[1];
  return [parseInt(hex.slice(0, 2), 16), parseInt(hex.slice(2, 4), 16), parseInt(hex.slice(4, 6), 16)];
}

function colorMatches(pixel, expected, tol = 8) {
  return expected.every((channel, i) => Math.abs(pixel[i] - channel) <= tol);
}

async function main() {
  const args = parseArgs(process.argv);
  if (!args.url || !args.scenario || !args.outdir) {
    console.error('Faltan --url, --scenario y --outdir');
    return 2;
  }
  const scenario = JSON.parse(fs.readFileSync(args.scenario, 'utf8'));
  const viewport = scenario.viewport || { width: 1280, height: 720 };
  const prefix = scenario.prefix || scenario.name || 'qa';
  const outdir = path.resolve(args.outdir);
  fs.mkdirSync(outdir, { recursive: true });

  const report = {
    name: scenario.name || prefix,
    prefix,
    url: args.url,
    viewport,
    browser: args.browserExe || DEFAULT_BROWSER,
    started_at: isoNow(),
    finished_at: null,
    ok: false,
    steps: [],
    console: [],
    pageerrors: [],
    requestfailures: [],
    screenshots: [],
    evals: {},
  };

  const browser = await chromium.launch({
    executablePath: args.browserExe || DEFAULT_BROWSER,
    headless: args.headless,
    args: [
      '--autoplay-policy=no-user-gesture-required',
      '--mute-audio',
      '--enable-unsafe-swiftshader',
      '--use-angle=swiftshader',
      '--disable-dev-shm-usage',
    ],
  });
  const context = await browser.newContext({
    viewport: { width: viewport.width, height: viewport.height },
    deviceScaleFactor: viewport.deviceScaleFactor || 1,
    isMobile: !!viewport.isMobile,
    hasTouch: !!viewport.hasTouch,
    locale: 'es-AR',
  });
  const page = await context.newPage();
  let consoleIndex = 0;
  page.on('console', (msg) => {
    report.console.push({ seq: consoleIndex++, type: msg.type(), text: msg.text() });
  });
  page.on('pageerror', (err) => {
    report.pageerrors.push({ message: err.message, stack: (err.stack || '').split('\n').slice(0, 6).join('\n') });
  });
  page.on('requestfailed', (req) => {
    report.requestfailures.push({ url: req.url(), error: req.failure()?.errorText || '' });
  });

  let shotSeq = 0;
  const shotPath = (name) => path.join(outdir, `${prefix}-${name}.png`);
  const takeShot = async (name) => {
    const base = name || `step${shotSeq}`;
    shotSeq += 1;
    const file = shotPath(base);
    await page.screenshot({ path: file, fullPage: false });
    report.screenshots.push({ name: base, file });
    return file;
  };

  const sampleChecks = async (checks) => {
    const buf = await page.screenshot({ fullPage: false });
    const png = decodePng(buf);
    const sx = png.width / viewport.width;
    const sy = png.height / viewport.height;
    return checks.map((check) => {
      const [r, g, b] = png.getPixel(
        Math.min(png.width - 1, Math.max(0, Math.round(check.x * sx))),
        Math.min(png.height - 1, Math.max(0, Math.round(check.y * sy))),
      );
      const expected = parseColor(check.color);
      const pixel = [r, g, b];
      return { at: [check.x, check.y], pixel, expected, match: colorMatches(pixel, expected, check.tol ?? 8) };
    });
  };

  let failed = false;
  const record = (step, extra, label = '') => {
    report.steps.push({
      index: report.steps.length,
      at: isoNow(),
      label: label || undefined,
      type: step.type,
      name: step.name || null,
      ...(extra || {}),
    });
  };

  const gotoPage = async () => {
    await page.goto(args.url, { waitUntil: 'domcontentloaded', timeout: 60000 });
  };

  const runSteps = async (steps, label = '') => {
    for (let index = 0; index < steps.length; index += 1) {
      const step = steps[index];
      const started = isoNow();
      const where = label ? `${label}#${index}` : `#${index}`;
      try {
        switch (step.type) {
          case 'wait_ms':
            await page.waitForTimeout(step.ms || 500);
            break;
          case 'wait_godot': {
            const timeout = step.timeoutMs || 180000;
            await page.waitForFunction(
              () => {
                const status = document.getElementById('status');
                const canvas = document.getElementById('canvas');
                return (!status || status.style.visibility === 'hidden' || !status.isConnected) &&
                  !!canvas && canvas.width > 0 && canvas.height > 0;
              },
              null,
              { timeout, polling: 250 },
            );
            break;
          }
          case 'wait_for':
            await page.waitForFunction(step.expr, null, { timeout: step.timeoutMs || 30000, polling: 250 });
            break;
          case 'shot':
            await takeShot(label ? `${step.name || 'shot'}@${label}` : step.name || `step${index}`);
            break;
          case 'pixel': {
            const results = await sampleChecks(step.checks || [{ x: step.x, y: step.y, color: step.color, tol: step.tol }]);
            report.evals[step.name || `pixel${where}`] = results.map((r) => ({
              at: r.at,
              pixel: r.pixel,
              match: r.match,
            }));
            record(step, { ok: true, pixel: results.map((r) => r.pixel) }, label);
            log(`ok  ${where} pixel ${step.name || ''} ${JSON.stringify(results.map((r) => r.pixel))}`);
            continue;
          }
          case 'click_if_pixel': {
            const results = await sampleChecks(step.checks || [{ x: step.x, y: step.y, color: step.color, tol: step.tol }]);
            const matched = results.every((r) => r.match);
            if (matched) {
              const target = step.target || { x: step.x, y: step.y };
              await page.mouse.click(target.x, target.y, { button: 'left', clickCount: 1 });
              if (step.shot) await takeShot(label ? `${step.shot}@${label}` : step.shot);
            }
            record(step, { ok: true, matched, pixel: results.map((r) => r.pixel) }, label);
            log(`ok  ${where} click_if_pixel matched=${matched} ${JSON.stringify(results.map((r) => r.pixel))}`);
            continue;
          }
          case 'wait_pixel': {
            const checks = step.checks || [{ x: step.x, y: step.y, color: step.color, tol: step.tol }];
            const wantMismatch = step.mode === 'mismatch';
            const deadline = Date.now() + (step.timeoutMs || 30000);
            let matched = false;
            let last = [];
            while (Date.now() < deadline) {
              last = await sampleChecks(checks);
              matched = last.every((r) => r.match);
              if (wantMismatch ? !matched : matched) break;
              await page.waitForTimeout(step.pollMs || 500);
            }
            if (wantMismatch ? matched : !matched) {
              throw new Error(`wait_pixel timeout: ${JSON.stringify(last.map((r) => r.pixel))}`);
            }
            record(step, { ok: true, matched, pixel: last.map((r) => r.pixel) }, label);
            log(`ok  ${where} wait_pixel matched=${matched}`);
            continue;
          }
          case 'wait_actions': {
            // Modo interacción: espera un archivo JSON con acciones a ejecutar y las aplica.
            // {"finish":true} termina; {"actions":[{"type":"click","x":..,"y":..},{"type":"shot","name":".."},...]}
            const file = step.file;
            const deadline = Date.now() + (step.timeoutMs || 600000);
            let done = false;
            while (!done && Date.now() < deadline) {
              if (fs.existsSync(file)) {
                const payload = JSON.parse(fs.readFileSync(file, 'utf8'));
                fs.rmSync(file, { force: true });
                if (payload.finish) {
                  done = true;
                  break;
                }
                for (const action of payload.actions || []) {
                  if (action.type === 'click') {
                    await page.mouse.click(action.x, action.y, { button: action.button || 'left' });
                  } else if (action.type === 'move') {
                    await page.mouse.move(action.x, action.y);
                  } else if (action.type === 'key') {
                    await page.keyboard.press(action.key);
                  } else if (action.type === 'wait_ms') {
                    await page.waitForTimeout(action.ms || 500);
                  } else if (action.type === 'shot') {
                    await takeShot(label ? `${action.name || 'shot'}@${label}` : action.name || `action${shotSeq}`);
                  } else {
                    throw new Error(`acción desconocida: ${action.type}`);
                  }
                }
                log(`acciones aplicadas: ${(payload.actions || []).map((a) => a.type).join(',')}`);
              } else {
                await page.waitForTimeout(step.pollMs || 1000);
              }
            }
            record(step, { ok: true, done }, label);
            log(`ok  ${where} wait_actions done=${done}`);
            continue;
          }
          case 'click':
            await page.mouse.click(step.x, step.y, { button: step.button || 'left', clickCount: step.clickCount || 1 });
            break;
          case 'move':
            await page.mouse.move(step.x, step.y);
            break;
          case 'wheel':
            await page.mouse.move(step.x || viewport.width / 2, step.y || viewport.height / 2);
            await page.mouse.wheel(step.deltaX || 0, step.deltaY || 0);
            break;
          case 'key':
            await page.keyboard.press(step.key);
            break;
          case 'reload':
            await gotoPage();
            break;
          case 'eval': {
            const value = await page.evaluate(step.expr);
            report.evals[step.name || `eval${where}`] = value;
            break;
          }
          case 'assert': {
            const value = await page.evaluate(step.expr);
            if (Boolean(value) !== true) {
              throw new Error(`assert falló: ${step.expr} -> ${JSON.stringify(value)}`);
            }
            report.evals[step.name || `assert${where}`] = value;
            break;
          }
          case 'repeat': {
            const times = step.times || 1;
            for (let i = 0; i < times; i += 1) {
              const inner = (step.label || 'repeat') + `-r${i}`;
              await runSteps(step.steps || [], label ? `${label}/${inner}` : inner);
            }
            record(step, { ok: true, times }, label);
            log(`ok  ${where} repeat x${times}`);
            continue;
          }
          default:
            throw new Error(`paso desconocido: ${step.type}`);
        }
        record(step, { ok: true }, label);
        log(`ok  ${where} ${step.type} ${step.name || ''}`);
      } catch (err) {
        failed = true;
        record(step, { ok: false, detail: step, error: String(err && err.message ? err.message : err) }, label);
        log(`FAIL ${where} ${step.type}: ${err.message}`);
        try {
          await takeShot(`error-step${index}`);
        } catch {
          /* captura de error best-effort */
        }
        break;
      }
    }
  };

  await gotoPage();
  await runSteps(scenario.steps || []);

  report.ok = !failed;
  report.finished_at = isoNow();
  fs.writeFileSync(path.join(outdir, `${prefix}.report.json`), JSON.stringify(report, null, 2), 'utf8');
  log(`reporte: ${path.join(outdir, `${prefix}.report.json`)} (ok=${report.ok})`);
  await context.close();
  await browser.close();
  return failed ? 1 : 0;
}

main()
  .then((code) => process.exit(code))
  .catch((err) => {
    console.error('ERROR FATAL', err);
    process.exit(2);
  });
