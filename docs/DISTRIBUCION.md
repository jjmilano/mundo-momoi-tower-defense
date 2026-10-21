# Distribución del prototipo

## Iteración 03 — entrega actual

Exportaciones nuevas en `exports/v03/web` y `exports/v03/windows`; las carpetas de v2 se conservan. Web y Windows compilados en release con salida 0. La publicación en Sites usa el proyecto existente y conserva acceso público mediante URL; su versión se consigna al terminar el despliegue.

El juego guarda selección y último resultado en archivos locales de laboratorio separados del progreso anterior. No hay sincronización ni telemetría remota. Se conserva el objetivo futuro PC/móvil/web, sin dar por validada la adaptación a móvil.

Las comprobaciones de las secciones históricas de abajo pertenecen a v2. Para esta iteración ver `docs/CAMBIOS_03.md`; no reutilizar resultados antiguos como certificación.

## Archivos preparados

- `exports/mundo-momoi-web.zip`: HTML5 para itch.io, con `index.html` en la raíz.
- `exports/mundo-momoi-windows.zip`: Windows x86_64, ejecutable con recursos embebidos; no requiere instalar Godot.

Construidos con Godot oficial **4.7.2.stable.official.ed1daf0bf** y plantillas oficiales de la misma versión. Fuente: https://github.com/godotengine/godot/releases/tag/4.7.2-stable

## itch.io

Demo temporal en Sites: https://mundo-momoi-demo.tempestsouthern.chatgpt.site. El usuario autorizó acceso público mediante URL; GitHub conserva visibilidad privada. La fuente del sitio vive en `sites/mundo-momoi-demo`, con su propio repositorio de Sites y `.openai/hosting.json`; no subir su `.git` al repositorio del juego. El motor WASM se comprime en gzip y se descomprime en el navegador para respetar límites de tamaño de archivos estáticos.

Crear proyecto restringido de tipo HTML y cargar el ZIP web como archivo jugable en navegador. Activar pantalla completa. El lienzo base es 1440×900; para probar en ventanas menores conviene pantalla completa. No marcar compatibilidad móvil como verificada.

La exportación usa WebGL 2 y **un solo hilo**. No necesita cabeceras COOP/COEP ni SharedArrayBuffer. El audio depende de la interacción inicial del jugador y de las políticas del navegador. El guardado web pertenece al navegador y al sitio: no se sincroniza con Windows ni entre equipos, y puede perderse al borrar sus datos.

El ZIP Windows es descarga alternativa. Windows puede advertir que el ejecutable no está firmado; no se ha comprado certificado.

## Repetir exportaciones

Abrir el proyecto en Godot 4.7.2, instalar sus plantillas y usar los presets `Web` y `Windows Desktop` de `export_presets.cfg`. Incluyen los JSON usados por el juego y excluyen documentación interna, pruebas y herramientas del repositorio.

Las licencias externas deben acompañar ambos ZIP: Godot MIT, Kenney CC0 y Pixelify Sans OFL. Los paquetes actuales contienen sus textos en archivos separados y un `THIRD_PARTY_NOTICES.txt`. No retirar esos avisos al reconstruirlos.

## Comprobaciones realizadas

- Ambas exportaciones release completadas sin errores en sus registros locales.
- Web con `index.html`, JavaScript, WASM y PCK en raíz del ZIP; `GODOT_THREADS_ENABLED = false`.
- Ejecutable Windows autónomo arrancado en modo headless durante tres fotogramas sin error de salida.
- La exportación web inició y mostró el hub en Chrome desde un servidor HTTP local, sin errores de consola. El funcionamiento dentro de itch.io y una partida humana completa allí siguen pendientes.

No se han modificado ni reiniciado perfiles de progreso como parte de la exportación.

