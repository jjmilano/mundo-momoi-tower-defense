# Iteración 23 · F5 — Ajustes reales, audio con volumen y exportar/importar progreso

Fase F5 del plan de aplicación del conocimiento de King Dies Rich (capítulo 09 del
`KDR_GAME_KNOWLEDGE`). Mantiene los contratos de Momoi: sin moneda premium, sin cuentas
externas, saves locales compatibles y determinismo intacto. Todo texto de esta fase es propio
del refugio; no se copiaron cadenas, arte ni sonido de KDR.

## Objetivo de la fase

1. **Ajustes con efecto real y persistente**: sonido, volumen de efectos y movimiento reducido.
2. **Volumen aplicado al motor de audio** existente (síntesis en memoria, sin archivos).
3. **Exportar/importar progreso** completo (expediente + perfil) con validación y escritura
   atómica, para poder guardar el refugio fuera del dispositivo.
4. **i18n ES/EN**: evaluada y **diferida** de forma explícita (ver «Límites y gaps»).

Criterio de aceptación usado: los ajustes sobreviven al cierre y reapertura, el volumen se
escucha (o se silencia) de verdad, un archivo exportado se puede volver a importar sin pérdida
y cualquier archivo inválido se rechaza sin tocar el progreso actual.

## Cambios de datos

`data/balance/*` no cambió en F5. Los ajustes viven dentro del estado de refugio que ya existe
en el expediente, sin subir la versión del hub:

```json
"hub": {
  "version": 1,
  "difficulty": "marcha",
  "hints": {},
  "kits": [],
  "settings": { "muted": false, "reduced_motion": false, "sfx_volume": 80 }
}
```

`settings` es opcional: un guardado anterior sin esa clave sigue siendo válido y recibe los
valores por defecto al leerse.

## Cambios por archivo

### `scripts/expedition_store.gd`
- `HUB_SETTINGS_DEFAULTS = {"muted": false, "reduced_motion": false, "sfx_volume": 80}`.
- `_default_hub_state()` incluye `settings`; `_normalize_hub_state(hub)` rellena lo que falte.
- `_valid_hub_state()` valida `settings` si existe: solo claves conocidas, booleanos para
  `muted`/`reduced_motion`, entero 0–100 para `sfx_volume`.
- API nueva: `hub_settings()`, `set_hub_setting(key, value) -> bool` (rechaza clave
  desconocida, tipo incorrecto, volumen fuera de rango o perfil de solo lectura).
- Exportación: `export_payload()` → `{"format": "momoi-expedition", "format_version": 1, "data": ...}`;
  `validate_payload(payload)` exige formato conocido, versión de formato 1 y `schema 4`;
  `import_payload(payload)` valida y confirma con `_commit` (atómico, con `.bak`).
- `_migrate_profile` normaliza el hub existente para que un guardado de F4 gane `settings`.

### `scripts/profile_store.gd`
- Mismo contrato para el perfil: `export_payload()` (`momoi-profile`, versión de formato 1),
  `validate_payload()` e `import_payload()` con commit atómico.

### `scripts/game_audio.gd`
- Estado `_volume_percent` (80 por defecto) y `_apply_volume()` sobre las 8 voces:
  `PLAYER_VOLUME_DB + linear_to_db(percent / 100)`.
- Nuevos `set_sfx_volume(percent)` y `sfx_volume()`. `play_cue` no reproduce si está silenciado
  o si el volumen efectivo es 0.

### `scripts/main.gd`
- `_ready` lee los ajustes del refugio y los aplica al arrancar (en modo captura el sonido
  sigue silenciándose; en web `prefers-reduced-motion` sigue mandando si el sistema pide
  movimiento reducido).
- `_persist_hub_settings()` guarda los tres ajustes tras cada cambio; `_toggle_sound` y
  `_toggle_motion` la llaman al final.
- `_cycle_sfx_volume()` rota en pasos de 10 (0, 10, …, 100) y `_set_sfx_volume(value)` recorta,
  aplica y persiste con aviso en pantalla.
- Progreso: `build_progress_payload()`, `export_progress_to(path)`, `validate_progress_payload()`,
  `import_progress_from(path)` (valida, importa expediente y perfil, refresca equipo y
  santuario, reaplica audio). Diálogos `_export_progress_dialog()` / `_import_progress_dialog()`
  con `FileDialog` de escritorio; en web solo muestran un aviso (el navegador no expone
  sistema de archivos).
- Menú superior: «Volumen: N%» siempre; «Exportar progreso…» e «Importar progreso…» solo fuera
  de batalla, tras un separador.

### `scripts/refuge_ui.gd`
- Menú de ajustes del refugio: Sonido (check), Reducir movimiento (check), Volumen (ciclo de
  10 en 10), Cómo jugar, Exportar progreso…, Importar progreso…. Los textos del menú se
  actualizan al abrirse.

## Contrato para el resto del código (aditivo)

- `get_status()` y el resultado de batalla no cambian en F5 (los ajustes no alteran el combate).
- El expediente gana `hub.settings`; `hub_state()` siempre lo devuelve normalizado.
- Los formatos de archivo (`momoi-progress`, `momoi-expedition`, `momoi-profile`) son la
  interfaz pública de la exportación: cualquier cambio futuro de esquema debe subir
  `format_version` o `schema_version`, nunca reinterpretar el JSON existente.

## Verificación

Test nuevo `tests/iteration_23_settings.gd` — **52 checks, todos PASS** (log
`work/momoi_f5/logs/settings_01.log`):

- **A · Expediente**: defaults (sonido activo, movimiento completo, volumen 80), persistencia
  en disco, rechazo de clave desconocida, volumen 140 y volumen de texto, hub antiguo sin
  `settings` válido y normalizado, convivencia con `difficulty`.
- **B · Exportar/importar stores**: formatos esperados, payload válido, import preserva
  dificultad/hints/volumen, formato ajeno rechazado, versión futura rechazada, expediente con
  luz negativa rechazado.
- **C · Audio**: arranque en 80, volumen 0 no reproduce, 40 reproduce, mute detiene, 8 voces,
  `volume_db == -15.0 + linear_to_db(0.4)`, volumen 140 recortado a 100.
- **D · Main real** (perfil aislado): `_set_sfx_volume(30)` persiste en el expediente, ambos
  toggles persisten, payload de progreso válido, payload incompleto rechazado, export a archivo
  real verificable, import restaura la dificultad y el volumen anteriores.

Reproducción:

```powershell
$env:MOMOI_TEST_APPDATA = 'C:\Users\jjmil\AppData\Local\Temp\momoi_f5_profile'
$env:APPDATA = $env:MOMOI_TEST_APPDATA
& 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe' `
  --headless --path 'C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi' `
  --script res://tests/iteration_23_settings.gd
```

### Regresiones

Toda la batería se re-ejecutó con perfil aislado (`MOMOI_TEST_APPDATA` = `APPDATA`) y quedó en
PASS:

| Suite | Checks |
| --- | ---: |
| `iteration_21_refuge` | 54 |
| `iteration_22_refuge` | 35 |
| `iteration_22_economy` | 55 |
| `iteration_16_save_safety` | 29 |
| `iteration_20_combat` | 115 |
| `iteration_23_balance_data` | 42 |
| `iteration_23_contract` | 20 |
| `iteration_23_loot` | 67 |
| `iteration_23_affinity` | 84 |
| `iteration_16_forge` | 61 |
| `iteration_16_item_inventory` | 44 |
| `iteration_16_equipment_combat` | 39 |
| `iteration_17_armory` | 37 |
| `iteration_17_economy` | 21 |
| `iteration_23_hub` | 71 |
| `iteration_23_settings` | 52 |

## Límites y gaps

- **i18n ES/EN diferida**: la UI tiene ~800 cadenas repartidas en `refuge_ui`, `main` y
  `run_hud`. Traducir solo una parte dejaría el juego medio en inglés y medio en español, lo
  que es peor que un idioma consistente. Es una fase propia (extraer cadenas → archivos de
  locale → selector de idioma → test de paridad de claves). Se documenta aquí para que no se
  lea como implementada.
- **FileDialog en web**: exportar/importar requiere escritorio; la web muestra aviso. Un
  export por descarga/subida del navegador es trabajo aparte.
- **Volumen**: el audio es sintetizado; no hay música de fondo, solo efectos. El control de
  volumen cubre exactamente lo que suena.
- **Pruebas de sonido**: los tests verifican estado y `volume_db`, no que el usuario «escuche»
  mejor; eso requiere prueba manual.
- No se probó en dispositivo móvil físico en esta fase; las capturas y los tests cubren
  escritorio y el layout móvil simulado.

## Relación con KDR

La referencia mecánica es el capítulo 09 (M20 resultado con loot y «Revisar chatarra» ya
cerrado en F4; aquí se completan M22 persistencia y M25 accesibilidad de navegación con los
ajustes reales). KDR guarda ajustes en su propio almacén nativo y su tienda/analytics quedan
fuera de alcance por identidad de Momoi: aquí no hay cuentas, ni nube, ni moneda premium.
